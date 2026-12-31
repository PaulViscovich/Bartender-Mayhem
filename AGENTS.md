# PAVSoftworks — Last Call: Bartender Mayhem
This repository is the single source of truth, whether work is performed by ChatGPT/Codex, Google Antigravity/Gemini, or a human developer.

## Project boundaries
- The production game is Godot 4.8 (GDScript), in `godot/`. Android and web must use this same game source and gameplay rules.
- `godot/project.godot` is the entry project. The Android and web export presets and GitHub Actions are already configured.
- Preserve the modern game and its original OG retro mode, eight distinct venue designs, original audio and art, saved scores and settings, touch/keyboard controls, phone safe areas, pause and mute. Preserve the current app identity and PAVSoftworks branding.
- Never replace the Godot project with a React, Three.js, Kotlin, or other independently generated game. A web-only experiment may inform a Godot implementation; it is not the production game.
- Use the game's existing original assets; do not copy commercial game art, exact level designs, branding, or copyrighted music. Keep venue-specific original tracks and effects.
- Do not commit credentials, build output, or Godot import caches.

## Handoff procedure (every assistant session)
1. Fetch the latest `main` and read `README.md` and `HANDOFF.md`. If continuing unfinished work, inspect the recorded branch and commit before changing anything.
2. Create a descriptive feature branch from the latest main or continue an agreed existing feature branch. Do not force-push, delete branches, or overwrite another assistant's edits.
3. Implement requested edits in the existing Godot project, test, and inspect the diff. Prefer small, coherent commits. Run the commands below; report any skipped tests.
4. Update HANDOFF.md with work completed, exact files changed, tests, known issues, and what remains. Commit and push all completed work and open a pull request. Do not treat a local preview as a release.
5. Review tests and the PR before merging into main. If a tool is unable to select a feature branch, edit via a repository-capable coding environment or provide a patch for review instead of pushing a replacement project to main.

## Verification
From repository root:
```sh
godot --headless --path godot --editor --import --quit
godot --headless --path godot -- --smoke-test --safe-preview
```
Use the established GitHub Actions Android/web workflow for export and inspect render previews (both phone orientations, OG and modern mode). Do not claim device testing if only automated smoke tests or exports ran.
