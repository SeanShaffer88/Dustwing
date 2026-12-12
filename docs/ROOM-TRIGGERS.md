# Dustwing: A Bedroom That Moves

Proposed encounters for [the one-bedroom Light Relay](LIGHT-RELAY-DESIGN.md). Nothing on this page is in the current build.

## What to take from each game

| Reference | Lesson for Dustwing |
| --- | --- |
| [Grounded: the Hedge and its ziplines](https://news.xbox.com/en-us/2020/09/30/grounded-content-update-ziplines-hedges-and-pumpkins-oh-my/) | Build routes at different heights through an object that stays recognizable. The bed can be a floor tunnel, a quilt ridge, and a sheltered climb. |
| [Tinykin: bridges and ladders inside a house](https://www.playstation.com/en-us/games/tinykin/) | Make the result of an action visible. When a pencil comes to rest against the bed, players can see where it leads without reading an instruction. |
| [It Takes Two: household appliances as encounters](https://www.nintendo.com/en-gb/Games/Nintendo-Switch-games/It-Takes-Two-2265759.html) | Give each machine one distinct effect on the route. Dustwing's vacuum is a passing human chore, not a boss. |
| [Little Nightmares: sound, shadow, and oversized rooms](https://en.bandainamcoent.eu/little-nightmares/little-nightmares) | Let players sense a threat while in cover. In Dustwing, the cue must also be visible with the sound off. Keep the tension, not the horror. |

Borrow principles, not levels, characters, or assets. Use the bedroom's existing landmarks and simple original object shapes.

## Three obstacle types

1. **Steady cover.** A quilt seam guides a floor crossing; a book gap and the space under the dresser are reliable shelters. The moth can steer and recover there even with no charge.
2. **Daytime changes.** One object starts in a new position on the next night. A closed book removes a perch; a chair left out provides a stepping stone. This is the main difference between levels.
3. **Events during a night.** The room stays recognizable, but a routine temporarily opens, closes, or redirects one crossing. Do not combine events until each is enjoyable on its own.

## Ceiling fan: a gale above the bed

- **Warning:** From a protected shelf edge, see the pull chain swing and the curtain lift outward before the fan reaches speed. A motor whine reinforces the cue. The steady desk-fan lift and the warned ceiling-fan gust must look different.
- **Decision:** Take the longer route under the desk, or enter the visible outer edge of the gust to glide toward a lit landing. Do not require flying against maximum wind or waiting for one perfect beat.
- **Effect:** Apply a fixed, bounded wind field for one burst. The center pushes away from the open crossing; the edge carries the moth toward the alternate perch. The player keeps steering, and the camera does not roll or shake. The gust then winds down; no collision geometry moves.
- **Recovery:** An overcommit sends the player and companion to their last shared safe perch. The nearby floor fallback stays open and a completed rescue is never lost.

## Vacuum: a sweep that leaves a new path

- **Warning:** Show the moving shadow of the nozzle and dust sliding along its marked lane before it enters that lane. The switch click and motor swell are backup cues. Teach the first pass from a stable hiding place.
- **Decision:** Pull into the shoe or book gap to let the nozzle pass, or keep moving via a raised furniture route. Do not make the player enter the suction to advance.
- **Effect:** Use one authored pass and one lightweight object, such as a loose sock. After the nozzle passes it pulls the sock clear of a low opening. Move the sock into its new position only after both moths are outside the space it crosses; hold or finish it without collision there until they move away. The under-dresser shortcut stays open for the rest of that night.
- **Recovery:** Return to a reachable safe perch if caught. Keep completed rescues and avoid replaying the full vacuum sequence just to take the unchanged route.

## Fairness rules and first playtest

- **Quiet → Warning → Active → Settled.** Start each event at a known approach after the first safe viewing position, not on a real-time or random clock. Repeat the same sequence when the night is retried. Pause freezes the phase and its cues. Keep the first two-night comparison focused on the daytime book change; prototype the ceiling fan separately before adding it to a night.
- Show the warning, affected area, and safe exit at once. Give at least 2.5 seconds as a first test value, then tune from measured time to shelter on touch controls. Do not apply force before the warning ends. Make the warning work muted, without color, and in Reduced Motion (steady outline instead of fast motion).
- Prefer a local, quick recovery over lost progress. A usable alternate route must remain open, including for the companion. Never move a solid over either moth or reverse a successful route with no warning.
- Test on touch with no instructions: could players point to the safe side before the first burst, explain why they were pushed, and choose a different route next time? If they feel ambushed, fix the cue or shelter before adding another event. If they only stand still waiting, turn the safe detour into a useful route.
- Build the ceiling fan first: it can reuse the existing airflow behavior and needs no moving solids. Only add the vacuum when the fan works for new players; moving cover makes the vacuum the riskier encounter to build and tune.
