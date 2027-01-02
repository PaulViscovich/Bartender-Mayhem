# Last Call v0.6.6 — code and performance audit

Baseline: Godot 4.8, v0.6.5, Git commit `86c9f0585e886d43274f2b05defaafe2e4e79873`. Scope: both arcade modes, the shared HUD, modern renderer and startup/venue preparation, the legacy regression-only simulation, and Android/Web export configuration.

## Findings and changes

| Priority | Finding | Revision |
|---|---|---|
| High | Modern UI rewrote retro HUD strings, then replaced them with modern strings; re-fit font metrics and projected all badge coordinates every frame, twice updating the notice. | Shared state signature, mode-specific text functions; cached layout/viewport/selection inputs; one board update per frame. |
| High | Modern SubViewport continued rendering static game frames while paused. | One final update on suspension, resize or quality change, then no continuous rendering; restore updates on resume. |
| Medium | OG rebuilt unchanged venue scenery and emitted a rectangle per active pixel in every glyph. | Separate retained background canvas invalidated by room or size; original glyph bitmap atlas using nearest filtering. Counter, people, glasses and overlay still draw in their established order. |
| Medium | Modern loop concatenated guest arrays, repeated node lookups, assigned lane accent materials each frame and re-created a drinking glass per service. | Reused live-ID map, cached rig references, lane selection invalidation, one retained held glass per active patron, reused existing loose glass/tip pools. Actor destruction owns its held prop. |
| Medium | Duplicate arrow images were generated for modern and OG; game speed calculations repeated per returning glass. | Shared four-arrow texture cache, one normal return displacement per state tick. |
| Maintainability | Hidden meaning in gameplay formulas, stage-table columns, device layout ratios, prep stage numbers and duplicated save/audio settings. | Named constants with documented units, stage field enum, preparation enum, shared layout tokens and save constants. Explicit art coordinates, authored palettes/mesh geometry/stage table data, mathematical bounds, and test fixtures remain literal data. |

## Repeatable local CPU measurements

Run with the same Godot version, hardware and baked rig resources. The harness constructs the actual production scene, uses eight visible patrons (one sipping), a full glass, a return and a cash tip. It warms up, takes five samples of 900 iterations each, and prints the median microseconds/update. It does not submit actual display frames and therefore **cannot establish FPS, GPU gain, battery/thermal impact or mobile performance**. Timings vary with worker load.

| CPU update | v0.6.5 baseline median | v0.6.6 first measured median | Change |
|---|---:|---:|---:|
| Unchanged modern HUD | 200.61 µs | 2.70 µs | 98.7% less CPU time |
| Eight-patron modern scene synchronization | 286.20 µs | 133.41 µs | 53.4% less CPU time |

These values are indicative measurements, not absolute performance guarantees. The static OG draw reduction and paused viewport change are structural improvements, not timed GPU results.

```sh
godot --headless --path godot --editor --import --quit
godot --headless --path godot -- --smoke-test --safe-preview
godot --headless --path godot -- --preparation-test --require-baked-rigs --safe-preview
godot --headless --path godot --script res://tests/performance_audit.gd -- --safe-preview
```

The benchmark also hashes 2,400 seeded simulation updates in each of five OG difficulties plus Level Rush, Endless and Practice. It verifies all eight hashes against v0.6.5; hash input includes scores, RNG state, guests, drinks, returns, departures, tips and events. Smoke checks cover hold-to-fill, controls, lives, stages, scene geometry, venue transitions, score persistence, paused resize and Help/Info. Local preparation test passes with baked rigs. CI builds Android and web and produces the actual rendered screenshots for review.

## Remaining work and guardrails

- Profile sustained Android native and Android browser gameplay on representative hardware. Record frame time (median, 95th/99th percentile), CPU/GPU split, draw calls, RAM and thermal behavior in busy scenes, venue transitions and paused menus. High-resolution 3D geometry, shadows, skinning and transparent glass rendering may be GPU-bound. Do not arbitrarily reduce art or audio.
- The initial headless benchmark reports shutdown ObjectDB/resource warnings in both baseline and revision; not evidence on its own of an in-game growing leak. Run longer real-device memory soak tests and inspect retained resources before declaring memory leak-free.
- The main controller remains large and includes a regression-only legacy order-matcher. Incremental separation into a smaller controller, menu/reference view and test modules is a future maintainability improvement; avoid a high-risk full rewrite.
- Major gameplay and shared layout tuning is named now. Remaining visual construction/animation/shader data is intentionally kept close to its art definitions; review any remaining unexplained behavioral numeric literals on future edits. Math identities and art coordinates are not gameplay magic numbers.
