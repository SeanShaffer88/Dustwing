# Dustwing: The Light Relay

**Pitch:** You are a moth in a giant's bedroom. Learn when it is safe to move, borrow light for the flight, and get another moth home before the room changes again.

**Status:** Direction for the next playable test. The larger bedroom is implemented. The day/night cycle, layout changes, light charge, and the relay below are not implemented. Keep the existing rescue mode for comparison; its optional nursery is not part of the new game. Do not bring the paused 0.3 save work into this experiment.

## Why play?

- **See the familiar from a different size.** The shade of a bedside lamp is a roof; the gap under a book is cover; a fan is a lift. Make each big object either a reliable landmark or a choice. Keep long sightlines without requiring long stretches of empty flight.
- **Read the house, not a timer.** A person reading moves the lamp. A shadow across the quilt and a creak warn of it. A clever player can use the interval rather than just hide when told.
- **Get someone else through.** The satisfying moment is seeing the rescued moth emerge from the dark after the player makes a route work. No combat, feeding, or item grind.

The source reference is [Mister Mosquito](https://store.playstation.com/en-us/concept/10010951): ordinary human activity becomes a challenge at insect scale. Dustwing uses that scale and timing, not its characters, levels or objectives.

Sean's room-scale references are **Re-Volt** and the **Army Men** games. Use them as a level-design principle: ordinary objects become terrain. Let the player skim along a quilt seam, slip under a dresser, and climb a fallen pencil. Put routes through and around familiar objects instead of widening the empty space between them. Use original rooms and art.

## The repeatable loop

1. **Scout** from a perch: find the next warm light, the other moth, and the warning that a hazard is about to move.
2. **Commit** to a route. Take a longer, safe path under the bed, or use the fan and a gap in the lamp sweep to cross the room in the air.
3. **Relay** the rescue: lead it from cover to cover. At a marked perch, the moth can wait safely while the player scouts the next leg. Reuse the Guide button for the next departure; no new combat or companion controls.
4. **Arrive** at the window. The other moth settles in the sill, adds its light to the scene, and gets a brief musical response. Save your result only through the existing safe save path.

### Borrow light, never lose health

- A steady warm pool fills the player's flight charge when they perch in it. The first test starts full. Aim for a noticeable refill within about one second. During a refill, dust motes pull toward the wings; a soft chime and a small ring near Takeoff confirm full charge.
- Only powered flight costs charge. At zero, the moth can steer a gentle descent and walk anywhere it could before. No damage, instant drop, or loss of a completed rescue. Place a reachable safe perch and a walking recovery route below every aerial commitment.
- A moving reading-light sweep is a hazard, not a charger. Distinguish it by a moving striped edge and an audio cue, not color alone. Stable lights use a still pool with a clear perch marker. Reduced Motion removes decorative pulses, not warning information. Sound is never required.
- Start with around six to eight seconds of powered flight on a full charge. Place safe pools so the long route has ample reserve and the shortcut has a readable choice. Tune against actual route times before making the meter stricter.

## One room, many nights

The entire game takes place in the same bedroom. **A night is a level; daytime is what changes the next level.** After a rescue, the player returns to the window haven. A short, skippable sunrise-to-dusk scene shows an ordinary daytime action changing the room. Before the next launch, the player can look for what changed from that safe perch. There is no real-time waiting or daily login. Apply daytime layout changes only at the safe perch between levels.

Keep the bed, window, starting lamp and major landmarks fixed. Change one everyday object between nights, enough to open a route, take away cover, or move a usable perch. A book closed in daylight can remove an aerial step; a chair pulled out can create a new ridge and leave the floor route exposed. Show the cause through an object silhouette, sound, or a short view from the sill. Never make the only clue a color or a sound.

Author the layouts and bedtime routines; do not randomize placements. Retrying a night restores its exact layout, hazard timing and start state. Moving to the next night applies the new layout while the player and companion are safe. Every layout needs a reachable charge point, one ground recovery route, and an unobstructed way to finish. A good change makes a familiar route worth reconsidering, not relearning the whole room.

Between-night changes are the main difference between levels. The [obstacle and stage trigger plan](ROOM-TRIGGERS.md) also describes a warned ceiling-fan gust and a vacuum pass for later playtests. The first two-night test isolates the book change.

## First playable: The Last Page

The [two-night playtest brief](LIGHT-RELAY-PLAYTEST.md) defines the first minute, the two routes, the rescue payoff, and what to test before adding another night.

One enlarged bedroom, two consecutive nights, and one daytime change. Build Night 1 first as a complete short rescue. Then use the same room and controls for Night 2. The human can stay off-camera; a lamp pivot and a page-turn cue are enough.

```text
Warm table lamp -> Book-gap cover -> Trapped moth -> Window haven
                    |                              ^
                    +-- Under-bed safe route -------+
                    +-- Fan lift / sweep gap -------+
```

- **First minute:** land and refill at the starting lamp; safely see one sweep from cover. Find the moth without a list of chores.
- **First rescue:** open the existing spool passage. Test the safe route first as well as a shorter fan route. Both must be possible with the same controls. A missed sweep returns the pair to the last safe perch; the player can retry without replaying the whole room.
- **Night 2, The Closed Book:** during daylight someone closes the propped book. Its sloping cover is no longer an intermediate perch on the fan route. Now the player can glide via the desk edge or take the sheltered floor route. Keep the bedtime routine the same in this first comparison so players can read the layout change itself. Let players replay either night without rewatching the transition.

## What earns more development

- A new player can point out a safe light and tell it apart from the sweep without reading an explanation.
- A new player can hit empty charge on either route, reach a safe perch, and finish without restarting.
- The safe route and the fan route are both used in playtests. Check whether players can name the moved object and explain how it affects their route. At least two of five fresh players voluntarily retry to try another route or replay a night. Watch why they retry; this is a decision gate, not a success forecast.
- A full playthrough ends with the companion visibly safe, not just a counter advancing. Test touch reach, warning readability, recovery, and sustained performance on an explicitly selected Android device before declaring the slice ready.

Prototype in order: light recharge and safe recovery; one complete two-route rescue; one daytime change and a second night. If players simply wait at lamps, shorten the refill or remove the meter before adding more rules. If both nights play the same, strengthen that one layout change before adding any nights. Keep all future levels inside the bedroom. Defer more moth types and progression until the relay earns them. Keep the existing offline Android and Godot direction.
