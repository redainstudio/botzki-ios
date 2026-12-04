import Foundation

/// Security guard: blocks secret keys (`botz_sk_...`) from ever being used in
/// client-side iOS/macOS applications.
public func assertPublishableKey(_ publishableKey: String) throws {
    let trimmed = publishableKey.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
        throw BotzkiSecurityError("Botzki: publishableKey is required.")
    }
    if trimmed.hasPrefix("botz_sk_") {
        throw BotzkiSecurityError(
            "Secret keys (botz_sk_...) must never be used in client/mobile applications. Use a publishable key (botz_pk_...)."
        )
    }
}

public final class BotzkiClient: @unchecked Sendable {
    public let botId: String
    public let publishableKey: String
    public let baseUrl: String
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        botId: String,
        publishableKey: String,
        baseUrl: String = "https://api.botzki.com",
        urlSession: URLSession = .shared
    ) throws {
        try assertPublishableKey(publishableKey)
        self.botId = botId
        self.publishableKey = publishableKey
        self.baseUrl = baseUrl.replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        self.session = urlSession

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    private func makeRequest(path: String, method: String = "GET", jsonContentType: Bool = true) throws -> URLRequest {
        guard let url = URL(string: "\(baseUrl)\(path)") else {
            throw BotzkiApiError("Invalid Botzki URL: \(baseUrl)\(path)")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        if jsonContentType {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if !publishableKey.isEmpty {
            req.setValue("Bearer \(publishableKey)", forHTTPHeaderField: "Authorization")
        }
        return req
    }

    // MARK: - Bot Info

    public func getBotInfo() async throws -> BotInfoData {
        let req = try makeRequest(path: "/api/v1/public/chat/\(botId)/info", method: "GET", jsonContentType: false)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Failed to load bot info")
        return try decoder.decode(BotInfoData.self, from: data)
    }

    // MARK: - Non-Streaming Chat

    public func sendMessage(
        message: String,
        sessionId: String,
        user: BotzkiUser? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        language: String? = nil,
        options: SendMessageOptions? = nil
    ) async throws -> ChatResponse {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)", method: "POST")
        let payload = buildChatPayload(
            message: message,
            sessionId: sessionId,
            user: user,
            visitorData: visitorData,
            tags: tags,
            language: language,
            options: options
        )
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Chat request failed")

        guard let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            throw BotzkiApiError("Invalid JSON response from chat endpoint")
        }

        let content = (obj["reply"] ?? obj["content"] ?? obj["message"] ?? "") as? String ?? ""
        return ChatResponse(
            content: content,
            sessionId: obj["sessionId"] as? String,
            citations: parseCitations(obj["citations"]),
            microWidget: parseMicroWidget(from: obj),
            leadCapture: parseLeadCapture(from: obj),
            proposedAction: parseProposedAction(from: obj)
        )
    }

    // MARK: - SSE Streaming Chat

    public func streamMessage(
        message: String,
        sessionId: String,
        user: BotzkiUser? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        language: String? = nil,
        options: SendMessageOptions? = nil
    ) -> AsyncThrowingStream<StreamChunkEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/stream", method: "POST")
                    req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    let payload = buildChatPayload(
                        message: message,
                        sessionId: sessionId,
                        user: user,
                        visitorData: visitorData,
                        tags: tags,
                        language: language,
                        options: options
                    )
                    req.httpBody = try JSONSerialization.data(withJSONObject: payload)

                    let (bytes, response) = try await session.bytes(for: req)
                    if let http = response as? HTTPURLResponse, http.statusCode < 200 || http.statusCode >= 300 {
                        var errData = Data()
                        for try await byte in bytes {
                            errData.append(byte)
                        }
                        throw parseApiError(data: errData, statusCode: http.statusCode, fallback: "Stream failed")
                    }

                    for try await rawLine in bytes.lines {
                        if Task.isCancelled { break }
                        let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
                        if line.isEmpty || line.hasPrefix(":") { continue }
                        guard line.hasPrefix("data:") else { continue }
                        let dataStr = String(line.dropFirst(5)).trimmingCharacters(in: .whitespacesAndNewlines)
                        if dataStr == "[DONE]" {
                            continuation.yield(StreamChunkEvent(done: true))
                            continuation.finish()
                            return
                        }
                        if let jsonData = dataStr.data(using: .utf8),
                           let parsed = (try? JSONSerialization.jsonObject(with: jsonData)) as? [String: Any] {
                            let token = (parsed["token"] ?? parsed["delta"] ?? parsed["content"] ?? parsed["text"]) as? String
                            let replaceText = (parsed["answer"] ?? parsed["reply"]) as? String
                            let event = StreamChunkEvent(
                                text: token,
                                replaceText: replaceText,
                                sessionId: parsed["sessionId"] as? String,
                                citations: parsed["citations"] != nil ? parseCitations(parsed["citations"]) : nil,
                                microWidget: parseMicroWidget(from: parsed),
                                leadCapture: parseLeadCapture(from: parsed),
                                proposedAction: parseProposedAction(from: parsed),
                                done: (parsed["done"] as? Bool) ?? false
                            )
                            continuation.yield(event)
                        } else if !dataStr.isEmpty {
                            continuation.yield(StreamChunkEvent(text: dataStr))
                        }
                    }

                    continuation.yield(StreamChunkEvent(done: true))
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    // MARK: - Feedback & Reactions

    public func submitFeedback(_ payload: FeedbackPayload) async throws {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/feedback", method: "POST")
        var body: [String: Any] = ["rating": payload.rating]
        if let messageId = payload.messageId { body["messageId"] = messageId }
        if let sessionId = payload.sessionId { body["sessionId"] = sessionId }
        if let comment = payload.comment { body["comment"] = comment }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Feedback failed")
    }

    public func sendReaction(messageId: String, rating: String, sessionId: String) async throws {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/messages/\(messageId)/reaction", method: "POST")
        let body: [String: Any] = [
            "rating": rating,
            "reaction": rating,
            "sessionId": sessionId,
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, _) = try await session.data(for: req)
    }

    // MARK: - Lead Capture

    public func captureLead(_ payload: LeadCapturePayload) async throws {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/leads", method: "POST")
        var body: [String: Any] = ["email": payload.email]
        if let name = payload.name { body["name"] = name }
        if let phone = payload.phone { body["phone"] = phone }
        if let company = payload.company { body["company"] = company }
        if let notes = payload.notes { body["notes"] = notes }
        if let sessionId = payload.sessionId { body["sessionId"] = sessionId }
        if let metadata = payload.metadata { body["metadata"] = metadata.mapValues(\.value) }
        if let customData = payload.customData { body["customData"] = customData.mapValues(\.value) }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Lead capture failed")
    }

    // MARK: - Voice Transcription

    public func transcribeVoice(audioData: Data, fileName: String = "voice.m4a", mimeType: String = "audio/m4a") async throws -> String {
        let boundary = "Boundary-\(UUID().uuidString)"
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/transcribe", method: "POST", jsonContentType: false)
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = buildMultipartBody(
            boundary: boundary,
            fields: [:],
            fileField: "file",
            fileName: fileName,
            mimeType: mimeType,
            fileData: audioData
        )
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Transcription failed")
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        return (obj?["transcript"] ?? obj?["text"] ?? "") as? String ?? ""
    }

    // MARK: - Human Handoff

    private static func detectClientPlatform() -> (browser: String, os: String, deviceType: String) {
        #if os(iOS)
        return ("iOS Native App", "iOS", "Mobile")
        #elseif os(macOS)
        return ("macOS Native App", "macOS", "Desktop")
        #else
        return ("Apple Native App", "Apple OS", "Mobile")
        #endif
    }

    public func requestHandoff(
        sessionId: String,
        reason: String? = nil,
        visitorName: String? = nil,
        visitorEmail: String? = nil,
        metadata: [String: Any]? = nil
    ) async throws -> [String: Any] {
        let platform = Self.detectClientPlatform()
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/handoff/request", method: "POST")
        var body: [String: Any] = [
            "sessionId": sessionId,
            "browser": platform.browser,
            "os": platform.os,
            "deviceType": platform.deviceType,
        ]
        if let reason { body["reason"] = reason }
        if let visitorName { body["visitorName"] = visitorName }
        if let visitorEmail { body["visitorEmail"] = visitorEmail }
        if let metadata { body["metadata"] = metadata }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Handoff request failed")
        return ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    public func cancelHandoff(sessionId: String, ticketId: String? = nil) async throws {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/handoff/cancel", method: "POST")
        var body: [String: Any] = ["sessionId": sessionId]
        if let ticketId { body["ticketId"] = ticketId }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, _) = try await session.data(for: req)
    }

    public func getHandoffStatus(sessionId: String) async throws -> [String: Any] {
        let encoded = sessionId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? sessionId
        let req = try makeRequest(path: "/api/v1/public/chat/\(botId)/handoff/status?sessionId=\(encoded)", method: "GET", jsonContentType: false)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Handoff status failed")
        return ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    @discardableResult
    public func sendHandoffMessage(
        sessionId: String,
        content: String,
        user: BotzkiUser? = nil,
        options: SendMessageOptions? = nil
    ) async throws -> [String: Any] {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/handoff/message", method: "POST")
        var body: [String: Any] = [
            "sessionId": sessionId,
            "content": content,
        ]
        if let name = user?.name { body["visitorName"] = name }
        if let email = user?.email { body["visitorEmail"] = email }
        if let avatar = user?.avatarUrl ?? user?.avatar { body["visitorAvatar"] = avatar }
        if let imgUrl = options?.imageUrl { body["imageUrl"] = imgUrl }
        if let fileUrl = options?.fileUrl { body["fileUrl"] = fileUrl }
        if let fileName = options?.fileName { body["fileName"] = fileName }
        if let fileSize = options?.fileSize { body["fileSize"] = fileSize }
        if let audioUrl = options?.audioUrl { body["audioUrl"] = audioUrl }
        if let audioDuration = options?.audioDuration { body["audioDurationSeconds"] = audioDuration }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Handoff message failed")
        return ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    public func uploadHandoffFile(
        sessionId: String,
        fileData: Data,
        fileName: String,
        mimeType: String = "application/octet-stream",
        message: String? = nil
    ) async throws -> [String: Any] {
        let boundary = "Boundary-\(UUID().uuidString)"
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/handoff/upload", method: "POST", jsonContentType: false)
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var fields: [String: String] = ["sessionId": sessionId]
        if let message, !message.isEmpty { fields["message"] = message }
        req.httpBody = buildMultipartBody(
            boundary: boundary,
            fields: fields,
            fileField: "file",
            fileName: fileName,
            mimeType: mimeType,
            fileData: fileData
        )
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Upload failed")
        return ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    public func submitHandoffFeedback(ticketId: String, rating: Int, feedback: String? = nil) async throws {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/handoff/feedback", method: "POST")
        var body: [String: Any] = ["ticketId": ticketId, "rating": rating]
        if let feedback, !feedback.isEmpty { body["feedback"] = feedback }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "CSAT submission failed")
    }

    // MARK: - Autonomous Action Engine

    public func executeProposedAction(
        token: String,
        sessionId: String,
        parameters: [String: Any]? = nil
    ) async throws -> [String: Any] {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/actions/execute", method: "POST")
        var body: [String: Any] = ["token": token, "sessionId": sessionId]
        if let parameters { body["parameters"] = parameters }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        try validateHttpResponse(response, data: data, fallback: "Action execution failed")
        return ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
    }

    public func cancelProposedAction(token: String, sessionId: String, reason: String? = nil) async throws {
        var req = try makeRequest(path: "/api/v1/public/chat/\(botId)/actions/cancel", method: "POST")
        var body: [String: Any] = ["token": token, "sessionId": sessionId]
        if let reason { body["reason"] = reason }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, _) = try await session.data(for: req)
    }

    // MARK: - Helpers

    private func buildChatPayload(
        message: String,
        sessionId: String,
        user: BotzkiUser?,
        visitorData: [String: String]?,
        tags: [String]?,
        language: String?,
        options: SendMessageOptions?
    ) -> [String: Any] {
        var payload: [String: Any] = [
            "query": message,
            "message": message,
            "sessionId": sessionId,
        ]
        if let name = user?.name { payload["visitorName"] = name }
        if let email = user?.email { payload["visitorEmail"] = email }
        if let user, let userData = try? encoder.encode(user),
           let userJson = try? JSONSerialization.jsonObject(with: userData) {
            payload["user"] = userJson
        }
        if let visitorData { payload["visitorData"] = visitorData }
        if let tags { payload["tags"] = tags }
        if let language { payload["language"] = language }
        if let imgB64 = options?.imageBase64 { payload["imageBase64"] = imgB64 }
        if let imgMime = options?.imageMimeType { payload["imageMimeType"] = imgMime }
        if let imgUrl = options?.imageUrl { payload["imageUrl"] = imgUrl }
        if let audioUrl = options?.audioUrl { payload["audioUrl"] = audioUrl }
        if let audioDuration = options?.audioDuration { payload["audioDuration"] = audioDuration }
        if let fileUrl = options?.fileUrl { payload["fileUrl"] = fileUrl }
        if let fileName = options?.fileName { payload["fileName"] = fileName }
        if let fileSize = options?.fileSize { payload["fileSize"] = fileSize }
        return payload
    }

    private func buildMultipartBody(
        boundary: String,
        fields: [String: String],
        fileField: String,
        fileName: String,
        mimeType: String,
        fileData: Data
    ) -> Data {
        var data = Data()
        for (key, value) in fields {
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            data.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            data.append("\(value)\r\n".data(using: .utf8)!)
        }
        data.append("--\(boundary)\r\n".data(using: .utf8)!)
        data.append("Content-Disposition: form-data; name=\"\(fileField)\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        data.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        data.append(fileData)
        data.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        return data
    }

    private func validateHttpResponse(_ response: URLResponse, data: Data, fallback: String) throws {
        guard let http = response as? HTTPURLResponse else { return }
        if http.statusCode < 200 || http.statusCode >= 300 {
            throw parseApiError(data: data, statusCode: http.statusCode, fallback: fallback)
        }
    }

    private func parseApiError(data: Data, statusCode: Int, fallback: String) -> BotzkiApiError {
        if let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            let msg = (obj["message"] ?? obj["error"] ?? fallback) as? String ?? fallback
            let code = obj["code"] as? String
            return BotzkiApiError(msg, statusCode: statusCode, code: code)
        }
        let raw = String(data: data, encoding: .utf8)
        return BotzkiApiError(raw?.isEmpty == false ? raw! : fallback, statusCode: statusCode)
    }

    private func parseCitations(_ raw: Any?) -> [Citation] {
        guard let list = raw as? [[String: Any]],
              let data = try? JSONSerialization.data(withJSONObject: list),
              let decoded = try? decoder.decode([Citation].self, from: data) else {
            return []
        }
        return decoded
    }

    private func parseMicroWidget(from obj: [String: Any]) -> BotzkiMicroWidget? {
        guard let raw = obj["microWidget"] ?? obj["micro_widget"],
              JSONSerialization.isValidJSONObject(raw),
              let data = try? JSONSerialization.data(withJSONObject: raw) else {
            return nil
        }
        return try? decoder.decode(BotzkiMicroWidget.self, from: data)
    }

    private func parseLeadCapture(from obj: [String: Any]) -> BotzkiLeadCapture? {
        guard let raw = obj["leadCapture"] ?? obj["lead_capture"],
              JSONSerialization.isValidJSONObject(raw),
              let data = try? JSONSerialization.data(withJSONObject: raw) else {
            return nil
        }
        return try? decoder.decode(BotzkiLeadCapture.self, from: data)
    }

    private func parseProposedAction(from obj: [String: Any]) -> ProposedBotAction? {
        guard let raw = obj["proposedAction"] ?? obj["proposed_action"],
              JSONSerialization.isValidJSONObject(raw),
              let data = try? JSONSerialization.data(withJSONObject: raw) else {
            return nil
        }
        return try? decoder.decode(ProposedBotAction.self, from: data)
    }
}
