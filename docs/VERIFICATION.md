# Distrito Cero 1.0.2 verification

## Game checks

The editable project and the published APK's exported Godot resources each passed **344 checks** in Godot 4.7.2 stable. The 245 logic checks cover the map, weapons, movement, waves, enemies, upgrades, scoring, and save data. The 99 graphical checks exercise the menus, field guide, options, touch sticks, aiming, firing, pause, map, upgrades, and results. They also check the Spanish application title and representative Spanish weapon and event labels.

The 21 captured screens from each build have matching PNG hashes. See the [machine-readable test report](verification/test-report.json), [main menu](images/menu.png), [combat](images/combat.png), [tactical map](images/map.png), and [results screen](images/results.png).

| Seed | Steps | Highest wave | Score | Kills | Health |
| --- | ---: | ---: | ---: | ---: | ---: |
| 17 | 3,600 | 2 | 1,210 | 24 | 81 |
| 103 | 3,600 | 2 | 1,240 | 26 | 100 |
| 2026 | 3,600 | 2 | 1,240 | 28 | 81 |

The state hashes for these three seeded runs also matched version 1.0.0. Exporting the unmodified workshop scene produced the same playable map JSON. A profile containing previous records and left-handed settings loaded successfully and saved to the new profile filename.

## Android package

| Field | Verified value |
| --- | --- |
| App name | Distrito Cero |
| Version name and code | 1.0.2 and 3 |
| Application ID | `com.distritocero.supervivencia` |
| CPU architecture | `arm64-v8a` |
| Minimum and target SDK | 24 and 36 |
| Signing schemes | APK v2 and v3 |
| Certificate SHA-256 | `7b0c1b7e6e11730be5991c0d9b2697e5cd835e29fc242518ae0d1f4bb329314d` |
| Bytes | 40,781,118 |

The export passed APK signature verification, ZIP alignment with 16 KiB native library alignment, and the ZIP integrity check. It uses the same certificate as the prior build published in this repository. Check the [APK checksum](verification/sha256-apk.txt) from the project root.

The graphical tests ran in Godot on a virtual desktop display. The APK comparison loads its game resources directly, so it leaves Android installation, vibration, physical multitouch, and device GPU behavior to on-device testing.

## Localization implementation

Player-facing text, title artwork, and signs are in Spanish. Repository filenames, folders, tools, and developer documentation are in English. Version 1.0.2 keeps the same layout, gameplay, application ID, and save format as the previous build.
