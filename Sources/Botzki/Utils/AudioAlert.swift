import Foundation
#if canImport(AudioToolbox)
import AudioToolbox
#endif
#if canImport(UIKit)
import UIKit
#endif

@MainActor
public func playVisitorNotificationChime() {
    #if os(iOS)
    let generator = UINotificationFeedbackGenerator()
    generator.notificationOccurred(.success)
    AudioServicesPlaySystemSound(1007)
    #elseif canImport(AudioToolbox)
    AudioServicesPlaySystemSound(1007)
    #endif
}

@MainActor
public func notifyVisitorIncomingMessage() {
    playVisitorNotificationChime()
}
