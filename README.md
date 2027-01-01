# Last Call: Bartender Mayhem · v0.4.12
PAVSoftworks original fast-paced cocktail-service arcade game for Android and web, built in Godot 4.8.

## Eight venues, each with a distinct original soundtrack
Choose any venue in Career, Endless Rush or Practice. Completing a career shift advances to the next venue.
- Wild West Saloon — fast honky-tonk piano
- Irish Pub — upbeat Celtic rock
- 1950s Diner — rockabilly
- Beach Tiki Bar — tropical surf rock
- Biker Bar — hard rock
- Neon Nightclub — high-energy EDM
- Space Cantina — futuristic synthwave
- Oktoberfest — fast Bavarian party music

Each venue has its own original photoreal-rendered backbar architecture, two matching natural-proportion patron designs, physically modeled foreground counters, floor, props, materials, lighting, music and serving effects. The hybrid 2.5D/3D presentation preserves real spatial queue movement, depth and counter occlusion without the previous toy-like primitive character meshes. Each patron uses a volumetric skinned mesh on an 11-bone skeleton, with independently articulated arms, head and legs; walks in staggered strides, breathes and shifts weight, gestures when impatient or given a wrong drink, receives and sips the 3D drink, then walks away in a separate animation without blocking service.

## OG Arcade
A separate original retro-action mode, with four angled serving counters in perspective, bartender serving from the right, customers entering from the left, original shaded 32×40 pixel sprites, hold/release pouring, animated customer pushback and drink states, active counter movement, early empty-glass catches, collectible tips with a brief crowd cooldown, and four starting lives, increasingly frantic waves and a separate best score. OG Options opens before a new run and from the pause menu. Five difficulty presets scale guest, spawn and return timing; Hold to Fill or Instant Serve is saved independently; the left-thumb direction pad has four arrow-only buttons and a separate large right-thumb SERVE button, with a live fill indicator beneath the label. Both thumb zones support independent touches. In Relaxed and Easy, Instant Serve also automatically returns the bartender to the tap so one tap reliably serves a full drink after walking. Tap a lane or use ↑/↓ to switch and return to the tap; hold ←/→ to move along a counter. Tap SERVE (Instant) or hold until full and release (Hold to Fill). Keyboard: 1–4, arrows/WASD, Space or Enter (hold/release). Extra lives at original score intervals. Four original rooms (Coyote Junction, Halftime Social, Amp Yard and Lunar Depot) progress through a 13-stage cycle with distinct crowd patterns and faster subsequent loops. Between rooms, the Tip Express bonus is a six-glass catch challenge without strikes. The original soundtrack is distinct from the modern venues.

## Audio and controls
Original 48 kHz stereo instrumental music for every venue and the menu, stereo bar ambience and venue-specific serving effects. Separate saved music, effects and ambience settings, plus an in-game mute and pause button. Music loops during each shift.
Tap a station, tap the 3D counter or an order bubble, then match the highlighted requested drink; keyboard 1–3, Q/W/E/R. After successful service, selection advances to the most urgent ready order if the previous station has none. Correct service builds combo tips; three missed customers end a shift. Practice has unlimited time and no strikes. Responsive safe-area layout and full-width counter support portrait and landscape. The portrait title image is separately framed to preserve the bartender, shaker and cocktails without stretching or hiding them behind the menu.

## One project, multiple coding assistants

This is the canonical game repository for Android and web. The Google AI Studio React/Three.js experiment in `PaulViscovich/Last-Call` is a reference prototype, not a second production codebase. See [AGENTS.md](AGENTS.md) before editing and [HANDOFF.md](HANDOFF.md) for the current status. Keep both platform builds based on the same Godot source.

## Build and play
- Open `godot/project.godot` in Godot 4.8 or run `godot --path godot`.
- Import and test: `godot --headless --path godot --editor --import --quit`, then `godot --headless --path godot -- --smoke-test --safe-preview`.
- GitHub Actions exports native ARM64 and x86-64 Android APK and WebGL editions, with rendered preview artifacts.
- Debug APKs are intended for testing. If Android reports a signature conflict, uninstall the previous debug APK first.
- Serve the exported browser folder via HTTPS. The compressed engine binary is expanded in the browser.

© PAVSoftworks.
