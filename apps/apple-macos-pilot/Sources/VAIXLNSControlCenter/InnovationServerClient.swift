import Foundation
import Combine

struct LocalServerHealth: Decodable {
    let service: String
    let status: String
    let queueBackend: String
    let actions: [String]
    let externalEffects: String

    enum CodingKeys: String, CodingKey {
        case service
        case status
        case queueBackend = "queue_backend"
        case actions
        case externalEffects = "external_effects"
    }
}

struct LocalJobSummary: Decodable, Identifiable {
    let jobId: String
    let action: String
    let state: String
    let payloadDigest: String
    let createdAt: Double
    let updatedAt: Double
    let errorCode: String?
    let truthBoundary: String?

    var id: String { jobId }

    enum CodingKeys: String, CodingKey {
        case jobId = "job_id"
        case action
        case state
        case payloadDigest = "payload_digest"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case errorCode = "error_code"
        case truthBoundary = "truth_boundary"
    }
}

private struct LocalJobsEnvelope: Decodable {
    let jobs: [LocalJobSummary]
}

/// Read-only client for the existing loopback-only VAIXLNS innovation server.
/// It intentionally exposes GET operations only; it cannot submit or mutate jobs.
@MainActor
final class InnovationServerClient: ObservableObject {
    @Published private(set) var health: LocalServerHealth?
    @Published private(set) var jobs: [LocalJobSummary] = []
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var connectionMessage = "Not checked"

    private let baseURL = URL(string: "http://127.0.0.1:8765")!
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    var isConnected: Bool {
        health?.status == "OK"
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let healthData = try await get(path: "/health")
            let decodedHealth = try JSONDecoder().decode(LocalServerHealth.self, from: healthData)
            guard decodedHealth.status == "OK" else {
                throw URLError(.cannotParseResponse)
            }
            health = decodedHealth

            let jobsData = try await get(path: "/v1/jobs")
            let decodedJobs = try JSONDecoder().decode(LocalJobsEnvelope.self, from: jobsData)
            jobs = decodedJobs.jobs
            lastUpdated = Date()
            connectionMessage = "Connected to local loopback service"
        } catch {
            health = nil
            jobs = []
            connectionMessage = "Unavailable: \(error.localizedDescription)"
        }
    }

    private func get(path: String) async throws -> Data {
        let url = baseURL.appendingPathComponent(path.trimmingCharacters(in: CharacterSet(charactersIn: "/")))
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 4

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(http.statusCode) else {
            throw URLError(.init(rawValue: http.statusCode))
        }
        return data
    }
}
