import Foundation
import CoreGraphics

public struct CoBrowseSnapshot: Codable, Sendable, Equatable {
    public var route: String
    public var width: Double
    public var height: Double
    public var scale: Double
    public var timestamp: Date

    public init(
        route: String = "/",
        width: Double,
        height: Double,
        scale: Double = 1.0,
        timestamp: Date = Date()
    ) {
        self.route = route
        self.width = width
        self.height = height
        self.scale = scale
        self.timestamp = timestamp
    }
}

@MainActor
public func captureViewportSnapshot(
    route: String = "/",
    size: CGSize = CGSize(width: 390, height: 844),
    scale: Double = 2.0
) -> CoBrowseSnapshot {
    CoBrowseSnapshot(
        route: route,
        width: Double(size.width),
        height: Double(size.height),
        scale: scale
    )
}
