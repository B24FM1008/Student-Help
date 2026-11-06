import Foundation
import Combine

@MainActor
final class AppModel: ObservableObject {
    @Published var selection = 0
    @Published var session: Session?
    @Published var username = ""
    @Published var password = ""
    @Published var isLoggingIn = false
    @Published var loginError: String?
    private let api = APIClient()
    private var generation = UUID()

    func login() async {
        guard !isLoggingIn else { return }
        isLoggingIn = true
        loginError = nil
        defer { isLoggingIn = false }
        do {
            session = try await api.login(username: username.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
            generation = UUID()
            password = ""
        } catch { loginError = error.localizedDescription }
    }

    func logout() {
        generation = UUID()
        session = nil
        password = ""
    }

    func load(_ endpoint: Endpoint) async throws -> [ResultRow] {
        if endpoint.requiresLogin && session == nil {
            throw APIError(status: 401, message: "Эхлээд нэвтэрнэ үү.")
        }
        let requestGeneration = generation
        do {
            let rows = try await api.load(endpoint, token: endpoint.requiresLogin ? session?.accessToken : nil)
            try Task.checkCancellation()
            guard !endpoint.requiresLogin || generation == requestGeneration else { throw CancellationError() }
            return rows
        } catch let error as APIError where error.status == 401 && endpoint.requiresLogin {
            guard let current = session, requestGeneration == generation else { throw error }
            do {
                let renewed = try await api.refresh(current.refreshToken)
                guard requestGeneration == generation else { throw CancellationError() }
                session = Session(accessToken: renewed.accessToken, refreshToken: renewed.refreshToken, firstName: current.firstName)
                let rows = try await api.load(endpoint, token: renewed.accessToken)
                try Task.checkCancellation()
                guard requestGeneration == generation else { throw CancellationError() }
                return rows
            } catch {
                if requestGeneration == generation { logout() }
                throw error
            }
        }
    }
}

@MainActor final class ResourceState: ObservableObject {
    @Published var rows: [ResultRow] = []
    @Published var loading = false
    @Published var error: String?
}
