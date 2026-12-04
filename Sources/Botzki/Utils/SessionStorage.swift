import Foundation

public struct StoredSessionData: Codable, Sendable {
    public var sessionId: String
    public var messages: [BotzkiMessage]
    public var lastActivityAt: Date

    public init(sessionId: String, messages: [BotzkiMessage], lastActivityAt: Date = Date()) {
        self.sessionId = sessionId
        self.messages = messages
        self.lastActivityAt = lastActivityAt
    }
}

public func getStorageKeyPrefix(botId: String, userId: String? = nil, storageKey: String? = nil) -> String {
    if let storageKey, !storageKey.isEmpty {
        return storageKey
    }
    if let userId, !userId.isEmpty {
        return "botzki_\(botId)_\(userId)"
    }
    return "botzki_\(botId)"
}

public final class BotzkiSessionStorage: @unchecked Sendable {
    public static let shared = BotzkiSessionStorage()

    private var memoryActive: [String: StoredSessionData] = [:]
    private var memoryArchives: [String: [BotzkiChatSession]] = [:]
    private let defaults: UserDefaults
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

    public init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    public func loadStoredSession(
        persistence: BotzkiSessionPersistence,
        prefix: String,
        ttlHours: Int = 24
    ) -> StoredSessionData? {
        if persistence == .none { return nil }
        let key = "\(prefix)_active"

        let stored: StoredSessionData?
        if persistence == .session {
            lock.lock()
            stored = memoryActive[key]
            lock.unlock()
        } else {
            guard let data = defaults.data(forKey: key) else { return nil }
            stored = try? decoder.decode(StoredSessionData.self, from: data)
        }

        guard let session = stored else { return nil }

        if ttlHours > 0 {
            let ageHours = Date().timeIntervalSince(session.lastActivityAt) / 3600.0
            if ageHours > Double(ttlHours) {
                if !session.messages.isEmpty {
                    let title = session.messages.first(where: { $0.role == "user" })?.content ?? "Archived Chat"
                    let archived = BotzkiChatSession(
                        id: session.sessionId,
                        title: String(title.prefix(48)),
                        createdAt: session.messages.first?.createdAt ?? session.lastActivityAt,
                        updatedAt: session.lastActivityAt,
                        messages: session.messages
                    )
                    archiveToSessionList(persistence: persistence, prefix: prefix, session: archived)
                }
                clearStoredActiveSession(persistence: persistence, prefix: prefix)
                return nil
            }
        }
        return session
    }

    public func saveStoredActiveSession(
        persistence: BotzkiSessionPersistence,
        prefix: String,
        session: StoredSessionData
    ) {
        if persistence == .none { return }
        let key = "\(prefix)_active"
        if persistence == .session {
            lock.lock()
            memoryActive[key] = session
            lock.unlock()
            return
        }
        if let data = try? encoder.encode(session) {
            defaults.set(data, forKey: key)
        }
    }

    public func clearStoredActiveSession(
        persistence: BotzkiSessionPersistence,
        prefix: String
    ) {
        let key = "\(prefix)_active"
        lock.lock()
        memoryActive.removeValue(forKey: key)
        lock.unlock()
        defaults.removeObject(forKey: key)
    }

    public func loadArchivedSessions(
        persistence: BotzkiSessionPersistence,
        prefix: String
    ) -> [BotzkiChatSession] {
        if persistence == .none { return [] }
        let key = "\(prefix)_history"
        if persistence == .session {
            lock.lock()
            let list = memoryArchives[key] ?? []
            lock.unlock()
            return list
        }
        guard let data = defaults.data(forKey: key),
              let list = try? decoder.decode([BotzkiChatSession].self, from: data) else {
            return []
        }
        return list
    }

    public func saveArchivedSessions(
        persistence: BotzkiSessionPersistence,
        prefix: String,
        sessions: [BotzkiChatSession]
    ) {
        if persistence == .none { return }
        let key = "\(prefix)_history"
        let trimmed = Array(sessions.prefix(30))
        if persistence == .session {
            lock.lock()
            memoryArchives[key] = trimmed
            lock.unlock()
            return
        }
        if let data = try? encoder.encode(trimmed) {
            defaults.set(data, forKey: key)
        }
    }

    public func archiveToSessionList(
        persistence: BotzkiSessionPersistence,
        prefix: String,
        session: BotzkiChatSession
    ) {
        if persistence == .none || session.messages.isEmpty { return }
        var existing = loadArchivedSessions(persistence: persistence, prefix: prefix)
        existing.removeAll { $0.id == session.id }
        existing.insert(session, at: 0)
        saveArchivedSessions(persistence: persistence, prefix: prefix, sessions: existing)
    }
}
