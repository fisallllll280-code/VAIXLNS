import SwiftUI
import AppKit

private struct RepositoryTaskRoutingCatalog: Decodable {
    let repositories: [RepositoryTaskRoute]
    let tasks: [RepositoryTaskDefinition]
}

private struct RepositoryTaskDefinition: Decodable, Identifiable {
    let taskId: String
    let name: String
    let description: String
    let agentIds: [String]
    let repositoryTargets: [String]
    let mode: String
    let output: String
    let executionWorkflow: RepositoryTaskExecutionWorkflow?

    var id: String { taskId }

    enum CodingKeys: String, CodingKey {
        case taskId = "task_id"
        case name
        case description
        case agentIds = "agent_ids"
        case repositoryTargets = "repository_targets"
        case mode
        case output
        case executionWorkflow = "execution_workflow"
    }
}

private struct RepositoryTaskExecutionWorkflow: Decodable {
    let repository: String
    let workflowFile: String
    let ref: String
    let dispatchEnabled: Bool
    let requiresMergedWorkflow: Bool
    let requiredPermission: String
    let executionManifest: String
    let note: String

    enum CodingKeys: String, CodingKey {
        case repository
        case workflowFile = "workflow_file"
        case ref
        case dispatchEnabled = "dispatch_enabled"
        case requiresMergedWorkflow = "requires_merged_workflow"
        case requiredPermission = "required_permission"
        case executionManifest = "execution_manifest"
        case note
    }
}

private struct RepositoryTaskRoute: Decodable, Identifiable {
    let repository: String
    let system: String
    let role: String
    let ref: String
    let pinnedSha: String
    let identityState: String
    let activationState: String
    let ci: RepositoryTaskCI

    var id: String { repository }

    enum CodingKeys: String, CodingKey {
        case repository
        case system
        case role
        case ref
        case pinnedSha = "pinned_sha"
        case identityState = "identity_state"
        case activationState = "activation_state"
        case ci
    }
}

private struct RepositoryTaskCI: Decodable {
    let workflowFile: String
    let workflowDispatch: Bool
    let latestEvidence: RepositoryTaskEvidence

    enum CodingKeys: String, CodingKey {
        case workflowFile = "workflow_file"
        case workflowDispatch = "workflow_dispatch"
        case latestEvidence = "latest_evidence"
    }
}

private struct RepositoryTaskEvidence: Decodable {
    let sha: String
    let runId: Int
    let workflow: String
    let conclusion: String

    enum CodingKeys: String, CodingKey {
        case sha
        case runId = "run_id"
        case workflow
        case conclusion
    }
}

struct RepositoryTaskRoutingView: View {
    @State private var catalog: RepositoryTaskRoutingCatalog?
    @State private var selectedTaskID: String?
    @State private var loadError: String?

    private var selectedTask: RepositoryTaskDefinition? {
        guard let catalog else { return nil }
        return catalog.tasks.first { $0.taskId == selectedTaskID } ?? catalog.tasks.first
    }

    var body: some View {
        Group {
            if let catalog {
                HStack(spacing: 0) {
                    List(selection: $selectedTaskID) {
                        Section("REGISTERED TASKS") {
                            ForEach(catalog.tasks) { task in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.name)
                                        .font(.headline)
                                    Text(task.taskId)
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 5)
                                .tag(Optional(task.taskId))
                            }
                        }
                    }
                    .listStyle(.sidebar)
                    .frame(minWidth: 250, idealWidth: 285, maxWidth: 330)

                    Divider()

                    if let task = selectedTask {
                        taskDetail(task, catalog: catalog)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("No task routes", systemImage: "arrow.triangle.branch")
                                .font(.headline)
                            Text("The routing catalog contains no task definitions.")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            } else if let loadError {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Routing catalog unavailable", systemImage: "exclamationmark.triangle")
                        .font(.headline)
                    Text(loadError)
                        .foregroundStyle(.secondary)
                }
                .padding(28)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView("Loading repository routes…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear(perform: loadCatalog)
    }

    private func taskDetail(
        _ task: RepositoryTaskDefinition,
        catalog: RepositoryTaskRoutingCatalog
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Task routing")
                        .font(.largeTitle.bold())
                    Text(task.name)
                        .font(.title2.weight(.semibold))
                    Text(task.description)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    statusPill(task.mode)
                    statusPill("\(task.agentIds.count) assigned agent roles")
                }

                GroupBox("Agent assignment") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.agentIds.joined(separator: "  ·  "))
                            .font(.body.monospaced())
                        Text("Agent definitions are reused from registry/agent_registry.v1.json.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("Repository execution route") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(task.repositoryTargets, id: \.self) { name in
                            if let route = catalog.repositories.first(where: { $0.repository == name }) {
                                repositoryRow(route)
                                if name != task.repositoryTargets.last {
                                    Divider()
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let execution = task.executionWorkflow {
                    GroupBox("Aggregated execution workflow") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(execution.repository)
                                .font(.headline)
                            Text(execution.workflowFile)
                                .font(.caption.monospaced())
                            Text("Ref: \(execution.ref) · Dispatch: \(execution.dispatchEnabled ? "enabled" : "disabled")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Requires merged workflow: \(execution.requiresMergedWorkflow ? "yes" : "no") · Permission: \(execution.requiredPermission)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(execution.note)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Link(
                                "Open federated verification workflow",
                                destination: URL(string: "https://github.com/fisallllll280-code/VAIXLNS/actions/workflows/federated-repository-execution.yml")!
                            )
                            .font(.callout.weight(.medium))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                GroupBox("Expected output") {
                    Text(task.output)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("One-command operation")
                        .font(.headline)
                    Text("Planning is read-only. CI dispatch requires GitHub CLI authentication, explicit confirmation, and an unchanged pinned source revision.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack {
                        Button("Copy plan command") {
                            copyCommand(".\\scripts\\vaixlns-task.ps1 -Action Plan -TaskId \(task.taskId)")
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Copy CI dispatch command") {
                            copyCommand(".\\scripts\\vaixlns-task.ps1 -Action Dispatch -TaskId \(task.taskId) -ConfirmExecution")
                        }
                        .buttonStyle(.bordered)
                        .disabled(!task.repositoryTargets.contains { name in
                            catalog.repositories.first(where: { $0.repository == name })?.ci.workflowDispatch == true
                        })
                    }
                }
            }
            .padding(26)
            .frame(maxWidth: 900, alignment: .leading)
        }
    }

    private func repositoryRow(_ route: RepositoryTaskRoute) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(route.repository)
                    .font(.headline)
                Spacer()
                statusPill(route.activationState)
            }
            Text(route.role)
                .font(.callout)
            Text("Identity: \(route.identityState) · Ref: \(route.ref) · CI: \(route.ci.latestEvidence.conclusion.uppercased())")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Source: \(route.pinnedSha.prefix(12)) · Last evidence run: #\(route.ci.latestEvidence.runId)")
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
            Text(route.ci.workflowDispatch ? "Manual CI dispatch supported" : "CI runs on push / pull request")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 3)
    }

    private func statusPill(_ value: String) -> some View {
        Text(value.replacingOccurrences(of: "_", with: " "))
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(.quaternary, in: Capsule())
    }

    private func copyCommand(_ value: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
    }

    private func loadCatalog() {
        guard catalog == nil else { return }

        let bundled = Bundle.module.url(
            forResource: "repository-task-routing.v1",
            withExtension: "json"
        )
        let local = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("registry/repository-task-routing.v1.json")

        guard let url = bundled ?? (FileManager.default.fileExists(atPath: local.path) ? local : nil) else {
            loadError = "The routing catalog was not found in the app bundle or repository root."
            return
        }

        do {
            let data = try Data(contentsOf: url)
            catalog = try JSONDecoder().decode(RepositoryTaskRoutingCatalog.self, from: data)
            selectedTaskID = catalog?.tasks.first?.taskId
        } catch {
            loadError = "Could not decode the repository routing catalog: \(error.localizedDescription)"
        }
    }
}
