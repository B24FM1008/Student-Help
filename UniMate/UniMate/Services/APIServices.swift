import Foundation

// MARK: - API 1: Open-Meteo (цаг агаар, API key шаардлагагүй)
// https://open-meteo.com/en/docs

struct Weather {
    let temperature: Double
    let windSpeed: Double
    let code: Int

    var description: String {
        switch code {
        case 0: return "Цэлмэг"
        case 1, 2: return "Багавтар үүлтэй"
        case 3: return "Үүлэрхэг"
        case 45, 48: return "Манантай"
        case 51...57: return "Шиврээ бороо"
        case 61...67, 80...82: return "Бороотой"
        case 71...77, 85, 86: return "Цастай"
        case 95...99: return "Аянга цахилгаантай"
        default: return "Тодорхойгүй"
        }
    }

    var symbol: String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "thermometer.medium"
        }
    }

    /// Оюутанд зориулсан богино зөвлөгөө.
    var tip: String {
        if temperature <= -20 { return "Маш хүйтэн байна, дулаан хувцаслаарай 🧣" }
        if (71...86).contains(code) { return "Цастай, замдаа болгоомжтой яваарай ❄️" }
        if (51...82).contains(code) { return "Шүхрээ мартуузай ☔️" }
        return "Хичээлдээ амжилт хүсье ✨"
    }
}

enum WeatherAPI {
    /// Анхдагч байршил: Улаанбаатар
    static func current(latitude: Double = 47.9184, longitude: Double = 106.9177) async throws -> Weather {
        var comps = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        comps.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,wind_speed_10m"),
            URLQueryItem(name: "timezone", value: "Asia/Ulaanbaatar")
        ]
        let (data, response) = try await URLSession.shared.data(from: comps.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }

        struct Response: Decodable {
            struct Current: Decodable {
                let temperature_2m: Double
                let weather_code: Int
                let wind_speed_10m: Double
            }
            let current: Current
        }
        let r = try JSONDecoder().decode(Response.self, from: data)
        return Weather(temperature: r.current.temperature_2m, windSpeed: r.current.wind_speed_10m, code: r.current.weather_code)
    }
}

// MARK: - API 2: Free Dictionary API (англи үгийн тайлбар, API key шаардлагагүй)
// https://dictionaryapi.dev

struct DictionaryEntry: Decodable, Identifiable {
    var id: String { word + (phonetic ?? "") + String(meanings.count) }
    let word: String
    let phonetic: String?
    let meanings: [Meaning]

    struct Meaning: Decodable, Identifiable {
        var id: String { partOfSpeech + (definitions.first?.definition ?? "") }
        let partOfSpeech: String
        let definitions: [Definition]
        let synonyms: [String]?
    }

    struct Definition: Decodable {
        let definition: String
        let example: String?
    }
}

enum DictionaryAPI {
    enum LookupError: LocalizedError {
        case notFound
        var errorDescription: String? { "Үг олдсонгүй. Англи үгээ шалгаад дахин оролдоно уу." }
    }

    static func lookup(_ word: String) async throws -> [DictionaryEntry] {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://api.dictionaryapi.dev/api/v2/entries/en/\(encoded)") else {
            throw LookupError.notFound
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        if (response as? HTTPURLResponse)?.statusCode == 404 { throw LookupError.notFound }
        return try JSONDecoder().decode([DictionaryEntry].self, from: data)
    }
}
