import Sparkle
import XCTest

/// The bug report page (Sources/Lidless/PublikReport.swift). Nothing here touches the network.
@MainActor final class PublikReportTests: XCTestCase {

    /// The widest window of Lidless is 460 wide, so the page is a window of its own, never a sheet,
    /// and the app can close its menu bar panel first.
    func testThePageOpensInItsOwnWindowAndTellsTheAppFirst() {
        _ = NSApplication.shared
        var told = 0
        PublikReport.willPresent = { told += 1 }
        defer {
            PublikReport.close()
            PublikReport.willPresent = {}
        }
        PublikReport.present()
        let page = NSApp.windows.first { $0.title == "Report a Bug" && $0.isVisible }
        XCTAssertEqual(told, 1)
        XCTAssertNotNil(page)
        XCTAssertNil(page?.sheetParent)
        XCTAssertEqual(PublikReport.appSlug, Publik.appSlug)
    }

    /// "Found a bug? Have an idea?" is a card of its own over the menu bar panel. Escape closes it, and it does not come again.
    func testTheFeedbackStepShowsOneTime() async throws {
        _ = NSApplication.shared
        let key = "publik-feedback-step"
        UserDefaults.standard.removeObject(forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        func card() -> NSWindow? { NSApp.windows.first { $0.title == "Found a bug? Have an idea?" && $0.isVisible } }

        PublikReport.showStepOnce(in: nil)
        for _ in 0..<50 where card() == nil { try await Task.sleep(nanoseconds: 100_000_000) }
        let step = try XCTUnwrap(card())
        XCTAssertEqual(step.frame.width, 440)
        XCTAssertNil(step.sheetParent)
        func escape(at time: TimeInterval) throws {
            step.sendEvent(try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: time, windowNumber: step.windowNumber,
                                                          context: nil, characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53)))
        }
        try escape(at: 0) // a key from before the card is for the app
        XCTAssertNotNil(card())
        try escape(at: ProcessInfo.processInfo.systemUptime + 1)
        XCTAssertNil(card())
        XCTAssertTrue(UserDefaults.standard.bool(forKey: key))

        PublikReport.showStepOnce(in: nil)
        try await Task.sleep(nanoseconds: 1_500_000_000)
        XCTAssertNil(card())
    }

    /// The card waits while a window of the updater is open.
    func testTheFeedbackStepWaitsForTheUpdateWindow() async throws {
        _ = NSApplication.shared
        let key = "publik-feedback-step"
        UserDefaults.standard.removeObject(forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        func card() -> NSWindow? { NSApp.windows.first { $0.title == "Found a bug? Have an idea?" && $0.isVisible } }

        let updater = SPUStandardUserDriver(hostBundle: .main, delegate: nil)
        updater.showUserInitiatedUpdateCheck {} // "Checking for updates…"
        PublikReport.showStepOnce(in: nil)
        try await Task.sleep(nanoseconds: 4_000_000_000)
        XCTAssertNil(card())
        updater.dismissUpdateInstallation()
        for _ in 0..<50 where card() == nil { try await Task.sleep(nanoseconds: 100_000_000) }
        try XCTUnwrap(card()).sendEvent(try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + 1,
                                                                      windowNumber: 0, context: nil, characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53)))
        XCTAssertNil(card())
    }
}
