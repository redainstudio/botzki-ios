import Foundation
import Combine

@MainActor
public final class BotzkiWidgetController: ObservableObject {
    @Published public var isOpen: Bool = false
    @Published public var isVisible: Bool = true
    @Published public var isExpanded: Bool = false
    @Published public var isHistoryOpen: Bool = false
    @Published public var unreadCount: Int = 0
    @Published public var themeOverride: BotzkiThemeMode?
    @Published public var primaryColorOverride: String?
    @Published public var userOverride: BotzkiUser?

    private weak var chat: BotzkiChatController?
    private var onOpenCallback: (() -> Void)?
    private var onCloseCallback: (() -> Void)?

    public init() {}

    public func attach(
        chat: BotzkiChatController,
        onOpen: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) {
        self.chat = chat
        self.onOpenCallback = onOpen
        self.onCloseCallback = onClose
    }

    public func open() {
        guard !isOpen else { return }
        isOpen = true
        unreadCount = 0
        onOpenCallback?()
    }

    public func close() {
        guard isOpen else { return }
        isOpen = false
        onCloseCallback?()
    }

    public func toggle() {
        isOpen ? close() : open()
    }

    public func show() { isVisible = true }
    public func hide() { isVisible = false }
    public func expand() { isExpanded = true }
    public func collapse() { isExpanded = false }
    public func openHistory() { isHistoryOpen = true }
    public func closeHistory() { isHistoryOpen = false }

    public func sendMessage(_ message: String, imageBase64: String? = nil) async {
        open()
        await chat?.sendMessage(message, options: imageBase64 != nil ? SendMessageOptions(imageBase64: imageBase64) : nil)
    }

    public func stopStreaming() { chat?.stop() }
    public func reloadLastMessage() async { await chat?.reload() }
    public func clearMessages() { chat?.clearMessages() }
    public func newChat() { chat?.clearMessages() }

    public func exportChat(format: String = "markdown") -> String {
        chat?.exportTranscript(format: format) ?? ""
    }

    public func setTheme(_ theme: BotzkiThemeMode) { themeOverride = theme }
    public func setPrimaryColor(_ color: String) { primaryColorOverride = color }

    public func setUser(_ user: BotzkiUser) {
        userOverride = user
        chat?.setUser(user)
    }

    public func getUnreadCount() -> Int { unreadCount }
    public func markAsRead() { unreadCount = 0 }

    public func incrementUnread() {
        if !isOpen { unreadCount += 1 }
    }

    public func requestHumanHandoff(reason: String? = nil, visitorName: String? = nil, visitorEmail: String? = nil) async {
        open()
        await chat?.requestHumanHandoff(reason: reason, visitorName: visitorName, visitorEmail: visitorEmail)
    }

    public func cancelHumanHandoff() async {
        await chat?.cancelHumanHandoff()
    }

    public func getMessages() -> [BotzkiMessage] { chat?.messages ?? [] }
    public func getSessionId() -> String { chat?.sessionId ?? "" }
    public func setSessionId(_ id: String) { chat?.setSessionId(id) }
}
