# K26 · Recovering a load on Kharos IV

**The last 100 ore changed the winner.** Moving at the first sighting let the crawler unload before the refinery fell. Waiting for the damage report left 9.8 seconds to build a 20-second replacement. Both runs started 50 shares behind East. They finished 50 ahead and 50 behind respectively.

## What the player sees

The existing damage report now suggests a response. Locate tracks the friendly vehicle or its carrier, including while Build is open. It preserves current selection, speed and orders. A press that outlives its incident cannot jump to a replacement alert. The report reveals no enemy position. An operator can then select the affected unit, use Unload, move it away, send an escort or order an available SkyCrane to rescue a badly damaged unit.

A damaged refinery keeps its normal output while operational. Fix quotes the actual repair cost or shortfall. No refinery disables Unload, leaving Hold intact. A replacement needs credits and enough time to finish. A second working refinery changes the suggestion to unloading elsewhere. The command panel also accounts for power and turret outages. The depleted standings show the shortfall and a prompt to escort the last loads. All of these changes use the existing commands, hit reports, wear, scars, repair rules, payouts and rank calculation.

## Six staged decisions

[All twelve traces](Recovery.csv) use the [K18 crossing](../K18/README.md), seed 173, the Kinetix crew, two rivals and manual control. The drill enables conflict, places a loaded crawler, sets starting damage and sends one real attacker. These scripted scenarios do not estimate the frequency of attacks in the peaceful campaign. Times are simulation seconds from the staged start, at 60 display steps per second. The pairs below give 1× then 4×.

| Stage | Decision and result |
| --- | --- |
| Save a load | The 500 HP crawler was holding position. Its first report arrived with Build open at 9.467 / 9.400. Locate, select and Unload banked 100 ore at 13.450 / 13.333. |
| Lose the escort | The 19 HP command rover fell at 8.583 / 8.533. Unload banked 100 at 12.567 / 12.467. The reserve appeared at full health 18 seconds after the loss, without a new purchase. |
| Lose the crawler | The 90 HP hauler lost all 100 ore. With no foundry, a second refinery cost 600 of 1,220 CR and supplied a healthy crawler after 20 seconds. This trial stops at replacement. The bare site decays from 60% integrity. Paving a new site first would cost another 180 CR. |
| Lose the refinery | A Bastion destroyed the operating 120 HP intake at 10.150 / 10.133. After its withdrawal, rebuilding on retained paving cost 600 CR at 19.300 / 19.267. Unload delivered 100 at 43.283 / 43.200. |
| Final haul | A staged 20-second depletion grace began at 3,975 versus 4,025. Unloading at sighting, 2.650 / 2.667, delivered 100 at 6.633 / 6.600. First place with 4,075. |
| Miss the haul | Same standings and attack. Waiting until the plant fell left too little time. The existing result was Seams depleted, rank two with 3,975. |

Blank times indicate that the event did not occur before the run stopped. Credits are sampled at the stop, so a delivery and a later sale can appear in separate steps. The first report column records the first hit even when an earlier sighting prompted the decision.

## Matched captures

Native Godot Compatibility at 4× with Motion Off and muted sound. The narrow view uses the touch layout. The earlier capture predates the final K25 presentation. Both use the same camera fixture, which injects the last three states to isolate the readout. Locate after ten display steps moved from a 0.452 m miss to 0.000 m at both widths. These are native layout comparisons, with no physical handset claim.

| State | 320 × 800 | 1200 × 750 |
| --- | --- | --- |
| Build open under fire | [Before](RecoveryBefore-320x800-UnderFire.webp) · [After](RecoverFinal-320x800-UnderFire.webp) | [Before](RecoveryBefore-1200x750-UnderFire.webp) · [After](RecoverFinal-1200x750-UnderFire.webp) |
| Locate after moving | [Before](RecoveryBefore-320x800-Located.webp) · [After](RecoverFinal-320x800-Located.webp) | [Before](RecoveryBefore-1200x750-Located.webp) · [After](RecoverFinal-1200x750-Located.webp) |
| Refinery at 34% HP | [Before](RecoveryBefore-320x800-Damage.webp) · [After](RecoverFinal-320x800-Damage.webp) | [Before](RecoveryBefore-1200x750-Damage.webp) · [After](RecoverFinal-1200x750-Damage.webp) |
| Refinery destroyed | [Before](RecoveryBefore-320x800-Lost.webp) · [After](RecoverFinal-320x800-Lost.webp) | [Before](RecoveryBefore-1200x750-Lost.webp) · [After](RecoverFinal-1200x750-Lost.webp) |
| Second place | [Before](RecoveryBefore-320x800-Final.webp) · [After](RecoverFinal-320x800-Final.webp) | [Before](RecoveryBefore-1200x750-Final.webp) · [After](RecoverFinal-1200x750-Final.webp) |

## Recheck

[The recovery test](../../../../tests/KharosRecoveryTest.gd) runs the lanes and checks a hidden source, a moving target, stale pointer and wheel input, airlift pickup and repair. Repair after a 961 HP loss quoted 181 CR. The shortfall was 10 CR. A second confirmation charged nothing, and health returned to 100%. The visual effects and both hit directions are covered by Impact and KharosStrike.

```sh
python3 .umpire/game.py test Sentry Fire Impact Field Combat KharosRecovery KharosHUD FieldCommands CommandWheel KharosStrike
python3 .umpire/game.py sentry
```

All ten passed in a disposable copy with a clean profile. Chrome Sentry passed Build, tap, comma, breach and retained commands in its own browser scenario. KharosPressure, KharosPlant and KharosDock also passed before the final Locate refinements. For the [capture fixture](Photos.gd.txt), copy it over the recovery test script in a separate disposable project and open that test scene at each resolution with a fresh HOME, a 60 Hz fixed step and the Dummy audio driver. The five PNGs go to that profile's user data folder. Published comparisons here use WebP quality 94.
