import Foundation

struct Endpoint: Identifiable, Hashable {
    let title: String
    let symbol: String
    let path: String
    let requiresLogin: Bool
    var id: String { path }
    var isExternal: Bool { path.hasPrefix("https://") }
    var provider: String {
        if path.contains("open-meteo.com") { return "Open-Meteo" }
        if path.contains("frankfurter.dev") { return "Frankfurter" }
        if path.contains("openlibrary.org") { return "Open Library" }
        if path.contains("pokeapi.co") { return "PokéAPI" }
        return "DummyJSON"
    }
    static let publicRoutes = [
        Endpoint(title: "Улаанбаатарын цаг агаар", symbol: "cloud.sun", path: "https://api.open-meteo.com/v1/forecast?latitude=47.92&longitude=106.92&current=temperature_2m,wind_speed_10m&timezone=Asia%2FUlaanbaatar", requiresLogin: false),
        Endpoint(title: "Валютын ханш", symbol: "dollarsign.circle", path: "https://api.frankfurter.dev/v1/latest?base=USD", requiresLogin: false)
    ]
    static let privateRoutes = [
        Endpoint(title: "Миний мэдээлэл", symbol: "person.crop.circle", path: "auth/me", requiresLogin: true),
        Endpoint(title: "Бүтээгдэхүүн", symbol: "bag", path: "auth/products?limit=12", requiresLogin: true),
        Endpoint(title: "Нийтлэл", symbol: "text.bubble", path: "auth/posts?limit=12", requiresLogin: true),
        Endpoint(title: "Хийх ажлууд", symbol: "checklist", path: "auth/todos?limit=12", requiresLogin: true),
        Endpoint(title: "Сагс", symbol: "cart", path: "auth/carts?limit=12", requiresLogin: true),
        Endpoint(title: "Хоолны жор", symbol: "fork.knife", path: "auth/recipes?limit=12", requiresLogin: true),
        Endpoint(title: "Програмчлалын номууд", symbol: "books.vertical", path: "https://openlibrary.org/search.json?q=programming&limit=12&fields=key,title,author_name,first_publish_year", requiresLogin: true),
        Endpoint(title: "Pokémon", symbol: "gamecontroller", path: "https://pokeapi.co/api/v2/pokemon?limit=20", requiresLogin: true)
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
        if let token, request.url?.host == baseURL.host { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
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

    func load(_ endpoint: Endpoint, token: String?) async throws -> [ResultRow] {
        // Public third-party APIs never receive the DummyJSON credential.
        // Validate the session on its own server before app-gated external calls.
        if endpoint.requiresLogin && endpoint.isExternal {
            guard let token else { throw APIError(status: 401, message: "Эхлээд нэвтэрнэ үү.") }
            _ = try await request("auth/me", token: token)
        }
        let data = try await request(endpoint.path, token: endpoint.isExternal ? nil : token)
        switch endpoint.provider {
        case "Open-Meteo":
            let result = try JSONDecoder().decode(WeatherResponse.self, from: data)
            return [ResultRow(id: "weather", title: "Улаанбаатар", detail: "Температур: \(result.current.temperature_2m) °C\nСалхи: \(result.current.wind_speed_10m) км/ц\nШинэчлэлт: \(result.current.time)")]
        case "Frankfurter":
            let result = try JSONDecoder().decode(RatesResponse.self, from: data)
            return result.rates.keys.sorted().map { currency in
                ResultRow(id: currency, title: "1 \(result.base) → \(currency)", detail: "\(result.rates[currency]!)\nОгноо: \(result.date)")
            }
        case "Open Library":
            let result = try JSONDecoder().decode(BooksResponse.self, from: data)
            return result.docs.map {
                ResultRow(id: $0.key, title: $0.title, detail: "Зохиогч: \(($0.author_name ?? []).joined(separator: ", "))\nОн: \($0.first_publish_year.map(String.init) ?? "—")")
            }
        case "PokéAPI":
            let result = try JSONDecoder().decode(PokemonResponse.self, from: data)
            return result.results.map { ResultRow(id: $0.name, title: $0.name.capitalized, detail: "PokéAPI • Pokémon") }
        default: return try rows(from: data)
        }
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

private struct WeatherResponse: Decodable {
    let current: Current
    struct Current: Decodable { let temperature_2m: Double; let wind_speed_10m: Double; let time: String }
}
private struct RatesResponse: Decodable {
    let base: String
    let date: String
    let rates: [String: Double]
}
private struct BooksResponse: Decodable {
    let docs: [Book]
    struct Book: Decodable {
        let key: String
        let title: String
        let author_name: [String]?
        let first_publish_year: Int?
    }
}
private struct PokemonResponse: Decodable {
    let results: [Pokemon]
    struct Pokemon: Decodable { let name: String }
}
