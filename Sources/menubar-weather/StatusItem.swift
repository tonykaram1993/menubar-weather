import AppKit
import ServiceManagement
import SwiftUI

/// The menu bar item and its menu.
@MainActor
final class StatusItem: NSObject, NSMenuDelegate {
    private let monitor: WeatherMonitor
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let forecastView: NSHostingView<ForecastView>
    private let login = NSMenuItem(title: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "")

    init(monitor: WeatherMonitor) {
        self.monitor = monitor
        forecastView = NSHostingView(rootView: ForecastView(monitor: monitor))
        super.init()
        buildMenu()
        item.menu = menu
        item.button?.imagePosition = .imageLeading
        monitor.onChange = { [weak self] in self?.update() }
        update()
    }

    private func update() {
        if let button = item.button { Self.draw(monitor.current, in: button) }
        forecastView.rootView = ForecastView(monitor: monitor)
        forecastView.setFrameSize(forecastView.fittingSize)
    }

    static func draw(_ current: Forecast.Current?, in button: NSStatusBarButton) {
        let symbol = current?.condition.symbol ?? "thermometer.medium"
        let colors = current?.condition.colors
        var configuration = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        if let colors {
            configuration = configuration.applying(
                .init(paletteColors: [NSColor(colors.primary), NSColor(colors.secondary)]))
        }
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration)
        // The menu bar draws a template in black or white.
        image?.isTemplate = colors == nil
        button.image = image
        button.attributedTitle = NSAttributedString(
            string: " " + (current.map { degrees($0.temperature) } ?? "–"),
            attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)])
        let description = current.map { "\(degrees($0.temperature)), \($0.condition.name)" } ?? "no reading"
        button.setAccessibilityLabel("Weather: \(description)")
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        update()
    }

    func menuWillOpen(_ menu: NSMenu) { monitor.refreshIfOld() }

    private func buildMenu() {
        menu.delegate = self
        let forecast = NSMenuItem()
        forecast.view = forecastView
        menu.addItem(forecast)
        menu.addItem(.separator())
        for item in [
            NSMenuItem(title: "Change City…", action: #selector(changeCity), keyEquivalent: ""),
            login,
            // Open-Meteo's license asks for this link.
            NSMenuItem(title: "Weather Data by Open-Meteo.com", action: #selector(openSource), keyEquivalent: ""),
        ] {
            item.target = self
            menu.addItem(item)
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: "q"))
    }

    @objc private func changeCity() {
        Task { await CityPrompt.run(for: monitor) }
    }

    @objc private func openSource() {
        if let url = URL(string: "https://open-meteo.com/") { NSWorkspace.shared.open(url) }
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}
