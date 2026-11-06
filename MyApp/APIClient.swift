import Foundation

struct Endpoint: Identifiable, Hashable {
    let title: String
    let symbol: String
    let path: String
    let requiresLogin: Bool
    var id: String { path }
    static let publicRoutes = [
        Endpoint(title: "Бүтээгдэхүүн", symbol: "bag", path: "products?limit=12", requiresLogin: false),
        Endpoint(title: "Хоолны жор", symbol: "fork.knife", path: "recipes?limit=12", requiresLogin: false)
    ]
    static let privateRoutes = [
        Endpoint(title: "Миний мэдээлэл", symbol: "person.crop.circle", path: "auth/me", requiresLogin: true),
        Endpoint(title: "Бүтээгдэхүүн", symbol: "bag", path: "auth/products?limit=12", requiresLogin: true),
        Endpoint(title: "Нийтлэл", symbol: "text.bubble", path: "auth/posts?limit=12", requiresLogin: true),
        Endpoint(title: "Хийх ажлууд", symbol: "checklist", path: "auth/todos?limit=12", requiresLogin: true),
        Endpoint(title: "Сагс", symbol: "cart", path: "auth/carts?limit=12", requiresLogin: true),
        Endpoint(title: "Хоолны жор", symbol: "fork.knife", path: "auth/recipes?limit=12", requiresLogin: true)
    ]
}

struct Session: Decodable {
    let accessToken: String
    let refreshToken: String
    var firstName: String?
}

struct APIError: LocalizedError {
    let status: Int
    let message: String
    var errorDescription: String? { message }
}

struct ResultRow: Identifiable {
    let id: String
    let title: String
    let detail: String
}

struct APIClient {
    let baseURL = URL(string: "https://dummyjson.com/")!

    func request(_ path: String, token: String? = nil, body: [String: String]? = nil) async throws -> Data {
        var request = URLRequest(url: URL(string: path, relativeTo: baseURL)!)
        request.timeoutInterval = 25
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw APIError(status: 0, message: "Серверийн хариу буруу байна.")
        }
        guard (200..<300).contains(response.statusCode) else {
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            throw APIError(status: response.statusCode, message: json?["message"] as? String ?? "HTTP \(response.statusCode)")
        }
        return data
    }

    func login(username: String, password: String) async throws -> Session {
        let data = try await request("auth/login", body: ["username": username, "password": password])
        return try JSONDecoder().decode(Session.self, from: data)
    }

    func refresh(_ token: String) async throws -> Session {
        let data = try await request("auth/refresh", body: ["refreshToken": token])
        return try JSONDecoder().decode(Session.self, from: data)
    }

    func rows(from data: Data) throws -> [ResultRow] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError(status: 0, message: "Өгөгдлийн формат тохирохгүй байна.")
        }
        let keys = ["products", "recipes", "posts", "todos", "carts"]
        let items = keys.compactMap { root[$0] as? [[String: Any]] }.first ?? [root]
        return items.enumerated().map { index, item in
            let name = [item["firstName"] as? String, item["lastName"] as? String].compactMap { $0 }.joined(separator: " ")
            let title = item["title"] as? String ?? item["name"] as? String ?? item["todo"] as? String ?? (name.isEmpty ? "Сагс #\(item["id"] ?? index)" : name)
            var details: [String] = []
            for key in ["description", "body", "email", "price", "total", "totalProducts", "cuisine", "difficulty", "completed"] {
                if let value = item[key] { details.append("\(key): \(value)") }
            }
            return ResultRow(id: "\(index)", title: title, detail: details.joined(separator: "\n"))
        }
    }
}
