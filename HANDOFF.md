# Development handoff

## 2027-01-01 — v0.6.5 correct studio branding lockup
Both Info and Help use the existing official studio mark left of a stacked PAVSoftworks wordmark and Remember motto; Info adds the website and release version on the next line, matching the established Kami Kazi Drive 2 layout. The game title remains separate. Changed main.gd, project version, export presets, Actions, README and handoff. Original logo asset, gameplay, controls, help content and app identity unchanged. Local Godot import and full smoke suite pass; reference-card geometry verified at 360×640, 640×360, 720×1280 and 1280×720 (all three Help tabs and Info), with the logo to the left and the motto under the wordmark; deferred sizing keeps footer and scroll area inside the card. CI renders and physical phone installation remain to be checked.

## 2027-01-01 — v0.6.4 shared reference cards and studio branding
One scrollable Help card with three tabs (Controls, Last Call and OG Arcade) covers real gameplay, controls, serving options, lives, scoring, tips, progression, audio and exit behavior. Added Help/Info to the venue picker, OG options, settings, both pause and results screens, and interlinked the reference cards. Back/Done returns to the origin, including paused gameplay, keeping the compact live HUD. Reused exact PAVSoftworks PNG from Kami-kazi-drive-2 (public/kkd2/pavsoftworks-logo.png, blob b35b32eab95f775af1d7508902bddf98e88b9a2a), company motto and website. No game rules changed. Changed main.gd, retro_options.gd, help_content.gd, branding art/import, project, presets, Actions, README, HANDOFF. New navigation, tab, pause and render checks; verify on Android.

## 2027-01-01 — v0.6.3 Last Call identity and Info screen
Standardized the user-facing name to Last Call, including launcher label, Godot project and generated browser title, menu, documentation, and release filenames. Removed the old subtitle and added INFO beside How to Play and Settings, with version, platform and PAVSoftworks credits. Existing app package ID, icon, save filename and web export entry path remain unchanged; native desktop migrates a previous save only when the new one is absent. Changed project.godot, export presets, main.gd, shader comment, Actions, README, AGENTS and HANDOFF. Added metadata and actual exported-label checks, Info navigation smoke test and portrait/landscape Info renders. Physical-device verification remains pending.

## 2027-01-01 — v0.6.2 launcher art
Replaced the former LC! monogram with original high-contrast chrome shaker and amber cocktail artwork. Added a dedicated padded adaptive foreground for the 432px Android mask; the project and regular launcher icon share the new square artwork. Includes the v0.6.1 exit confirmation and all previous game features. Changed icon.png, icon_adaptive.png, export presets, Actions, README and HANDOFF. The physical device launcher is still to be verified.

## 2027-01-01 — v0.6.1 Android exit confirmation
Main-menu Android Back now displays a prominent safe-area-aware exit banner on the first press; only a second press within three seconds closes the app. A zero-initialized deadline cannot cause a first-press quit. Expiry, touch, screen navigation and app background/focus loss cancel the confirmation. Gameplay pause/resume and options navigation are preserved. Added smoke tests for the first press, timeout, cancellation and safe-area bounds; added portrait and landscape confirmation renders to CI. Changed main.gd, export presets, Actions, README and HANDOFF. Physical Android system-Back testing remains to be done.

## 2027-01-01 — v0.6.0 rear-row visibility and portable controls
Modern portrait reserves a dedicated rear walking aisle; the first counter is lowered and rows redistributed without changing rail widths or the fourth row. Backbar and wall setback are determined by camera projection and maximum character height; portrait rigs are 1.22× vs 1.10×, with a subtle shader-based fill/rim and quieter floor contrast. Landscape geometry and OG layout unchanged. Shared direction buttons now use generated image icons rather than missing Unicode glyphs on Android WebView. Updated modern_lane_room.gd, modern_floor.gdshader, patron_motion.gdshader, patron_rig.gd, retro_arcade.gd, main.gd, export presets, Actions, README and HANDOFF. Regression tests check projected head-to-shelf clearance, actor clipping, rotation, playable controls, and preview all four rows occupied; physical Android browser test still pending.

## 2027-01-01 — v0.5.9 compact OG landscape
OG landscape rail length is capped by the visible board height (1.40×) plus a 76% width ceiling; all four rows are centered with a gentle 2.7% taper per row. The side areas receive subtle original venue wall bays; lane numbers and active bracket follow the rails. OG portrait, modern mode, controls, simulation, audio, progression, and assets remain intact. Updated retro_board.gd, main.gd, export presets, Actions workflow, README and HANDOFF. Regression tests cover landscape cap, centered rails, taper, rail selection, clipping and ultrawide safe areas; physical phone testing still pending.

## 2027-01-01 — v0.5.8 consistent portrait composition
Both modes now share normalized portrait lane centers and a larger common control deck. Modern uses fixed horizontal world span and scaled row separation instead of shrinking the counter length to fit tall screens; OG uses gentler taper. The existing landscape framing, gameplay and audio are retained. Regression smoke tests cover 16:9 and tall phone safe areas.
## 2027-01-01 — v0.5.7 startup and venue-transition optimization
- Bakes all 17 production rig meshes/skins/pose metadata offline using the unchanged sculpting routine; loads these from compressed resources in Android/Web exports and retains a developer-only runtime generation fallback. CI regenerates the 17 .res files and validates Web PCK paths. No artwork, mesh detail, audio, or rules changed.
- Frame-separated opening venue geometry/texture/rig/audio preparation behind menu, true progress on early click or uncached practice/restart. Preloads next venue data during gameplay and stages a single isolated 3D scene during the existing level-clear break; adopts the prepared room/camera without touching live game state. Fallback construction if the next room is not ready. Retains only one queued room and removes dummy actors before play. No extra round timer or score changes.
- Avoids building unused legacy 3D room in normal startup, avoids redundant all-screen layout at launch, preserves graphics settings. 
- Changed patron_rig.gd, bake_patron_rigs.gd and UID, lounge.gd, modern_lane_room.gd, modern_lane_board.gd, modern_lane_arcade.gd, main.gd, CI workflow, .gitignore, export presets, README and HANDOFF. Local tests and CI verify baked rig shape/count, menu/loading/restart/transition state and score/life preservation. Physical Android and mobile browser first-click performance and memory use still need validation; no promise of eliminating GPU-driver stalls. Review PR before merging.
 
## 2027-01-01 — v0.5.6 high-contrast modern gameplay objects
- Replaced the tiny gold tip coin with a larger rectangular green cash stack and dark edging. Full glasses are orange/amber with a foam top; returned empties are bright cyan with a hollow opening. Larger sliding-glass meshes, and dark bases/lips provide contrast without changing collision, spawn, score, timing or collection rules. Diner countertops now use a darker slate/teal finish with lower sheen; all other room palettes and OG remain unchanged.
- Files: modern_lane_room.gd, main.gd (all-eight-venue color, actual positions, empty/full shape, pool lifecycle, and cash tip collection/score/cooldown tests; Diner collectible preview flag), Android CI workflow (two new Diner renders), export presets, README and handoff. Verify native renders, Android readability/performance and PR before merging main.

## 2027-01-01 — v0.5.5 enlarged modern graphics and dimensional venue décor
- Preserved v0.5.4 counter length and difficulty. Lowered camera pitch and tightened framing (18% smaller orthographic vertical span in landscape, 7% in portrait); raised customer/bartender scale to 1.10 and moving glass scale to 1.38. Verified actual projected extents at six sizes and tested movement/input and opening difficulty.
- Added a modern-only batched 3D scene dressing class: base cabinetry and handles, projecting shelves, individually shaped bottles and glassware, recessed original venue artwork, trim and light strips, plus distinct saloon/pub/diner/tiki/biker/nightclub/space/Oktoberfest side seating, barrels, booths, plants and tables. The side wings appear only when there is enough width beyond the entrance and service aisle, maintaining portrait clarity. No extra actionable customers or obstacles. Kept OG untouched and existing music.
- Files: modern_venue_dressing.gd and UID, modern_lane_room.gd, main.gd (all-venue décor/size/clearance tests), export presets, workflow, README and handoff. Local import and full smoke tests pass. Inspect rendered Android/Web preview orientations and actual phone performance/legibility before merging main.

## 2027-01-01 — v0.5.4 modern compact counters and gentler opening
- Shortened modern physical rails by scaling available width to 74% and capping it at 14 world units (4-unit portrait minimum); kept narrow depth, opposite-side actors, unobstructed service aisle and responsive projection. Side walls now frame the room rather than the counter group.
- Early Level Rush begins with two customers rather than four, six total, guest advance .032 instead of .063 normalized units/sec, arrivals 4.4 instead of 2.25s, empty returns .145 instead of .28, and a .13 instead of .075 catch window. Later levels build up gradually through all eight venues; practice and endless modifiers retained. Full-slide speed remains unchanged, and OG state and visuals are untouched.
- Changed modern_lane_state.gd, modern_lane_room.gd, main.gd (compact geometry and real timed early-stage simulation), export presets, workflow, README and handoff. Check automated smoke, physical phone ergonomics and PR before merging main.

## 2026-12-31 — v0.5.3 modern counter separation
- Narrowed all eight modern venue countertops from 1.40 to .84 world units, preserving full-length cup rails. Repositioned tap fittings and entrance thresholds; patrons now travel on far-side paths and bartender occupies the near service aisle, facing across the counter when idle. Bartender lane change routes around the actual right end instead of passing through a bar. Original rules, assets, audio, controls, OG mode retained.
- Modified modern_lane_room.gd, main.gd (real actor path and geometry checks), export presets, workflow, README and handoff.
- Check import, headless scene regressions, all orientation renders and native phone ergonomics before merging main.

## 2026-12-31 — v0.5.2 OG cabinet graphics
- Refreshed only OG presentation using its own original four venues and sprite atlas. More colorful room-specific palettes, original illuminated house signs, wall fixtures, solid shaded counter faces, larger distinct full/empty mugs, and correctly layered customers behind counters and bartender in front. Existing angled lanes, normalized collision coordinates, original rules, audio, difficulty, pause, mute and two-thumb controls unchanged. No commercial screenshots or assets imported.
- Modified retro_board.gd, main.gd (layout assertions and preview flag), export presets, workflow, README and handoff. Expanded visual regression renders to all four OG venues.
- Verify actual phone portrait/landscape and all venue previews; physical Android testing remains pending.

## 2026-12-31 — v0.5.1 numbered levels and facing
- Level Rush and Endless Rush start directly in the first venue. Each level clear visits the next bar; level 9 wraps to the first bar, continuing with higher crowd speed, faster returns and shorter arrival intervals. Scores/lives carry. Practice retains the venue picker and no-strike rules. The difficulty ramp approaches playable limits independent of venue number.
- Modern volumetric customers now face the actual world-space direction of motion, including pushback and departure. Bartender follows real movement along counters and between lanes. Stationary guests stop walking; stride cadence reflects speed. Existing original assets, audio and OG edition retained.
- Files: modern_lane_state.gd, modern_lane_room.gd, modern_lane_arcade.gd, patron_rig.gd, main.gd, README.md, Android workflow and export presets.
- Extended smoke coverage for real menu routing, two circuits, monotonic difficulty, retained score/lives, music/theme changes and actor-facing vectors. Review APK and web on a physical Android device before merging main.

## 2026-12-31 — v0.5.0 modern lane rush
- Career, Endless and Practice now launch ModernLaneArcade/ModernLaneState rather than the former three-station order matcher. Shared serving simulation uses four independent 3D counter islands with cups, pushback, hand-tracked sipping, returns/tips, misses, a moving bartender, projected lane touch and the v0.4.12 two-thumb deck. Modern Instant Serve defaults on, with saved Hold to Fill option in pause. Career clears a tour of all eight original venues; Endless stays at selected venue and escalates; Practice has no strikes. OG state, art, controls and options retained; previous order matcher retained as a developer regression path.
- ModernLaneRoom/ModernLaneBoard use existing original photographic wall and volumetric rig art, actual modeled counters, lights/shadows, themed materials, tiled/wood floor shader and dynamic orthographic framing. Existing music, venue-specific serving effects, audio controls and high/performance graphics retained. No commercial title art, exact maps or music copied.
- Tests: import, full old/OG regression and new projected lane, actual input, sliding/catch, pause, career/music progression, practice/endless checks. Camera pitch, span and yaw are checked against both rail ends and standing actor bounds, including 1920×720 ultrawide. Review phone orientation screenshots and physical Android performance and ergonomics before merging main.

## 2026-12-31 — v0.4.12 OG two-thumb controls
- Replaced ambiguous WALK/TAP labels with a compact arrow-only directional pad, reachable by the left thumb, and a large SERVE action at the right edge in both orientations. Increased footer target heights while respecting safe areas, preserved the fill meter below its short FILLING/RELEASE label.
- Routed OG gameplay screen touches independently by finger ID; suppressed duplicate synthetic touch-mouse footer events, preserved real mouse and keyboard input, and cleared held inputs on pause/reset. Modern mode and all rules, audio, art and options unchanged.
- Added layout geometry and two simultaneous touch tests, including single launch, pointer release, fill-ready text, synthetic mouse suppression and pause cleanup. Full import/headless game smoke suite passed. Physical device verification remains pending. Continue reviewing integration/google-patrons before merging main.

## 2027-01-01 — v0.4.11 Google UI sync
- Reviewed Google companion Last-Call at d7bf367178b784c9bda2e6912a242169f10f785b. Its Godot UI patch is based on v0.4.8; applied a three-way merge to canonical v0.4.10, preserving the v0.4.9 portrait framing and v0.4.10 Easy Instant Serve.
- Added direct projected station and floating order bubble touch/click, matching recipe highlight, urgent-order focus, concise menu labels, grouped OG controls and live pour meter below the label. Skinned rig, shader and lounge match the existing implementation except trailing whitespace; retained them. No separate Vite/React/Three.js game copied.
- Added actual viewport input, highlight and focus assertions plus OG group bounds/fill meter checks. Android/Web share this code. Continue on integration/google-patrons and review physical-device behavior before merging main.

## 2027-01-01 — v0.4.10 OG Instant Serve
- Instant Serve uses the normal press action (single deliberate tap) and explicitly enables touch-to-mouse input. Relaxed/Easy Instant Serve returns the bartender to the tap if walking/away; Hold to Fill and stricter difficulties retain the original tap requirement.
- Tests now route real synthetic touch/mouse events through the viewport and verify Easy/no-fill one-shot behavior, scoring a customer, auto-return from walking, and hold/release.
- Continue on integration/google-patrons. Device test remains required before merging into main.

## 2027-01-01 — v0.4.9 portrait title fit
- Fixed the title image on tall mobile screens in the integration/google-patrons PR branch. Portrait uses a dedicated proportional hero frame; crops only the empty left side while preserving the subject and full height. Landscape framing and all gameplay/audio remain unchanged.
- Added portrait safe area, artwork boundary, focal crop and orientation regression assertions. CI builds Android, Web and menu previews.
- Continuation: review v0.4.9 on Android and Web before merging the integration pull request into main.

## 2026-12-31 — Consolidation candidate, v0.4.8
- Canonical repository: PaulViscovich/Bartender-Mayhem, stable branch `main`. Previous v0.4.7 base: 4602ab3d3e7d423151bba06335b0ea1c71ed7f34.
- Legacy Google prototype: PaulViscovich/Last-Call at bf227c2b0fd3b8fe66d14ec2d1603aa50284d287. Keep intact as a backup. It is a separate React/Three.js/Vite application, not a mergeable revision of the Godot game.
- Carefully ported the Google prototype's Godot patron animation patch (patron_rig.gd, patron_motion.gdshader, lounge.gd); fixed skeleton setup and portable shader interpolation. Retains existing gameplay and original art/audio. No wholesale prototype or commercial arcade recreation imported.
- Updated smoke tests to verify the actual skinned mesh, bones, geometric depth, and departure rotation; existing checks remain. Pull requests now trigger the existing build workflow.
- Status: integration candidate proposed for review, not a production release. Verify Android and Web build results, rendered character quality, and physical device performance before merging. The live site is unchanged. See the PR for current test results.
- Next session: review the integration PR, test the APK/web previews, merge if approved, then begin further work from the updated main. Use the same canonical repository and retain this handoff process.
