# KASARGI — Godot native rebuild

This directory is a native Godot 4.5 project. It is not an HTML/WebView game.

## Open
Open this folder in Godot 4.5+ and run `scenes/main.tscn`.

## Current vertical slice
- Native 3D renderer, third-person CharacterBody3D controller, mobile touch movement/look, keyboard fallback.
- Old-town street, bus stop, bus, canal, skyline, street furniture, NPC quest chain and save file.
- Android landscape orientation and mobile-compatible GL Compatibility renderer.

## Asset pipeline and licensing
The target art direction is a Central Asian town with a detailed modern skyline. The current checked-in scene is a playable blockout, not a finished art pass. The planned environment source is Quaternius Downtown City MegaKit (CC0; 300+ modular pieces; glTF/FBX/Blend; the publisher states Godot 4.5 support for its Source project): https://quaternius.com/packs/downtowncitymegakit.html
Do not represent the current blockout as a final high-detail asset build. Replace the placeholder buildings, bus and NPC silhouettes with imported licensed glTF assets before calling this release-ready.

## Build
The GitHub Actions workflow validates the project with Godot headless, configures the Android SDK and Java paths for Godot, and exports a signed debug APK for arm64 Android devices. The APK is published as the `KASARGI-Android-APK` workflow artifact when the export job succeeds.
