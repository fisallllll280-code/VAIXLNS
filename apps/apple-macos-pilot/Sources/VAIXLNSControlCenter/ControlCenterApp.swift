import SwiftUI
import VAIXLNSApplePilot

@main
struct VAIXLNSControlCenterApp: App {
    var body: some Scene {
        WindowGroup {
            ControlCenterView()
                .frame(minWidth: 980, minHeight: 680)
        }
        .windowStyle(.automatic)
    }
}

private enum ControlSection: String, CaseIterable, Identifiable {
    case overview
    case integrations
    case authority
    case evidence
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Overview"
        case .integrations: return "Integrations"
        case .authority: return "Authority & approvals"
        case .evidence: return "Evidence ledger"
        case .settings: return "Configuration"
        }
    }

    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .integrations: return "point.3.connected.trianglepath.dotted"
        case .authority: return "checkmark.shield"
        case .evidence: return "doc.text.magnifyingglass"
        case .settings: return "slider.horizontal.3"
        }
    }
}

private struct IntegrationRecord: Identifiable {
    let id: String
    let name: String
    let category: String
    let status: String
    let detail: String
    let symbol: String

    static let catalog: [IntegrationRecord] = [
        .init(
            id: "apple-intents",
            name: "Apple App Intents",
            category: "macOS system integration",
            status: "DEMO IMPLEMENTED",
            detail: "A fixed, read-only demo intent is present. Shortcuts execution has not been device-verified.",
            symbol: "apple.logo"
        ),
        .init(
            id: "foundation-models",
            name: "Apple Foundation Models",
            category: "On-device intelligence",
            status: "AVAILABILITY CHECK ONLY",
            detail: "The adapter checks model availability. Device inference and live VAIXLNS context are not verified.",
            symbol: "brain"
        ),
        .init(
            id: "vaixlns-runtime",
            name: "VAIXLNS Runtime",
            category: "Core orchestration",
            status: "NOT CONNECTED",
            detail: "No live runtime endpoint or authenticated service session is configured in this pilot.",
            symbol: "cpu"
        ),
        .init(
            id: "github",
            name: "GitHub",
            category: "Source and CI",
            status: "NOT CONNECTED",
            detail: "Repository status shown in this build is not fetched live. No repository write capability is exposed.",
            symbol: "chevron.left.forwardslash.chevron.right"
        ),
        .init(
            id: "cloud-services",
            name: "Cloud services",
            category: "Deployment and data",
            status: "NOT CONNECTED",
            detail: "Vercel, Supabase, and other external services require separately configured, scoped adapters.",
            symbol: "cloud"
        )
    ]
}

private struct ApprovalRequest: Identifiable {
    let id = UUID()
    let operation: String
    let scope: String
    let createdAt = Date()
}

struct ControlCenterView: View {
    @State private var selection: ControlSection? = .overview
    @State private var isRequestSheetPresented = false
    @State private var requestedOperation = ""
    @State private var requests: [ApprovalRequest] = []

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("VAIXLNS CONTROL") {
                    ForEach(ControlSection.allCases) { section in
                        Label(section.title, systemImage: section.symbol)
                            .tag(Optional(section))
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("VAIXLNS")
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("CONTROL PLANE")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("Local pilot · DEMO DATA")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
        } detail: {
            Group {
                switch selection ?? .overview {
                case .overview:
                    OverviewView(requestCount: requests.count, onRequest: beginRequest)
                case .integrations:
                    IntegrationsView(onRequest: beginRequest)
                case .authority:
                    AuthorityView(requests: requests, onRequest: beginRequest)
                case .evidence:
                    EvidenceView()
                case .settings:
                    ConfigurationView()
                }
            }
            .frame(minWidth: 680, minHeight: 560)
        }
        .sheet(isPresented: $isRequestSheetPresented) {
            ApprovalRequestSheet(operation: requestedOperation) { scope in
                requests.insert(
                    ApprovalRequest(operation: requestedOperation, scope: scope),
                    at: 0
                )
                isRequestSheetPresented = false
            }
        }
    }

    private func beginRequest(_ operation: String) {
        requestedOperation = operation
        isRequestSheetPresented = true
    }
}

private struct OverviewView: View {
    let requestCount: Int
    let onRequest: (String) -> Void

    private let columns = [
        GridItem(.adaptive(minimum: 230), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Operations overview")
                            .font(.largeTitle.bold())
                        Text("One control surface for runtime, integrations, authority, and proof.")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("PILOT · NOT LIVE")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(.orange.opacity(0.14), in: Capsule())
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    MetricCard(
                        title: "Runtime",
                        value: "Not connected",
                        detail: "No live VAIXLNS session",
                        symbol: "cpu",
                        tint: .orange
                    )
                    MetricCard(
                        title: "Apple system pathway",
                        value: "Demo intent",
                        detail: "Device verification pending",
                        symbol: "apple.logo",
                        tint: .blue
                    )
                    MetricCard(
                        title: "Model adapter",
                        value: "Availability only",
                        detail: "No inference evidence yet",
                        symbol: "brain",
                        tint: .purple
                    )
                    MetricCard(
                        title: "Approval requests",
                        value: "\(requestCount)",
                        detail: "Current app session only",
                        symbol: "checkmark.shield",
                        tint: .green
                    )
                }

                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Operational boundary", systemImage: "lock.shield")
                            .font(.headline)
                        Text("This interface is a native SwiftUI control-center shell. It currently uses a deterministic demo fixture and does not connect to production services.")
                        Text("Requests created here are kept in memory for this app session only. They are not sent to a server and do not grant permissions or execute operations.")
                            .foregroundStyle(.secondary)
                        HStack {
                            Button("Review integrations") {
                                onRequest("Review and configure an integration")
                            }
                            .buttonStyle(.borderedProminent)
                            Button("Request runtime connection") {
                                onRequest("Connect to VAIXLNS Runtime")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    Text("System status")
                }

                Text("A status becomes verified only after a live source, scoped authorization, and reproducible evidence are connected.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(28)
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let detail: String
    let symbol: String
    let tint: Color

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(tint)
                Text(value)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
        } label: {
            Text(title)
        }
    }
}

private struct IntegrationsView: View {
    let onRequest: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                pageHeader(
                    "Integrations",
                    subtitle: "Adapters are listed separately from live connection state."
                )

                ForEach(IntegrationRecord.catalog) { integration in
                    GroupBox {
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: integration.symbol)
                                .font(.title2)
                                .frame(width: 34)
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(integration.name).font(.headline)
                                    Spacer()
                                    Text(integration.status)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.secondary)
                                }
                                Text(integration.category)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(integration.detail)
                                    .font(.callout)
                            }
                            Button("Request setup") {
                                onRequest("Configure \(integration.name)")
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(28)
        }
    }
}

private struct AuthorityView: View {
    let requests: [ApprovalRequest]
    let onRequest: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                pageHeader(
                    "Authority & approvals",
                    subtitle: "The interface separates a request from authorization and execution."
                )

                GroupBox("Authority policy") {
                    VStack(alignment: .leading, spacing: 10) {
                        policyRow("Read-only status", "Demo fixture only")
                        policyRow("External service access", "Not configured")
                        policyRow("Repository writes", "Not exposed")
                        policyRow("Deployment and publication", "Requires separate approval")
                        policyRow("Credential handling", "No credentials stored by this pilot")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack {
                    Text("Session requests")
                        .font(.title2.bold())
                    Spacer()
                    Button("New request") {
                        onRequest("New scoped operation")
                    }
                    .buttonStyle(.borderedProminent)
                }

                if requests.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("No requests in this session", systemImage: "tray")
                            .font(.headline)
                        Text("A request can be recorded here, but it does not authorize or execute an operation.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 18)
                } else {
                    ForEach(requests) { request in
                        GroupBox {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(request.operation).font(.headline)
                                Text(request.scope).foregroundStyle(.secondary)
                                Text("PENDING · SESSION ONLY · \(request.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .padding(28)
        }
    }
}

private struct EvidenceView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                pageHeader(
                    "Evidence ledger",
                    subtitle: "Evidence is not inferred from interface state or model output."
                )

                GroupBox("Current source snapshot") {
                    VStack(alignment: .leading, spacing: 9) {
                        evidenceRow("Project", ProjectStatus.demo.project)
                        evidenceRow("Lifecycle", ProjectStatus.demo.lifecycle)
                        evidenceRow("Evidence state", ProjectStatus.demo.evidenceState)
                        evidenceRow("Source", ProjectStatus.demo.source)
                        evidenceRow("Access mode", "READ ONLY")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Label("No live runtime evidence is connected.", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                Text("This view intentionally does not create proof records, promote candidates, or mark any integration as canonical.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(28)
        }
    }
}

private struct ConfigurationView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                pageHeader(
                    "Configuration",
                    subtitle: "Environment and service configuration for the macOS pilot."
                )
                GroupBox("Connection state") {
                    VStack(alignment: .leading, spacing: 12) {
                        policyRow("Runtime endpoint", "Not configured")
                        policyRow("Authentication provider", "Not configured")
                        policyRow("Evidence store", "Not connected")
                        policyRow("Secrets store", "Not configured")
                        policyRow("Deployment target", "Not configured")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("No API keys, tokens, passwords, or private credentials belong in this application’s source code or demo configuration.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(28)
        }
    }
}

private struct ApprovalRequestSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var scope = ""
    let operation: String
    let onSubmit: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Create an approval request")
                .font(.title2.bold())
            Text(operation)
                .font(.headline)
            Text("Describe the exact scope and intended outcome. Recording this request does not grant access or run the operation.")
                .foregroundStyle(.secondary)
            TextEditor(text: $scope)
                .frame(minHeight: 110)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                Button("Record request") {
                    onSubmit(scope.trimmingCharacters(in: .whitespacesAndNewlines))
                }
                .buttonStyle(.borderedProminent)
                .disabled(scope.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
}

private func pageHeader(_ title: String, subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 7) {
        Text(title).font(.largeTitle.bold())
        Text(subtitle).foregroundStyle(.secondary)
    }
}

private func policyRow(_ label: String, _ value: String) -> some View {
    HStack(alignment: .firstTextBaseline) {
        Text(label).foregroundStyle(.secondary)
        Spacer()
        Text(value).fontWeight(.medium).multilineTextAlignment(.trailing)
    }
}

private func evidenceRow(_ label: String, _ value: String) -> some View {
    HStack(alignment: .firstTextBaseline) {
        Text(label).foregroundStyle(.secondary)
        Spacer()
        Text(value).font(.system(.body, design: .monospaced))
            .multilineTextAlignment(.trailing)
    }
}
