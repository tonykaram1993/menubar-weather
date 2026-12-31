import SwiftUI

/// The kind of weather, from a WMO weather code.
struct Condition: Equatable, Sendable {
    let name: String
    /// The name of an SF Symbol.
    let symbol: String

    init(code: Int, isDay: Bool = true) {
        (name, symbol) = switch code {
        case 0: isDay ? ("Sunny", "sun.max.fill") : ("Clear", "moon.stars.fill")
        case 1: isDay ? ("Mostly sunny", "sun.max.fill") : ("Mostly clear", "moon.stars.fill")
        case 2: ("Partly cloudy", isDay ? "cloud.sun.fill" : "cloud.moon.fill")
        case 3: ("Cloudy", "cloud.fill")
        case 45, 48: ("Fog", "cloud.fog.fill")
        case 51, 53, 55: ("Drizzle", "cloud.drizzle.fill")
        case 56, 57: ("Freezing drizzle", "cloud.sleet.fill")
        case 61, 63: ("Rain", "cloud.rain.fill")
        case 65: ("Heavy rain", "cloud.heavyrain.fill")
        case 66, 67: ("Freezing rain", "cloud.sleet.fill")
        case 71, 73, 75, 77: ("Snow", "cloud.snow.fill")
        case 80, 81: ("Showers", "cloud.rain.fill")
        case 82: ("Heavy showers", "cloud.heavyrain.fill")
        case 85, 86: ("Snow showers", "cloud.snow.fill")
        case 95: ("Thunderstorm", "cloud.bolt.fill")
        case 96, 99: ("Thunder and hail", "cloud.bolt.fill")
        default: ("Unknown", "thermometer.medium")
        }
    }

    /// The colors of the symbol's first and second layers, or nil to draw it in the color of the text.
    var colors: (primary: Color, secondary: Color)? {
        switch symbol {
        case "sun.max.fill", "moon.stars.fill": (.yellow, .yellow)
        case "cloud.sun.fill", "cloud.moon.fill", "cloud.bolt.fill": (.gray, .yellow)
        case "cloud.fill", "cloud.fog.fill": (.gray, .gray)
        case "cloud.drizzle.fill", "cloud.rain.fill", "cloud.heavyrain.fill", "cloud.sleet.fill": (.gray, .blue)
        case "cloud.snow.fill": (.gray, .cyan)
        default: nil
        }
    }
}
