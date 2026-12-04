import Foundation
import Combine

public struct AssignedOperator: Sendable, Equatable {
    public var id: String?
    public var name: String
    public var avatarUrl: String?

    public init(id: String? = nil, name: String, avatarUrl: String? = nil) {
        self.id = id
        self.name = name
        self.avatarUrl = avatarUrl
    }
}

@MainActor
public final class BotzkiChatController: ObservableObject {
    public let client: BotzkiClient
    public var stream: Bool
    public var sessionPersistence: BotzkiSessionPersistence
    public var sessionTtlHours: Int
    public var storageKey: String?
    public var user: BotzkiUser?
    public var visitorData: [String: String]?
    public var tags: [String]?
    public var language: String?
    public var enableActionEngine: Bool
    public var enableEmpathyEngine: Bool
    public var enableSoundAlert: Bool

    // Callbacks
    public var onSendMessage: ((BotzkiMessage) -> Void)?
    public var onFinish: ((BotzkiMessage) -> Void)?
    public var onError: ((Error) -> Void)?
    public var onHandoffStart: ((String) -> Void)?
    public var onHandoffEnd: (() -> Void)?
    public var onCsatSubmit: ((Int, String?) -> Void)?
    public var onActionProposed: ((ProposedBotAction) -> Void)?
    public var onActionExecuted: ((ProposedBotAction, [String: Any]) -> Void)?
    public var onActionCancelled: ((ProposedBotAction, String?) -> Void)?

    // Reactive State
    @Published public var messages: [BotzkiMessage] = []
    @Published public var input: String = ""
    @Published public var isLoading: Bool = false
    @Published public var isStreaming: Bool = false
    @Published public var error: Error?
    @Published public var sessionId: String

    // Handoff State
    @Published public var isHumanHandoffActive: Bool = false
    @Published public var isWaitingForHuman: Bool = false
    @Published public var activeTicketId: String?
    @Published public var assignedOperator: AssignedOperator?
    @Published public var isOperatorTyping: Bool = false
    @Published public var pendingCsatTicketId: String?
    @Published public var needsEmailPrompt: Bool = false
    public private(set) var pendingHandoffReason: String?

    // Sub-controllers
    public let empathy: BotzkiEmpathyController
    public let coBrowse: BotzkiCoBrowseController
    public let webrtc: BotzkiWebRTCCallController

    private var streamTask: Task<Void, Never>?
    private var handoffPollTask: Task<Void, Never>?
    private var knownOperatorMessageIds: Set<String> = []
    private let storagePrefix: String

    public init(
        client: BotzkiClient,
        stream: Bool = true,
        defaultSessionId: String? = nil,
        sessionPersistence: BotzkiSessionPersistence = .local,
        sessionTtlHours: Int = 24,
        storageKey: String? = nil,
        user: BotzkiUser? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        language: String? = nil,
        initialMessages: [BotzkiMessage]? = nil,
        enableActionEngine: Bool = true,
        enableEmpathyEngine: Bool = true,
        enableCoBrowse: Bool = true,
        enableVoiceCall: Bool = true,
        enableSoundAlert: Bool = true
    ) {
        self.client = client
        self.stream = stream
        self.sessionPersistence = sessionPersistence
        self.sessionTtlHours = sessionTtlHours
        self.storageKey = storageKey
        self.user = user
        self.visitorData = visitorData
        self.tags = tags
        self.language = language
        self.enableActionEngine = enableActionEngine
        self.enableEmpathyEngine = enableEmpathyEngine
        self.enableSoundAlert = enableSoundAlert

        self.empathy = BotzkiEmpathyController(enabled: enableEmpathyEngine)
        self.coBrowse = BotzkiCoBrowseController(enabled: enableCoBrowse)
        self.webrtc = BotzkiWebRTCCallController(enabled: enableVoiceCall)

        self.storagePrefix = getStorageKeyPrefix(botId: client.botId, userId: user?.userId, storageKey: storageKey)

        if let stored = BotzkiSessionStorage.shared.loadStoredSession(
            persistence: sessionPersistence,
            prefix: storagePrefix,
            ttlHours: sessionTtlHours
        ) {
            self.sessionId = defaultSessionId ?? stored.sessionId
            self.messages = initialMessages ?? stored.messages
        } else {
            self.sessionId = defaultSessionId ?? "sess_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16))"
            self.messages = initialMessages ?? []
        }
    }

    deinit {
        streamTask?.cancel()
        handoffPollTask?.cancel()
    }

    public func setUser(_ newUser: BotzkiUser?) {
        user = newUser
    }

    public func setSessionId(_ newId: String) {
        sessionId = newId
        persistSession()
    }

    public func sendMessage(_ content: String, options: SendMessageOptions? = nil) async {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || options?.imageBase64 != nil || options?.fileUrl != nil else { return }

        let userMsg = BotzkiMessage(
            id: newId("usr"),
            role: "user",
            content: trimmed,
            imageBase64: options?.imageBase64,
            imageUrl: options?.imageUrl,
            audioUrl: options?.audioUrl,
            audioDuration: options?.audioDuration,
            fileUrl: options?.fileUrl,
            fileName: options?.fileName,
            fileSize: options?.fileSize,
            deliveryStatus: "sent",
            senderType: "user",
            senderName: user?.name ?? "You"
        )
        messages.append(userMsg)
        onSendMessage?(userMsg)
        persistSession()

        if isHumanHandoffActive || isWaitingForHuman {
            // In human handoff mode, send to /handoff/message so Live Inbox receives it in real time
            do {
                _ = try await client.sendHandoffMessage(
                    sessionId: sessionId,
                    content: trimmed,
                    user: user,
                    options: options
                )
            } catch {
                self.error = error
                onError?(error)
            }
            return
        }

        let assistantId = newId("ast")
        let placeholder = BotzkiMessage(
            id: assistantId,
            role: "assistant",
            content: "",
            isStreaming: stream,
            senderType: "assistant"
        )
        messages.append(placeholder)
        isLoading = true
        isStreaming = stream
        error = nil
        empathy.updateFromChatState(isLoading: true, isStreaming: stream, lastUserMessage: trimmed)

        if stream {
            streamTask?.cancel()
            streamTask = Task { [weak self] in
                guard let self else { return }
                do {
                    for try await chunk in self.client.streamMessage(
                        message: trimmed,
                        sessionId: self.sessionId,
                        user: self.user,
                        visitorData: self.visitorData,
                        tags: self.tags,
                        language: self.language,
                        options: options
                    ) {
                        if Task.isCancelled { break }
                        self.applyStreamChunk(chunk, to: assistantId)
                    }
                    self.finalizeAssistantMessage(id: assistantId, lastUserMessage: trimmed)
                } catch {
                    self.failAssistantMessage(id: assistantId, error: error)
                }
            }
            await streamTask?.value
        } else {
            do {
                let res = try await client.sendMessage(
                    message: trimmed,
                    sessionId: sessionId,
                    user: user,
                    visitorData: visitorData,
                    tags: tags,
                    language: language,
                    options: options
                )
                if let sid = res.sessionId, !sid.isEmpty { sessionId = sid }
                updateMessage(id: assistantId) { msg in
                    msg.content = res.content
                    msg.citations = res.citations
                    msg.microWidget = res.microWidget
                    msg.leadCapture = res.leadCapture
                    msg.proposedAction = enableActionEngine ? res.proposedAction : nil
                    msg.isStreaming = false
                }
                finalizeAssistantMessage(id: assistantId, lastUserMessage: trimmed)
            } catch {
                failAssistantMessage(id: assistantId, error: error)
            }
        }
    }

    public func stop() {
        streamTask?.cancel()
        streamTask = nil
        isLoading = false
        isStreaming = false
        if let idx = messages.lastIndex(where: { $0.isStreaming }) {
            messages[idx].isStreaming = false
        }
        persistSession()
    }

    public func reload() async {
        guard let lastUserIdx = messages.lastIndex(where: { $0.role == "user" }) else { return }
        let lastUser = messages[lastUserIdx]
        messages = Array(messages.prefix(lastUserIdx))
        await sendMessage(lastUser.content, options: SendMessageOptions(
            imageBase64: lastUser.imageBase64,
            imageUrl: lastUser.imageUrl
        ))
    }

    public func clearMessages() {
        streamTask?.cancel()
        handoffPollTask?.cancel()
        webrtc.disconnectSignalR()
        if !messages.isEmpty {
            let title = messages.first(where: { $0.role == "user" })?.content ?? "Archived Chat"
            let archived = BotzkiChatSession(
                id: sessionId,
                title: String(title.prefix(48)),
                createdAt: messages.first?.createdAt ?? Date(),
                updatedAt: Date(),
                messages: messages
            )
            BotzkiSessionStorage.shared.archiveToSessionList(
                persistence: sessionPersistence,
                prefix: storagePrefix,
                session: archived
            )
        }
        messages = []
        sessionId = "sess_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16))"
        isHumanHandoffActive = false
        isWaitingForHuman = false
        activeTicketId = nil
        assignedOperator = nil
        pendingCsatTicketId = nil
        needsEmailPrompt = false
        BotzkiSessionStorage.shared.clearStoredActiveSession(persistence: sessionPersistence, prefix: storagePrefix)
        empathy.resetToNeutral()
    }

    public func loadSession(_ session: BotzkiChatSession) {
        streamTask?.cancel()
        sessionId = session.id
        messages = session.messages
        persistSession()
    }

    // MARK: - Human Handoff

    public func requestHumanHandoff(
        reason: String? = nil,
        visitorName: String? = nil,
        visitorEmail: String? = nil,
        metadata: [String: Any]? = nil
    ) async {
        let resolvedEmail = visitorEmail ?? user?.email
        let resolvedName = visitorName ?? user?.name
        do {
            let res = try await client.requestHandoff(
                sessionId: sessionId,
                reason: reason,
                visitorName: resolvedName,
                visitorEmail: resolvedEmail,
                metadata: metadata
            )
            needsEmailPrompt = false
            pendingHandoffReason = nil
            let ticketId = (res["ticketId"] ?? res["id"]).map { "\($0)" }
            activeTicketId = ticketId
            isWaitingForHuman = true
            isHumanHandoffActive = false
            messages.append(BotzkiMessage(
                id: newId("sys"),
                role: "system",
                content: "Connecting you with a live specialist...",
                senderType: "system"
            ))
            persistSession()
            if let ticketId { onHandoffStart?(ticketId) }
            if webrtc.enabled {
                Task {
                    await webrtc.connectSignalR(
                        baseUrl: client.baseUrl,
                        botId: client.botId,
                        sessionId: sessionId,
                        ticketId: ticketId,
                        visitorName: resolvedName,
                        visitorEmail: resolvedEmail
                    )
                }
            }
            startHandoffPolling()
        } catch let apiErr as BotzkiApiError {
            if apiErr.code == "EMAIL_REQUIRED" || apiErr.message.localizedCaseInsensitiveContains("email") {
                needsEmailPrompt = true
                pendingHandoffReason = reason
            } else {
                self.error = apiErr
                onError?(apiErr)
            }
        } catch {
            self.error = error
            onError?(error)
        }
    }

    public func submitEmailForHandoff(email: String, name: String? = nil) async {
        var updated = user ?? BotzkiUser()
        updated.email = email
        if let name, !name.isEmpty { updated.name = name }
        user = updated
        await requestHumanHandoff(reason: pendingHandoffReason, visitorName: updated.name, visitorEmail: email)
    }

    public func cancelHumanHandoff() async {
        handoffPollTask?.cancel()
        webrtc.disconnectSignalR()
        try? await client.cancelHandoff(sessionId: sessionId, ticketId: activeTicketId)
        isHumanHandoffActive = false
        isWaitingForHuman = false
        assignedOperator = nil
        messages.append(BotzkiMessage(
            id: newId("sys"),
            role: "system",
            content: "Returned to AI assistant.",
            senderType: "system"
        ))
        persistSession()
        onHandoffEnd?()
    }

    public func submitHandoffFeedback(rating: Int, feedback: String? = nil) async {
        guard let ticketId = pendingCsatTicketId ?? activeTicketId else { return }
        do {
            try await client.submitHandoffFeedback(ticketId: ticketId, rating: rating, feedback: feedback)
            pendingCsatTicketId = nil
            onCsatSubmit?(rating, feedback)
            empathy.triggerCelebration()
        } catch {
            self.error = error
            onError?(error)
        }
    }

    // MARK: - Actions

    public func executeProposedAction(
        messageId: String,
        token: String,
        parameters: [String: Any]? = nil
    ) async {
        updateProposedAction(messageId: messageId) { $0.status = "executing" }
        do {
            let res = try await client.executeProposedAction(token: token, sessionId: sessionId, parameters: parameters)
            updateProposedAction(messageId: messageId) {
                $0.status = "completed"
                $0.result = AnyCodable(res)
            }
            if let action = messages.first(where: { $0.id == messageId })?.proposedAction {
                onActionExecuted?(action, res)
            }
            empathy.triggerCelebration()
            persistSession()
        } catch {
            updateProposedAction(messageId: messageId) {
                $0.status = "failed"
                $0.error = error.localizedDescription
            }
            self.error = error
            onError?(error)
        }
    }

    public func cancelProposedAction(messageId: String, reason: String? = nil) async {
        guard let action = messages.first(where: { $0.id == messageId })?.proposedAction else { return }
        try? await client.cancelProposedAction(token: action.token, sessionId: sessionId, reason: reason)
        updateProposedAction(messageId: messageId) { $0.status = "cancelled" }
        onActionCancelled?(action, reason)
        persistSession()
    }

    // MARK: - Export

    public func exportTranscript(format: String = "markdown") -> String {
        if format.lowercased() == "json" {
            let enc = JSONEncoder()
            enc.outputFormatting = .prettyPrinted
            enc.dateEncodingStrategy = .iso8601
            if let data = try? enc.encode(messages), let str = String(data: data, encoding: .utf8) {
                return str
            }
            return "[]"
        }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return messages.map { msg in
            let who = msg.senderName ?? (msg.role == "user" ? "You" : (msg.role == "system" ? "System" : "Assistant"))
            return "### \(who) (\(formatter.string(from: msg.createdAt)))\n\n\(msg.content)\n"
        }.joined(separator: "\n---\n\n")
    }

    // MARK: - Validation

    nonisolated public static func validateAttachment(
        fileName: String,
        byteCount: Int,
        maxFileSizeMb: Int = 25,
        maxFileSizeBytes: Int? = nil,
        allowedExtensions: [String] = []
    ) -> BotzkiFileValidationError? {
        let limit = maxFileSizeBytes ?? (maxFileSizeMb * 1024 * 1024)
        if byteCount > limit {
            return BotzkiFileValidationError(
                kind: .size,
                fileName: fileName,
                message: "\(fileName) exceeds maximum allowed size of \(maxFileSizeMb) MB."
            )
        }
        if !allowedExtensions.isEmpty {
            let ext = (fileName as NSString).pathExtension.lowercased()
            let normalized = allowedExtensions.map { $0.replacingOccurrences(of: ".", with: "").lowercased() }
            if !ext.isEmpty && !normalized.contains(ext) {
                return BotzkiFileValidationError(
                    kind: .type,
                    fileName: fileName,
                    message: "File type .\(ext) is not supported."
                )
            }
        }
        return nil
    }

    // MARK: - Private

    private func applyStreamChunk(_ chunk: StreamChunkEvent, to assistantId: String) {
        if let sid = chunk.sessionId, !sid.isEmpty { sessionId = sid }
        updateMessage(id: assistantId) { msg in
            if let replace = chunk.replaceText, !replace.isEmpty {
                msg.content = replace
            } else if let text = chunk.text, !text.isEmpty {
                msg.content += text
            }
            if let citations = chunk.citations, !citations.isEmpty { msg.citations = citations }
            if let mw = chunk.microWidget { msg.microWidget = mw }
            if let lc = chunk.leadCapture { msg.leadCapture = lc }
            if let pa = chunk.proposedAction, enableActionEngine {
                msg.proposedAction = pa
                onActionProposed?(pa)
            }
            if chunk.done { msg.isStreaming = false }
        }
    }

    private func finalizeAssistantMessage(id: String, lastUserMessage: String) {
        isLoading = false
        isStreaming = false
        updateMessage(id: id) { $0.isStreaming = false }
        if let finalMsg = messages.first(where: { $0.id == id }) {
            onFinish?(finalMsg)
        }
        empathy.updateFromChatState(
            isLoading: false,
            isStreaming: false,
            lastUserMessage: lastUserMessage,
            isHandoffActive: isHumanHandoffActive
        )
        persistSession()
    }

    private func failAssistantMessage(id: String, error: Error) {
        isLoading = false
        isStreaming = false
        self.error = error
        updateMessage(id: id) {
            $0.isStreaming = false
            $0.error = error.localizedDescription
        }
        empathy.triggerSympathy()
        onError?(error)
        persistSession()
    }

    private func updateMessage(id: String, mutate: (inout BotzkiMessage) -> Void) {
        guard let idx = messages.firstIndex(where: { $0.id == id }) else { return }
        mutate(&messages[idx])
    }

    private func updateProposedAction(messageId: String, mutate: (inout ProposedBotAction) -> Void) {
        updateMessage(id: messageId) { msg in
            if var action = msg.proposedAction {
                mutate(&action)
                msg.proposedAction = action
            }
        }
    }

    private func startHandoffPolling() {
        handoffPollTask?.cancel()
        handoffPollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard let self else { break }
                guard let status = try? await self.client.getHandoffStatus(sessionId: self.sessionId) else { continue }
                let state = (status["status"] as? String ?? "").lowercased()
                if state == "operatoractive" || state == "assigned" {
                    self.isWaitingForHuman = false
                    self.isHumanHandoffActive = true
                    if let tid = status["ticketId"] { self.activeTicketId = "\(tid)" }
                    if self.webrtc.enabled {
                        await self.webrtc.connectSignalR(
                            baseUrl: self.client.baseUrl,
                            botId: self.client.botId,
                            sessionId: self.sessionId,
                            ticketId: self.activeTicketId,
                            visitorName: self.user?.name,
                            visitorEmail: self.user?.email
                        )
                    }
                    if let opName = status["assignedOperatorName"] as? String ?? status["operatorName"] as? String {
                        self.assignedOperator = AssignedOperator(
                            id: status["assignedOperatorId"] as? String,
                            name: opName,
                            avatarUrl: status["assignedOperatorAvatar"] as? String
                        )
                    }
                } else if state == "resolved" || state == "closed" {
                    self.isHumanHandoffActive = false
                    self.isWaitingForHuman = false
                    self.pendingCsatTicketId = self.activeTicketId
                    self.handoffPollTask?.cancel()
                    self.onHandoffEnd?()
                }
                if let incoming = status["messages"] as? [[String: Any]] {
                    for raw in incoming {
                        let msgId = (raw["id"] as? String) ?? UUID().uuidString
                        let sender = (raw["senderType"] as? String ?? "").lowercased()
                        guard sender == "operator", !self.knownOperatorMessageIds.contains(msgId) else { continue }
                        self.knownOperatorMessageIds.insert(msgId)
                        let text = (raw["content"] as? String) ?? ""
                        self.messages.append(BotzkiMessage(
                            id: msgId,
                            role: "assistant",
                            content: text,
                            senderType: "operator",
                            senderName: raw["senderName"] as? String ?? self.assignedOperator?.name,
                            senderAvatar: raw["senderAvatar"] as? String ?? self.assignedOperator?.avatarUrl
                        ))
                        if self.enableSoundAlert { notifyVisitorIncomingMessage() }
                        self.persistSession()
                    }
                }
            }
        }
    }

    private func persistSession() {
        BotzkiSessionStorage.shared.saveStoredActiveSession(
            persistence: sessionPersistence,
            prefix: storagePrefix,
            session: StoredSessionData(sessionId: sessionId, messages: messages)
        )
    }

    private func newId(_ prefix: String) -> String {
        "\(prefix)_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12))"
    }
}
