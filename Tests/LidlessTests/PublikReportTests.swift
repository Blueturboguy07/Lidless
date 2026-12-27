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
}
