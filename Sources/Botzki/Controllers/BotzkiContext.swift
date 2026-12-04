import SwiftUI

@MainActor
public final class BotzkiContextValue: ObservableObject {
    public let botId: String
    public let publishableKey: String
    public let baseUrl: String
    public let client: BotzkiClient
    @Published public var user: BotzkiUser?
    @Published public var sessionId: String
    public let sessionPersistence: BotzkiSessionPersistence
    public let sessionTtlHours: Int
    public let userId: String?
    public let storageKey: String?
    public let visitorData: [String: String]?
    public let tags: [String]?
    public let enableVoiceCall: Bool

    public init(
        botId: String,
        publishableKey: String,
        baseUrl: String = "https://api.botzki.com",
        apiHost: String? = nil,
        user: BotzkiUser? = nil,
        defaultSessionId: String? = nil,
        sessionPersistence: BotzkiSessionPersistence = .local,
        sessionTtlHours: Int = 24,
        userId: String? = nil,
        storageKey: String? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        enableVoiceCall: Bool = true,
        client: BotzkiClient? = nil
    ) {
        let resolvedBase = apiHost ?? baseUrl
        self.botId = botId
        self.publishableKey = publishableKey
        self.baseUrl = resolvedBase
        if let client {
            self.client = client
        } else {
            do {
                self.client = try BotzkiClient(botId: botId, publishableKey: publishableKey, baseUrl: resolvedBase)
            } catch {
                fatalError("BotzkiProvider security error: \(error.localizedDescription)")
            }
        }
        self.user = user
        self.sessionPersistence = sessionPersistence
        self.sessionTtlHours = sessionTtlHours
        self.userId = userId ?? user?.userId
        self.storageKey = storageKey
        self.visitorData = visitorData
        self.tags = tags
        self.enableVoiceCall = enableVoiceCall

        let prefix = getStorageKeyPrefix(botId: botId, userId: userId ?? user?.userId, storageKey: storageKey)
        if let defaultSessionId, !defaultSessionId.isEmpty {
            self.sessionId = defaultSessionId
        } else if let stored = BotzkiSessionStorage.shared.loadStoredSession(
            persistence: sessionPersistence,
            prefix: prefix,
            ttlHours: sessionTtlHours
        ) {
            self.sessionId = stored.sessionId
        } else {
            self.sessionId = "sess_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16))"
        }
    }
}

private struct BotzkiContextKey: EnvironmentKey {
    static let defaultValue: BotzkiContextValue? = nil
}

public extension EnvironmentValues {
    var botzki: BotzkiContextValue? {
        get { self[BotzkiContextKey.self] }
        set { self[BotzkiContextKey.self] = newValue }
    }
}

public struct BotzkiProvider<Content: View>: View {
    @StateObject private var contextValue: BotzkiContextValue
    private let content: Content

    public init(
        botId: String,
        publishableKey: String,
        baseUrl: String = "https://api.botzki.com",
        apiHost: String? = nil,
        user: BotzkiUser? = nil,
        defaultSessionId: String? = nil,
        sessionPersistence: BotzkiSessionPersistence = .local,
        sessionTtlHours: Int = 24,
        userId: String? = nil,
        storageKey: String? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        enableVoiceCall: Bool = true,
        client: BotzkiClient? = nil,
        @ViewBuilder content: () -> Content
    ) {
        _contextValue = StateObject(
            wrappedValue: BotzkiContextValue(
                botId: botId,
                publishableKey: publishableKey,
                baseUrl: baseUrl,
                apiHost: apiHost,
                user: user,
                defaultSessionId: defaultSessionId,
                sessionPersistence: sessionPersistence,
                sessionTtlHours: sessionTtlHours,
                userId: userId,
                storageKey: storageKey,
                visitorData: visitorData,
                tags: tags,
                enableVoiceCall: enableVoiceCall,
                client: client
            )
        )
        self.content = content()
    }

    public var body: some View {
        content
            .environment(\.botzki, contextValue)
            .environmentObject(contextValue)
    }
}
