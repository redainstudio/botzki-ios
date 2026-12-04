import SwiftUI

public struct CoBrowseLaserPointer: View {
    @ObservedObject public var coBrowse: BotzkiCoBrowseController

    public init(coBrowse: BotzkiCoBrowseController) {
        self.coBrowse = coBrowse
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                if let highlight = coBrowse.highlight {
                    let x = geo.size.width * (highlight.xPercent / 100.0)
                    let y = geo.size.height * (highlight.yPercent / 100.0)
                    VStack(spacing: 4) {
                        Text(highlight.label ?? "Support Specialist highlighted this")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.purple)
                            .clipShape(Capsule())
                        Circle()
                            .stroke(Color.purple, lineWidth: 2.5)
                            .background(Circle().fill(Color.purple.opacity(0.2)))
                            .frame(width: 44, height: 44)
                    }
                    .position(x: x, y: y)
                }

                if let pointer = coBrowse.pointer, pointer.visible {
                    let x = geo.size.width * (pointer.xPercent / 100.0)
                    let y = geo.size.height * (pointer.yPercent / 100.0)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 10, height: 10)
                            .shadow(color: .red.opacity(0.7), radius: 5)
                        if let label = pointer.label, !label.isEmpty {
                            Text(label)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.black.opacity(0.8))
                                .clipShape(Capsule())
                        }
                    }
                    .position(x: x, y: y)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
