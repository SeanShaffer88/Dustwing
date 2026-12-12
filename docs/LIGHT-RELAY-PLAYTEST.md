# Dustwing: First Two Nights

Design and playtest brief for [The Light Relay](LIGHT-RELAY-DESIGN.md). Proposed, not yet playable. **The second night should reward knowing the first night, without letting the player repeat it on autopilot.**

## What the player actually does

One bedroom. One rescue per night. One visible daytime change. Start with a five-to-seven-minute first run as a tuning target, not a time limit. Luna, Maple, and Hawk have the same routes and movement.

| Beat | What the player sees and does |
| --- | --- |
| **1. Borrow light** | Start on the bedside table, close to a steady lamp. A moth tucked into the spool nook answers with two quick wingbeats and a visible movement at the opening. The player can walk over, take one short flight, and land under the lamp without having to cross any danger. |
| **2. Read the room** | Move the existing spool aside and guide the moth out. From nearby cover, the player sees one reading-lamp sweep go past the quilt. The next quiet gap, the lip of the bed and the open book are visible before takeoff. |
| **3. Choose a route** | The quick route uses the desk fan and the open book's top edge as a perch before the dash to the sill. The quiet route goes under the bed, then up a sheltered ramp to a steady charge point. It takes longer but does not depend on a timing window. |
| **4. Get the other moth home** | The companion stops at a shared safe perch only when the next crossing is blocked. It catches up on its own on a clear path. At the sill it lands beside you, opens its wings, and answers with the same two wingbeats, now in the open. The success sound and visible reunion, not a results screen, make the rescue feel done. |
| **5. Look again** | Dawn shows a hand closing the book. At the next night the landmarks and controls are the same. The familiar book no longer offers an intermediate landing. Either use the visible desk edge for the high route or switch to the under-bed path. No other route, light strength or hazard timing changes for this comparison. |

Draw the first room map around those links. Use the existing table, fan, spool and window for orientation. Keep the night-two desk-edge alternative reachable without a perfect flight. Show the difference from the same camera angle before and after dawn. The daytime scene is short and skippable; if skipped, the closed book is still evident before takeoff.

## Rules that keep the rescue fair

- **Charge is a flight budget, not a health bar.** Only powered flight spends it. Begin with enough to reach the first perch with plenty left. Try six to eight seconds full and about a second to recharge. Aim for the usual hop to use no more than two-thirds of a full charge. Tune from actual flight times. Glide and walk at zero charge; a stopped player should never need to wait just to continue.
- **Escort without babysitting.** Watch for the other moth to leave cover when it can follow, not a blinking status meter. It holds under cover if the path is unsafe; give it a clear flutter if the player needs to turn back. Keep the existing Guide action; add no separate follower controls in this build. Avoid making the follower lag the reason an otherwise valid crossing fails. If obstacle timing and breadcrumb following conflict, fix that before adding narrower routes.
- **One mistake costs one crossing.** Return to the last shared safe perch with enough charge to try the leg again. Never undo a completed rescue or save an unfinished hazard pass as if it were complete. The reading lamp must give enough notice to reach cover using touch, not just keyboard. Teach its moving edge visually as well as with sound.
- **Replay is an invitation.** At the window offer Continue and Replay Night. Retry begins in the same state and uses the same cues. Never lock progression behind a score, speed threshold, or perfect rescue. Start the next night from the same launch perch; the window remains the refuge and finish. Do not send the player through the menu or moth picker between nights.

## Build order and stop conditions

1. Make a single leg feel good: takeoff, land at a steady lamp, short recharge, glide and recover when empty. Validate old saves and the three moths. Keep the current rescue prototype as a fallback until the first night is playable.
2. Place the two readable routes and one companion. Test both directions with touch. For the existing enlarged room, verify the rear safe boundary before placing a mandatory route there; the older out-of-room guard still uses a smaller depth than the new collision shell.
3. Add the open/closed book change as two authored states of one object in the same scene. Test collision, perch position, follower passage and pause/retry for both states. Keep the ceiling fan and vacuum out of this comparison; test them as separate encounters only after the two nights read clearly.
4. Give five new playtesters the first two nights without explaining the trick. Observe their first charge, first shelter, and second-night route before asking what changed. Look for most players to spot the book change before committing, all players to recover from empty charge without restarting, and at least two to choose a replay. These are prototype decision gates, not forecasts or a passage to release.

If players stall at lamps, make refills faster or replace the meter with a single longer glide. If they ignore the safe route, improve what they can see from the ground instead of adding rewards. If the two nights feel identical, improve the book change rather than adding more nights. Apart from the two routes and one change, leave progression, currency, additional rooms and new controls out.
