import SwiftUI

/// The top of the menu: the weather now, today's high and low, and the days after.
struct ForecastView: View {
    let place: String?
    let current: Forecast.Current?
    let today: Forecast.Day?
    let upcoming: [Forecast.Day]
    /// When the forecast was taken, or why there is none.
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let place { header(place) }
            if !upcoming.isEmpty {
                Divider()
                days
            }
            Text(note).font(.caption).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(width: 300, alignment: .leading)
    }

    private func header(_ place: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(place).font(.headline)
                if let condition = current?.condition ?? today?.condition {
                    Label { Text(condition.name) } icon: { ConditionIcon(condition: condition) }
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if let current {
                    Text(degrees(current.temperature)).font(.system(size: 30, weight: .light))
                }
                if let today {
                    Text("High \(degrees(today.high))  Low \(degrees(today.low))").foregroundStyle(.secondary)
                }
            }
            .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private var days: some View {
        VStack(spacing: 7) {
            HStack(spacing: 0) {
                Spacer()
                Text("High").frame(width: 44, alignment: .trailing)
                Text("Low").frame(width: 44, alignment: .trailing)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
            ForEach(upcoming, id: \.date) { day in
                HStack(spacing: 0) {
                    Text(Self.weekday(day.date)).frame(width: 44, alignment: .leading)
                    ConditionIcon(condition: day.condition).foregroundStyle(.secondary).frame(width: 26)
                    Text(day.condition.name).foregroundStyle(.secondary).lineLimit(1).padding(.leading, 4)
                    Spacer(minLength: 0)
                    Text(degrees(day.high)).frame(width: 44, alignment: .trailing)
                    Text(degrees(day.low)).foregroundStyle(.secondary).frame(width: 44, alignment: .trailing)
                }
                .monospacedDigit()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "\(Self.weekday(day.date)): \(day.condition.name), high \(degrees(day.high)), low \(degrees(day.low))")
            }
        }
    }

    private static func weekday(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(timeZone: .gmt).weekday(.abbreviated))
    }
}

private struct ConditionIcon: View {
    let condition: Condition

    var body: some View {
        let image = Image(systemName: condition.symbol)
        if let colors = condition.colors {
            image.symbolRenderingMode(.palette).foregroundStyle(colors.primary, colors.secondary)
        } else {
            image
        }
    }
}

extension ForecastView {
    @MainActor
    init(monitor: WeatherMonitor) {
        place = monitor.place?.name
        current = monitor.current
        today = monitor.forecast?.today()
        upcoming = monitor.forecast?.upcoming() ?? []
        let updated = monitor.updated.map { "Updated at \($0.formatted(date: .omitted, time: .shortened))" }
        let notes = [monitor.problem, updated].compactMap { $0 }
        note = notes.isEmpty ? "Loading…" : notes.joined(separator: " · ")
    }
}
