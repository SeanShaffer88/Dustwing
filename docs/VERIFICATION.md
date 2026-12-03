# Prototype Verification

Verified on December 3, 2026, Windows host. Engine: `4.7.2.stable.official.ed1daf0bf`, actual GUI editor executable `%USERPROFILE%/AppData/Local/Programs/Godot/Godot_v4.7.2-stable_win64.exe`. The installed console wrapper was avoided using the previously documented paired-executable workaround. Builds/tests used `%USERPROFILE%/Repo/DevTools/Invoke-DevBuild.ps1` with explicit argument arrays and retained logs.

## Completed Gates

| Gate | Observed result | Local evidence directory under `%USERPROFILE%/Repo/DevTools/runs/` |
|---|---|---|
| Final import/compilation | Engine and runner exit 0; stderr empty | `20261203T183427955Z-0a4dc71a4e6349739bad00752bee2d03` |
| Final headless contracts and real route | **65 passed, 0 failed**; engine and runner exit 0; stderr empty | `20261203T183757603Z-251e9453ea22452c9e31905ba52ca7fb` |
| Final native rendered contracts and route | **67 passed, 0 failed**, including two rendered captures; engine and runner exit 0; stderr empty | `20261203T183723886Z-cd2cf15a2a76473ca5d8089efed6e984` |
| Final spawn render | Actual framebuffer **1600 × 720**; image save 0; engine and runner exit 0; stderr empty | `20261203T183758433Z-0d3687ac08b94b8c911123cd3ecb7dcf` |
| Android ARM64 debug APK export | Engine and runner exit 0; export stderr empty | `20261203T183433660Z-0790ac3dd3934ed3bd288bfc72b8896c` |
| Offline Android SDK verification | Helper exit 0; valid true; manifest, alignment, signature, badging and permissions all Pass | `%USERPROFILE%/Repo/Dustwing/work/android-artifact.json` |

Each run directory retains `result.json`, `stdout.log` and `stderr.log`. Runtime source was frozen before the APK export; later changes were confined to excluded test harnesses and documentation. The final source-to-artifact inventory is `%USERPROFILE%/Repo/Dustwing/work/source-build-binding.json`.

## What The Tests Exercise

Pure contracts reject unknown/duplicate rescue IDs, prevent recruitment from counting as rescue, enforce Wisp's closed route and unique pollen collection. Real engine-dispatched contacts prove simultaneous joystick/camera/action ownership, unrelated release handling, cancellation, deadzone reset, pause/resume, layout reset and focus-loss input retirement. Context tests cover line of sight, range revalidation, spool displacement-side rejection, Collect and collision-resolved Land.

The integrated route restarts at the normal spawn, then navigates the actual `CharacterBody3D` using `Input.parse_input_event` touch events. It guides Lumen, physically pushes the spool, guides Wisp through the doorway, waits for Wisp to exit before climbing, rides the real draft to the shelf, guides Thimble and escorts all three into the haven. No player teleport or direct rescue-state mutation substitutes for this route. Separate boundary fixtures explicitly reposition actors and are identified in the harness. They test valid under-roof breadcrumbs, Wisp's physical overhang exit and a legal near-ceiling player center at y=9.84 with the camera inside the room. Wall collisions are checked at 30, 60 and 120 physics ticks per second. These bounds are not frame-rate or device-performance benchmarks.

Independent review found and corrected two boundary issues: upward-offset follower breadcrumbs could enter a ceiling, and an upward-offset camera ray origin could start inside one. Both now use the actual collision-resolved player center. The final regressions exercise those cases.

One earlier native under-roof fixture stopped at approximately `(-6, 4.059436, 3.220313)` while the complete room route still reached three rescues. Its original cause was not established; the failed run remains at `20261203T183337459Z-4e804924f56242dfb71c125b3d5c7f8e`. The harness now isolates its native window from desktop focus/keyboard input, waits for the moved StaticBody transform to reach physics, and records additional stalled-route state. Final isolated native and headless runs passed. Normal game focus-loss behavior is unchanged and separately tested. This does not establish universal solver or hardware behavior.

## Reproduce The Commands

Execute from `%USERPROFILE%/Repo/Dustwing` using the actual executable above:

```text
--headless --path . --editor --import
--headless --path . --fixed-fps 60 --script tests/prototype_tests.gd
--path . --fixed-fps 60 --resolution 1600x720 --position 40,40 --script tests/prototype_tests.gd
--path . --resolution 1600x720 --position 40,40 --script tests/render_smoke.gd
--headless --path . --export-debug Android builds/Dustwing-prototype.apk
```

`tests/prototype_tests.gd` has a 150-second watchdog and exits nonzero on failure. The exact counted sentinel is `DUSTWING_TEST_RESULT passed=N failed=0`. CI rejects zero tests and engine script/error output.

## Artifact And Offline Android Evidence

APK: `%USERPROFILE%/Repo/Dustwing/builds/Dustwing-prototype.apk`.

- Size: **28,423,807 bytes**.
- SHA-256: `DF95138251F49576560C83D185660E349EC53B9D4D946747FE94DBBB24A05C46`.
- ABI inventory: **arm64-v8a only**.
- Manifest package: `com.seanshaffer.dustwing`; version name `0.1.0-prototype`; version code `1`.
- Minimum SDK **24**; target SDK **36**; landscape; debug-signed.
- Permission output contains the package line and **no requested permissions**.
- Test scripts, work files, docs, build files and CI files are excluded from the APK. Godot's MIT license text is included, with its license URL visible on the pause/completion screen.

Offline inspection used Android SDK Build Tools 36.0.0 and Microsoft JDK 21.0.13.103. All five SDK steps returned exit 0. Manifest inspection emitted the stock-template warning: `resource com.godot.game:mipmap/themed_icon for config 'anydpi-v26' is a file reference to 'res/mipmap-anydpi-v26/themed_icon.xml' but no such path exists.` This warning is preserved; the APK otherwise passed the helper's bounded checks.

Final scene images are `work/dustwing-bedroom.png`, `work/dustwing-flight.png` and `work/dustwing-rescued.png`, each decoded at 1600 × 720. Their hashes are retained in the respective runner records.

## Limits

No ADB server, installation, phone or emulator execution occurred. Physical Galaxy S24 Ultra startup, multitouch comfort, Android pause/resume, thermal behavior, frame time, accessibility and broad GPU compatibility remain unperformed. Host rendering and synthetic input do not prove those properties. ZIP alignment is not an ELF 16 KiB segment-compatibility qualification. Debug export is not store eligibility or a release. Asset structural checks may retain Unknown for unsupported SVG decoding; actual Godot import and host rendering establish only this project/engine case. GitHub CI and independent final review are recorded separately by the controller.
