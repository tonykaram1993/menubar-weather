import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let monitor = WeatherMonitor()
let statusItem = StatusItem(monitor: monitor)
monitor.start()
app.run()
