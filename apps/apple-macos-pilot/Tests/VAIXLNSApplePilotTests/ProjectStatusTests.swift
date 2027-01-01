import XCTest
@testable import VAIXLNSApplePilot

final class ProjectStatusTests: XCTestCase {
    func testDemoFixtureIsStableAndExplicitlyMarked() {
        let status = ProjectStatus.demo

        XCTAssertEqual(status.project, "VAIXLNS")
        XCTAssertEqual(status.lifecycle, "RESEARCH_CANDIDATE")
        XCTAssertEqual(status.evidenceState, "NO_LIVE_RUNTIME_EVIDENCE")
        XCTAssertEqual(status.source, "DEMO_FIXTURE")
        XCTAssertTrue(status.summary.contains("(DEMO)"))
    }

    func testSummaryDeclaresReadOnlyBehavior() {
        XCTAssertTrue(ProjectStatus.demo.summary.contains("Read-only: true"))
    }

    func testFixtureDoesNotClaimLiveIntegration() {
        let summary = ProjectStatus.demo.summary

        XCTAssertFalse(summary.contains("LIVE_VERIFIED"))
        XCTAssertFalse(summary.contains("CONNECTED"))
        XCTAssertTrue(summary.contains("NO_LIVE_RUNTIME_EVIDENCE"))
    }
}
