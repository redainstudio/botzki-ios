import SwiftUI

public struct BotziAvatar: View {
    public var colors: (String, String)
    public var faceColor: String
    public var eyeColor: String?
    public var mouthColor: String?
    public var outlineColor: String?
    public var outlineWidth: Double
    public var shape: AiBotShape
    public var emotion: AiBotEmotion
    public var motion: AiBotMotion
    public var activity: AiBotActivity
    public var size: Double
    public var showShadow: Bool

    @State private var isBlinking = false
    @State private var floatOffset: CGFloat = 0

    public init(
        colors: (String, String) = ("#66a6ff", "#0059d4"),
        faceColor: String = "#ffffff",
        eyeColor: String? = nil,
        mouthColor: String? = nil,
        outlineColor: String? = nil,
        outlineWidth: Double = 0,
        shape: AiBotShape = .pebble,
        emotion: AiBotEmotion = .neutral,
        motion: AiBotMotion = .float,
        activity: AiBotActivity = .idle,
        size: Double = 36,
        showShadow: Bool = true
    ) {
        self.colors = colors
        self.faceColor = faceColor
        self.eyeColor = eyeColor
        self.mouthColor = mouthColor
        self.outlineColor = outlineColor
        self.outlineWidth = outlineWidth
        self.shape = shape
        self.emotion = emotion
        self.motion = motion
        self.activity = activity
        self.size = size
        self.showShadow = showShadow
    }

    public var body: some View {
        let resolvedEye = Color(botzkiHex: eyeColor ?? faceColor, fallback: .white)
        let resolvedMouth = Color(botzkiHex: mouthColor ?? faceColor, fallback: .white)
        let startColor = Color(botzkiHex: colors.0)
        let endColor = Color(botzkiHex: colors.1)

        ZStack {
            bodyShape
                .fill(
                    LinearGradient(
                        colors: [startColor, endColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    Group {
                        if let outlineColor, outlineWidth > 0 {
                            bodyShape.stroke(Color(botzkiHex: outlineColor), lineWidth: outlineWidth)
                        }
                    }
                )
                .shadow(color: showShadow ? endColor.opacity(0.32) : .clear, radius: size * 0.16, y: size * 0.08)

            // Face
            VStack(spacing: size * 0.08) {
                HStack(spacing: size * 0.16) {
                    eyeView(color: resolvedEye)
                    eyeView(color: resolvedEye)
                }
                mouthView(color: resolvedMouth)
            }
        }
        .frame(width: size, height: size)
        .offset(y: floatOffset)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_400_000_000)
                withAnimation(.easeInOut(duration: 0.12)) { isBlinking = true }
                try? await Task.sleep(nanoseconds: 140_000_000)
                withAnimation(.easeInOut(duration: 0.12)) { isBlinking = false }
            }
        }
        .onAppear {
            if motion == .float || motion == .bounce {
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                    floatOffset = motion == .bounce ? -size * 0.08 : -size * 0.04
                }
            }
        }
    }

    private var bodyShape: AnyShape {
        switch shape {
        case .circle:
            return AnyShape(Circle())
        case .squircle:
            return AnyShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        case .pebble, .flower, .blob:
            return AnyShape(RoundedRectangle(cornerRadius: size * 0.38, style: .continuous))
        }
    }

    @ViewBuilder
    private func eyeView(color: Color) -> some View {
        let eyeSize = size * 0.12
        if isBlinking || emotion == .sleepy {
            Capsule()
                .fill(color)
                .frame(width: eyeSize * 1.2, height: max(2, eyeSize * 0.28))
        } else if emotion == .love {
            Image(systemName: "heart.fill")
                .font(.system(size: eyeSize * 1.15))
                .foregroundColor(color)
        } else {
            Circle()
                .fill(color)
                .frame(width: eyeSize, height: emotion == .surprised || emotion == .wow ? eyeSize * 1.25 : eyeSize)
        }
    }

    @ViewBuilder
    private func mouthView(color: Color) -> some View {
        let w = size * 0.24
        switch emotion {
        case .sad:
            Capsule()
                .fill(color)
                .frame(width: w * 0.7, height: max(2, size * 0.06))
        case .surprised, .wow:
            Circle()
                .fill(color)
                .frame(width: size * 0.12, height: size * 0.12)
        case .thinking:
            Capsule()
                .fill(color)
                .frame(width: w * 0.65, height: max(2, size * 0.055))
        default:
            RoundedRectangle(cornerRadius: w / 2)
                .trim(from: 0.0, to: 0.5)
                .stroke(color, style: StrokeStyle(lineWidth: max(2, size * 0.06), lineCap: .round))
                .frame(width: w, height: size * 0.14)
        }
    }
}

public typealias AiBotAvatar = BotziAvatar

public struct BotzkiLogoOrAvatarView: View {
    public let source: String?
    public let size: Double
    public let colors: (String, String)
    public let shape: AiBotShape
    public let emotion: AiBotEmotion
    public let motion: AiBotMotion
    public let activity: AiBotActivity
    public let showShadow: Bool

    public init(
        source: String?,
        size: Double,
        colors: (String, String) = ("#66a6ff", "#0059d4"),
        shape: AiBotShape = .pebble,
        emotion: AiBotEmotion = .neutral,
        motion: AiBotMotion = .float,
        activity: AiBotActivity = .idle,
        showShadow: Bool = true
    ) {
        self.source = source
        self.size = size
        self.colors = colors
        self.shape = shape
        self.emotion = emotion
        self.motion = motion
        self.activity = activity
        self.showShadow = showShadow
    }

    public var body: some View {
        if let src = source?.trimmingCharacters(in: .whitespacesAndNewlines), !src.isEmpty {
            if let url = URL(string: src), src.hasPrefix("http://") || src.hasPrefix("https://") {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        fallbackAvatar
                    }
                }
                .frame(width: size, height: size)
                .clipShape(Circle())
                .shadow(color: showShadow ? .black.opacity(0.2) : .clear, radius: size * 0.14, y: size * 0.06)
            } else {
                Text(src)
                    .font(.system(size: size * 0.78))
                    .frame(width: size, height: size)
            }
        } else {
            fallbackAvatar
        }
    }

    private var fallbackAvatar: some View {
        BotziAvatar(
            colors: colors,
            shape: shape,
            emotion: emotion,
            motion: motion,
            activity: activity,
            size: size,
            showShadow: showShadow
        )
    }
}
