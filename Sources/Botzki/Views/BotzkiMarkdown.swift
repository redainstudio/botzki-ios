import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public struct BotzkiMarkdown: View {
    public let content: String
    public let isUser: Bool
    public let primaryColor: String
    public let isDark: Bool

    public init(
        content: String,
        isUser: Bool = false,
        primaryColor: String = "#0ea5e9",
        isDark: Bool = false
    ) {
        self.content = content
        self.isUser = isUser
        self.primaryColor = primaryColor
        self.isDark = isDark
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(parseBlocks(content).enumerated()), id: \.offset) { _, block in
                switch block {
                case let .code(lang, code):
                    CodeBlockView(language: lang, code: code, isDark: isDark)
                case let .quote(text):
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(Color(botzkiHex: primaryColor))
                            .frame(width: 3)
                        inlineText(text)
                    }
                    .padding(.vertical, 2)
                case let .heading(level, text):
                    inlineText(text)
                        .font(.system(size: level == 1 ? 16 : (level == 2 ? 15 : 14), weight: .semibold))
                case let .bullet(text):
                    HStack(alignment: .top, spacing: 6) {
                        Text("•")
                        inlineText(text)
                    }
                case let .paragraph(text):
                    inlineText(text)
                }
            }
        }
        .font(.system(size: 13.5))
        .foregroundColor(isUser ? .white : (isDark ? Color(white: 0.93) : Color(white: 0.12)))
    }

    private func inlineText(_ raw: String) -> Text {
        if let attributed = try? AttributedString(
            markdown: raw,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(raw)
    }

    private enum Block {
        case paragraph(String)
        case heading(Int, String)
        case bullet(String)
        case quote(String)
        case code(String, String)
    }

    private func parseBlocks(_ text: String) -> [Block] {
        var blocks: [Block] = []
        let lines = text.components(separatedBy: "\n")
        var inCode = false
        var codeLang = ""
        var codeLines: [String] = []

        for line in lines {
            if line.trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                if inCode {
                    blocks.append(.code(codeLang, codeLines.joined(separator: "\n")))
                    inCode = false
                    codeLang = ""
                    codeLines = []
                } else {
                    inCode = true
                    codeLang = String(line.trimmingCharacters(in: .whitespaces).dropFirst(3))
                }
                continue
            }
            if inCode {
                codeLines.append(line)
                continue
            }
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            if trimmed.hasPrefix("### ") {
                blocks.append(.heading(3, String(trimmed.dropFirst(4))))
            } else if trimmed.hasPrefix("## ") {
                blocks.append(.heading(2, String(trimmed.dropFirst(3))))
            } else if trimmed.hasPrefix("# ") {
                blocks.append(.heading(1, String(trimmed.dropFirst(2))))
            } else if trimmed.hasPrefix("> ") {
                blocks.append(.quote(String(trimmed.dropFirst(2))))
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                blocks.append(.bullet(String(trimmed.dropFirst(2))))
            } else {
                blocks.append(.paragraph(line))
            }
        }
        if inCode && !codeLines.isEmpty {
            blocks.append(.code(codeLang, codeLines.joined(separator: "\n")))
        }
        return blocks
    }
}

private struct CodeBlockView: View {
    let language: String
    let code: String
    let isDark: Bool
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language.isEmpty ? "code" : language)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    #if canImport(UIKit)
                    UIPasteboard.general.string = code
                    #elseif canImport(AppKit)
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                    #endif
                    copied = true
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        copied = false
                    }
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isDark ? Color.black.opacity(0.35) : Color.black.opacity(0.06))

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(size: 12, design: .monospaced))
                    .padding(10)
            }
        }
        .background(isDark ? Color(white: 0.08) : Color(white: 0.96))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.25), lineWidth: 1)
        )
    }
}
