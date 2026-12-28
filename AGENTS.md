# AGENTS.md · Distrito Cero

## Project

Distrito Cero 1.0.0 is an offline survival game with a top-down camera, waves of infected enemies, and twin-stick touch controls. It uses Godot 4.7.2 stable, GDScript, and the GL Compatibility renderer.

## Where to work

- Open `project.godot` in Godot and press F5. The entry scene is `main.tscn`. Its script, `src/main.gd`, sets up the menus, controls, and city at runtime.
- `src/game/` handles waves, combat, loot, and player profiles. `src/ui/` contains the HUD, menus, and input. `src/city/` renders the city.
- The game reads `assets/world/map.json`. To edit the map visually, use `taller/Ciudad.tscn` and `tools/ciudad.gd`. Review the generated JSON before applying it.
- Preserve resource UIDs, import settings, and licenses. Keep editor caches, signing keys, and test builds out of Git.

## Test and build

From the repository root, run `godot --headless --path . --import` to import assets and `python3 tools/verificar.py` to run the logic tests. Add `--visual` when testing with a graphical display.

For a local Android test build, run `python3 tools/compilar.py build/local-test.apk --debug --paralela`. Release builds use the Android export preset and external signing credentials. See [README.md](README.md) for SDK setup and build commands. Before publishing, test installation, startup, touch controls, and save data on a physical ARM64 device.

## Game download

The player download on `main` is `build/DistritoCero-1.0.0-arm64.apk`. On the download page, show **Distrito Cero 1.0.0**, **Android ARM64**, **40.8 MB**, and **Android 7.0 or later**, with one button linking to the APK. This repository is private. Use an approved download host if players need access without a GitHub invitation.

The Android application ID is `com.distritocero.supervivencia`. Android requires a matching signature for in-place updates. Before replacing the download, verify the application ID, version, signature, and SHA-256 checksum. Update the download details in `README.md` and the checksum in `docs/verificacion/sha256-apk.txt` in the same commit.
