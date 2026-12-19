# Weather App (Flutter): Phase 1 MVP

Features: current weather, 24-hour and 7-day forecast, GPS location, city search,
saved cities, °C/°F and km/h/mph, sunrise/sunset, humidity, wind, pressure,
visibility, light/dark theme, offline cache. Data from Open-Meteo (free, no API key).

## Setup

1. Install Flutter: https://docs.flutter.dev/get-started/install
2. In this folder, generate the platform folders (your lib/ and pubspec.yaml are kept):

       flutter create .
       flutter pub get

   Delete the generated `test/widget_test.dart` (it refers to a default app that no longer exists).

3. Permissions

   **Android**: in `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` (above `<application>`), add:

       <uses-permission android:name="android.permission.INTERNET"/>
       <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
       <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>

   **iOS**: in `ios/Runner/Info.plist`, add:

       <key>NSLocationWhenInUseUsageDescription</key>
       <string>Used to show the weather for your current location.</string>

4. Run:

       flutter run

## Project structure

    lib/
      main.dart                  app entry and theme
      controller.dart            state, saved cities, GPS, offline cache
      models/weather.dart        data models and weather-code mapping
      services/weather_service.dart   Open-Meteo API calls
      screens/home_screen.dart   main screen
      screens/search_screen.dart add a city
      screens/settings_screen.dart units and theme

## Next (Phase 2)

Urdu/English language, AQI and UV index (Open-Meteo air-quality API), alerts and
notifications, home screen widget, rain radar.
