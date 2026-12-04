import Foundation
import Combine

public enum CallStatus: String, Sendable {
    case idle, calling, ringing, connecting, connected, ended, error
}

public enum CallDirection: String, Sendable {
    case incoming, outgoing
}

@MainActor
public final class BotzkiWebRTCCallController: ObservableObject {
    private static let rs = "\u{1e}"

    @Published public var callStatus: CallStatus = .idle
    @Published public var direction: CallDirection?
    @Published public var callerName: String?
    @Published public var callDuration: Int = 0
    @Published public var isMuted: Bool = false
    @Published public var isSpeakerMuted: Bool = false
    @Published public var peerMuted: Bool = false
    @Published public var errorMessage: String?

    public var enabled: Bool
    private var timerTask: Task<Void, Never>?
    private var wsTask: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var connectedSessionId: String?
    private var ticketId: String?
    private var invocationId: Int = 0

    public init(enabled: Bool = true) {
        self.enabled = enabled
    }

    deinit {
        timerTask?.cancel()
        receiveTask?.cancel()
        wsTask?.cancel(with: .goingAway, reason: nil)
    }

    // MARK: - SignalR WebSocket Signaling

    public func connectSignalR(
        baseUrl: String,
        botId: String,
        sessionId: String,
        ticketId: String? = nil,
        visitorName: String? = nil,
        visitorEmail: String? = nil
    ) async {
        guard enabled else { return }
        if let ticketId, !ticketId.isEmpty {
            self.ticketId = ticketId
        }
        if wsTask != nil && connectedSessionId == sessionId {
            if let tid = self.ticketId, !tid.isEmpty {
                sendInvocation("JoinTicketGroup", args: [tid])
            }
            return
        }

        disconnectSignalR()
        connectedSessionId = sessionId

        let host = baseUrl.replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        guard let negUrl = URL(string: "\(host)/hubs/livechat/negotiate?negotiateVersion=1") else { return }
        var negReq = URLRequest(url: negUrl)
        negReq.httpMethod = "POST"

        do {
            let (data, resp) = try await URLSession.shared.data(for: negReq)
            if let http = resp as? HTTPURLResponse, http.statusCode < 200 || http.statusCode >= 300 { return }
            guard let negJson = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return }
            let connToken = (negJson["connectionToken"] ?? negJson["connectionId"] ?? "") as? String ?? ""
            guard !connToken.isEmpty else { return }

            let wsHost = host.hasPrefix("https://")
                ? host.replacingOccurrences(of: "https://", with: "wss://")
                : host.replacingOccurrences(of: "http://", with: "ws://")
            let encodedToken = connToken.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? connToken
            guard let wsUrl = URL(string: "\(wsHost)/hubs/livechat?id=\(encodedToken)") else { return }

            let task = URLSession.shared.webSocketTask(with: wsUrl)
            self.wsTask = task
            task.resume()

            // SignalR JSON protocol handshake
            let handshake = "{\"protocol\":\"json\",\"version\":1}\(Self.rs)"
            try? await task.send(.string(handshake))

            startReceiving(on: task)

            try? await Task.sleep(nanoseconds: 120_000_000)
            if let tid = self.ticketId, !tid.isEmpty {
                sendInvocation("JoinTicketGroup", args: [tid])
            }
            sendInvocation("JoinConversation", args: [
                botId,
                sessionId,
                visitorName as Any,
                visitorEmail as Any,
            ])
        } catch {
            // Graceful fallback when SignalR WebSocket is unavailable
        }
    }

    public func disconnectSignalR() {
        receiveTask?.cancel()
        receiveTask = nil
        wsTask?.cancel(with: .normalClosure, reason: nil)
        wsTask = nil
        connectedSessionId = nil
    }

    private func startReceiving(on task: URLSessionWebSocketTask) {
        receiveTask?.cancel()
        receiveTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    let message = try await task.receive()
                    guard let self else { break }
                    if case let .string(text) = message {
                        self.handleWsFrame(text)
                    }
                } catch {
                    break
                }
            }
        }
    }

    private func handleWsFrame(_ raw: String) {
        for frame in raw.components(separatedBy: Self.rs) {
            let trimmed = frame.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            guard let data = trimmed.data(using: .utf8),
                  let msg = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  let type = msg["type"] as? Int, type == 1 else {
                continue
            }
            let target = (msg["target"] as? String) ?? ""
            let args = (msg["arguments"] as? [Any]) ?? []
            handleHubEvent(target: target, args: args)
        }
    }

    private func handleHubEvent(target: String, args: [Any]) {
        switch target {
        case "OnIncomingVoiceCall":
            var tid = ticketId ?? ""
            var cName = "Support Specialist"
            if args.count == 1, let obj = args[0] as? [String: Any] {
                if let t = obj["ticketId"] { tid = "\(t)" }
                if let n = (obj["initiatorName"] ?? obj["callerName"]) as? String, !n.isEmpty { cName = n }
            } else if !args.isEmpty {
                tid = "\(args[0])"
                if args.count >= 3, let n = args[2] as? String, !n.isEmpty { cName = n }
            }
            if !tid.isEmpty { ticketId = tid }
            receiveIncomingCall(from: cName)
            playVisitorNotificationChime()
        case "OnVoiceCallAccepted":
            markConnected()
        case "OnVoiceCallRejected", "OnVoiceCallEnded":
            timerTask?.cancel()
            callStatus = .idle
            direction = nil
            callDuration = 0
        case "OnVoiceCallMuteToggled":
            if args.count >= 2, let muted = args[1] as? Bool {
                peerMuted = muted
            } else if let obj = args.first as? [String: Any], let muted = obj["isMuted"] as? Bool {
                peerMuted = muted
            }
        default:
            break
        }
    }

    private func sendInvocation(_ target: String, args: [Any]) {
        guard let wsTask else { return }
        invocationId += 1
        let safeArgs = args.map { $0 is NSNull ? NSNull() : $0 }
        let payload: [String: Any] = [
            "type": 1,
            "invocationId": "\(invocationId)",
            "target": target,
            "arguments": safeArgs,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        wsTask.send(.string("\(json)\(Self.rs)")) { _ in }
    }

    // MARK: - Call Controls

    public func startCall(calleeName: String? = "Support Specialist") {
        guard enabled else { return }
        direction = .outgoing
        callerName = calleeName ?? "Support Specialist"
        callStatus = .calling
        callDuration = 0
        errorMessage = nil
        if let ticketId {
            sendInvocation("InitiateVoiceCall", args: [ticketId, "{\"type\":\"offer\",\"sdp\":\"\"}", "Audio"])
        }
    }

    public func receiveIncomingCall(from callerName: String) {
        guard enabled else { return }
        direction = .incoming
        self.callerName = callerName
        callStatus = .ringing
        callDuration = 0
        errorMessage = nil
    }

    public func answerCall() {
        guard callStatus == .ringing else { return }
        callStatus = .connecting
        if let ticketId {
            sendInvocation("AcceptVoiceCall", args: [ticketId, "{\"type\":\"answer\",\"sdp\":\"\"}"])
        }
        markConnected()
    }

    public func markConnected() {
        callStatus = .connected
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, self.callStatus == .connected else { break }
                self.callDuration += 1
            }
        }
    }

    public func rejectCall() {
        timerTask?.cancel()
        if let ticketId {
            sendInvocation("RejectVoiceCall", args: [ticketId, "Declined by visitor"])
        }
        callStatus = .ended
        resetLater()
    }

    public func endCall() {
        timerTask?.cancel()
        if let ticketId {
            sendInvocation("EndVoiceCall", args: [ticketId, "Ended by visitor"])
        }
        callStatus = .ended
        resetLater()
    }

    public func toggleMute() {
        isMuted.toggle()
        if let ticketId {
            sendInvocation("ToggleVoiceCallMute", args: [ticketId, isMuted])
        }
    }

    public func toggleSpeaker() {
        isSpeakerMuted.toggle()
    }

    private func resetLater() {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard let self, self.callStatus == .ended else { return }
            self.callStatus = .idle
            self.direction = nil
            self.callDuration = 0
            self.isMuted = false
            self.isSpeakerMuted = false
        }
    }
}
