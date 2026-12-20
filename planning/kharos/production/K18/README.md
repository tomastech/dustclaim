# K18 · Defending the crossing

[Play the drill](../../../../tests/KharosPressureTest.tscn) · [Encounter and input sequence](../../../../tests/KharosPressureTest.gd) · [64 combat traces](Pressure.csv)

[Watch the six 4× approaches](Defense.mp4) · The light probe starts the reel. The line attack starts at 2.87 s, withdrawal at 6.87, heavy interception at 9.40, the counterattack at 13.75 and loss and recovery at 17.17. Refreshed native 1280 × 800 movie output at 60 fps. Encoding took 35 s and the capture process reported three resources retained at exit. Playback does not measure live frame pacing.

On first contact a Kestrel tries to tag freight at the vein. A Vanguard takes the junction. A Bastion approaches the refinery from beyond rover range. **Unload defeats the light probe and the line attack. The gunner can still hit your intake after delivery.** Use a rover to intercept it or attack its forward plant. These are isolated Kharos IV exercises. The campaign stays peaceful.

## Play

Use Godot 4.8 in a disposable copy with a fresh profile. **P** starts or pauses. Camera, orders, armour, cooldowns, sensors and projectiles are the field systems. The encounter supplies the scout, opposing crew and weakened Eastern outpost from [K11](../K11/README.md).

```sh
HOME="$(mktemp -d)" godot --path . res://tests/KharosPressureTest.tscn -- --play --line --fast
```

- Pick `--light` or `--line`. Omit both for the Bastion. Add `--damaged` to begin with 120 HP on the intake. Omit `--fast` for 1×. Use `--reverse` for the opposite bearing.
- Make the decision yourself, or add one of `--unload`, `--escort`, `--reinforce` or `--raid`. Escort commits the command rover to focus fire. Reinforce also sends the other starting Vanguard. Raid targets the visible 168 HP intake. Scripted escorts Hold after the break. All three combat replays then send the loaded crawler home.
- If the plant falls, rebuild Silica Refinery on its surviving slab and order Unload when construction finishes. The four automated loss cases recovered all 100 units 23.93–23.98 simulation seconds after the attacker reached home.

## What was visible

The passive control puts a 90 HP crawler on Hold at Vein 01 with 100 ore. The scout reveals the enemy and the existing danger cue sounds. At 39 m from a fixed objective, the attacker stops briefly before committing. It can engage by ordinary sight and weapon range. There is no pursuit order bound to a hidden worker. A spotted, empty bin ends a freight attack. Taking one, two or three 28-point hits respectively turns each vehicle around. The heavy assault also breaks after 24 simulation seconds or on loss of either intake. Returning units can fire within range. No second wave spawns.

| Threat | Reach | Sight → commit → first hit at 1× | Time to first hit at 4× after sight | Passive result |
|---|---:|---|---:|---|
| Kestrel | 10 m | 1.37 → 6.08 → 9.55 s | 2.02 s | One 14.4 HP hit then retreat |
| Vanguard | 12 m | 1.60 → 5.05 → 9.47 s | 1.95 s | Crawler lost at 14.02 s |
| Bastion | 17 m | 2.65 → 4.90 → 10.15 s | 1.87 s | 304 of 1,600 plant HP left. The damaged control loses its plant on the first hit. |

All 64 commitments happened in live friendly sight. Reversing the camera changed none of the 32 paired outcomes. Against the Bastion at 1× a single escort took 194.4 damage. Committing both Vanguards shortened the fight from 11.40 to 9.53 s after staging. Counterattacking broke the attack at 7.67 s without damaging the heavy unit. These scripts act one display step after the warning. They establish opportunities, not a human success rate.

The ledger uses 60 display steps per second and simulation seconds for all event columns. A blank is an absent event before the end of observation. Incoming is the first hostile discharge or friendly health loss. Outgoing is the first hit on the attacking vehicle. Raids hit its refinery instead. The damaged case records the loss before the separate rebuild. A truce control calls the attack off before any warning or hit.

In a clean copy `python3 .umpire/game.py test KharosPressure Sentry Fire Impact Field Combat` passed. The separate `python3 .umpire/game.py sentry` disposable browser export passed Build, tap, comma, breach and retained commands. Browser Sentry covers alert controls separately from the native encounter. No changes were made to scheduled campaign attacks, distributions or the running preview.
