# Version 0.2 Prototype Verification

Verified December 3, 2026 on Windows with Godot **4.7.2.stable.official.ed1daf0bf**, Compatibility renderer, Microsoft JDK 21.0.13.103 and Android SDK Build Tools 36.0.0. Final gate commands used the awaited `%USERPROFILE%/Repo/DevTools/Invoke-DevBuild.ps1` runner and actual engine `%USERPROFILE%/AppData/Local/Programs/Godot/Godot_v4.7.2-stable_win64.exe`. No Android device was accessed.

## Final Gates

Every engine and runner exit below was **0**, with empty engine stderr. Full stdout, stderr and result records remain under `%USERPROFILE%/Repo/DevTools/runs/`.

| Gate | Result | Run directory |
|---|---|---|
| Current-source clean import | Passed from a new source copy without `.godot/`, build outputs, screenshots or signing inputs | `20261203T192328237Z-6435c2e04cf34952b9c92a69c3bff873` |
| Current-source clean headless suite | **165 passed, 0 failed** | `20261203T192345544Z-cf9cae57dc25456f83bc1195ace4e84d` |
| Native rendered suite | **170 passed, 0 failed**, including five image-save assertions | `20261203T192135688Z-6e401f5037614854805bd29261cb80db` |
| Spawn render | Actual **1600 × 720** framebuffer; image save 0 | `20261203T192603390Z-beb39b45b19b4c9e8312b31fc8c54dbf` |
| ARM64 debug APK export | Completed, signed and engine-verified | `20261203T192346735Z-35c54475702f4f03ae42f2a830140ce5` |
| Offline Android SDK checks | Helper exit **0**, valid **true**; manifest, alignment, signature, badging and permissions each **Pass**, each tool exit **0** | `%USERPROFILE%/Repo/Dustwing/work/android-artifact-0.2.json` |

The final clean source is `%USERPROFILE%/Repo/Dustwing/work/clean-import-0.2-camera`. It contains only project/main/export files, the original icon, Godot notice, six runtime scripts and two tests. Runtime files were frozen before export. `%USERPROFILE%/Repo/Dustwing/work/source-build-binding-0.2.json` records their SHA-256 identities and final APK hash. Subsequent edits were documentation and CI only.

## Exercised Behavior

The original no-teleport rescue route remains: actual engine-dispatched multitouch steers the real collision body to Lumen, opens the spool, guides Wisp physically out of the storage nook, rides the default upward draft to Thimble and escorts all three into the haven. Recruitment does not count as rescue. Duplicate/unknown IDs, unique pollen, LOS/range revalidation, support-checked landing, roof/camera boundaries, pause/focus/layout input retirement and 30/60/120 Hz wall bounds remain covered.

New contracts cover Completion → FreeExplore occurring once, the retained three-rescue outcome, resumed household motion, cleared contacts, post-completion pollen collection, known/unique Listen encounters, pause, puzzle reset and retained Reduced Motion. Optional puzzle fixtures deliberately reposition actors and are separate from the required no-teleport rescue route.

The suite activates Roll Pencil through actual contextual touch, rejects occluded/out-of-range/paused/duplicate uses and occupied player/follower sweep volumes, then **physically walks the fixed ramp from table to bed**. Fan tests verify bounded finite wind, actual neutral-flight displacement and the 0.4-second direction blend at 30, 60 and 120 Hz. Curtain pollen is hidden/unavailable before release; the action rejects an occupied volume, reveals the point and permits collection afterward.

A connected actual touch-flight sequence **lands through collision on the lampshade, picture-frame and curtain ledges**. Flight tests at 30, 60 and 120 Hz cover bounded bank/speed, initial release momentum, neutral settlement, combined power plus draft, neutral draft preservation, level camera, non-finite look rejection, transition clearing and matching movement with Reduced Motion enabled. Fixed-step coast observations retire the final integration before inspection; they are not physical touch-latency measurements. Landing feedback changes the mesh envelope without moving its collision body.

## Visual Review And Camera Fixes

Actual host captures were inspected separately from the approved generated mockup. The mockup is art direction, not running-game evidence. Five rendered route images show flight, completion, the walked bridge, a tight-camera boundary and free exploration near the opened curtain. A separate spawn capture uses the same final runtime. All are **1600 × 720**; hashes remain in runner records.

Independent review caught close-camera self-occlusion. The final code hides only the local moth mesh below a 0.7-unit camera gap, restores it above 0.9 and retains state between thresholds. Seven regressions cover near-wall hiding, restoration, hysteresis, pause and Reduced Motion.

Non-solid curtain cloth exposed a second boundary. Conservative camera-only bounds cover fold sway and follow the opened pocket cover. Camera rays use numeric mask **9** (world bit 1 plus camera-only bit 8); character movement/landing remain mask **1**. Tests verify separation, a legal curtain-perch origin outside those bounds and a room-facing camera in front of the cloth. The final PNG was visually reviewed: room and HUD are visible again, with some foreground geometry expected at this close perch.

World labels hide closer than 3 camera units and beyond 14, preventing nearby enlarged labels from covering HUD warnings. Reduced Motion removes visual banking/settling/curtain/fan/mote animation and reduces wing amplitude while preserving movement and moving-light rules. The camera never rolls with the moth.

## Final Artifact

- APK: `%USERPROFILE%/Repo/Dustwing/builds/Dustwing-prototype-0.2.apk`.
- Size: **28,436,095 bytes**.
- SHA-256: `D5DAB72CBD38E4C079EFE37151FFB4630FB45BC295F3361614434AE7AB23CE6B`.
- Package `com.seanshaffer.dustwing`; version `0.2.0-prototype`; code **2**.
- **arm64-v8a only**; minimum SDK **24**; target SDK **36**; landscape; debug-signed.
- No requested permissions, Internet, storage, ads, accounts, analytics or external service.
- Tests, work files, build outputs, docs and CI are excluded. Godot's MIT notice is included.

The manifest step retains the stock-template themed-icon warning about `res/mipmap-anydpi-v26/themed_icon.xml`; every SDK step returned exit 0. The warning is preserved rather than claiming an absence of diagnostics.

The original `builds/Dustwing-prototype.apk` is preserved with SHA-256 `DF95138251F49576560C83D185660E349EC53B9D4D946747FE94DBBB24A05C46`. Its evidence remains in `VERIFICATION-0.1.md`. Intermediate 0.2 exports were superseded by the camera fixes and are not the final artifact above.

## Reproduce And Retained Corrections

Use these argument arrays with the actual executable from the selected source directory:

```text
--headless --path . --editor --import
--headless --path . --fixed-fps 60 --script tests/prototype_tests.gd
--path . --fixed-fps 60 --resolution 1600x720 --position 40,40 --script tests/prototype_tests.gd
--path . --resolution 1600x720 --position 40,40 --script tests/render_smoke.gd
--headless --path . --export-debug Android builds/Dustwing-prototype-0.2.apk
```

The watchdog is 150 seconds. Tests exit nonzero on failure and print `DUSTWING_TEST_RESULT passed=N failed=0`. CI rejects zero tests and script/error output.

The initial import reported a Bedroom preload failure. Early direct GUI shell probes were not reliably awaited and do **not** establish engine success. An awaited `--check-only` located an extra indent at `bedroom.gd:235`; a targeted correction removed it. A resting pencil initially overlapped spawn and failed its position regression; moving it to z=5.0 removed that overlap. A later test-only Dictionary inference error was corrected from exact stderr. Failed records remain in `20261203T190035229Z-ab93e44b99c94580a61036149deccbe9`, `20261203T190410557Z-a3a877c8221548de89c6ae69cb4b5b4d`, `20261203T190424658Z-1f2d5f5bf3c243fc9c62aa23817e490f` and `20261203T192108064Z-a4225b6a9255412d8eb6a651f21d1b4f`. Final gates use awaited runner evidence. Read-only process inventory found no surviving Godot processes after the bounded probes.

## Limits

No ADB, installation, emulator or phone execution occurred. Galaxy S24 Ultra startup, physical multitouch comfort, Android lifecycle, accessibility, thermal behavior, latency, frame time and broad GPU compatibility remain unperformed. Host rendering and synthetic input do not qualify them. ZIP alignment is not ELF 16 KiB segment certification. This is a debug prototype, not a Play Store AAB or release. No alpha tag/release is created. GitHub CI and independent final audit are recorded by the controller.

## Larger bedroom

- The main room grows from 18 × 20 × 10 to 24 × 25 × 14 Godot units. Expand west, away from the nursery, and rearward, away from the window. Do not scale the whole scene: that would stretch rescue paths and support/collision geometry, make the same route slower, and alter coordinates without improving familiar size cues.
- Windows Godot 4.7.2: 212 baseline checks, 218 after the change, zero failures. The added tests check flight through the old boundary, collision on the expanded shell, and the tall hall door. The earlier three-moth route, fixed-rate wall collision, camera clipping, saves, and nursery access still pass.
- Two isolated 1600 × 720 Compatibility renders verified the scene at the real spawn and from floor level. OpenGL used the desktop GPU. No phone performance, exported APK, or playtest evidence is claimed.

## Player moths

- The picker and the original 3D models share the same wing outlines. Luna takes its long green tails from the [luna moth](https://mdc.mo.gov/discover-nature/field-guide/luna-moth). Maple uses pink and cream from the [rosy maple moth](https://www.lsuagcenter.com/articles/page1757952911273). Hawk takes its orange flashes and swept wings from the [hummingbird hawk-moth](https://butterfly-conservation.org/news-and-blog/species-of-the-month-humming-bird-hawk-moth). No reference images ship with the game.
- The choice is visual only. A missing or unknown moth in a valid older save falls back to Luna. The game keeps unsupported or unreadable saves untouched under its usual rules. Opening the picker does not write the save; choosing a moth or taking the first-run default does.
- Windows checks cover first launch, canceled taps, all three silhouettes, switching in pause, unchanged player position and collision, and restoring the selection from disk. The desktop renders are not a physical Android test.
