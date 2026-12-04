# `Botzki` (`botzki-ios`)

Official **Swift / SwiftUI** SDK (iOS 16+ & macOS 13+) for Botzki AI agents, floating widgets, SSE streaming chat, live human handoff, WebRTC voice calls, interactive micro-widgets, and Ghost Co-Browsing — with full feature and default parity with `@botzki/react`.

## Installation (Swift Package Manager)

Add `Botzki` in Xcode (`File > Add Package Dependencies...`) or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/redainstudio/botzki-ios.git", from: "0.1.0")
]
```

## Quickstart (SwiftUI)

```swift
import SwiftUI
import Botzki

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            BotzkiProvider(
                botId: "YOUR_BOT_ID",
                publishableKey: "botz_pk_live_...",
                user: BotzkiUser(
                    userId: "usr_12345",
                    name: "Elena Rostova",
                    email: "elena@example.com",
                    plan: "Pro"
                )
            ) {
                BotzkiWidget(
                    title: "ApexGear Support",
                    subtitle: "AI + Live Specialists",
                    theme: .auto,
                    headerShape: .wave,
                    enableHumanHandoff: true,
                    starterQuestions: [
                        "Calculate pricing for 25 seats",
                        "Book a call with your team"
                    ]
                ) {
                    Text("My iOS App")
                }
            }
        }
    }
}
```
