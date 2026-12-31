import AppKit

/// Asks which city to show.
@MainActor
enum CityPrompt {
    static func run(for monitor: WeatherMonitor) async {
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.placeholderString = "City"
        guard ask("Which city?", "Leave it empty to use the main city of your time zone.",
                  button: "Search", showing: field) else { return }
        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return monitor.choose(nil) }

        do {
            let places = try await OpenMeteo.places(named: name)
            if places.isEmpty {
                ask("No city found", "Open-Meteo knows no city called “\(name)”.", button: nil)
            } else if places.count == 1 {
                monitor.choose(places[0])
            } else {
                let list = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 300, height: 26))
                // Add to the menu directly: addItem(withTitle:) drops an earlier item with the same title.
                for place in places {
                    list.menu?.addItem(NSMenuItem(title: place.fullName, action: nil, keyEquivalent: ""))
                }
                list.selectItem(at: 0)
                if ask("Which one?", "", button: "Choose", showing: list) {
                    monitor.choose(places[list.indexOfSelectedItem])
                }
            }
        } catch {
            ask("Can't search for cities", error.localizedDescription, button: nil)
        }
    }

    /// Shows an alert. Without a button title it only has OK.
    @discardableResult
    private static func ask(_ title: String, _ text: String, button: String?, showing view: NSView? = nil) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.accessoryView = view
        alert.addButton(withTitle: button ?? "OK")
        if button != nil { alert.addButton(withTitle: "Cancel") }
        alert.window.initialFirstResponder = view
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }
}
