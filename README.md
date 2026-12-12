# Dustwing

Guide three lost moths to a moonlit window in a small Android exploration prototype.

**On this page:** [Start here](#start-here) · [Guide](#help-and-reference)

## Start here

There is no published Android download here. Open the source project in the Godot version listed below.

An Android exploration prototype about a tiny moth guiding three lost moths to a moonlit bedroom window. Built with **Godot 4.7.2**, GDScript and the Compatibility renderer. All bedroom geometry, moth models and the icon are original procedural or vector art. The approved concept image is an art-direction reference; this prototype uses simple low-poly geometry.

## Play

Install the supplied `Dustwing-prototype-0.2.apk` manually on an Android ARM64 device. This debug-signed prototype uses package `com.seanshaffer.dustwing`, version `0.2.0-prototype` (code 2). The APK predates the 0.3 features below. Those features are in the source tree. The game does not contain ads, accounts, analytics or network features. The build does not request Internet or storage permissions. Installation and physical-device testing are separate from the offline checks performed here.

- Touch anywhere in the lower-left play area to create a **floating joystick**. Drag to move; release to stop walking or coast briefly before hovering in flight.
- Swipe the right side to rotate the camera. While flying, forward movement follows the camera's yaw and pitch: look up to climb, down to descend. Sideways movement stays level.
- Tap **Takeoff** while perched. **Land** appears when a valid surface is close below.
- **Guide**, **Push**, **Roll Pencil**, **Release Tie**, **Redirect Fan**, **Listen** and **Collect** appear when the corresponding target is reachable. Actions are revalidated when pressed.
- Choose **Luna**, **Maple**, or **Hawk** when you start a new save. Change your moth from the pause menu. All three fly the same way.
- Tap **II** to pause. Focus loss also pauses; resume explicitly. The pause/completion menu includes Reduced Motion, Sound and Haptics toggles. Restart Bedroom resets the entire puzzle.
- The game saves settings and rescue progress to the app private folder. Close the game and open it again. The same rescues, pollen, props and settings return. Restart Bedroom clears the saved progress and saves the fresh start.
- Sound is made in code. No audio files ship with the game. Short tones mark takeoff, landing, guidance, pollen, rescues and danger. A soft loop plays in the background. Haptics use the phone vibration motor on the same events. Both have menu toggles.
- A doorway in the right bedroom wall leads to a second room, the **Nursery**. It is a quiet room with a crib, a chair and its own perch. It holds no rescue and no pollen.

For host playtesting: **WASD** moves, hold **right mouse** and drag to look, **Space** takes off/lands, **E** activates the context action, **Esc** pauses. The floating stick and action circles also accept left mouse input.

A game controller also works. The left stick or D-pad moves. The right stick looks. **A** takes off or lands. **X** or **B** activates the context action. **Start** pauses and resumes.

## Help and reference

<details>
<summary>Usage and troubleshooting</summary>

## Bedroom Route

The bedroom is wider and taller around the original rescue route. The door, its knob, and the drawer handles give you familiar objects to judge your size against. The window, nursery doorway, and rescue stops stay in place.

1. Find **Lumen** on the bedside table. Tap Guide; recruitment starts following but does not count as a rescue.
2. Approach the front of the large spool and tap Push. Guide **Wisp** from the newly opened storage nook. Back away from the nook before climbing so Wisp can follow through the doorway.
3. Follow the pollen to the upward desk-fan draft. Hover in the draft to gain height, then fly toward the high shelf and Guide **Thimble**.
4. Lead the moths around the shelf and into the **Moonlit Haven** at the window. Each counts only after physically entering the haven. Three unique arrivals complete the bedroom.

Pollen can be gathered with Collect. A moving light warns before returning the player to the last perch. Completed rescues remain safe; following moths remain in the room. Furniture provides cover. There is no feeding mechanic.

## Explore After The Rescue

Choose **Keep Exploring** after the third arrival to keep the same bedroom, three rescued moths and existing puzzle progress. Optional discoveries remain available; the completion screen does not repeat. Restart Bedroom begins a new rescue instead.

- Roll the pencil from its safe contact point near the bedside table's front edge. It becomes a fixed, walkable ramp to the bed. If an actor occupies its route, make room first.
- Redirect the desk fan toward the window, or restore its original upward draft. Direction blends over 0.4 seconds. The original rescue route uses the default upward mode.
- Land on the lampshade, picture-frame ledge or curtain ledge to scout. The existing high shelf is another perch.
- Release the curtain tie near the right side of the window to reveal a pollen pocket. The window haven remains accessible throughout.
- Collect **15 pollen total**: the original 12 plus three optional perch discoveries. One stays hidden until the curtain opens.
- Listen to each of the same three rescued moths for one original short line. These encounters add no extra rescue IDs.

Flight banks visually, preserves a brief release glide and settles into neutral hover within 0.6 seconds in the tested fixed-step scenarios. Landing adds a short mesh-only settling pulse. Reduced Motion disables banking, landing pulses and curtain/fan/mote decorative movement while reducing wing amplitude. It preserves movement physics and the moving-light hazard; the camera never rolls with the moth.

## Develop

Use the exact **Godot 4.7.2 stable** editor and matching export templates. No plugins, external asset downloads or runtime packages are required. Open `project.godot`, import, and run `main.tscn`.

```powershell
godot --headless --path . --editor --import
godot --headless --path . --fixed-fps 60 --script tests/prototype_tests.gd
godot --path . --resolution 1600x720 --script tests/render_smoke.gd
godot --headless --path . --export-debug Android builds/Dustwing-prototype-0.2.apk
```

The host's `godot.cmd` or console wrapper may not work; use the actual editor executable if necessary. `builds/` and `work/` must exist for export/capture commands. Configure the editor's Java SDK and Android SDK paths; do not commit local editor settings, signing keys or credentials. The prototype uses the prebuilt Android APK export template, not a Play Store AAB pipeline. Tests run locally and in CI; they explicitly reject zero-test runs.

## Modules

- `game_session.gd`: unique rescue, recruitment, puzzle and pollen state; no I/O.
- `touch_controls.gd`: finger ownership, camera gestures and touch HUD.
- `moth_controller.gd`: character collision, flight/perch transitions and camera collision.
- `bedroom.gd`: procedural rooms (bedroom and nursery), collision, world queries, moving light and fan.
- `main.gd`: session composition, contextual validation, breadcrumb followers and pause/replay.
- `moth_visual.gd`: original animated moth geometry, separated from movement.
- `save_store.gd`: one save file for settings and progress. The game keeps saves it cannot read and shows a warning instead of replacing them.
- `sound_bank.gd`: procedural event sounds and the ambient loop; no audio files.
- `haptics.gd`: vibration hooks for phone and controller, behind one enabled flag.
- `controller.gd`: game controller sticks, D-pad and buttons, with a test override.

See [The Light Relay](docs/LIGHT-RELAY-DESIGN.md) for the planned one-bedroom game. Its day/night cycle and layout changes are not in the current prototype. See `docs/PROTOTYPE_SPEC.md` for the contract and `docs/VERIFICATION.md` for measured checks and limits.

## Prototype Limits And Licenses

This is a first playable prototype, not final art or a store release. No physical Android performance, multitouch comfort, lifecycle, accessibility or broad GPU compatibility is claimed. No phone was accessed by the build or offline verification. Sound feel, vibration feel and controller feel on a real device are not yet qualified. The nursery is a quiet scouting room; it adds no rescue, pollen or story content. Breadcrumb following is bounded and collision resolved; followers may wait at an obstructed turn, so backtrack to guide them around furniture.

Original project source and art use the MIT license in `LICENSE`. The Godot engine uses the MIT license; its copyright and license notice is retained in `GODOT_LICENSE.txt`. Official engine source: https://github.com/godotengine/godot, pinned build: https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable. Godot's bundled third-party notices are available at https://godotengine.org/license/. No Mister Mosquito code, assets, branding or levels are included.

</details>
