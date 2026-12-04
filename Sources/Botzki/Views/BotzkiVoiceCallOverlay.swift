import SwiftUI

public struct BotzkiVoiceCallOverlay: View {
    @ObservedObject public var call: BotzkiWebRTCCallController
    public let isDark: Bool
    public let primaryColor: String

    public init(
        call: BotzkiWebRTCCallController,
        isDark: Bool = false,
        primaryColor: String = "#0ea5e9"
    ) {
        self.call = call
        self.isDark = isDark
        self.primaryColor = primaryColor
    }

    public var body: some View {
        if call.callStatus != .idle {
            HStack(spacing: 12) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(call.callerName ?? "Support Specialist")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(isDark ? .white : .primary)
                    Text(statusSubtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }

                Spacer()

                if call.callStatus == .ringing {
                    Button { call.answerCall() } label: {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.green)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Button { call.rejectCall() } label: {
                        Image(systemName: "phone.down.fill")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                } else {
                    Button { call.toggleMute() } label: {
                        Image(systemName: call.isMuted ? "mic.slash.fill" : "mic.fill")
                            .foregroundColor(call.isMuted ? .red : .primary)
                            .padding(7)
                            .background(Color.gray.opacity(0.16))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Button { call.toggleSpeaker() } label: {
                        Image(systemName: call.isSpeakerMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .foregroundColor(call.isSpeakerMuted ? .orange : .primary)
                            .padding(7)
                            .background(Color.gray.opacity(0.16))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Button { call.endCall() } label: {
                        Image(systemName: "phone.down.fill")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(isDark ? Color(white: 0.14) : Color(white: 0.96))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(botzkiHex: primaryColor).opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal, 12)
            .padding(.top, 6)
        }
    }

    private var statusColor: Color {
        switch call.callStatus {
        case .connected: return .green
        case .calling, .ringing, .connecting: return .orange
        case .ended, .error, .idle: return .gray
        }
    }

    private var statusSubtitle: String {
        switch call.callStatus {
        case .calling: return "Calling..."
        case .ringing: return "Incoming voice call"
        case .connecting: return "Connecting..."
        case .connected:
            let mins = call.callDuration / 60
            let secs = call.callDuration % 60
            return String(format: "%d:%02d", mins, secs)
        case .ended: return "Call ended"
        case .error: return call.errorMessage ?? "Call error"
        case .idle: return ""
        }
    }
}
