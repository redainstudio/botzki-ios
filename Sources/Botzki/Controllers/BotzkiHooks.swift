import Foundation
import Combine

@MainActor
public final class BotzkiBotInfoController: ObservableObject {
    public let client: BotzkiClient
    @Published public var data: BotInfoData?
    @Published public var isLoading: Bool = false
    @Published public var error: Error?

    public init(client: BotzkiClient) {
        self.client = client
    }

    @discardableResult
    public func refetch() async -> BotInfoData? {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let info = try await client.getBotInfo()
            data = info
            return info
        } catch {
            self.error = error
            return nil
        }
    }
}

@MainActor
public final class BotzkiFeedbackController: ObservableObject {
    public let client: BotzkiClient
    @Published public var isSubmitting: Bool = false
    @Published public var isSuccess: Bool = false
    @Published public var error: Error?

    public init(client: BotzkiClient) {
        self.client = client
    }

    @discardableResult
    public func submitFeedback(_ payload: FeedbackPayload) async -> Bool {
        isSubmitting = true
        isSuccess = false
        error = nil
        defer { isSubmitting = false }
        do {
            try await client.submitFeedback(payload)
            isSuccess = true
            return true
        } catch {
            self.error = error
            return false
        }
    }

    public func reset() {
        isSubmitting = false
        isSuccess = false
        error = nil
    }
}

@MainActor
public final class BotzkiLeadCaptureController: ObservableObject {
    public let client: BotzkiClient
    @Published public var isSubmitting: Bool = false
    @Published public var isSuccess: Bool = false
    @Published public var error: Error?

    public init(client: BotzkiClient) {
        self.client = client
    }

    @discardableResult
    public func captureLead(_ payload: LeadCapturePayload) async -> Bool {
        isSubmitting = true
        isSuccess = false
        error = nil
        defer { isSubmitting = false }
        do {
            try await client.captureLead(payload)
            isSuccess = true
            return true
        } catch {
            self.error = error
            return false
        }
    }

    public func reset() {
        isSubmitting = false
        isSuccess = false
        error = nil
    }
}

@MainActor
public final class BotzkiVoiceTranscriptionController: ObservableObject {
    public let client: BotzkiClient
    @Published public var isTranscribing: Bool = false
    @Published public var transcript: String?
    @Published public var error: Error?

    public init(client: BotzkiClient) {
        self.client = client
    }

    @discardableResult
    public func transcribe(audioData: Data, fileName: String = "voice.m4a") async -> String? {
        isTranscribing = true
        error = nil
        defer { isTranscribing = false }
        do {
            let text = try await client.transcribeVoice(audioData: audioData, fileName: fileName)
            transcript = text
            return text
        } catch {
            self.error = error
            return nil
        }
    }

    public func reset() {
        isTranscribing = false
        transcript = nil
        error = nil
    }
}
