import Foundation
import Combine

public enum AiBotEmotion: String, Codable, Sendable, CaseIterable {
    case neutral, happy, love, laugh, surprised, wow, sad, thinking, sleepy, wink
}

public enum AiBotMotion: String, Codable, Sendable, CaseIterable {
    case none, jump, spin, bounce, wiggle, float
}

public enum AiBotActivity: String, Codable, Sendable, CaseIterable {
    case idle, speaking, listening
}

public enum AiBotShape: String, Codable, Sendable, CaseIterable {
    case pebble, circle, squircle, flower, blob
}

public enum VisitorSentiment: String, Codable, Sendable {
    case frustrated, delighted, happy, curious, thinking, neutral
}

public struct SentimentAnalysisResult: Sendable, Equatable {
    public let sentiment: VisitorSentiment
    public let score: Double
    public let reason: String
}

public func analyzeVisitorSentiment(_ text: String) -> SentimentAnalysisResult {
    let lower = text.lowercased()
    let frustratedKeywords = ["broken", "error", "bug", "crash", "stuck", "useless", "terrible", "angry", "refund", "cancel", "fail", "not working", "wtf", "hate"]
    let delightedKeywords = ["awesome", "amazing", "love", "perfect", "thank", "thanks", "great", "helpful", "brilliant", "fantastic", "wow", "🎉", "❤️", "🙏"]
    let curiousKeywords = ["how", "what", "why", "when", "where", "can i", "does it", "?"]

    var score = 0.0
    for word in frustratedKeywords where lower.contains(word) { score -= 0.45 }
    for word in delightedKeywords where lower.contains(word) { score += 0.45 }
    score = max(-1.0, min(1.0, score))

    if score <= -0.35 {
        return SentimentAnalysisResult(sentiment: .frustrated, score: score, reason: "Detected frustration")
    }
    if score >= 0.6 {
        return SentimentAnalysisResult(sentiment: .delighted, score: score, reason: "Delighted visitor")
    }
    if score > 0.15 {
        return SentimentAnalysisResult(sentiment: .happy, score: score, reason: "Positive tone")
    }
    if curiousKeywords.contains(where: { lower.contains($0) }) {
        return SentimentAnalysisResult(sentiment: .curious, score: 0.1, reason: "Curious inquiry")
    }
    return SentimentAnalysisResult(sentiment: .neutral, score: 0.0, reason: "Neutral")
}

@MainActor
public final class BotzkiEmpathyController: ObservableObject {
    @Published public var emotion: AiBotEmotion = .neutral
    @Published public var motion: AiBotMotion = .float
    @Published public var activity: AiBotActivity = .idle
    @Published public var motionKey: Int = 0
    @Published public var sentiment: VisitorSentiment = .neutral
    @Published public var sentimentScore: Double = 0.0
    @Published public var empathyReason: String = "Neutral"

    public var enabled: Bool
    public var reactionCooldownMs: Int
    private var lastReactionAt: Date = .distantPast

    public init(enabled: Bool = true, reactionCooldownMs: Int = 5000) {
        self.enabled = enabled
        self.reactionCooldownMs = reactionCooldownMs
    }

    public func updateFromChatState(
        isLoading: Bool,
        isStreaming: Bool,
        lastUserMessage: String?,
        isHandoffActive: Bool = false
    ) {
        guard enabled else { return }
        if isStreaming {
            activity = .speaking
            emotion = .happy
            motion = .bounce
            return
        }
        if isLoading {
            activity = .listening
            emotion = .thinking
            motion = .wiggle
            return
        }
        activity = .idle
        if let msg = lastUserMessage, !msg.isEmpty {
            let analysis = analyzeVisitorSentiment(msg)
            sentiment = analysis.sentiment
            sentimentScore = analysis.score
            empathyReason = analysis.reason

            let elapsedMs = Date().timeIntervalSince(lastReactionAt) * 1000
            if elapsedMs >= Double(reactionCooldownMs) {
                lastReactionAt = Date()
                switch analysis.sentiment {
                case .frustrated:
                    emotion = .sad
                    motion = .wiggle
                case .delighted:
                    emotion = .love
                    motion = .jump
                case .happy:
                    emotion = .happy
                    motion = .bounce
                case .curious:
                    emotion = .surprised
                    motion = .float
                case .thinking:
                    emotion = .thinking
                    motion = .float
                case .neutral:
                    emotion = isHandoffActive ? .wink : .neutral
                    motion = .float
                }
                motionKey += 1
            }
        }
    }

    public func triggerCelebration() {
        guard enabled else { return }
        emotion = .laugh
        motion = .jump
        motionKey += 1
    }

    public func triggerSympathy() {
        guard enabled else { return }
        emotion = .sad
        motion = .wiggle
        motionKey += 1
    }

    public func resetToNeutral() {
        emotion = .neutral
        motion = .float
        activity = .idle
        empathyReason = "Neutral"
    }
}
