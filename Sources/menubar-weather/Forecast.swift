import Foundation

/// The weather now and for the coming days in one place. Temperatures are in Celsius.
struct Forecast: Equatable, Sendable {
    struct Current: Equatable, Sendable {
        let temperature: Double
        let condition: Condition
    }

    struct Day: Equatable, Sendable {
        /// Midnight UTC on the day's date, whatever the place's time zone.
        let date: Date
        let condition: Condition
        let high: Double
        let low: Double
    }

    let current: Current
    let days: [Day]
    /// The place's offset from UTC, in seconds.
    let utcOffset: Int

    /// Today in the place's own time zone, or nil if the forecast is too old to cover it.
    func today(at now: Date = .now) -> Day? {
        let local = now.addingTimeInterval(Double(utcOffset))
        return days.first { $0.date <= local && local < $0.date.addingTimeInterval(86_400) }
    }

    /// The days after today in the place's own time zone.
    func upcoming(at now: Date = .now) -> [Day] {
        days.filter { $0.date > now.addingTimeInterval(Double(utcOffset)) }
    }
}

extension Forecast {
    private struct Response: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
            let is_day: Int
        }

        /// A value is null when the weather model does not reach that day.
        struct Daily: Decodable {
            let time: [String]
            let weather_code: [Int?]
            let temperature_2m_max: [Double?]
            let temperature_2m_min: [Double?]
        }

        let utc_offset_seconds: Int
        let current: Current
        let daily: Daily
    }

    /// Reads an answer from Open-Meteo's forecast API.
    init(json: Data) throws {
        let response = try JSONDecoder().decode(Response.self, from: json)
        let daily = response.daily
        let count = [
            daily.time.count, daily.weather_code.count,
            daily.temperature_2m_max.count, daily.temperature_2m_min.count,
        ].min() ?? 0
        utcOffset = response.utc_offset_seconds
        current = Current(
            temperature: response.current.temperature_2m,
            condition: Condition(code: response.current.weather_code, isDay: response.current.is_day == 1))
        days = try (0..<count).compactMap { index in
            guard let code = daily.weather_code[index],
                  let high = daily.temperature_2m_max[index],
                  let low = daily.temperature_2m_min[index] else { return nil }
            let date = try Date(daily.time[index], strategy: .iso8601.year().month().day())
            return Day(date: date, condition: Condition(code: code), high: high, low: low)
        }
    }
}

/// A Celsius temperature as whole degrees in the unit set in System Settings.
func degrees(_ celsius: Double, in unit: UnitTemperature = UnitTemperature(forLocale: .autoupdatingCurrent)) -> String {
    let value = Measurement(value: celsius, unit: UnitTemperature.celsius).converted(to: unit).value
    // Going through Int turns "-0" into "0".
    return "\(Int(value.rounded()))°"
}
