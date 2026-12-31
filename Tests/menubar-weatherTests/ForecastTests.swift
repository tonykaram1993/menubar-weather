import Foundation
import SwiftUI
import Testing
@testable import menubar_weather

struct ForecastTests {
    /// Auckland, 13 hours ahead of UTC. The last day has no values.
    static let json = Data("""
        {"utc_offset_seconds": 46800,
         "current": {"temperature_2m": 18.6, "weather_code": 2, "is_day": 0},
         "daily": {"time": ["2026-01-01", "2026-01-02", "2026-01-03"],
                   "weather_code": [61, 0, null],
                   "temperature_2m_max": [21.4, 23.5, null],
                   "temperature_2m_min": [14.2, 15.0, null]}}
        """.utf8)

    @Test func readsAnswer() throws {
        let forecast = try Forecast(json: Self.json)
        #expect(forecast.current.temperature == 18.6)
        #expect(forecast.current.condition.symbol == "cloud.moon.fill")
        #expect(forecast.days.map(\.high) == [21.4, 23.5])
        #expect(forecast.days.map(\.low) == [14.2, 15.0])
        #expect(forecast.days[0].condition.name == "Rain")
    }

    @Test func rejectsOtherAnswers() {
        #expect(throws: (any Error).self) { try Forecast(json: Data(#"{"error": true}"#.utf8)) }
    }

    /// Midnight in Auckland is 11:00 UTC.
    @Test(arguments: [
        ("2026-01-01T10:59:00Z", 21.4, 1),
        ("2026-01-01T11:00:00Z", 23.5, 0),
    ])
    func usesThePlacesOwnDate(now: String, high: Double, upcoming: Int) throws {
        let forecast = try Forecast(json: Self.json)
        let now = try Date(now, strategy: .iso8601)
        #expect(forecast.today(at: now)?.high == high)
        #expect(forecast.upcoming(at: now).count == upcoming)
    }

    @Test func hasNoTodayWhenOld() throws {
        let forecast = try Forecast(json: Self.json)
        #expect(forecast.today(at: try Date("2026-01-05T00:00:00Z", strategy: .iso8601)) == nil)
    }

    @Test(arguments: [
        (0, Color.yellow, Color.yellow),
        (2, .gray, .yellow),
        (3, .gray, .gray),
        (61, .gray, .blue),
        (71, .gray, .cyan),
        (95, .gray, .yellow),
    ])
    func colorsSymbols(code: Int, primary: Color, secondary: Color) throws {
        let colors = try #require(Condition(code: code).colors)
        #expect(colors == (primary, secondary))
    }

    /// The codes are all those Open-Meteo sends.
    @Test(arguments: [
        0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99,
    ])
    func colorsEveryKnownCode(code: Int) {
        #expect(Condition(code: code).colors != nil)
        #expect(Condition(code: code, isDay: false).colors != nil)
    }

    @Test func leavesTheThermometerUncolored() {
        #expect(Condition(code: -1).colors == nil)
    }

    @Test func roundsDegrees() {
        #expect(degrees(-0.4, in: .celsius) == "0°")
        #expect(degrees(-1.6, in: .celsius) == "-2°")
        #expect(degrees(20, in: .fahrenheit) == "68°")
    }

    @Test func namesTheCityOfATimeZone() {
        #expect(OpenMeteo.cityName(of: "America/New_York") == "New York")
        #expect(OpenMeteo.cityName(of: "America/Argentina/Buenos_Aires") == "Buenos Aires")
        #expect(OpenMeteo.cityName(of: "GMT") == nil)
        #expect(OpenMeteo.cityName(of: "Etc/UTC") == nil)
    }
}
