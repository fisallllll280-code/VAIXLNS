import AppIntents
import Foundation

/// A deliberately small, non-sensitive status snapshot.
/// The pilot uses a deterministic fixture; it does not connect to VAIXLNS services.
public struct ProjectStatus: Equatable, Sendable {
    public let project: String
    public let lifecycle: String
    public let evidenceState: String
    public let source: String

    public init(
        project: String,
        lifecycle: String,
        evidenceState: String,
        source: String
    ) {
        self.project = project
        self.lifecycle = lifecycle
        self.evidenceState = evidenceState
        self.source = source
    }

    public static let demo = ProjectStatus(
        project: "VAIXLNS",
        lifecycle: "RESEARCH_CANDIDATE",
        evidenceState: "NO_LIVE_RUNTIME_EVIDENCE",
        source: "DEMO_FIXTURE"
    )

    public var summary: String {
        """
        VAIXLNS project status (DEMO)
        Project: \(project)
        Lifecycle: \(lifecycle)
        Evidence: \(evidenceState)
        Source: \(source)
        Read-only: true
        """
    }
}

/// Exposes one fixed, read-only status response to Shortcuts and supported
/// macOS system experiences. It intentionally has no parameters and no
/// access to shell commands, repository writes, network calls, or secrets.
@available(macOS 13.0, *)
public struct GetVAIXLNSProjectStatusIntent: AppIntent {
    public static var title: LocalizedStringResource = "Get VAIXLNS Demo Status"
    public static var description = IntentDescription(
        "Returns a fixed, non-sensitive VAIXLNS demo status. This action is read-only."
    )

    public init() {}

    public func perform() async throws -> some IntentResult & ReturnsValue<String> {
        .result(value: ProjectStatus.demo.summary)
    }
}
