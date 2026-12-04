import XCTest
@testable import Botzki

final class BotzkiTests: XCTestCase {
    func testPublishableKeyGuardBlocksSecretKeys() {
        XCTAssertThrowsError(try assertPublishableKey("botz_sk_live_secret123")) { error in
            XCTAssertTrue(error is BotzkiSecurityError)
        }
        XCTAssertThrowsError(try assertPublishableKey("  ")) { error in
            XCTAssertTrue(error is BotzkiSecurityError)
        }
        XCTAssertNoThrow(try assertPublishableKey("botz_pk_live_abc123"))
    }

    func testClientInitBlocksSecretKey() {
        XCTAssertThrowsError(
            try BotzkiClient(botId: "bot_1", publishableKey: "botz_sk_test_123")
        )
    }

    func testSentimentAnalysisDetectsFrustratedAndDelighted() {
        let frustrated = analyzeVisitorSentiment("This is broken and not working! Very angry")
        XCTAssertEqual(frustrated.sentiment, .frustrated)
        XCTAssertLessThan(frustrated.score, 0)

        let delighted = analyzeVisitorSentiment("Awesome, thank you so much! Love it")
        XCTAssertEqual(delighted.sentiment, .delighted)
        XCTAssertGreaterThan(delighted.score, 0.5)
    }

    func testSnakeCaseMicroWidgetAndActionDecoding() throws {
        let json = """
        {
          "type": "calculator",
          "title": "Team Pricing",
          "base_price": 49,
          "unit_name": "seats",
          "unit_price": 15,
          "min_units": 1,
          "max_units": 50,
          "default_units": 5,
          "cta_label": "Start Trial",
          "cta_url": "https://botzki.com"
        }
        """.data(using: .utf8)!

        let widget = try JSONDecoder().decode(BotzkiMicroWidget.self, from: json)
        XCTAssertEqual(widget.type, "calculator")
        XCTAssertEqual(widget.basePrice, 49)
        XCTAssertEqual(widget.unitPrice, 15)
        XCTAssertEqual(widget.defaultUnits, 5)
        XCTAssertEqual(widget.ctaLabel, "Start Trial")

        let actionJson = """
        {
          "action_name": "issue_refund",
          "display_name": "Issue Refund",
          "requires_confirmation": true,
          "token": "tok_123"
        }
        """.data(using: .utf8)!
        let action = try JSONDecoder().decode(ProposedBotAction.self, from: actionJson)
        XCTAssertEqual(action.actionName, "issue_refund")
        XCTAssertEqual(action.displayName, "Issue Refund")
        XCTAssertTrue(action.requiresConfirmation)
        XCTAssertEqual(action.token, "tok_123")
    }

    func testAttachmentValidation() {
        let tooBig = BotzkiChatController.validateAttachment(
            fileName: "video.mp4",
            byteCount: 30 * 1024 * 1024,
            maxFileSizeMb: 25
        )
        XCTAssertEqual(tooBig?.kind, .size)

        let badExt = BotzkiChatController.validateAttachment(
            fileName: "script.exe",
            byteCount: 1024,
            allowedExtensions: ["png", "jpg", "pdf"]
        )
        XCTAssertEqual(badExt?.kind, .type)

        let valid = BotzkiChatController.validateAttachment(
            fileName: "receipt.pdf",
            byteCount: 1024,
            allowedExtensions: ["png", "jpg", "pdf"]
        )
        XCTAssertNil(valid)
    }

    @MainActor
    func testSessionStoragePersistenceAndArchiving() {
        let storage = BotzkiSessionStorage()
        let prefix = "test_botzki_\(UUID().uuidString)"
        let msg = BotzkiMessage(role: "user", content: "Hello Botzki")
        let data = StoredSessionData(sessionId: "sess_1", messages: [msg])

        storage.saveStoredActiveSession(persistence: .local, prefix: prefix, session: data)
        let loaded = storage.loadStoredSession(persistence: .local, prefix: prefix, ttlHours: 24)
        XCTAssertEqual(loaded?.sessionId, "sess_1")
        XCTAssertEqual(loaded?.messages.count, 1)

        storage.clearStoredActiveSession(persistence: .local, prefix: prefix)
        XCTAssertNil(storage.loadStoredSession(persistence: .local, prefix: prefix, ttlHours: 24))
    }
}
