#if canImport(FoundationModels)
import Foundation
import FoundationModels

/// A narrowly scoped adapter for Apple’s on-device Foundation Model.
/// It can describe the fixed demo snapshot; it has no tools, network access,
/// repository access, or authority to execute VAIXLNS operations.
@available(macOS 26.0, *)
public struct AppleFoundationModelsAdapter {
    public enum AdapterError: Error, Equatable {
        case modelUnavailable
    }

    public init() {}

    public var isAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    /// Generates descriptive text from the fixed demo fixture only.
    /// The model output is advisory and must never be treated as proof,
    /// policy, an authorization decision, or an executable instruction.
    public func describeDemoStatus() async throws -> String {
        let model = SystemLanguageModel.default
        guard model.isAvailable else {
            throw AdapterError.modelUnavailable
        }

        let status = ProjectStatus.demo
        let session = LanguageModelSession(
            instructions: """
            You are a concise status explainer. Describe only the supplied             status fields. Do not infer operational health, claim verification,             invent facts, or recommend/perform actions. Clearly preserve the             DEMO and no-live-evidence limitations.
            """
        )

        let prompt = """
        Explain this demo snapshot in at most two short sentences:
        project=\(status.project)
        lifecycle=\(status.lifecycle)
        evidence=\(status.evidenceState)
        source=\(status.source)
        """
        let response = try await session.respond(to: prompt)
        return response.content
    }
}
#else
/// Build-time fallback for toolchains that don't include FoundationModels.
public struct AppleFoundationModelsAdapter {
    public init() {}
    public var isAvailable: Bool { false }
}
#endif
