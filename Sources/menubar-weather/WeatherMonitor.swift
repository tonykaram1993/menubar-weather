import AppKit

/// Knows which city to show and keeps its forecast current.
@MainActor
final class WeatherMonitor {
    private static let pollInterval = Duration.seconds(900)
    private static let retryInterval = Duration.seconds(30)
    /// After this long without an update, the last temperature no longer counts as the current one.
    private static let currentLifetime: TimeInterval = 2 * 3600
    private static let placeKey = "place"

    /// The last forecast. It stays while there is no connection.
    private(set) var forecast: Forecast?
    private(set) var place: Place?
    private(set) var updated: Date?
    /// Why the last update did not work.
    private(set) var problem: String?
    var onChange: (() -> Void)?

    /// The city the user picked, or nil to follow the time zone.
    private var chosenPlace: Place?
    /// The city found for a time zone, so it is searched for only once.
    private var zonePlace: (zone: String, place: Place)?
    private var isRefreshing = false
    private var needsRefresh = false
    private var nextPoll: Task<Void, Never>?

    var current: Forecast.Current? {
        guard let forecast, let updated, -updated.timeIntervalSinceNow < Self.currentLifetime else { return nil }
        return forecast.current
    }

    func start() {
        if let data = UserDefaults.standard.data(forKey: Self.placeKey) {
            chosenPlace = try? JSONDecoder().decode(Place.self, from: data)
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { self.refresh() }
        }
        refresh()
    }

    /// Shows another city, or the time zone's city if nil.
    func choose(_ place: Place?) {
        chosenPlace = place
        UserDefaults.standard.set(place.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.placeKey)
        show(place)
        refresh()
    }

    /// Refreshes unless the last update is only a few minutes old.
    func refreshIfOld() {
        if let updated, -updated.timeIntervalSinceNow < 300 { return }
        refresh()
    }

    /// Asks for a new forecast now, then schedules the next one.
    func refresh() {
        guard !isRefreshing else {
            needsRefresh = true
            return
        }
        isRefreshing = true
        nextPoll?.cancel()
        Task {
            repeat {
                needsRefresh = false
                await update()
            } while needsRefresh
            isRefreshing = false
            schedulePoll(after: problem == nil ? Self.pollInterval : Self.retryInterval)
        }
    }

    private func update() async {
        do {
            guard let place = try await findPlace() else {
                if !needsRefresh { problem = "Choose a city to see its weather" }
                onChange?()
                return
            }
            // A new request came in, perhaps for another city: leave this one to it.
            if needsRefresh { return }
            if place != self.place { show(place) }
            let forecast = try await OpenMeteo.forecast(for: place)
            if needsRefresh { return }
            self.forecast = forecast
            updated = .now
            problem = nil
        } catch {
            if needsRefresh { return }
            problem = error is URLError ? "Can't reach Open-Meteo" : "Can't read Open-Meteo's answer"
        }
        onChange?()
    }

    private func findPlace() async throws -> Place? {
        if let chosenPlace { return chosenPlace }
        let zone = TimeZone.autoupdatingCurrent
        if let zonePlace, zonePlace.zone == zone.identifier { return zonePlace.place }
        guard let place = try await OpenMeteo.place(for: zone) else { return nil }
        zonePlace = (zone.identifier, place)
        return place
    }

    /// Switches to a city that has no forecast yet.
    private func show(_ place: Place?) {
        self.place = place
        forecast = nil
        updated = nil
        problem = nil
        onChange?()
    }

    private func schedulePoll(after interval: Duration) {
        nextPoll = Task {
            try? await Task.sleep(for: interval)
            if !Task.isCancelled { refresh() }
        }
    }
}
