# Last Call: Bartender Mayhem
**PAVSoftworks — v0.1.1**

Original, fast-paced cocktail-service arcade game. Real-time WebGL 3D bar, a touchscreen-ready interface, keyboard controls, a career, endless mode, practice and persistent local scores.

## Play the web build
Serve the `dist/` directory with a static web server (HTTPS recommended). Open `index.html` to play. On Android Chrome, the hosted version can also be added to the Home screen as a PWA.

## v0.1.1
- Fixed a missing playfield ID that halted animation, the shift clock, and incoming orders.
- Frame scheduling recovers from render failures; Android content respects system bars and display cutouts.
- Updated the offline cache so the new web build replaces the previous version.

## Controls
- Stations: tap one of the three station buttons, or press 1–3.
- Drinks: tap a recipe or press Q/W/E/R.
- Match the requested order before the patience bar runs out.
- Escape or pause button pauses the shift.

## Android app (native WebView package)
The Android project packages the static web files directly into the APK. It does not require network access at runtime. It supports portrait and landscape, system-bar-safe content, hardware-accelerated WebGL and local storage.

To build, install JDK 17, Gradle 8.9, and Android SDK platform 35. From the project root:
```sh
cd android
gradle :app:assembleDebug
```
The APK is generated at `android/app/build/outputs/apk/debug/app-debug.apk`. GitHub Actions contains a workflow that produces a debug APK artifact on manual runs or pushes to main.

## Audio
Version 0.1 uses synthesized original UI and game sound effects. The full original instrumental music tracks were generated for the game but could not be transferred to the build. To add the songs, place stereo MP3 files in `dist/assets/track0.mp3` and `track1.mp3`, then enable the track list at the top of `dist/game.js`. The built-in player loops the music and honors the music volume preference.

## Graphics
Original 3D scene geometry, diverse stylized customers, venue palettes, animated particles and AI-generated title artwork. The graphics quality toggle changes rendering resolution.

© PAVSoftworks. All rights reserved.
