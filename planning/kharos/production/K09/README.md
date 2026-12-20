# K09 · Keep the work where it happened

[Untouched](01-before.png) → [180 CR committed](02-graded.png) → [refinery at 50%](03-half.png) → [damaged](04-damaged.png) → [repaired and reloaded](05-restored.png)

Native 1200 × 750, Kharos IV 173, Kinetix, 192, Normal, two rivals. Fixed camera at (140,−21), 34 m, 0.37 radians. Staged stepping with the HUD folded and AEGIS suspended. Compare the apron, intact paving and scorch beside the right edge. A rejected HQ placement and preview cancellation spent nothing and left all mask bytes unchanged. The paid slab now stamps the shoulder before the building rises. A 180 CR repair restores the plant and leaves the ground record intact.

| Record | Authority and representation | Limit and recovery |
|---|---|---|
| Worksite | The paid pad or building starts at progress zero. Completion and repair can restore a missing grade. Progress is monotonic per centre in world X/Z. | 256 sites. A rebuild never resets an earlier full apron. A single slab remains part of the paving grid. |
| Mine | The extracted amount and last observed cut are separate. The first 100 advance in 5-unit steps, later in 25s, with immediate dry transition. | 100 rendered seams maximum. A brief change of sensor coverage now captures partial cuts and visible rival construction between mesh updates. Global exhaustion cannot dig untouched ore. |
| Haul | Loaded movement samples the two wheel paths, 0.125 m centres and 1/64 half-turn bearing. | 4,096 prints. Keep observed prints through later site changes. |
| Scar | Visible hits merge within 1.2 m. The strongest wins locally. Grounded casualties and confirmed aircraft touchdown outrank taps. | 128 scars. Old minor marks go first. Temperature and airborne motion are transient. A pending fall has its own age. |

Surface channels remain pad, cut, ash and rut. A bounded rectangle covers changed and evicted relief. Recompute the signed 5 mm vertices in that region, retaining the strongest overlap and existing ground eligibility. Large regions use a complete reset. Only marks crossing erased burn bounds need restamping. GPU texture upload still covers the texture. No additional unbounded event list, navigation obstacle, gameplay cover or version change.

[Regression](../../../../tests/KharosHistoryTest.gd) · In isolation, 500 strikes on a single point merged with one wreck. After 180 overlapping marks, 12 fresh reconstructions matched the live relief and all surface bytes. Local depth held at 0.197 m. The saved layer matched after reload. The same test resets with no history, observes a quarter cut for one sensor update, withdraws, then confirms half on rescout. [HistoryTest](../../../../tests/HistoryTest.gd) covers older data, cap rollover, hidden ground, real returns and Titan reset.

Run `python3 .umpire/game.py test KharosHistory History Impact Fire Vision Industry`. For images run the KharosHistoryTest scene with an empty HOME, an absolute writable FIELD_SHOTS directory, 1200 × 750 and fixed 60 fps. The images document states. They do not measure display performance.
