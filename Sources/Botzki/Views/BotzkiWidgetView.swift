import SwiftUI

public struct BotzkiWidget<Content: View>: View {
    @Environment(\.botzki) private var envContext
    @Environment(\.colorScheme) private var colorScheme

    public var controller: BotzkiWidgetController?
    public var botId: String?
    public var publishableKey: String?
    public var baseUrl: String?
    public var apiHost: String?
    public var position: BotzkiPosition
    public var offset: CGSize
    public var width: Double
    public var height: Double
    public var expandedWidth: Double
    public var expandedHeight: Double?
    public var allowExpand: Bool
    public var defaultOpen: Bool
    public var defaultExpanded: Bool
    public var fullScreen: Bool
    public var enableAnimation: Bool
    public var enableHotkey: Bool
    public var theme: BotzkiThemeMode
    public var primaryColor: String?
    public var title: String?
    public var widgetTitle: String?
    public var subtitle: String?
    public var widgetSubtitle: String?
    public var logo: String?
    public var headerLogo: String?
    public var botAvatar: String?
    public var headerVariant: BotzkiHeaderVariant
    public var headerShape: BotzkiHeaderVariant?
    public var launcherLogo: String?
    public var launcherSize: Double
    public var launcherAvatarSize: Double?
    public var launcherText: String?
    public var launcher: BotzkiLauncherOptions?
    public var showUnreadBadge: Bool
    public var unreadCount: Int?
    public var proactiveMessage: String?
    public var proactiveDelay: Int
    public var autoOpenDelay: Int?
    public var greetingTitle: String
    public var greeting: String?
    public var starterQuestions: [String]?
    public var starterPrompts: [String]?
    public var enableHumanHandoff: Bool
    public var enableVoiceCall: Bool
    public var enableCoBrowse: Bool
    public var enableStreaming: Bool
    public var enableFileUpload: Bool
    public var maxFileSizeMb: Int
    public var enableFeedback: Bool
    public var enableEmoji: Bool
    public var showBranding: Bool
    public var sessionPersistence: BotzkiSessionPersistence
    public var sessionTtlHours: Int
    public var user: BotzkiUser?
    public var visitorData: [String: String]?
    public var tags: [String]?
    public var avatar: BotzkiAvatarOptions?
    public var renderLauncher: ((BotzkiLauncherRenderProps) -> AnyView)?
    public var onOpen: (() -> Void)?
    public var onClose: (() -> Void)?
    public var onExpandChange: ((Bool) -> Void)?
    public var onMessage: ((BotzkiMessage) -> Void)?
    public var onError: ((Error) -> Void)?
    public var onHandoffStart: ((String) -> Void)?
    public var onHandoffEnd: (() -> Void)?
    private let childContent: Content

    @StateObject private var internalController = BotzkiWidgetController()
    @State private var showProactiveBubble = false
    @State private var didInitialize = false

    public init(
        controller: BotzkiWidgetController? = nil,
        botId: String? = nil,
        publishableKey: String? = nil,
        baseUrl: String? = nil,
        apiHost: String? = nil,
        position: BotzkiPosition = .bottomRight,
        offset: CGSize = CGSize(width: 24, height: 24),
        width: Double = 380,
        height: Double = 580,
        expandedWidth: Double = 720,
        expandedHeight: Double? = nil,
        allowExpand: Bool = true,
        defaultOpen: Bool = false,
        defaultExpanded: Bool = false,
        fullScreen: Bool = false,
        enableAnimation: Bool = true,
        enableHotkey: Bool = true,
        theme: BotzkiThemeMode = .auto,
        primaryColor: String? = nil,
        title: String? = nil,
        widgetTitle: String? = nil,
        subtitle: String? = nil,
        widgetSubtitle: String? = nil,
        logo: String? = nil,
        headerLogo: String? = nil,
        botAvatar: String? = nil,
        headerVariant: BotzkiHeaderVariant = .wave,
        headerShape: BotzkiHeaderVariant? = nil,
        launcherLogo: String? = nil,
        launcherSize: Double = 56,
        launcherAvatarSize: Double? = nil,
        launcherText: String? = nil,
        launcher: BotzkiLauncherOptions? = nil,
        showUnreadBadge: Bool = true,
        unreadCount: Int? = nil,
        proactiveMessage: String? = nil,
        proactiveDelay: Int = 3000,
        autoOpenDelay: Int? = nil,
        greetingTitle: String = "Hello! How can I help you today?",
        greeting: String? = nil,
        starterQuestions: [String]? = nil,
        starterPrompts: [String]? = nil,
        enableHumanHandoff: Bool = false,
        enableVoiceCall: Bool = true,
        enableCoBrowse: Bool = true,
        enableStreaming: Bool = true,
        enableFileUpload: Bool = true,
        maxFileSizeMb: Int = 25,
        enableFeedback: Bool = true,
        enableEmoji: Bool = true,
        showBranding: Bool = true,
        sessionPersistence: BotzkiSessionPersistence = .local,
        sessionTtlHours: Int = 24,
        user: BotzkiUser? = nil,
        visitorData: [String: String]? = nil,
        tags: [String]? = nil,
        avatar: BotzkiAvatarOptions? = nil,
        renderLauncher: ((BotzkiLauncherRenderProps) -> AnyView)? = nil,
        onOpen: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil,
        onExpandChange: ((Bool) -> Void)? = nil,
        onMessage: ((BotzkiMessage) -> Void)? = nil,
        onError: ((Error) -> Void)? = nil,
        onHandoffStart: ((String) -> Void)? = nil,
        onHandoffEnd: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.controller = controller
        self.botId = botId
        self.publishableKey = publishableKey
        self.baseUrl = baseUrl
        self.apiHost = apiHost
        self.position = position
        self.offset = offset
        self.width = width
        self.height = height
        self.expandedWidth = expandedWidth
        self.expandedHeight = expandedHeight
        self.allowExpand = allowExpand
        self.defaultOpen = defaultOpen
        self.defaultExpanded = defaultExpanded
        self.fullScreen = fullScreen
        self.enableAnimation = enableAnimation
        self.enableHotkey = enableHotkey
        self.theme = theme
        self.primaryColor = primaryColor
        self.title = title
        self.widgetTitle = widgetTitle
        self.subtitle = subtitle
        self.widgetSubtitle = widgetSubtitle
        self.logo = logo
        self.headerLogo = headerLogo
        self.botAvatar = botAvatar
        self.headerVariant = headerVariant
        self.headerShape = headerShape
        self.launcherLogo = launcherLogo
        self.launcherSize = launcherSize
        self.launcherAvatarSize = launcherAvatarSize
        self.launcherText = launcherText
        self.launcher = launcher
        self.showUnreadBadge = showUnreadBadge
        self.unreadCount = unreadCount
        self.proactiveMessage = proactiveMessage
        self.proactiveDelay = proactiveDelay
        self.autoOpenDelay = autoOpenDelay
        self.greetingTitle = greetingTitle
        self.greeting = greeting
        self.starterQuestions = starterQuestions
        self.starterPrompts = starterPrompts
        self.enableHumanHandoff = enableHumanHandoff
        self.enableVoiceCall = enableVoiceCall
        self.enableCoBrowse = enableCoBrowse
        self.enableStreaming = enableStreaming
        self.enableFileUpload = enableFileUpload
        self.maxFileSizeMb = maxFileSizeMb
        self.enableFeedback = enableFeedback
        self.enableEmoji = enableEmoji
        self.showBranding = showBranding
        self.sessionPersistence = sessionPersistence
        self.sessionTtlHours = sessionTtlHours
        self.user = user
        self.visitorData = visitorData
        self.tags = tags
        self.avatar = avatar
        self.renderLauncher = renderLauncher
        self.onOpen = onOpen
        self.onClose = onClose
        self.onExpandChange = onExpandChange
        self.onMessage = onMessage
        self.onError = onError
        self.onHandoffStart = onHandoffStart
        self.onHandoffEnd = onHandoffEnd
        self.childContent = content()
    }

    private var activeController: BotzkiWidgetController {
        controller ?? internalController
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: overlayAlignment) {
                childContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if activeController.isVisible {
                    VStack(alignment: isTrailing ? .trailing : .leading, spacing: 12) {
                        if activeController.isOpen && !fullScreen {
                            let targetW = min(
                                geo.size.width - (offset.width * 1.2),
                                activeController.isExpanded ? expandedWidth : width
                            )
                            let targetH = min(
                                geo.size.height - launcherSize - (offset.height * 2),
                                activeController.isExpanded ? (expandedHeight ?? (geo.size.height - 100)) : height
                            )

                            embeddedChatView(showClose: false)
                                .frame(width: max(280, targetW), height: max(360, targetH))
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .shadow(color: .black.opacity(0.22), radius: 20, y: 10)
                                .transition(
                                    enableAnimation
                                    ? .scale(scale: 0.92, anchor: isTrailing ? .bottomTrailing : .bottomLeading).combined(with: .opacity)
                                    : .identity
                                )
                        } else if !activeController.isOpen, showProactiveBubble, let proactiveMessage, !proactiveMessage.isEmpty {
                            Button {
                                withAnimation(enableAnimation ? .spring(response: 0.34, dampingFraction: 0.8) : nil) {
                                    showProactiveBubble = false
                                    activeController.open()
                                }
                            } label: {
                                Text(proactiveMessage)
                                    .font(.system(size: 13, weight: .medium))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(colorScheme == .dark ? Color(white: 0.16) : Color.white)
                                    .cornerRadius(14)
                                    .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                            }
                            .buttonStyle(.plain)
                            .transition(enableAnimation ? .move(edge: .bottom).combined(with: .opacity) : .identity)
                        }

                        launcherButton
                    }
                    .padding(.horizontal, offset.width)
                    .padding(.vertical, offset.height)
                    .animation(enableAnimation ? .spring(response: 0.35, dampingFraction: 0.82) : nil, value: activeController.isOpen)
                    .animation(enableAnimation ? .spring(response: 0.35, dampingFraction: 0.82) : nil, value: activeController.isExpanded)
                }
            }
        }
        #if os(iOS)
        .fullScreenCover(isPresented: Binding(
            get: { fullScreen && activeController.isOpen },
            set: { presented in
                if !presented { activeController.close() }
            }
        )) {
            embeddedChatView(showClose: true)
                .ignoresSafeArea(.container, edges: .bottom)
        }
        #else
        .overlay {
            if fullScreen && activeController.isOpen {
                embeddedChatView(showClose: true)
                    .transition(enableAnimation ? .move(edge: .bottom).combined(with: .opacity) : .identity)
            }
        }
        #endif
        .onAppear {
            guard !didInitialize else { return }
            didInitialize = true
            if defaultOpen { activeController.open() }
            if defaultExpanded { activeController.expand() }
            if proactiveMessage != nil {
                Task {
                    try? await Task.sleep(nanoseconds: UInt64(max(0, proactiveDelay)) * 1_000_000)
                    if !activeController.isOpen {
                        withAnimation { showProactiveBubble = true }
                    }
                }
            }
            if let autoOpenDelay {
                Task {
                    try? await Task.sleep(nanoseconds: UInt64(max(0, autoOpenDelay)) * 1_000_000)
                    withAnimation { activeController.open() }
                }
            }
        }
    }

    @ViewBuilder
    private func embeddedChatView(showClose: Bool) -> some View {
        BotzkiChat(
            botId: botId,
            publishableKey: publishableKey,
            baseUrl: baseUrl,
            apiHost: apiHost,
            theme: activeController.themeOverride ?? theme,
            primaryColor: activeController.primaryColorOverride ?? primaryColor,
            title: title,
            widgetTitle: widgetTitle,
            subtitle: subtitle,
            widgetSubtitle: widgetSubtitle,
            logo: logo,
            headerLogo: headerLogo,
            botAvatar: botAvatar,
            headerVariant: headerVariant,
            headerShape: headerShape,
            showBranding: showBranding,
            greetingTitle: greetingTitle,
            greeting: greeting,
            starterQuestions: starterQuestions,
            starterPrompts: starterPrompts,
            showCloseButton: showClose,
            showFeedback: enableFeedback,
            allowExpand: fullScreen ? false : allowExpand,
            isExpanded: activeController.isExpanded,
            onToggleExpand: {
                if activeController.isExpanded {
                    activeController.collapse()
                } else {
                    activeController.expand()
                }
                onExpandChange?(activeController.isExpanded)
            },
            onClose: { activeController.close() },
            enableEmoji: enableEmoji,
            enableFileUpload: enableFileUpload,
            maxFileSizeMb: maxFileSizeMb,
            enableHumanHandoff: enableHumanHandoff,
            enableCoBrowse: enableCoBrowse,
            enableVoiceCall: enableVoiceCall,
            enableStreaming: enableStreaming,
            sessionPersistence: sessionPersistence,
            sessionTtlHours: sessionTtlHours,
            user: activeController.userOverride ?? user,
            visitorData: visitorData,
            tags: tags,
            avatar: avatar,
            onFinish: onMessage,
            onError: onError,
            onHandoffStart: onHandoffStart,
            onHandoffEnd: onHandoffEnd,
            onReady: { chatCtrl in
                activeController.attach(chat: chatCtrl, onOpen: onOpen, onClose: onClose)
            }
        )
    }

    @ViewBuilder
    private var launcherButton: some View {
        let accentHex = activeController.primaryColorOverride ?? primaryColor ?? "#0ea5e9"
        let resolvedSize = launcher?.size ?? launcherSize
        let badge = unreadCount ?? activeController.unreadCount

        if let renderLauncher {
            renderLauncher(BotzkiLauncherRenderProps(
                isOpen: activeController.isOpen,
                unreadCount: badge,
                primaryColor: accentHex,
                onClick: { activeController.toggle() }
            ))
        } else {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    showProactiveBubble = false
                    activeController.toggle()
                }
            } label: {
                ZStack(alignment: .topTrailing) {
                    HStack(spacing: 8) {
                        ZStack {
                            if activeController.isOpen {
                                Circle()
                                    .fill(Color(botzkiHex: launcher?.closeBackground ?? accentHex))
                                    .frame(width: resolvedSize, height: resolvedSize)
                                    .shadow(color: Color(botzkiHex: accentHex).opacity(0.35), radius: 10, y: 5)
                                Image(systemName: "xmark")
                                    .font(.system(size: resolvedSize * 0.34, weight: .bold))
                                    .foregroundColor(Color(botzkiHex: launcher?.closeColor ?? "#ffffff", fallback: .white))
                            } else {
                                if let bgHex = launcher?.background, bgHex.lowercased() != "transparent" {
                                    Circle()
                                        .fill(Color(botzkiHex: bgHex))
                                        .frame(width: resolvedSize, height: resolvedSize)
                                        .shadow(color: Color(botzkiHex: bgHex).opacity(0.35), radius: 10, y: 5)
                                }
                                BotzkiLogoOrAvatarView(
                                    source: launcher?.logo ?? launcherLogo,
                                    size: launcherAvatarSize ?? (resolvedSize * 0.92),
                                    colors: avatar?.colors ?? ("#66a6ff", "#0059d4"),
                                    shape: avatar?.shape ?? .pebble,
                                    showShadow: true
                                )
                            }
                        }

                        if !activeController.isOpen, let launcherText, !launcherText.isEmpty {
                            Text(launcherText)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.trailing, 12)
                        }
                    }
                    .background(
                        (!activeController.isOpen && launcherText != nil)
                        ? AnyView(Capsule().fill(Color(botzkiHex: accentHex)))
                        : AnyView(EmptyView())
                    )

                    if showUnreadBadge && !activeController.isOpen && badge > 0 {
                        Text("\(badge)")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red)
                            .clipShape(Capsule())
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var isTrailing: Bool {
        position == .bottomRight || position == .topRight
    }

    private var overlayAlignment: Alignment {
        switch position {
        case .bottomRight: return .bottomTrailing
        case .bottomLeft: return .bottomLeading
        case .topRight: return .topTrailing
        case .topLeft: return .topLeading
        }
    }
}
