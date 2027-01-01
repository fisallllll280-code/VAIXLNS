import XCTest
@testable import VAIXLNSApplePilot

#if canImport(FoundationModels)
@available(macOS 26.0, *)
final class AppleFoundationModelsAdapterTests: XCTestCase {
    func testAdapterAvailabilityCanBeQueriedWithoutAssumingEligibility() {
        let adapter = AppleFoundationModelsAdapter()

        // CI hosts may not be eligible for Apple Intelligence. The contract
        // is that availability is observable without forcing an inference call.
        _ = adapter.isAvailable
    }
}
#else
final class AppleFoundationModelsAdapterFallbackTests: XCTestCase {
    func testUnsupportedSDKReportsAdapterUnavailable() {
        let adapter = AppleFoundationModelsAdapter()
        XCTAssertFalse(adapter.isAvailable)
    }
}
#endif
