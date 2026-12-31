import Foundation

/// A city from Open-Meteo's search.
struct Place: Codable, Equatable, Sendable {
    let name: String
    let latitude: Double
    let longitude: Double
    let timezone: String?
    let admin1: String?
    let country: String?

    /// The name with its region and country, to tell cities with the same name apart.
    var fullName: String {
        var parts = [name]
        for part in [admin1, country].compactMap({ $0 }) where part != parts.last { parts.append(part) }
        return parts.joined(separator: ", ")
    }
}

/// Asks Open-Meteo, a free and open-source weather service that needs no account or key.
enum OpenMeteo {
    private struct SearchResponse: Decodable {
        /// Missing when nothing matches.
        let results: [Place]?
    }

    /// Keeps no cookies or cache on disk.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    static func forecast(for place: Place) async throws -> Forecast {
        let data = try await get("https://api.open-meteo.com/v1/forecast", [
            "latitude": String(place.latitude),
            "longitude": String(place.longitude),
            "current": "temperature_2m,weather_code,is_day",
            "daily": "weather_code,temperature_2m_max,temperature_2m_min",
            "timezone": "auto",
            "forecast_days": "8",
        ])
        return try Forecast(json: data)
    }

    static func places(named name: String) async throws -> [Place] {
        let data = try await get("https://geocoding-api.open-meteo.com/v1/search", [
            "name": name, "count": "10", "language": "en", "format": "json",
        ])
        return try JSONDecoder().decode(SearchResponse.self, from: data).results ?? []
    }

    /// The city that names a time zone, such as Paris for Europe/Paris.
    static func place(for zone: TimeZone) async throws -> Place? {
        guard let name = cityName(of: zone.identifier) else { return nil }
        // Compare offsets, not names: a zone can have two names, such as Asia/Calcutta and Asia/Kolkata.
        return try await places(named: name).first { place in
            place.timezone.flatMap(TimeZone.init(identifier:))?.secondsFromGMT() == zone.secondsFromGMT()
        }
    }

    static func cityName(of zoneIdentifier: String) -> String? {
        let parts = zoneIdentifier.split(separator: "/")
        guard parts.count > 1, parts[0] != "Etc", let city = parts.last else { return nil }
        return city.replacingOccurrences(of: "_", with: " ")
    }

    private static func get(_ address: String, _ query: [String: String]) async throws -> Data {
        guard let url = URL(string: address) else { throw URLError(.badURL) }
        let items = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        let (data, response) = try await session.data(from: url.appending(queryItems: items))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
