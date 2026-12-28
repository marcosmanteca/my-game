# AGENTS.md · District Zero

## Project

District Zero is an offline, top-down survival game with waves of infected enemies and twin-stick touch controls. It uses Godot 4.7.2 stable, GDScript, and GL Compatibility.

## Language

Write menus, HUD labels, prompts, notices, build tool output, documentation, and new file and folder names in English. Check artwork for baked-in lettering and inspect representative gameplay screens after text changes. Keep package IDs, engine resource UIDs, and legacy save identifiers compatible where required.

## Where to work

- Start from `project.godot` and `main.tscn`. The startup script `src/main.gd` creates the city and user interface.
- Gameplay, audio, and profiles live in `src/game/`. Menus, HUD, and input live in `src/ui/`. City rendering and signs live in `src/city/`.
- The game reads `assets/world/map.json`. Use `workshop/City.tscn` for visual editing. Review the output from `tools/city.gd` before applying map changes.
- Keep caches, signing keys, and local builds out of Git. Preserve import settings and license notices.

## Test and release

Import with `godot --headless --path . --import` and start the game from the editor with F5. Run `python3 tools/verify.py` for logic tests and add `--visual` to exercise the interface. Check the release assets with `--apk`. For an independent debug install, use `python3 tools/build_apk.py build/local-test.apk --debug --side-by-side`.

The only player download on `main` is `build/DistrictZero-1.0.1-arm64.apk`. The download page should list the game version, APK size, Android 7.0 or later, and ARM64 support. Hosting outside the private repository requires an approved distribution location. The application ID is `com.distritocero.supervivencia`. Verify the ID, version, signing certificate, and checksum before replacing the download. Update `README.md` and `docs/verification/sha256-apk.txt` with the build. Follow the [README](README.md) for SDK requirements and Android device testing.
