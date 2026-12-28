# District Zero · 1.0.1

District Zero is an offline survival game for Android. Fight waves of infected enemies in a quarantined city, collect weapons and supplies, and choose upgrades to survive longer. Version 1.0.1 presents the game in English, including its menus, field guide, combat messages, and in-game signs.

[Download the Android APK](build/DistrictZero-1.0.1-arm64.apk) · Android 7.0 or later · ARM64 · OpenGL ES 3.0

Open the APK on GitHub and select **Download raw file**. The download requires access to this private repository. The app ID remains `com.distritocero.supervivencia`. Android requires a matching signing certificate to update an installed copy. Back up your records before removing any installation.

![District Zero during the first wave](docs/images/combat.png)

## Open the project

1. Install Godot 4.7.2 stable with GDScript support.
2. Import `project.godot` in the project manager and let the editor import the assets.
3. Press **F5**, then choose **Play**. On desktop, move with WASD or the arrow keys, aim with the mouse, fire with left click, reload with **R**, and dodge with **Space**. On Android, drag the movement and aim sticks. Settings can swap the sticks for left-handed play.
4. Open **Field Guide** for the full control list, weapons, infected types, and survival tips.

## Architecture

| Path | Responsibility |
| --- | --- |
| `main.tscn`, `src/main.gd` | Startup, menus, pause and focus changes, and construction of the runtime city and interface |
| `src/game/` | Run state, waves, weapons, enemy behavior, collisions, audio, and local profiles |
| `src/ui/` | HUD, field guide, tactical map, touch and desktop input, and panel drawing |
| `src/city/` | 3D city, English wayfinding signs, actor rendering, and camera |
| `assets/world/map.json` | 121 static objects and their collision layout |
| `assets/models/kit.glb` | Editable mesh kit. The import script keeps the reference meshes until the kit or its import settings change |
| `workshop/City.tscn` | Editable map view with the `Overview` camera |
| `test/`, `tools/` | Deterministic gameplay tests, graphical tests, map tools, and Android export |

The game uses GL Compatibility and a 1280 × 720 reference viewport. It saves records and settings locally in `user://profile.json` and can read the previous profile when upgrading. Keep existing gameplay state values and save keys compatible when moving or renaming code. Future user-facing content, file and directory names, command options, and documentation should be in English. See [AGENTS.md](AGENTS.md).

## Edit the map

Move individual nodes in `workshop/City.tscn` on X/Z and rotate them in 90-degree increments around Y. Avoid changing the group transforms. Extract the proposed layout to `build/map.edited.json` and review it before copying it into `assets/world/map.json`.

```bash
godot --headless --path . --script tools/city.gd -- extract
godot --headless --path . --script tools/city.gd -- create --replace
```

The second command regenerates the workshop from the playable map. Use `--replace` with `extract` when you intend to overwrite the previous proposal. Sign locations are defined in `src/city/signage.gd`.

## Verify a build

```bash
godot --headless --path . --import
python3 tools/verify.py
python3 tools/verify.py --apk build/DistrictZero-1.0.1-arm64.apk --visual --captures build/screenshots --report build/test-report.json
sha256sum -c docs/verification/sha256-apk.txt
```

Use Python 3.10 or later. Set `GODOT` or pass `--godot` when the Godot executable is outside your PATH. Graphical checks require a display. On headless Linux, run the visual command under `xvfb-run -a`. The APK comparison runs the exported Godot resources through the same game and interface checks on desktop. A test on a physical Android device is needed for hardware-specific behavior. See [Verification](docs/VERIFICATION.md).

## Build for Android

Install the official Godot 4.7.2 export templates, OpenJDK 21, the Android SDK, Platform Tools, and Build Tools 36.0.0. Set the Java and Android SDK paths in Godot's editor settings. The Android preset exports ARM64 with minimum SDK 24 and target SDK 36.

```bash
python3 tools/build_apk.py build/local-test.apk --debug --side-by-side
```

The side-by-side flag uses a separate application ID so test data stays separate. For a signed release, set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` in your environment, then run `python3 tools/build_apk.py build/release.apk`. Keep the keystore and credentials outside the repository. When publishing an update, verify its signature, version, application ID, and checksum.

Godot's notice is in [notices/Godot.txt](notices/Godot.txt). Barlow Condensed is distributed under the [SIL Open Font License](assets/fonts/OFL.txt).
