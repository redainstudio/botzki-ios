import Foundation
import Combine

public enum CoBrowseStatus: String, Sendable {
    case idle
    case requesting
    case active
    case declined
}

public struct CoBrowsePointer: Sendable, Equatable {
    public var xPercent: Double
    public var yPercent: Double
    public var selector: String?
    public var label: String?
    public var action: String // "move" | "click" | "highlight" | "leave"
    public var visible: Bool

    public init(
        xPercent: Double,
        yPercent: Double,
        selector: String? = nil,
        label: String? = nil,
        action: String = "move",
        visible: Bool = true
    ) {
        self.xPercent = xPercent
        self.yPercent = yPercent
        self.selector = selector
        self.label = label
        self.action = action
        self.visible = visible
    }
}

public struct CoBrowseHighlight: Sendable, Equatable {
    public var xPercent: Double
    public var yPercent: Double
    public var label: String?

    public init(xPercent: Double, yPercent: Double, label: String? = nil) {
        self.xPercent = xPercent
        self.yPercent = yPercent
        self.label = label
    }
}

@MainActor
public final class BotzkiCoBrowseController: ObservableObject {
    @Published public var enabled: Bool
    @Published public var status: CoBrowseStatus = .idle
    @Published public var isRequested: Bool = false
    @Published public var isActive: Bool = false
    @Published public var operatorName: String?
    @Published public var pointer: CoBrowsePointer?
    @Published public var highlight: CoBrowseHighlight?
    @Published public var highlightedSelector: String?

    public var onStart: ((String?) -> Void)?
    public var onEnd: (() -> Void)?

    public init(enabled: Bool = true) {
        self.enabled = enabled
    }

    public func handleOperatorRequest(operatorName: String?) {
        guard enabled else { return }
        self.operatorName = operatorName
        self.status = .requesting
        self.isRequested = true
    }

    public func accept() {
        guard enabled else { return }
        status = .active
        isRequested = false
        isActive = true
        onStart?(operatorName)
    }

    public func decline(reason: String? = nil) {
        status = .declined
        isRequested = false
        isActive = false
        pointer = nil
        highlight = nil
    }

    public func stop(reason: String? = nil) {
        status = .idle
        isRequested = false
        isActive = false
        pointer = nil
        highlight = nil
        highlightedSelector = nil
        onEnd?()
    }

    public func updateRemotePointer(_ pointer: CoBrowsePointer?) {
        self.pointer = pointer
    }

    public func updateRemoteHighlight(_ highlight: CoBrowseHighlight?, selector: String? = nil) {
        self.highlight = highlight
        self.highlightedSelector = selector
    }
}
