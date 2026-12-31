# menubar-weather

Shows the temperature and the weather in the macOS menu bar. Click it for today's high and low and
the next 7 days.

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/menu-dark.png"><img src="docs/menu-light.png" alt="The menu bar item with a partly cloudy symbol and 18°, and its menu open with the forecast" width="320"></picture>

<sub>Illustration with sample values.</sub>

The weather comes from [Open-Meteo](https://open-meteo.com/), a free and
[open-source](https://github.com/open-meteo/open-meteo) weather service. It needs no account or key.

## Install

Needs macOS 14 or later and the Swift command line tools.

```sh
make install    # builds, copies to ~/Applications and starts it
```

To have it run when you log in, turn on **Start at Login** in its menu.
`make uninstall` quits and removes it. Turn off **Start at Login** first.

## Your city

It starts with the city that names your Mac's time zone, such as Paris for Europe/Paris. To see another
one, use **Change City…** in the menu.

It does not use your location and needs no macOS permissions. Open-Meteo gets the name you search for and
the coordinates of the city. The city you choose is saved only on your Mac.

## What it shows

- A dash in the menu bar means there is no current reading: no connection, or no city yet.
- Without a connection, the last temperature stays for up to 2 hours. The menu shows when it was taken.
- Temperatures use the unit set in System Settings, under General > Language & Region.

## How it works

- `OpenMeteo` asks for the forecast and searches for cities.
- `Forecast` reads the answer. `Condition` turns its weather codes into names, symbols and colors.
- `WeatherMonitor` asks every 15 minutes, when the Mac wakes, and when the menu opens if the last answer
  is more than 5 minutes old.
- `StatusItem` draws the menu bar item and its menu, with `ForecastView` at the top. `CityPrompt` asks for
  a city.

`make test` runs the tests. `make icon` remakes the app icon from `Icon/AppIcon.svg`.

## License

The code is under the [MIT](LICENSE) license. The weather data is by
[Open-Meteo.com](https://open-meteo.com/), under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Its free service is for non-commercial use.
