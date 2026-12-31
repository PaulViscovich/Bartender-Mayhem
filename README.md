# Last Call: Bartender Mayhem · v0.2.2
PAVSoftworks. Original fast-paced cocktail-service arcade game.

## v0.2.2 UI and scenery
The counter spans 96.5% of the playable camera width. The backdrop, floor, countertop, station groups, customers and order indicators adapt to aspect ratio independently, so customer and equipment proportions remain intact. The touch controls have separate label and meter rows, larger target heights and safe-area-aware spacing.

## Native Godot revision
The game has been migrated from the initial WebView prototype to the same Godot 4.8 engine used by Kami Kazi Drive 2. The game uses Godot's 3D renderer with a detailed marble-and-walnut service island, real 3D lights, cocktail equipment, animated queues, high-resolution photographic lounge backgrounds, and original photoreal character billboard artwork. The human characters are high-resolution 2D cutouts moving in 3D space, not skeletal 3D meshes. Three venue themes, career and endless play, practice, scoring, saved best score, pause, safe-area layout and keyboard/touch controls are preserved.

The native build includes synthesized original arcade sound effects. Full original instrumental soundtracks are pending; no other project's music is reused.

## Build and play
- Open `godot/project.godot` in Godot 4.8 or run `godot --path godot`.
- Local smoke test after import: `godot --headless --path godot -- --smoke-test --safe-preview`.
- GitHub Actions exports the native Android APK and a browser WebGL edition; look for separate APK, Web, and rendered preview artifacts.
- Godot exports support ARM64 Android and x86-64 emulators.
- Debug APKs are intended for testing. If Android reports a signature conflict, uninstall the previous debug APK first.
- Serve the exported browser folder using a static HTTPS host. The Web export compresses the large engine binary for hosting, and decompresses it in a modern browser.

## Controls
Tap a station, then match the requested drink. On keyboard press 1–3 and Q/W/E/R. Correct service builds combo tips; three misses ends a shift. Practice has unlimited time and no strikes.

The previous Java/WebView prototype is retained in the older source and is no longer the APK build target.

© PAVSoftworks.
