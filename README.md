# Last Call · v0.6.7

Three rounds per modern venue and alternating original bonus games at room changes: Five-Cup Shell Game first, then Tip Express. Both modes retain scores and lives; a wrong guess or missed bonus cup never costs a life. A correct shell guess awards 1,000 points. Tap a red cup or press 1–5 after the shuffle.

Performance/code-quality revision: the engine updates text and lane markers only when their inputs change, caches OG scenery and pixel glyphs, reuses glass/arrow resources, pauses continuous 3D rendering under overlays, and names gameplay/level/preparation/layout tuning parameters. See [PERFORMANCE.md](PERFORMANCE.md) for measured CPU results and verification limits.

The shared Help card has scrollable Controls, Last Call and OG Arcade tabs, with actual rules, scoring, venues, touch/keyboard controls and serving options. Help and Info are linked from menus, settings, venue selection, OG setup, pause and result screens. The live gameplay HUD stays unchanged: pause to open them. Info and Help use the original PAVSoftworks logo from Kami Kazi Drive 2, the original stacked company wordmark (icon left, PAVSoftworks above the Remember motto on the right) and website.

Branding is now Last Call throughout the Android label, web title, main menu, Info screen and release names. INFO displays the version and PAVSoftworks credits. The Android package ID, save filename, site URL and existing launcher artwork remain unchanged. Native desktop development checks for the previous user-data location if no new save exists.

New Android launcher icon: original chrome shaker and amber cocktail artwork, with a padded adaptive version for circular and rounded-square launcher masks.

Android Back: on the main menu, the first press shows a clear safe-area-aware exit notice; press again within three seconds to close the app. Other screens retain their normal Back navigation and gameplay pause behavior. Touching the screen, leaving the menu or backgrounding the app cancels the confirmation.

Portrait revision: both game modes share an expanded four-counter phone layout, with longer rails, more even row spacing, larger thumb controls, and safe-area-aware HUD. OG landscape now also uses centered, capped counter lengths and gentle taper, with larger sprites and room dressing in the side areas. Modern portrait leaves a full visible walking aisle in front of the rear shelves; the row positions and shelf setback follow the projected character height, with slightly larger patrons, calmer flooring and subtle silhouette lighting. The directional controls use image icons instead of WebView-dependent font glyphs. Simulation timing is unchanged.
PAVSoftworks original fast-paced cocktail-service arcade game for Android and web, built in Godot 4.8.

## Eight venues, each with a distinct original soundtrack
Level Rush starts at Wild West Saloon, then advances through all eight venues, three numbered rounds per venue. Level 25 begins a harder second circuit; levels continue until your lives run out. Endless Rush starts at the same first bar with faster crowds and shorter intervals. Practice alone lets you choose a venue, with no life penalties. Scores and lives carry across venues.
- Wild West Saloon — fast honky-tonk piano
- Irish Pub — upbeat Celtic rock
- 1950s Diner — rockabilly
- Beach Tiki Bar — tropical surf rock
- Biker Bar — hard rock
- Neon Nightclub — high-energy EDM
- Space Cantina — futuristic synthwave
- Oktoberfest — fast Bavarian party music

The modern game is now a full four-counter 3D arcade rush. The first level starts with two customers and six total, with leisurely arrivals, slower empty glasses and a forgiving catch window. Every subsequent level gradually raises the pace; full glasses still slide at their normal speed. The shorter counters are capped in physical length so wide screens do not turn them into excessively long bars. A closer, lower-angle 3D camera and larger patrons, bartender and sliding glasses improve legibility without changing lane timing. The original venue art is now the recessed backdrop to physical cabinetry, shelves, bottles, lighting and trim, with distinct side seating and props on sufficiently wide screens. Furniture remains outside active lanes. Four individual parallel serving islands with 40% narrower countertops, far-side patrons and near-side bartender aisles, distinct materials, original venue backbar artwork framed on physical geometry, modeled taps, dimensional flooring, highlights and animated volumetric actors react to the same sliding-glass mechanics. The bartender walks along the near side of the counters and dashes between lanes via the unobstructed right-hand aisle. A filled glass moves out to a guest, who is pushed back or leaves; guests who remain drink and return an empty glass. Catch blue hollow empty glasses, serve orange full glasses, collect rectangular green cash tips and clear the rush. Dark contrasting rims and the matte darker diner countertop preserve readability across venues. All gameplay positions are normalized independently from the adaptive 3D camera. The previous station/order-match implementation is retained for regression testing, not used by Career/Endless/Practice.

Use the compact arrow pad with your left thumb and SERVE with your right. Tap the actual 3D counter to select its lane. Instant Serve is the modern default; select Hold to Fill in the pause menu. Physical device performance and ergonomics still need validation.

## OG Arcade
A separate original retro-action mode, with four angled serving counters in perspective, bartender serving from the right, customers entering from the left, original shaded 32×40 pixel sprites, crisp arcade-room palettes, high-contrast mugs and layered perspective with patrons behind counters and bartender in the near aisle, hold/release pouring, animated customer pushback and drink states, active counter movement, early empty-glass catches, collectible tips with a brief crowd cooldown, and four starting lives, increasingly frantic waves and a separate best score. OG Options opens before a new run and from the pause menu. Five difficulty presets scale guest, spawn and return timing; Hold to Fill or Instant Serve is saved independently; the left-thumb direction pad has four arrow-only buttons and a separate large right-thumb SERVE button, with a live fill indicator beneath the label. Both thumb zones support independent touches. In Relaxed and Easy, Instant Serve also automatically returns the bartender to the tap so one tap reliably serves a full drink after walking. Tap a lane or use ↑/↓ to switch and return to the tap; hold ←/→ to move along a counter. Tap SERVE (Instant) or hold until full and release (Hold to Fill). Keyboard: 1–4, arrows/WASD, Space or Enter (hold/release). Extra lives at original score intervals. Four original rooms (Coyote Junction, Halftime Social, Amp Yard and Lunar Depot) progress through a 13-stage cycle with distinct crowd patterns and faster subsequent loops. Between rooms, the Five-Cup Shell Game and Tip Express six-glass catch challenge alternate without strikes. The original soundtrack is distinct from the modern venues.

## Audio and controls
Original 48 kHz stereo instrumental music for every venue and the menu, stereo bar ambience and venue-specific serving effects. Separate saved music, effects and ambience settings, plus an in-game mute and pause button. Music loops during each shift.
Use arrows/WASD or the direction pad; 1–4 switch counters and Space/Enter serve. Each venue’s original serving cue accompanies the drink launch, with glass-catch and miss feedback. Shared mute/pause and individual audio settings are preserved. Full-width responsive 3D framing and safe-area layout support portrait and landscape. The portrait title artwork retains the bartender, shaker and cocktails without stretching.

## One project, multiple coding assistants

This is the canonical game repository for Android and web. The Google AI Studio React/Three.js experiment in `PaulViscovich/Last-Call` is a reference prototype, not a second production codebase. See [AGENTS.md](AGENTS.md) before editing and [HANDOFF.md](HANDOFF.md) for the current status. Keep both platform builds based on the same Godot source.

## Startup and venue preparation
Release builds bake the 16 customer meshes and the bartender mesh/skin during CI, using exactly the original geometry and skeletal weights. The exported game loads these small native resources rather than running the distance-field sculptor on a phone/browser. The menu prepares the opening venue, props, shaders and audio in short frame-separated steps; an early click displays actual loading progress until the game is ready. Other venues' textures, meshes and audio are prepared a little at a time during play, and the next room is modeled/rendered in an isolated small viewport during the normal level-clear break. The live room changes without rebuilding when preparation is complete, with a normal construction fallback otherwise. Scores, controls, difficulty, render quality and original audio remain unchanged. Only one extra scene may be staged at a time. Physical device and mobile browser timing remain to be validated.

## Build and play
- Open `godot/project.godot` in Godot 4.8 or run `godot --path godot`.
- Import: `godot --headless --path godot --editor --import --quit`.
- Bake release rig resources: `godot --headless --path godot --script res://scripts/bake_patron_rigs.gd`, then import again before export. Generated resources are intentionally ignored in Git.
- Test: `godot --headless --path godot -- --smoke-test --safe-preview` and `godot --headless --path godot -- --preparation-test --require-baked-rigs --safe-preview`.
- GitHub Actions exports native ARM64 and x86-64 Android APK and WebGL editions, with rendered preview artifacts.
- Debug APKs are intended for testing. If Android reports a signature conflict, uninstall the previous debug APK first.
- Serve the exported browser folder via HTTPS. The compressed engine binary is expanded in the browser.

© PAVSoftworks.
