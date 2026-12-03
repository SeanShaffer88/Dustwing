# Dustwing Android Prototype Contract

Approved scope: one original full-3D bedroom, a tiny moth player, touch flight, three moth rescues and a complete replayable rescue loop. Engine is pinned to Godot 4.7.2, GDScript, Compatibility rendering and ARM64 Android landscape. Default target is Galaxy S24 Ultra; device access is not implied.

The lower-left floating joystick owns its initiating finger until release/cancel. A separate right-side finger rotates yaw and clamped pitch. Action fingers do not steal movement or camera ownership. Layout, pause and focus changes clear input. Release returns to neutral hover. Takeoff transitions from Perched to Flying; Land validates support and descends through normal collision movement. Camera rays shorten the follow offset at solids.

Environmental interactions are range- and line-of-sight-checked at activation, with stable priority: Push, nearest eligible Guide, nearest Collect. Push is restricted to the spool's front, away from its displacement destination. There are exactly three unique moth IDs. Guide recruits; only physical arrival in the window haven rescues. Wisp requires the spool route to open. Thimble waits on the high shelf near the fan-lift route. Followers use bounded player breadcrumbs and collision; obstructed breadcrumbs stop movement rather than teleport through the room.

The moving light accumulates exposure with a warning before returning the player to the last perch. Resetting the player clears input and preserves completed rescues. Restart restores the full puzzle, collectibles and rescue state. Pause stops simulation and requires neutral keyboard input on resume; focus return never automatically resumes.

World, input, character, visuals and pure rescue state are separate modules. No import starts background work. No network service, analytics, account, ads, paid features or external asset dependency is included. No alpha tag or release is created. The initial image is art direction; procedural low-poly presentation is the bounded prototype implementation.

Acceptance gates: real import/compilation; counted tests for state, input ownership and contextual boundaries; actual touch-dispatched physics navigation through the three rescue routes; rendered host scene/route captures; Android ARM64 debug APK export and offline manifest/alignment/signature checks; independent artifact review. Physical-device startup, performance, lifecycle and ergonomic qualification remain unperformed unless separately authorized with an explicit device.
