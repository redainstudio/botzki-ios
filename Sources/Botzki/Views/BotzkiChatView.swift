import SwiftUI
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Custom Render Props

public struct BotzkiHeaderProps {
    public let title: String
    public let subtitle: String?
    public let isDark: Bool
    public let primaryColor: String
    public let isExpanded: Bool
    public let isHistoryOpen: Bool
    public let onClose: (() -> Void)?
    public let onClear: () -> Void
    public let onNewChat: () -> Void
    public let toggleHistory: () -> Void
    public let toggleExpand: (() -> Void)?
}

public struct BotzkiMessageRenderProps {
    public let message: BotzkiMessage
    public let index: Int
    public let isUser: Bool
    public let isDark: Bool
    public let primaryColor: String
    public let onCopy: () -> Void
    public let onFeedback: (String) -> Void
}

public struct BotzkiComposerRenderProps {
    public let input: Binding<String>
    public let sendMessage: () -> Void
    public let isLoading: Bool
    public let isStreaming: Bool
    public let primaryColor: String
    public let isDark: Bool
}

public struct BotzkiLauncherRenderProps {
    public let isOpen: Bool
    public let unreadCount: Int
    public let primaryColor: String
    public let onClick: () -> Void
}

private let quickEmojis = ["👋", "👍", "❤️", "🙏", "🎉", "🤔", "😊", "🔥", "✅", "⚡"]

public struct BotzkiChat: View {
    @Environment(\.botzki) private var envContext
    @Environment(\.colorScheme) private var colorScheme

    public var botId: String?
    public var publishableKey: String?
    public var baseUrl: String?
    public var apiHost: String?
    public var externalChat: BotzkiChatController?
    public var theme: BotzkiThemeMode
    public var primaryColor: String?
    public var title: String?
    public var widgetTitle: String?
    public var subtitle: String?
    public var widgetSubtitle: String?
    public var logo: String?
    public var headerLogo: String?
    public var botAvatar: String?
    public var headerAvatarSize: Double
    public var headerVariant: BotzkiHeaderVariant
    public var headerShape: BotzkiHeaderVariant?
    public var headerBackground: Color?
    public var headerTextColor: Color
    public var showHeader: Bool
    public var showBranding: Bool
    public var showPoweredBy: Bool
    public var userBubbleColor: Color?
    public var userTextColor: Color
    public var assistantBubbleColor: Color?
    public var assistantTextColor: Color?
    public var showAvatars: Bool
    public var showUserAvatar: Bool
    public var userLabel: String
    public var showAgentAvatar: Bool
    public var greetingTitle: String
    public var greeting: String?
    public var greetingAlign: TextAlign
    public var starterQuestions: [String]?
    public var starterPrompts: [String]?
    public var templateMessages: [BotzkiTemplateMessage]?
    public var templateTitle: String?
    public var defaultMessage: String?
    public var initialMessages: [BotzkiMessage]?
    public var placeholder: String
    public var showCloseButton: Bool
    public var showClearButton: Bool
    public var showNewChatButton: Bool
    public var showHistoryButton: Bool
    public var showExportButton: Bool
    public var showFeedback: Bool
    public var showCitations: Bool
    public var showCopyButton: Bool
    public var showHandoffBanner: Bool
    public var showBackToBotButton: Bool
    public var allowExpand: Bool
    public var isExpanded: Bool
    public var onToggleExpand: (() -> Void)?
    public var onClose: (() -> Void)?
    public var enableEmoji: Bool
    public var enableFileUpload: Bool
    public var enableImageUpload: Bool
    public var maxFileSizeMb: Int
    public var enableVoiceInput: Bool
    public var enableVoiceOutput: Bool
    public var enableVoiceNotes: Bool
    public var enableSoundAlert: Bool
    public var enableHumanHandoff: Bool
    public var enableCoBrowse: Bool
    public var enableVoiceCall: Bool
    public var enableActionEngine: Bool
    public var enableEmpathyEngine: Bool
    public var enableStreaming: Bool
    public var sessionPersistence: BotzkiSessionPersistence
    public var sessionTtlHours: Int
    public var storageKey: String?
    public var user: BotzkiUser?
    public var visitorData: [String: String]?
    public var tags: [String]?
    public var avatar: BotzkiAvatarOptions?
    public var renderHeader: ((BotzkiHeaderProps) -> AnyView)?
    public var renderMessage: ((BotzkiMessageRenderProps) -> AnyView)?
    public var renderComposer: ((BotzkiComposerRenderProps) -> AnyView)?
    public var renderWelcome: ((@escaping (String) -> Void) -> AnyView)?
    public var onSendMessage: ((BotzkiMessage) -> Void)?
    public var onFinish: ((BotzkiMessage) -> Void)?
    public var onError: ((Error) -> Void)?
    public var onFeedbackSubmit: ((String, String) -> Void)?
    public var onCitationClick: ((Citation) -> Void)?
    public var onHandoffStart: ((String) -> Void)?
    public var onHandoffEnd: (() -> Void)?
    public var onCsatSubmit: ((Int, String?) -> Void)?
    public var onReady: ((BotzkiChatController) -> Void)?

    public enum TextAlign: Sendable { case center, left }

    @StateObject private var ownedChatHolder = ChatControllerHolder()
    @State private var inputText: String = ""
    @State private var isHistoryOpen: Bool = false
    @State private var showEmojiPicker: Bool = false
    @State private var emailPromptValue: String = ""
    @State private var namePromptValue: String = ""
    @State private var copiedMessageId: String?
    @State private var feedbackGiven: [String: String] = [:]
    @State private var csatRating: Int = 0
    @State private var archivedSessions: [BotzkiChatSession] = []
    @State private var botInfo: BotInfoData?

    public init(
        botId: String? = nil,
        publishableKey: String? = nil,
        baseUrl: String? = nil,
        apiHost: String? = nil,
        chat: BotzkiChatController? = nil,
        theme: BotzkiThemeMode = .auto,
        primaryColor: String? = nil,
        title: String? = nil,
        widgetTitle: String? = nil,
        subtitle: String? = nil,
        widgetSubtitle: String? = nil,
        logo: String? = nil,
        headerLogo: String? = nil,
        botAvatar: String? = nil,
        headerAvatarSize: Double = 26,
        headerVariant: BotzkiHeaderVariant = .wave,
        headerShape: BotzkiHeaderVariant? = nil,
        headerBackground: Color? = nil,
        headerTextColor: Color = .white,
        showHeader: Bool = true,
        showBranding: Bool = true,
        showPoweredBy: Bool = true,
        userBubbleColor: Color? = nil,
        userTextColor: Color = .white,
        assistantBubbleColor: Color? = nil,
        assistantTextColor: Color? = nil,
        showAvatars: Bool = true,
        showUserAvatar: Bool = false,
        userLabel: String = "You",
        showAgentAvatar: Bool = true,
        greetingTitle: String = "Hello! How can I help you today?",
        greeting: String? = nil,
        greetingAlign: TextAlign = .center,
        starterQuestions: [String]? = nil,
        starterPrompts: [String]? = nil,
        templateMessages: [BotzkiTemplateMessage]? = nil,
        templateTitle: String? = nil,
        defaultMessage: String? = nil,
        initialMessages: [BotzkiMessage]? = nil,
        placeholder: String = "Ask a question...",
        showCloseButton: Bool = true,
        showClearButton: Bool = true,
        showNewChatButton: Bool = true,
        showHistoryButton: Bool = true,
        showExportButton: Bool = true,
        showFeedback: Bool = true,
        showCitations: Bool = false,
        showCopyButton: Bool = true,
        showHandoffBanner: Bool = true,
        showBackToBotButton: Bool = true,
        allowExpand: Bool = true,
        isExpanded: Bool = false,
        onToggleExpand: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil,
        enableEmoji: Bool = true,
        enableFileUpload: Bool = true,
        enableImageUpload: Bool = true,
        maxFileSizeMb: Int = 25,
        enableVoiceInput: Bool = false,
        enableVoiceOutput: Bool = true,
        enableVoiceNotes: Bool = true,
        enableSoundAlert: Bool = true,
        enableHumanHandoff: Bool = false,
        enableCoBrowse: Bool = true,
        enableVoiceCall: Bool = true,
        enableActionEngine: Bool = true,
        enableEmpathyEngine: Bool = true,
        enableStreaming: Bool = true,
        sessionPersistence: BotzkiSessionPersistence = .local,
        sessionTtlHours: Int = 24,
        storageKey: String? = nil,
        user: BotzkiUser? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        avatar: BotzkiAvatarOptions? = nil,
        renderHeader: ((BotzkiHeaderProps) -> AnyView)? = nil,
        renderMessage: ((BotzkiMessageRenderProps) -> AnyView)? = nil,
        renderComposer: ((BotzkiComposerRenderProps) -> AnyView)? = nil,
        renderWelcome: ((@escaping (String) -> Void) -> AnyView)? = nil,
        onSendMessage: ((BotzkiMessage) -> Void)? = nil,
        onFinish: ((BotzkiMessage) -> Void)? = nil,
        onError: ((Error) -> Void)? = nil,
        onFeedbackSubmit: ((String, String) -> Void)? = nil,
        onCitationClick: ((Citation) -> Void)? = nil,
        onHandoffStart: ((String) -> Void)? = nil,
        onHandoffEnd: (() -> Void)? = nil,
        onCsatSubmit: ((Int, String?) -> Void)? = nil,
        onReady: ((BotzkiChatController) -> Void)? = nil
    ) {
        self.botId = botId
        self.publishableKey = publishableKey
        self.baseUrl = baseUrl
        self.apiHost = apiHost
        self.externalChat = chat
        self.theme = theme
        self.primaryColor = primaryColor
        self.title = title
        self.widgetTitle = widgetTitle
        self.subtitle = subtitle
        self.widgetSubtitle = widgetSubtitle
        self.logo = logo
        self.headerLogo = headerLogo
        self.botAvatar = botAvatar
        self.headerAvatarSize = headerAvatarSize
        self.headerVariant = headerVariant
        self.headerShape = headerShape
        self.headerBackground = headerBackground
        self.headerTextColor = headerTextColor
        self.showHeader = showHeader
        self.showBranding = showBranding
        self.showPoweredBy = showPoweredBy
        self.userBubbleColor = userBubbleColor
        self.userTextColor = userTextColor
        self.assistantBubbleColor = assistantBubbleColor
        self.assistantTextColor = assistantTextColor
        self.showAvatars = showAvatars
        self.showUserAvatar = showUserAvatar
        self.userLabel = userLabel
        self.showAgentAvatar = showAgentAvatar
        self.greetingTitle = greetingTitle
        self.greeting = greeting
        self.greetingAlign = greetingAlign
        self.starterQuestions = starterQuestions
        self.starterPrompts = starterPrompts
        self.templateMessages = templateMessages
        self.templateTitle = templateTitle
        self.defaultMessage = defaultMessage
        self.initialMessages = initialMessages
        self.placeholder = placeholder
        self.showCloseButton = showCloseButton
        self.showClearButton = showClearButton
        self.showNewChatButton = showNewChatButton
        self.showHistoryButton = showHistoryButton
        self.showExportButton = showExportButton
        self.showFeedback = showFeedback
        self.showCitations = showCitations
        self.showCopyButton = showCopyButton
        self.showHandoffBanner = showHandoffBanner
        self.showBackToBotButton = showBackToBotButton
        self.allowExpand = allowExpand
        self.isExpanded = isExpanded
        self.onToggleExpand = onToggleExpand
        self.onClose = onClose
        self.enableEmoji = enableEmoji
        self.enableFileUpload = enableFileUpload
        self.enableImageUpload = enableImageUpload
        self.maxFileSizeMb = maxFileSizeMb
        self.enableVoiceInput = enableVoiceInput
        self.enableVoiceOutput = enableVoiceOutput
        self.enableVoiceNotes = enableVoiceNotes
        self.enableSoundAlert = enableSoundAlert
        self.enableHumanHandoff = enableHumanHandoff
        self.enableCoBrowse = enableCoBrowse
        self.enableVoiceCall = enableVoiceCall
        self.enableActionEngine = enableActionEngine
        self.enableEmpathyEngine = enableEmpathyEngine
        self.enableStreaming = enableStreaming
        self.sessionPersistence = sessionPersistence
        self.sessionTtlHours = sessionTtlHours
        self.storageKey = storageKey
        self.user = user
        self.visitorData = visitorData
        self.tags = tags
        self.avatar = avatar
        self.renderHeader = renderHeader
        self.renderMessage = renderMessage
        self.renderComposer = renderComposer
        self.renderWelcome = renderWelcome
        self.onSendMessage = onSendMessage
        self.onFinish = onFinish
        self.onError = onError
        self.onFeedbackSubmit = onFeedbackSubmit
        self.onCitationClick = onCitationClick
        self.onHandoffStart = onHandoffStart
        self.onHandoffEnd = onHandoffEnd
        self.onCsatSubmit = onCsatSubmit
        self.onReady = onReady
    }

    private var resolvedIsDark: Bool {
        switch theme {
        case .dark: return true
        case .light: return false
        case .auto: return colorScheme == .dark
        }
    }

    private var resolvedAccentHex: String {
        primaryColor ?? botInfo?.primaryColor ?? "#0ea5e9"
    }

    private var resolvedTitle: String {
        title ?? widgetTitle ?? botInfo?.widgetTitle ?? botInfo?.name ?? "Support Assistant"
    }

    private var resolvedSubtitle: String? {
        subtitle ?? widgetSubtitle ?? botInfo?.widgetSubtitle ?? "Online"
    }

    public var body: some View {
        Group {
            if let activeChat = externalChat ?? ownedChatHolder.controller {
                BotzkiChatBody(
                    chat: activeChat,
                    isDark: resolvedIsDark,
                    accentHex: resolvedAccentHex,
                    title: resolvedTitle,
                    subtitle: resolvedSubtitle,
                    logo: headerLogo ?? logo ?? botAvatar,
                    headerAvatarSize: headerAvatarSize,
                    headerShape: headerShape ?? headerVariant,
                    headerBackground: headerBackground,
                    headerTextColor: headerTextColor,
                    showHeader: showHeader,
                    showBranding: showBranding && showPoweredBy,
                    userBubbleColor: userBubbleColor,
                    userTextColor: userTextColor,
                    assistantBubbleColor: assistantBubbleColor,
                    assistantTextColor: assistantTextColor,
                    showAvatars: showAvatars,
                    showUserAvatar: showUserAvatar,
                    userLabel: userLabel,
                    showAgentAvatar: showAgentAvatar,
                    greetingTitle: greetingTitle,
                    greeting: greeting,
                    greetingAlign: greetingAlign,
                    starterQuestions: starterQuestions ?? starterPrompts ?? botInfo?.starterPrompts ?? [],
                    templateMessages: templateMessages ?? [],
                    templateTitle: templateTitle,
                    placeholder: placeholder,
                    showCloseButton: showCloseButton,
                    showClearButton: showClearButton,
                    showNewChatButton: showNewChatButton,
                    showHistoryButton: showHistoryButton,
                    showExportButton: showExportButton,
                    showFeedback: showFeedback,
                    showCitations: showCitations,
                    showCopyButton: showCopyButton,
                    showHandoffBanner: showHandoffBanner,
                    showBackToBotButton: showBackToBotButton,
                    allowExpand: allowExpand,
                    isExpanded: isExpanded,
                    enableEmoji: enableEmoji,
                    enableFileUpload: enableFileUpload,
                    maxFileSizeMb: maxFileSizeMb,
                    enableHumanHandoff: enableHumanHandoff || (botInfo?.humanHandoffEnabled ?? false),
                    enableVoiceCall: enableVoiceCall && (envContext?.enableVoiceCall ?? true),
                    avatar: avatar,
                    renderHeader: renderHeader,
                    renderMessage: renderMessage,
                    renderComposer: renderComposer,
                    renderWelcome: renderWelcome,
                    onToggleExpand: onToggleExpand,
                    onClose: onClose,
                    onCitationClick: onCitationClick,
                    onFeedbackSubmit: onFeedbackSubmit,
                    inputText: $inputText,
                    isHistoryOpen: $isHistoryOpen,
                    showEmojiPicker: $showEmojiPicker,
                    emailPromptValue: $emailPromptValue,
                    namePromptValue: $namePromptValue,
                    copiedMessageId: $copiedMessageId,
                    feedbackGiven: $feedbackGiven,
                    csatRating: $csatRating,
                    archivedSessions: $archivedSessions
                )
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            initializeControllerIfNeeded()
        }
    }

    private func initializeControllerIfNeeded() {
        if externalChat == nil && ownedChatHolder.controller == nil {
            let client: BotzkiClient
            if let ctx = envContext {
                client = ctx.client
            } else if let botId, let publishableKey,
                      let created = try? BotzkiClient(botId: botId, publishableKey: publishableKey, baseUrl: apiHost ?? baseUrl ?? "https://api.botzki.com") {
                client = created
            } else {
                return
            }

            var initial = initialMessages ?? []
            if initial.isEmpty, let defaultMessage, !defaultMessage.isEmpty {
                initial = [BotzkiMessage(role: "assistant", content: defaultMessage, senderType: "assistant")]
            }

            let ctrl = BotzkiChatController(
                client: client,
                stream: enableStreaming,
                defaultSessionId: envContext?.sessionId,
                sessionPersistence: envContext?.sessionPersistence ?? sessionPersistence,
                sessionTtlHours: envContext?.sessionTtlHours ?? sessionTtlHours,
                storageKey: envContext?.storageKey ?? storageKey,
                user: user ?? envContext?.user,
                visitorData: visitorData ?? envContext?.visitorData,
                tags: tags ?? envContext?.tags,
                initialMessages: initial,
                enableActionEngine: enableActionEngine,
                enableEmpathyEngine: enableEmpathyEngine,
                enableCoBrowse: enableCoBrowse,
                enableVoiceCall: enableVoiceCall,
                enableSoundAlert: enableSoundAlert
            )
            ctrl.onSendMessage = onSendMessage
            ctrl.onFinish = onFinish
            ctrl.onError = onError
            ctrl.onHandoffStart = onHandoffStart
            ctrl.onHandoffEnd = onHandoffEnd
            ctrl.onCsatSubmit = onCsatSubmit
            ownedChatHolder.controller = ctrl
            onReady?(ctrl)

            Task {
                botInfo = try? await client.getBotInfo()
            }
        }
    }
}

@MainActor
private final class ChatControllerHolder: ObservableObject {
    @Published var controller: BotzkiChatController?
}

private struct BotzkiChatBody: View {
    @ObservedObject var chat: BotzkiChatController
    let isDark: Bool
    let accentHex: String
    let title: String
    let subtitle: String?
    let logo: String?
    let headerAvatarSize: Double
    let headerShape: BotzkiHeaderVariant
    let headerBackground: Color?
    let headerTextColor: Color
    let showHeader: Bool
    let showBranding: Bool
    let userBubbleColor: Color?
    let userTextColor: Color
    let assistantBubbleColor: Color?
    let assistantTextColor: Color?
    let showAvatars: Bool
    let showUserAvatar: Bool
    let userLabel: String
    let showAgentAvatar: Bool
    let greetingTitle: String
    let greeting: String?
    let greetingAlign: BotzkiChat.TextAlign
    let starterQuestions: [String]
    let templateMessages: [BotzkiTemplateMessage]
    let templateTitle: String?
    let placeholder: String
    let showCloseButton: Bool
    let showClearButton: Bool
    let showNewChatButton: Bool
    let showHistoryButton: Bool
    let showExportButton: Bool
    let showFeedback: Bool
    let showCitations: Bool
    let showCopyButton: Bool
    let showHandoffBanner: Bool
    let showBackToBotButton: Bool
    let allowExpand: Bool
    let isExpanded: Bool
    let enableEmoji: Bool
    let enableFileUpload: Bool
    let maxFileSizeMb: Int
    let enableHumanHandoff: Bool
    let enableVoiceCall: Bool
    let avatar: BotzkiAvatarOptions?
    let renderHeader: ((BotzkiHeaderProps) -> AnyView)?
    let renderMessage: ((BotzkiMessageRenderProps) -> AnyView)?
    let renderComposer: ((BotzkiComposerRenderProps) -> AnyView)?
    let renderWelcome: ((@escaping (String) -> Void) -> AnyView)?
    let onToggleExpand: (() -> Void)?
    let onClose: (() -> Void)?
    let onCitationClick: ((Citation) -> Void)?
    let onFeedbackSubmit: ((String, String) -> Void)?

    @Binding var inputText: String
    @Binding var isHistoryOpen: Bool
    @Binding var showEmojiPicker: Bool
    @Binding var emailPromptValue: String
    @Binding var namePromptValue: String
    @Binding var copiedMessageId: String?
    @Binding var feedbackGiven: [String: String]
    @Binding var csatRating: Int
    @Binding var archivedSessions: [BotzkiChatSession]

    @State private var showFileImporter = false
    @State private var pendingAttachmentName: String?
    @State private var pendingAttachmentData: Data?
    @State private var attachmentError: String?
    @Environment(\.openURL) private var openURL

    var body: some View {
        let bg = isDark ? Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255) : Color.white
        let accent = Color(botzkiHex: accentHex)

        VStack(spacing: 0) {
            if showHeader {
                if let renderHeader {
                    renderHeader(BotzkiHeaderProps(
                        title: title,
                        subtitle: subtitle,
                        isDark: isDark,
                        primaryColor: accentHex,
                        isExpanded: isExpanded,
                        isHistoryOpen: isHistoryOpen,
                        onClose: onClose,
                        onClear: { chat.clearMessages() },
                        onNewChat: { chat.clearMessages() },
                        toggleHistory: { isHistoryOpen.toggle() },
                        toggleExpand: onToggleExpand
                    ))
                } else {
                    headerView(accent: accent)
                }
            }

            if showHandoffBanner && (chat.isHumanHandoffActive || chat.isWaitingForHuman) {
                handoffBannerView(accent: accent)
            }

            if enableVoiceCall {
                BotzkiVoiceCallOverlay(call: chat.webrtc, isDark: isDark, primaryColor: accentHex)
            }

            if chat.coBrowse.isRequested {
                coBrowseConsentBanner(accent: accent)
            }

            if isHistoryOpen {
                historyDrawerView(accent: accent)
            } else {
                messagesArea(accent: accent)
            }

            if chat.needsEmailPrompt {
                emailPromptBanner(accent: accent)
            }

            if chat.pendingCsatTicketId != nil {
                csatBanner(accent: accent)
            }

            if let renderComposer {
                renderComposer(BotzkiComposerRenderProps(
                    input: $inputText,
                    sendMessage: submitCurrentInput,
                    isLoading: chat.isLoading,
                    isStreaming: chat.isStreaming,
                    primaryColor: accentHex,
                    isDark: isDark
                ))
            } else {
                composerView(accent: accent)
            }

            if showBranding {
                HStack(spacing: 4) {
                    Text("Powered by ⚡ Botzki")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 6)
            }
        }
        .background(bg)
        .overlay(
            Group {
                if chat.coBrowse.isActive {
                    CoBrowseLaserPointer(coBrowse: chat.coBrowse)
                }
            }
        )
    }

    @ViewBuilder
    private func headerView(accent: Color) -> some View {
        let headerBg = headerBackground ?? accent
        ZStack(alignment: .bottom) {
            headerBg
                .frame(height: 68)
                .clipShape(HeaderShapePath(variant: headerShape))

            HStack(spacing: 10) {
                BotzkiLogoOrAvatarView(
                    source: logo,
                    size: headerAvatarSize,
                    colors: avatar?.colors ?? ("#66a6ff", "#0059d4"),
                    shape: avatar?.shape ?? .pebble,
                    emotion: chat.empathy.emotion,
                    motion: chat.empathy.motion,
                    activity: chat.empathy.activity,
                    showShadow: false
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundColor(headerTextColor)
                        .lineLimit(1)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundColor(headerTextColor.opacity(0.85))
                            .lineLimit(1)
                    }
                }

                Spacer()

                if showNewChatButton {
                    Button { chat.clearMessages() } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(headerTextColor)
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                }

                if enableHumanHandoff && !chat.isHumanHandoffActive && !chat.isWaitingForHuman {
                    Button {
                        Task { await chat.requestHumanHandoff() }
                    } label: {
                        Image(systemName: "headphones")
                            .font(.system(size: 14))
                            .foregroundColor(headerTextColor)
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                }

                Menu {
                    if showHistoryButton {
                        Button("History") {
                            let prefix = getStorageKeyPrefix(botId: chat.client.botId, userId: chat.user?.userId, storageKey: chat.storageKey)
                            archivedSessions = BotzkiSessionStorage.shared.loadArchivedSessions(persistence: chat.sessionPersistence, prefix: prefix)
                            isHistoryOpen.toggle()
                        }
                    }
                    if showExportButton {
                        Button("Copy Markdown Transcript") {
                            copyToClipboard(chat.exportTranscript(format: "markdown"))
                        }
                        Button("Copy JSON Transcript") {
                            copyToClipboard(chat.exportTranscript(format: "json"))
                        }
                    }
                    if allowExpand, let onToggleExpand {
                        Button(isExpanded ? "Collapse View" : "Expand View") { onToggleExpand() }
                    }
                    if showClearButton {
                        Button("Clear Chat", role: .destructive) { chat.clearMessages() }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(headerTextColor)
                        .padding(6)
                }
                .menuStyle(.borderlessButton)

                if showCloseButton, let onClose {
                    Button { onClose() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(headerTextColor)
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, headerShape == .none || headerShape == .straight ? 14 : 18)
        }
    }

    @ViewBuilder
    private func handoffBannerView(accent: Color) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(chat.isHumanHandoffActive ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(chat.isHumanHandoffActive
                 ? "Agent: \(chat.assignedOperator?.name ?? "Support Specialist")"
                 : "Connecting to a live specialist...")
                .font(.system(size: 11.5, weight: .medium))
                .lineLimit(1)
            Spacer()
            if enableVoiceCall && chat.isHumanHandoffActive {
                Button("Call") {
                    chat.webrtc.startCall(calleeName: chat.assignedOperator?.name)
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(accent)
                .buttonStyle(.plain)
            }
            if showBackToBotButton {
                Button("Back to Bot") {
                    Task { await chat.cancelHumanHandoff() }
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
    }

    @ViewBuilder
    private func coBrowseConsentBanner(accent: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "display").foregroundColor(accent)
            Text("\(chat.coBrowse.operatorName ?? "Agent") requested Screen Assist")
                .font(.system(size: 11.5, weight: .medium))
            Spacer()
            Button("Share") { chat.coBrowse.accept() }
                .font(.system(size: 11, weight: .semibold))
                .buttonStyle(.borderedProminent)
                .tint(accent)
            Button("Decline") { chat.coBrowse.decline() }
                .font(.system(size: 11))
                .buttonStyle(.plain)
        }
        .padding(10)
        .background(accent.opacity(0.1))
    }

    @ViewBuilder
    private func messagesArea(accent: Color) -> some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView {
                    if chat.messages.isEmpty {
                        if let renderWelcome {
                            renderWelcome { prompt in
                                Task { await chat.sendMessage(prompt) }
                            }
                            .frame(minHeight: geo.size.height)
                        } else {
                            welcomeView(accent: accent)
                                .frame(minHeight: geo.size.height)
                        }
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(Array(chat.messages.enumerated()), id: \.element.id) { index, msg in
                                if let renderMessage {
                                    renderMessage(BotzkiMessageRenderProps(
                                        message: msg,
                                        index: index,
                                        isUser: msg.role == "user",
                                        isDark: isDark,
                                        primaryColor: accentHex,
                                        onCopy: { copyToClipboard(msg.content) },
                                        onFeedback: { rating in
                                            feedbackGiven[msg.id] = rating
                                            onFeedbackSubmit?(msg.id, rating)
                                            Task { try? await chat.client.sendReaction(messageId: msg.id, rating: rating, sessionId: chat.sessionId) }
                                        }
                                    ))
                                } else {
                                    messageRow(msg, accent: accent)
                                }
                            }
                        }
                        .padding(12)
                    }
                }
                .onChange(of: chat.messages.count) { _ in
                    if let last = chat.messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func welcomeView(accent: Color) -> some View {
        VStack(alignment: greetingAlign == .left ? .leading : .center, spacing: 12) {
            Spacer(minLength: 20)
            BotzkiLogoOrAvatarView(
                source: logo,
                size: 56,
                colors: avatar?.colors ?? ("#66a6ff", "#0059d4"),
                shape: avatar?.shape ?? .pebble,
                emotion: chat.empathy.emotion,
                motion: chat.empathy.motion
            )
            Text(greetingTitle)
                .font(.system(size: 15.5, weight: .semibold))
                .multilineTextAlignment(greetingAlign == .left ? .leading : .center)
            if let greeting, !greeting.isEmpty {
                Text(greeting)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(greetingAlign == .left ? .leading : .center)
            }

            if !starterQuestions.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(starterQuestions, id: \.self) { q in
                        Button {
                            Task { await chat.sendMessage(q) }
                        } label: {
                            Text(q)
                                .font(.system(size: 12, weight: .medium))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(10)
                                .background(isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.04))
                                .cornerRadius(10)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }

            if !templateMessages.isEmpty {
                if let templateTitle, !templateTitle.isEmpty {
                    Text(templateTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                ForEach(templateMessages) { tmpl in
                    Button {
                        if tmpl.action == "insert" {
                            inputText = tmpl.prompt
                        } else {
                            Task { await chat.sendMessage(tmpl.prompt) }
                        }
                    } label: {
                        HStack {
                            if let icon = tmpl.icon { Text(icon) }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tmpl.title).font(.system(size: 12.5, weight: .semibold))
                                if let desc = tmpl.description {
                                    Text(desc).font(.system(size: 11)).foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.04))
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer(minLength: 20)
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func messageRow(_ msg: BotzkiMessage, accent: Color) -> some View {
        if msg.role == "system" {
            Text(msg.content)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.05))
                .clipShape(Capsule())
                .frame(maxWidth: .infinity)
        } else {
            let isUser = msg.role == "user"
            HStack(alignment: .top, spacing: 8) {
                if !isUser && showAvatars {
                    BotzkiLogoOrAvatarView(
                        source: msg.senderType == "operator" ? (msg.senderAvatar ?? avatar?.agent ?? logo) : logo,
                        size: 26,
                        colors: avatar?.colors ?? ("#66a6ff", "#0059d4"),
                        shape: avatar?.shape ?? .pebble,
                        emotion: chat.empathy.emotion,
                        showShadow: false
                    )
                } else if isUser {
                    Spacer(minLength: 36)
                }

                VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                    if isUser && !showUserAvatar {
                        Text(userLabel)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                    } else if !isUser && msg.senderType == "operator", let senderName = msg.senderName {
                        Text(senderName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                    }

                    VStack(alignment: .trailing, spacing: 4) {
                        VStack(alignment: .leading, spacing: 6) {
                            if msg.isStreaming && msg.content.isEmpty {
                                ThinkingDotsView(accent: accent)
                            } else if let err = msg.error, msg.content.isEmpty {
                                Text(err)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(.red)
                            } else if isUser {
                                Text(msg.content)
                                    .font(.system(size: 13.5))
                                    .foregroundColor(userTextColor)
                            } else {
                                BotzkiMarkdown(content: msg.content, isUser: false, primaryColor: accentHex, isDark: isDark)
                            }

                            if let audioUrl = msg.audioUrl, !audioUrl.isEmpty {
                                BotzkiAudioPlayer(audioUrl: audioUrl, duration: msg.audioDuration, isUser: isUser, primaryColor: accentHex, isDark: isDark)
                            }
                        }

                        HStack(spacing: 3) {
                            Text(formatTime(msg.createdAt))
                                .font(.system(size: 9.5))
                                .foregroundColor(isUser ? userTextColor.opacity(0.8) : .secondary)
                            if isUser || msg.senderType == "assistant" {
                                Text("✓")
                                    .font(.system(size: 9.5))
                                    .foregroundColor(isUser ? userTextColor.opacity(0.8) : .secondary)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        isUser
                        ? (userBubbleColor ?? accent)
                        : (assistantBubbleColor ?? (isDark ? Color(white: 0.16) : Color(white: 0.95)))
                    )
                    .cornerRadius(14)
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity
                    ))

                    if showCitations && !msg.citations.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(msg.citations) { cit in
                                    Button {
                                        onCitationClick?(cit)
                                        if let urlStr = cit.sourceUrl, let url = URL(string: urlStr) {
                                            openURL(url)
                                        }
                                    } label: {
                                        Text(cit.title ?? "Source")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(accent.opacity(0.12))
                                            .foregroundColor(accent)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    if let mw = msg.microWidget {
                        switch mw.type {
                        case "calculator":
                            BotzkiCalculatorWidget(widget: mw, isDark: isDark)
                        case "scheduler":
                            BotzkiSchedulerWidget(widget: mw, isDark: isDark) { date, slot in
                                Task { await chat.sendMessage("Booked call for \(date) at \(slot)") }
                            }
                        case "nps_poll":
                            BotzkiNpsWidget(widget: mw, isDark: isDark) { rating in
                                Task {
                                    try? await chat.client.submitFeedback(FeedbackPayload(
                                        messageId: msg.id,
                                        sessionId: chat.sessionId,
                                        rating: rating
                                    ))
                                }
                            }
                        default:
                            EmptyView()
                        }
                    }

                    if let lc = msg.leadCapture {
                        BotzkiLeadCaptureWidget(leadCapture: lc, isDark: isDark) { name, email in
                            try? await chat.client.captureLead(LeadCapturePayload(
                                email: email,
                                name: name.isEmpty ? nil : name,
                                sessionId: chat.sessionId
                            ))
                        }
                    }

                    if let action = msg.proposedAction {
                        proposedActionCard(action, messageId: msg.id, accent: accent)
                    }

                    if !isUser && !msg.isStreaming && !msg.content.isEmpty {
                        HStack(spacing: 12) {
                            if showCopyButton {
                                Button {
                                    copyToClipboard(msg.content)
                                    copiedMessageId = msg.id
                                    Task {
                                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                                        if copiedMessageId == msg.id { copiedMessageId = nil }
                                    }
                                } label: {
                                    Image(systemName: copiedMessageId == msg.id ? "checkmark" : "doc.on.doc")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            if showFeedback {
                                Button {
                                    feedbackGiven[msg.id] = "up"
                                    onFeedbackSubmit?(msg.id, "up")
                                    Task { try? await chat.client.sendReaction(messageId: msg.id, rating: "up", sessionId: chat.sessionId) }
                                } label: {
                                    Image(systemName: feedbackGiven[msg.id] == "up" ? "hand.thumbsup.fill" : "hand.thumbsup")
                                        .font(.system(size: 11))
                                        .foregroundColor(feedbackGiven[msg.id] == "up" ? accent : .secondary)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    feedbackGiven[msg.id] = "down"
                                    onFeedbackSubmit?(msg.id, "down")
                                    Task { try? await chat.client.sendReaction(messageId: msg.id, rating: "down", sessionId: chat.sessionId) }
                                } label: {
                                    Image(systemName: feedbackGiven[msg.id] == "down" ? "hand.thumbsdown.fill" : "hand.thumbsdown")
                                        .font(.system(size: 11))
                                        .foregroundColor(feedbackGiven[msg.id] == "down" ? .red : .secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.leading, 4)
                    }
                }

                if !isUser { Spacer(minLength: 24) }
            }
        }
    }

    @ViewBuilder
    private func proposedActionCard(_ action: ProposedBotAction, messageId: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(action.displayName ?? action.actionName)
                .font(.system(size: 13, weight: .semibold))
            if let desc = action.confirmationPrompt ?? action.description {
                Text(desc).font(.system(size: 12)).foregroundColor(.secondary)
            }
            if action.status == "pending" {
                HStack(spacing: 8) {
                    Button("Confirm") {
                        Task { await chat.executeProposedAction(messageId: messageId, token: action.token) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                    Button("Cancel") {
                        Task { await chat.cancelProposedAction(messageId: messageId) }
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                Text("Status: \(action.status.capitalized)")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(action.status == "completed" ? .green : (action.status == "failed" ? .red : .secondary))
            }
        }
        .padding(10)
        .background(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(accent.opacity(0.3), lineWidth: 1))
    }

    @ViewBuilder
    private func emailPromptBanner(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Please enter your email to connect with a live specialist:")
                .font(.system(size: 12, weight: .medium))
            HStack {
                TextField("you@example.com", text: $emailPromptValue)
                    .textFieldStyle(.roundedBorder)
                Button("Continue") {
                    let email = emailPromptValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard email.contains("@") else { return }
                    Task { await chat.submitEmailForHandoff(email: email, name: namePromptValue.isEmpty ? nil : namePromptValue) }
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
            }
        }
        .padding(10)
        .background(accent.opacity(0.08))
    }

    @ViewBuilder
    private func csatBanner(accent: Color) -> some View {
        VStack(spacing: 6) {
            Text("How was your support experience?")
                .font(.system(size: 12.5, weight: .semibold))
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        csatRating = star
                        Task { await chat.submitHandoffFeedback(rating: star) }
                    } label: {
                        Image(systemName: star <= csatRating ? "star.fill" : "star")
                            .foregroundColor(.orange)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Color.orange.opacity(0.08))
    }

    @ViewBuilder
    private func historyDrawerView(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Chat History").font(.system(size: 14, weight: .semibold))
                Spacer()
                Button("Close") { isHistoryOpen = false }.buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            if archivedSessions.isEmpty {
                Spacer()
                Text("No previous sessions yet.")
                    .font(.system(size: 12.5))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                List(archivedSessions) { sess in
                    Button {
                        chat.loadSession(sess)
                        isHistoryOpen = false
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(sess.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                            Text("\(sess.messages.count) messages")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func composerView(accent: Color) -> some View {
        let canSend = !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || pendingAttachmentData != nil
        VStack(spacing: 6) {
            if let attachmentError {
                Text(attachmentError)
                    .font(.system(size: 11))
                    .foregroundColor(.red)
                    .padding(.horizontal, 12)
            }

            if let pendingAttachmentName {
                HStack(spacing: 6) {
                    Image(systemName: "paperclip").font(.system(size: 11))
                    Text(pendingAttachmentName).font(.system(size: 11.5)).lineLimit(1)
                    Spacer()
                    Button {
                        self.pendingAttachmentName = nil
                        self.pendingAttachmentData = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill").font(.system(size: 13)).foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(accent.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal, 10)
            }

            if showEmojiPicker {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickEmojis, id: \.self) { emoji in
                            Button(emoji) {
                                inputText += emoji
                                showEmojiPicker = false
                            }
                            .font(.system(size: 18))
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                TextField(placeholder, text: $inputText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5))
                    .lineLimit(1...4)
                    .onSubmit { submitCurrentInput() }

                HStack(spacing: 12) {
                    if enableEmoji {
                        Button {
                            showEmojiPicker.toggle()
                        } label: {
                            Image(systemName: "face.smiling")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }

                    if enableFileUpload {
                        Button {
                            showFileImporter = true
                        } label: {
                            Image(systemName: "paperclip")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    if chat.isStreaming {
                        Button { chat.stop() } label: {
                            Image(systemName: "stop.circle.fill")
                                .font(.system(size: 20))
                                .foregroundColor(accent)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button { submitCurrentInput() } label: {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 13))
                                .foregroundColor(canSend ? accent : Color.gray.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                        .disabled(!canSend)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(isDark ? Color(white: 0.12) : Color.white)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.gray.opacity(isDark ? 0.25 : 0.18), lineWidth: 1)
            )
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.image, .pdf, .plainText, .data],
            allowsMultipleSelection: false
        ) { result in
            guard case let .success(urls) = result, let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url) else { return }
            if let err = BotzkiChatController.validateAttachment(
                fileName: url.lastPathComponent,
                byteCount: data.count,
                maxFileSizeMb: maxFileSizeMb
            ) {
                attachmentError = err.message
                return
            }
            attachmentError = nil
            pendingAttachmentName = url.lastPathComponent
            pendingAttachmentData = data
        }
    }

    private func submitCurrentInput() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty || pendingAttachmentData != nil else { return }
        let fileData = pendingAttachmentData
        let fileName = pendingAttachmentName
        inputText = ""
        pendingAttachmentData = nil
        pendingAttachmentName = nil
        Task {
            if let fileData, let fileName {
                let ext = (fileName as NSString).pathExtension.lowercased()
                let isImage = ["png", "jpg", "jpeg", "webp", "gif"].contains(ext)
                if chat.isHumanHandoffActive || chat.isWaitingForHuman {
                    let uploaded = try? await chat.client.uploadHandoffFile(
                        sessionId: chat.sessionId,
                        fileData: fileData,
                        fileName: fileName,
                        message: text.isEmpty ? nil : text
                    )
                    let fileUrl = uploaded?["fileUrl"] as? String ?? uploaded?["url"] as? String
                    await chat.sendMessage(
                        text.isEmpty ? "Sent \(fileName)" : text,
                        options: SendMessageOptions(
                            imageUrl: isImage ? fileUrl : nil,
                            fileUrl: isImage ? nil : fileUrl,
                            fileName: fileName,
                            fileSize: fileData.count
                        )
                    )
                } else {
                    await chat.sendMessage(
                        text.isEmpty ? "Attached \(fileName)" : text,
                        options: SendMessageOptions(
                            imageBase64: isImage ? fileData.base64EncodedString() : nil,
                            imageMimeType: isImage ? "image/\(ext == "jpg" ? "jpeg" : ext)" : nil,
                            fileName: fileName,
                            fileSize: fileData.count
                        )
                    )
                }
            } else {
                await chat.sendMessage(text)
            }
        }
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func copyToClipboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

private struct HeaderShapePath: Shape {
    let variant: BotzkiHeaderVariant

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        switch variant {
        case .wave:
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 8))
            path.addCurve(
                to: CGPoint(x: 0, y: rect.maxY - 8),
                control1: CGPoint(x: rect.maxX * 0.7, y: rect.maxY + 6),
                control2: CGPoint(x: rect.maxX * 0.3, y: rect.maxY - 18)
            )
        case .curve:
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 10))
            path.addQuadCurve(
                to: CGPoint(x: 0, y: rect.maxY - 10),
                control: CGPoint(x: rect.midX, y: rect.maxY + 6)
            )
        case .slant:
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 12))
            path.addLine(to: CGPoint(x: 0, y: rect.maxY))
        case .straight, .none:
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: 0, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

private struct ThinkingDotsView: View {
    let accent: Color
    @State private var activeDot = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { idx in
                Circle()
                    .fill(accent.opacity(activeDot == idx ? 0.95 : 0.3))
                    .frame(width: 6, height: 6)
                    .scaleEffect(activeDot == idx ? 1.2 : 0.85)
                    .animation(.easeInOut(duration: 0.3), value: activeDot)
            }
        }
        .padding(.vertical, 4)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 320_000_000)
                activeDot = (activeDot + 1) % 3
            }
        }
    }
}
