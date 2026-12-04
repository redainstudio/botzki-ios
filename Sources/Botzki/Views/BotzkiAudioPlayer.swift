import SwiftUI
import AVFoundation

public struct BotzkiAudioPlayer: View {
    public let audioUrl: String
    public let duration: Double?
    public let isUser: Bool
    public let primaryColor: String
    public let isDark: Bool

    @State private var isPlaying = false
    @State private var player: AVPlayer?

    public init(
        audioUrl: String,
        duration: Double? = nil,
        isUser: Bool = false,
        primaryColor: String = "#0ea5e9",
        isDark: Bool = false
    ) {
        self.audioUrl = audioUrl
        self.duration = duration
        self.isUser = isUser
        self.primaryColor = primaryColor
        self.isDark = isDark
    }

    public var body: some View {
        HStack(spacing: 10) {
            Button {
                togglePlayback()
            } label: {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 13))
                    .foregroundColor(isUser ? Color(botzkiHex: primaryColor) : .white)
                    .frame(width: 28, height: 28)
                    .background(isUser ? Color.white : Color(botzkiHex: primaryColor))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 2) {
                ForEach(0..<14, id: \.self) { idx in
                    Capsule()
                        .fill((isUser ? Color.white : Color(botzkiHex: primaryColor)).opacity(isPlaying ? 0.9 : 0.45))
                        .frame(width: 2.5, height: CGFloat([8, 14, 10, 18, 12, 16, 9, 15, 11, 17, 13, 9, 14, 10][idx]))
                }
            }

            if let duration {
                Text(formatDuration(Int(duration)))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(isUser ? .white.opacity(0.9) : .secondary)
            }
        }
        .padding(.vertical, 4)
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func togglePlayback() {
        if isPlaying {
            player?.pause()
            isPlaying = false
            return
        }
        if player == nil, let url = URL(string: audioUrl) {
            player = AVPlayer(url: url)
        }
        player?.play()
        isPlaying = true
    }

    private func formatDuration(_ secs: Int) -> String {
        String(format: "%d:%02d", secs / 60, secs % 60)
    }
}
