import Foundation

// MARK: - Errors

public struct BotzkiSecurityError: LocalizedError, Sendable {
    public let message: String
    public var errorDescription: String? { message }

    public init(_ message: String) {
        self.message = message
    }
}

public struct BotzkiApiError: LocalizedError, Sendable {
    public let message: String
    public let statusCode: Int?
    public let code: String?
    public var errorDescription: String? { message }

    public init(_ message: String, statusCode: Int? = nil, code: String? = nil) {
        self.message = message
        self.statusCode = statusCode
        self.code = code
    }
}

public struct BotzkiFileValidationError: LocalizedError, Sendable {
    public enum Kind: String, Sendable {
        case size
        case type
    }

    public let kind: Kind
    public let fileName: String
    public let message: String
    public var errorDescription: String? { message }

    public init(kind: Kind, fileName: String, message: String) {
        self.kind = kind
        self.fileName = fileName
        self.message = message
    }
}

// MARK: - Enums

public enum BotzkiThemeMode: String, Codable, Sendable, CaseIterable {
    case light
    case dark
    case auto
}

public enum BotzkiPosition: String, Codable, Sendable, CaseIterable {
    case bottomRight = "bottom-right"
    case bottomLeft = "bottom-left"
    case topRight = "top-right"
    case topLeft = "top-left"
}

public enum BotzkiHeaderVariant: String, Codable, Sendable, CaseIterable {
    case wave
    case straight
    case curve
    case slant
    case none
}

public enum BotzkiSessionPersistence: String, Codable, Sendable, CaseIterable {
    case local
    case session
    case none
}

// MARK: - AnyCodable

public struct AnyCodable: Codable, @unchecked Sendable, Equatable {
    public let value: Any

    public init(_ value: Any) {
        self.value = value
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map(\.value)
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues(\.value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case is NSNull:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            try container.encode(String(describing: value))
        }
    }

    public static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        String(describing: lhs.value) == String(describing: rhs.value)
    }
}

// MARK: - Core Data Models

public struct BotzkiUser: Codable, Sendable, Equatable {
    public var userId: String?
    public var name: String?
    public var email: String?
    public var avatar: String?
    public var avatarUrl: String?
    public var plan: String?
    public var metadata: [String: AnyCodable]?

    public init(
        userId: String? = nil,
        name: String? = nil,
        email: String? = nil,
        avatar: String? = nil,
        avatarUrl: String? = nil,
        plan: String? = nil,
        metadata: [String: AnyCodable]? = nil
    ) {
        self.userId = userId
        self.name = name
        self.email = email
        self.avatar = avatar
        self.avatarUrl = avatarUrl
        self.plan = plan
        self.metadata = metadata
    }
}

public struct Citation: Codable, Sendable, Identifiable, Equatable {
    public var id: String { documentId ?? sourceUrl ?? title ?? UUID().uuidString }
    public var documentId: String?
    public var title: String?
    public var sourceUrl: String?
    public var snippet: String?
    public var score: Double?

    public init(
        documentId: String? = nil,
        title: String? = nil,
        sourceUrl: String? = nil,
        snippet: String? = nil,
        score: Double? = nil
    ) {
        self.documentId = documentId
        self.title = title
        self.sourceUrl = sourceUrl
        self.snippet = snippet
        self.score = score
    }
}

public struct BotzkiTemplateMessage: Codable, Sendable, Identifiable, Equatable {
    public var id: String
    public var title: String
    public var description: String?
    public var icon: String?
    public var prompt: String
    public var action: String // "send" | "insert"

    public init(
        id: String = UUID().uuidString,
        title: String,
        description: String? = nil,
        icon: String? = nil,
        prompt: String,
        action: String = "send"
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.icon = icon
        self.prompt = prompt
        self.action = action
    }
}

public struct ProposedBotAction: Codable, Sendable, Equatable {
    public var actionId: String?
    public var actionName: String
    public var displayName: String?
    public var description: String?
    public var executionType: String?
    public var parameters: [String: AnyCodable]?
    public var requiresConfirmation: Bool
    public var confirmationPrompt: String?
    public var successMessage: String?
    public var token: String
    public var status: String // "pending" | "executing" | "completed" | "failed" | "cancelled"
    public var result: AnyCodable?
    public var error: String?

    enum CodingKeys: String, CodingKey {
        case actionId, action_id
        case actionName, action_name
        case displayName, display_name
        case description
        case executionType, execution_type
        case parameters
        case requiresConfirmation, requires_confirmation
        case confirmationPrompt, confirmation_prompt
        case successMessage, success_message
        case token
        case status
        case result
        case error
    }

    public init(
        actionId: String? = nil,
        actionName: String,
        displayName: String? = nil,
        description: String? = nil,
        executionType: String? = nil,
        parameters: [String: AnyCodable]? = nil,
        requiresConfirmation: Bool = true,
        confirmationPrompt: String? = nil,
        successMessage: String? = nil,
        token: String,
        status: String = "pending",
        result: AnyCodable? = nil,
        error: String? = nil
    ) {
        self.actionId = actionId
        self.actionName = actionName
        self.displayName = displayName
        self.description = description
        self.executionType = executionType
        self.parameters = parameters
        self.requiresConfirmation = requiresConfirmation
        self.confirmationPrompt = confirmationPrompt
        self.successMessage = successMessage
        self.token = token
        self.status = status
        self.result = result
        self.error = error
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        actionId = (try? c.decodeIfPresent(String.self, forKey: .actionId)) ?? (try? c.decodeIfPresent(String.self, forKey: .action_id))
        actionName = (try? c.decodeIfPresent(String.self, forKey: .actionName)) ?? (try? c.decodeIfPresent(String.self, forKey: .action_name)) ?? ""
        displayName = (try? c.decodeIfPresent(String.self, forKey: .displayName)) ?? (try? c.decodeIfPresent(String.self, forKey: .display_name))
        description = try? c.decodeIfPresent(String.self, forKey: .description)
        executionType = (try? c.decodeIfPresent(String.self, forKey: .executionType)) ?? (try? c.decodeIfPresent(String.self, forKey: .execution_type))
        parameters = try? c.decodeIfPresent([String: AnyCodable].self, forKey: .parameters)
        requiresConfirmation = (try? c.decodeIfPresent(Bool.self, forKey: .requiresConfirmation)) ?? (try? c.decodeIfPresent(Bool.self, forKey: .requires_confirmation)) ?? true
        confirmationPrompt = (try? c.decodeIfPresent(String.self, forKey: .confirmationPrompt)) ?? (try? c.decodeIfPresent(String.self, forKey: .confirmation_prompt))
        successMessage = (try? c.decodeIfPresent(String.self, forKey: .successMessage)) ?? (try? c.decodeIfPresent(String.self, forKey: .success_message))
        token = (try? c.decodeIfPresent(String.self, forKey: .token)) ?? ""
        status = (try? c.decodeIfPresent(String.self, forKey: .status)) ?? "pending"
        result = try? c.decodeIfPresent(AnyCodable.self, forKey: .result)
        error = try? c.decodeIfPresent(String.self, forKey: .error)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(actionId, forKey: .actionId)
        try c.encode(actionName, forKey: .actionName)
        try c.encodeIfPresent(displayName, forKey: .displayName)
        try c.encodeIfPresent(description, forKey: .description)
        try c.encodeIfPresent(executionType, forKey: .executionType)
        try c.encodeIfPresent(parameters, forKey: .parameters)
        try c.encode(requiresConfirmation, forKey: .requiresConfirmation)
        try c.encodeIfPresent(confirmationPrompt, forKey: .confirmationPrompt)
        try c.encodeIfPresent(successMessage, forKey: .successMessage)
        try c.encode(token, forKey: .token)
        try c.encode(status, forKey: .status)
        try c.encodeIfPresent(result, forKey: .result)
        try c.encodeIfPresent(error, forKey: .error)
    }
}

public struct BillingCycleOption: Codable, Sendable, Equatable {
    public var label: String
    public var discount: Double

    public init(label: String, discount: Double) {
        self.label = label
        self.discount = discount
    }
}

public struct BotzkiMicroWidget: Codable, Sendable, Equatable {
    public var type: String // "calculator" | "scheduler" | "nps_poll"
    // Calculator
    public var title: String?
    public var basePrice: Double
    public var unitName: String
    public var unitPrice: Double
    public var minUnits: Int
    public var maxUnits: Int
    public var defaultUnits: Int
    public var billingCycles: [BillingCycleOption]
    public var ctaLabel: String?
    public var ctaUrl: String?
    // Scheduler
    public var description: String?
    public var durationMinutes: Int
    public var availableDates: [String]
    public var availableSlots: [String]
    public var timezone: String
    public var submitLabel: String
    // NPS
    public var question: String?
    public var scaleType: String
    public var minLabel: String?
    public var maxLabel: String?

    enum CodingKeys: String, CodingKey {
        case type, title, description, timezone, question
        case basePrice, base_price
        case unitName, unit_name
        case unitPrice, unit_price
        case minUnits, min_units
        case maxUnits, max_units
        case defaultUnits, default_units
        case billingCycles, billing_cycles
        case ctaLabel, cta_label
        case ctaUrl, cta_url
        case durationMinutes, duration_minutes
        case availableDates, available_dates
        case availableSlots, available_slots
        case submitLabel, submit_label
        case scaleType, scale_type
        case minLabel, min_label
        case maxLabel, max_label
    }

    public init(
        type: String,
        title: String? = nil,
        basePrice: Double = 29,
        unitName: String = "seats",
        unitPrice: Double = 10,
        minUnits: Int = 1,
        maxUnits: Int = 100,
        defaultUnits: Int = 10,
        billingCycles: [BillingCycleOption] = [
            BillingCycleOption(label: "Monthly", discount: 0),
            BillingCycleOption(label: "Annual (-20%)", discount: 0.2),
        ],
        ctaLabel: String? = nil,
        ctaUrl: String? = nil,
        description: String? = nil,
        durationMinutes: Int = 30,
        availableDates: [String] = ["Tomorrow", "In 2 Days", "In 3 Days"],
        availableSlots: [String] = ["09:00 AM", "11:00 AM", "02:00 PM", "04:00 PM"],
        timezone: String = "UTC",
        submitLabel: String = "Confirm Booking",
        question: String? = nil,
        scaleType: String = "stars_5",
        minLabel: String? = nil,
        maxLabel: String? = nil
    ) {
        self.type = type
        self.title = title
        self.basePrice = basePrice
        self.unitName = unitName
        self.unitPrice = unitPrice
        self.minUnits = minUnits
        self.maxUnits = maxUnits
        self.defaultUnits = defaultUnits
        self.billingCycles = billingCycles
        self.ctaLabel = ctaLabel
        self.ctaUrl = ctaUrl
        self.description = description
        self.durationMinutes = durationMinutes
        self.availableDates = availableDates
        self.availableSlots = availableSlots
        self.timezone = timezone
        self.submitLabel = submitLabel
        self.question = question
        self.scaleType = scaleType
        self.minLabel = minLabel
        self.maxLabel = maxLabel
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = (try? c.decode(String.self, forKey: .type)) ?? ""
        title = try? c.decodeIfPresent(String.self, forKey: .title)
        description = try? c.decodeIfPresent(String.self, forKey: .description)
        basePrice = (try? c.decodeIfPresent(Double.self, forKey: .basePrice)) ?? (try? c.decodeIfPresent(Double.self, forKey: .base_price)) ?? 29
        unitName = (try? c.decodeIfPresent(String.self, forKey: .unitName)) ?? (try? c.decodeIfPresent(String.self, forKey: .unit_name)) ?? "seats"
        unitPrice = (try? c.decodeIfPresent(Double.self, forKey: .unitPrice)) ?? (try? c.decodeIfPresent(Double.self, forKey: .unit_price)) ?? 10
        minUnits = (try? c.decodeIfPresent(Int.self, forKey: .minUnits)) ?? (try? c.decodeIfPresent(Int.self, forKey: .min_units)) ?? 1
        maxUnits = (try? c.decodeIfPresent(Int.self, forKey: .maxUnits)) ?? (try? c.decodeIfPresent(Int.self, forKey: .max_units)) ?? 100
        defaultUnits = (try? c.decodeIfPresent(Int.self, forKey: .defaultUnits)) ?? (try? c.decodeIfPresent(Int.self, forKey: .default_units)) ?? 10
        billingCycles = (try? c.decodeIfPresent([BillingCycleOption].self, forKey: .billingCycles)) ?? (try? c.decodeIfPresent([BillingCycleOption].self, forKey: .billing_cycles)) ?? [
            BillingCycleOption(label: "Monthly", discount: 0),
            BillingCycleOption(label: "Annual (-20%)", discount: 0.2),
        ]
        ctaLabel = (try? c.decodeIfPresent(String.self, forKey: .ctaLabel)) ?? (try? c.decodeIfPresent(String.self, forKey: .cta_label))
        ctaUrl = (try? c.decodeIfPresent(String.self, forKey: .ctaUrl)) ?? (try? c.decodeIfPresent(String.self, forKey: .cta_url))
        durationMinutes = (try? c.decodeIfPresent(Int.self, forKey: .durationMinutes)) ?? (try? c.decodeIfPresent(Int.self, forKey: .duration_minutes)) ?? 30
        availableDates = (try? c.decodeIfPresent([String].self, forKey: .availableDates)) ?? (try? c.decodeIfPresent([String].self, forKey: .available_dates)) ?? ["Tomorrow", "In 2 Days", "In 3 Days"]
        availableSlots = (try? c.decodeIfPresent([String].self, forKey: .availableSlots)) ?? (try? c.decodeIfPresent([String].self, forKey: .available_slots)) ?? ["09:00 AM", "11:00 AM", "02:00 PM", "04:00 PM"]
        timezone = (try? c.decodeIfPresent(String.self, forKey: .timezone)) ?? "UTC"
        submitLabel = (try? c.decodeIfPresent(String.self, forKey: .submitLabel)) ?? (try? c.decodeIfPresent(String.self, forKey: .submit_label)) ?? "Confirm Booking"
        question = try? c.decodeIfPresent(String.self, forKey: .question)
        scaleType = (try? c.decodeIfPresent(String.self, forKey: .scaleType)) ?? (try? c.decodeIfPresent(String.self, forKey: .scale_type)) ?? "stars_5"
        minLabel = (try? c.decodeIfPresent(String.self, forKey: .minLabel)) ?? (try? c.decodeIfPresent(String.self, forKey: .min_label))
        maxLabel = (try? c.decodeIfPresent(String.self, forKey: .maxLabel)) ?? (try? c.decodeIfPresent(String.self, forKey: .max_label))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(type, forKey: .type)
        try c.encodeIfPresent(title, forKey: .title)
        try c.encode(basePrice, forKey: .basePrice)
        try c.encode(unitName, forKey: .unitName)
        try c.encode(unitPrice, forKey: .unitPrice)
        try c.encode(minUnits, forKey: .minUnits)
        try c.encode(maxUnits, forKey: .maxUnits)
        try c.encode(defaultUnits, forKey: .defaultUnits)
        try c.encode(billingCycles, forKey: .billingCycles)
        try c.encodeIfPresent(ctaLabel, forKey: .ctaLabel)
        try c.encodeIfPresent(ctaUrl, forKey: .ctaUrl)
        try c.encodeIfPresent(description, forKey: .description)
        try c.encode(durationMinutes, forKey: .durationMinutes)
        try c.encode(availableDates, forKey: .availableDates)
        try c.encode(availableSlots, forKey: .availableSlots)
        try c.encode(timezone, forKey: .timezone)
        try c.encode(submitLabel, forKey: .submitLabel)
        try c.encodeIfPresent(question, forKey: .question)
        try c.encode(scaleType, forKey: .scaleType)
        try c.encodeIfPresent(minLabel, forKey: .minLabel)
        try c.encodeIfPresent(maxLabel, forKey: .maxLabel)
    }
}

public struct BotzkiLeadCapture: Codable, Sendable, Equatable {
    public var title: String?
    public var description: String?
    public var submitted: Bool

    public init(title: String? = nil, description: String? = nil, submitted: Bool = false) {
        self.title = title
        self.description = description
        self.submitted = submitted
    }
}

public struct BotzkiEscalationInfo: Codable, Sendable, Equatable {
    public var required: Bool?
    public var reason: String?
    public var ticketId: String?

    public init(required: Bool? = nil, reason: String? = nil, ticketId: String? = nil) {
        self.required = required
        self.reason = reason
        self.ticketId = ticketId
    }
}

public struct BotzkiMessage: Codable, Sendable, Identifiable, Equatable {
    public var id: String
    public var role: String // "user" | "assistant" | "system"
    public var content: String
    public var createdAt: Date
    public var imageBase64: String?
    public var imageUrl: String?
    public var audioUrl: String?
    public var audioDuration: Double?
    public var fileUrl: String?
    public var fileName: String?
    public var fileSize: Int?
    public var deliveryStatus: String? // "sending" | "sent" | "delivered" | "read" | "failed"
    public var deliveryChannel: String?
    public var isTranscribing: Bool
    public var citations: [Citation]
    public var isStreaming: Bool
    public var error: String?
    public var senderType: String? // "user" | "assistant" | "system" | "operator"
    public var senderName: String?
    public var senderAvatar: String?
    public var escalation: BotzkiEscalationInfo?
    public var proposedAction: ProposedBotAction?
    public var microWidget: BotzkiMicroWidget?
    public var leadCapture: BotzkiLeadCapture?
    public var modelUsed: String?
    public var fallbackTriggered: Bool?
    public var piiRedacted: Bool?
    public var redactionsCount: Int?
    public var localPrivacyMode: Bool?

    public init(
        id: String = UUID().uuidString,
        role: String,
        content: String,
        createdAt: Date = Date(),
        imageBase64: String? = nil,
        imageUrl: String? = nil,
        audioUrl: String? = nil,
        audioDuration: Double? = nil,
        fileUrl: String? = nil,
        fileName: String? = nil,
        fileSize: Int? = nil,
        deliveryStatus: String? = "sent",
        deliveryChannel: String? = nil,
        isTranscribing: Bool = false,
        citations: [Citation] = [],
        isStreaming: Bool = false,
        error: String? = nil,
        senderType: String? = nil,
        senderName: String? = nil,
        senderAvatar: String? = nil,
        escalation: BotzkiEscalationInfo? = nil,
        proposedAction: ProposedBotAction? = nil,
        microWidget: BotzkiMicroWidget? = nil,
        leadCapture: BotzkiLeadCapture? = nil,
        modelUsed: String? = nil,
        fallbackTriggered: Bool? = nil,
        piiRedacted: Bool? = nil,
        redactionsCount: Int? = nil,
        localPrivacyMode: Bool? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
        self.imageBase64 = imageBase64
        self.imageUrl = imageUrl
        self.audioUrl = audioUrl
        self.audioDuration = audioDuration
        self.fileUrl = fileUrl
        self.fileName = fileName
        self.fileSize = fileSize
        self.deliveryStatus = deliveryStatus
        self.deliveryChannel = deliveryChannel
        self.isTranscribing = isTranscribing
        self.citations = citations
        self.isStreaming = isStreaming
        self.error = error
        self.senderType = senderType
        self.senderName = senderName
        self.senderAvatar = senderAvatar
        self.escalation = escalation
        self.proposedAction = proposedAction
        self.microWidget = microWidget
        self.leadCapture = leadCapture
        self.modelUsed = modelUsed
        self.fallbackTriggered = fallbackTriggered
        self.piiRedacted = piiRedacted
        self.redactionsCount = redactionsCount
        self.localPrivacyMode = localPrivacyMode
    }
}

public struct BotzkiChatSession: Codable, Sendable, Identifiable, Equatable {
    public var id: String
    public var title: String
    public var createdAt: Date
    public var updatedAt: Date
    public var messages: [BotzkiMessage]

    public init(
        id: String,
        title: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        messages: [BotzkiMessage] = []
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.messages = messages
    }
}

public struct SendMessageOptions: Sendable {
    public var imageBase64: String?
    public var imageMimeType: String?
    public var imageUrl: String?
    public var audioUrl: String?
    public var audioDuration: Double?
    public var fileUrl: String?
    public var fileName: String?
    public var fileSize: Int?

    public init(
        imageBase64: String? = nil,
        imageMimeType: String? = nil,
        imageUrl: String? = nil,
        audioUrl: String? = nil,
        audioDuration: Double? = nil,
        fileUrl: String? = nil,
        fileName: String? = nil,
        fileSize: Int? = nil
    ) {
        self.imageBase64 = imageBase64
        self.imageMimeType = imageMimeType
        self.imageUrl = imageUrl
        self.audioUrl = audioUrl
        self.audioDuration = audioDuration
        self.fileUrl = fileUrl
        self.fileName = fileName
        self.fileSize = fileSize
    }
}

public struct ChatResponse: Sendable {
    public var content: String
    public var sessionId: String?
    public var citations: [Citation]
    public var microWidget: BotzkiMicroWidget?
    public var leadCapture: BotzkiLeadCapture?
    public var proposedAction: ProposedBotAction?

    public init(
        content: String,
        sessionId: String? = nil,
        citations: [Citation] = [],
        microWidget: BotzkiMicroWidget? = nil,
        leadCapture: BotzkiLeadCapture? = nil,
        proposedAction: ProposedBotAction? = nil
    ) {
        self.content = content
        self.sessionId = sessionId
        self.citations = citations
        self.microWidget = microWidget
        self.leadCapture = leadCapture
        self.proposedAction = proposedAction
    }
}

public struct StreamChunkEvent: Sendable {
    public var text: String?
    public var replaceText: String?
    public var sessionId: String?
    public var citations: [Citation]?
    public var microWidget: BotzkiMicroWidget?
    public var leadCapture: BotzkiLeadCapture?
    public var proposedAction: ProposedBotAction?
    public var done: Bool

    public init(
        text: String? = nil,
        replaceText: String? = nil,
        sessionId: String? = nil,
        citations: [Citation]? = nil,
        microWidget: BotzkiMicroWidget? = nil,
        leadCapture: BotzkiLeadCapture? = nil,
        proposedAction: ProposedBotAction? = nil,
        done: Bool = false
    ) {
        self.text = text
        self.replaceText = replaceText
        self.sessionId = sessionId
        self.citations = citations
        self.microWidget = microWidget
        self.leadCapture = leadCapture
        self.proposedAction = proposedAction
        self.done = done
    }
}

public struct ProactiveTriggerInfo: Codable, Sendable, Identifiable, Equatable {
    public var id: String?
    public var name: String?
    public var triggerType: String?
    public var headline: String?
    public var message: String?
    public var delaySeconds: Int?
    public var scrollPercentage: Int?
}

public struct BotInfoData: Codable, Sendable {
    public var id: String?
    public var name: String?
    public var widgetTitle: String?
    public var widgetSubtitle: String?
    public var primaryColor: String?
    public var starterPrompts: [String]?
    public var activeTriggers: [ProactiveTriggerInfo]?
    public var humanHandoffEnabled: Bool?
    public var voiceInputEnabled: Bool?
    public var voiceOutputEnabled: Bool?
    public var coBrowsingEnabled: Bool?
}

public struct FeedbackPayload: Sendable {
    public var messageId: String?
    public var sessionId: String?
    public var rating: Int
    public var comment: String?

    public init(messageId: String? = nil, sessionId: String? = nil, rating: Int, comment: String? = nil) {
        self.messageId = messageId
        self.sessionId = sessionId
        self.rating = rating
        self.comment = comment
    }
}

public struct LeadCapturePayload: Sendable {
    public var email: String
    public var name: String?
    public var phone: String?
    public var company: String?
    public var notes: String?
    public var sessionId: String?
    public var metadata: [String: AnyCodable]?
    public var customData: [String: AnyCodable]?

    public init(
        email: String,
        name: String? = nil,
        phone: String? = nil,
        company: String? = nil,
        notes: String? = nil,
        sessionId: String? = nil,
        metadata: [String: AnyCodable]? = nil,
        customData: [String: AnyCodable]? = nil
    ) {
        self.email = email
        self.name = name
        self.phone = phone
        self.company = company
        self.notes = notes
        self.sessionId = sessionId
        self.metadata = metadata
        self.customData = customData
    }
}

public struct BotzkiAvatarOptions: Sendable {
    public var colors: (String, String)?
    public var faceColor: String?
    public var eyeColor: String?
    public var mouthColor: String?
    public var outlineColor: String?
    public var outlineWidth: Double?
    public var shape: AiBotShape?
    public var size: Double?
    public var headerSize: Double
    public var launcherSize: Double
    public var followCursor: Bool
    public var showShadow: Bool
    public var agent: String?
    public var background: String?

    public init(
        colors: (String, String)? = nil,
        faceColor: String? = nil,
        eyeColor: String? = nil,
        mouthColor: String? = nil,
        outlineColor: String? = nil,
        outlineWidth: Double? = nil,
        shape: AiBotShape? = nil,
        size: Double? = nil,
        headerSize: Double = 26,
        launcherSize: Double = 50,
        followCursor: Bool = true,
        showShadow: Bool = true,
        agent: String? = nil,
        background: String? = nil
    ) {
        self.colors = colors
        self.faceColor = faceColor
        self.eyeColor = eyeColor
        self.mouthColor = mouthColor
        self.outlineColor = outlineColor
        self.outlineWidth = outlineWidth
        self.shape = shape
        self.size = size
        self.headerSize = headerSize
        self.launcherSize = launcherSize
        self.followCursor = followCursor
        self.showShadow = showShadow
        self.agent = agent
        self.background = background
    }
}

public struct BotzkiLauncherOptions: Sendable {
    public var background: String?
    public var logo: String?
    public var iconSize: Double
    public var size: Double
    public var closeBackground: String?
    public var closeColor: String

    public init(
        background: String? = nil,
        logo: String? = nil,
        iconSize: Double = 54,
        size: Double = 56,
        closeBackground: String? = nil,
        closeColor: String = "#ffffff"
    ) {
        self.background = background
        self.logo = logo
        self.iconSize = iconSize
        self.size = size
        self.closeBackground = closeBackground
        self.closeColor = closeColor
    }
}
