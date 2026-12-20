# C8 · Kharos IV field trials

**Observer copy.** Keep the demonstration clips, answer key and test order away from uncoached players. Use the [candidate and checksums](README.md#candidate) for all new records. This folder contains no participant data or verdict.

## K32 · Five independent readers still needed

1. Give each reader [Glance.html](Readers/Glance.html) and its sibling cards folder. Use a foreground desktop viewport of at least 960 × 800 at 100%. Assign a distinct slot from 1 to 5.
2. Follow the [blind protocol](../../../K32/README.md#blind-review-protocol). Ask the question, show the image once for two seconds and write down the first answer. Record interruptions separately. Use a working copy of the [170 blank rows](Readers/Reads.csv).
3. Score after collection using the [key](Readers/Key.csv) and [criteria](../../Readers/README.md#score-after-collection). Each critical cue needs four valid correct readings out of five. The recognition result is unmeasured.

[Source hashes](Readers/Sources.csv) bind 19 freshly rendered C8 crops and 15 unchanged K03 controls. Only 253 of 212,800 grayscale pixels changed on R04 compared with C4. All other crop pixels matched. The unchanged framing isolates the scene from the new panels. [Chrome check](Checks/reader-check.log) verified all 170 card references, sequence correspondence and two display intervals by keyboard and click. This check measured page behaviour only.

### Six scenes at 1200 × 750

| Player decision | Front | Opposite bearing | Cue to inspect |
|---|---|---|---|
| Orient from headquarters | [Dish](Views/ridge-00-34.png) | [Dish](Views/ridge-10-34.png) | The dish and pad should remain distinct. Compare the [short crossing](Views/0-0-52.png) with the [shelf](Views/4-0-52.png). |
| Read assembly | [Refinery](Views/plant-00-34.png) | [Storm](Views/plant-11-34.png) | Separate unfinished machinery from the commissioned plant. |
| Choose a deposit | [Cut](Views/bite-00-34.png) | [Storm](Views/bite-11-34.png) | Find the worker’s current side of the vein. |
| Release an escort | [Dock](Views/dock-00-34.png) · [Receipt](Views/paid-00-34.png) | [Dock](Views/dock-10-34.png) · [Receipt](Views/paid-10-34.png) | Watch for the load clearing and standing increasing. |
| Identify a hit | [Volley](Views/fire-00-34.png) | [Storm](Views/fire-11-34.png) | Read the central exchanges. Two forced flank positions in this fixture land in solid terrain. The [legal approach](../../Views/README.md) stops earlier. |
| Recover the site | [Ground](Views/after-00-34.png) | [Ground](Views/after-10-34.png) | Distinguish the old cut and pad. Compare the [damaged](Views/hurt.png) and [repaired](Views/repair.png) plant. |

### Timing at play distance

The muted native films play at 30 frames per second. The [capture fixture](../../../K32/Capture.gd.txt) uses a fixed simulation step. The [route fixture](../../../K15/Light.gd.txt) supplies both 52 m bearings. The [frame counts](Checks/Media.txt) and [event log](Checks/take.log) tie the images to the same seed. Use the [unrecorded traces](README.md#frame-pacing) for timing the hardware.

- [1× delivery](Motion/h1.mp4) begins on step 1232. At 3.60 s the full crawler turns, at 7.27 s it has braked and the dock is lit, and at 8.87 s cargo drops from 100 to zero as player deliveries rise to 100. The pause at the dock is the distinction between arriving and getting paid.
- [4×](Motion/h4.mp4) and [4× Motion Off](Motion/h4off.mp4) compress that service interval to 0.40 s. Look at frames 363 and 375, counting from one. The unload glow can be mistaken for immediate payment. The follow-up receipt and hauled count are important once the hull is behind headquarters.
- [1× volley](Motion/f1.mp4) · [reverse](Motion/f1rev.mp4) · [4×](Motion/f4.mp4) · [storm](Motion/f4storm.mp4) · [Motion Off](Motion/f4off.mp4). By the third frame ten shots are present. The lead rover falls from 540 to 324 HP and the tank from 960 to 934.8. The tight opening leaves little time to read the first bearing. Check the lead rover, the return fire and the crater as the survivors recover. All three 4× variants ended with the same four scars, lost lead rover and 859.2 HP tank.

If readers miss the unload transition, route the time-coded frame to the transfer and HUD owners. For a missed bearing, record the camera and storm state for the combat and terrain owners. Rerun the affected pair before accepting a change.

## K33 · Devices and access

Use the [device protocol](../../../../baseline/K01/K01.md#device-and-frame-sheet) and [desktop and phone evidence](README.md). Capture iPhone and Android hardware separately, including OS, viewport, display scale, audio, Motion Off, input method, heat over time and the busiest fight. Physical devices, larger OS text and assistive technology remain unmeasured.

## K34 · Eight uncoached players still needed

Use the [first-attempt protocol](../../../K34/README.md) and working copies of [Sessions](Trials/Sessions.csv) and [Attempts](Trials/Attempts.csv). Replace the earlier handoff reference with the C8 pack SHA-256 `db3f8c2faf2f546be16277e0712532aa344f981686899b702bbe5028d51e027c`. The [pointer and touch order](Trials/Sessions.csv) assigns four people to each input. Keep first responses separate from the wheel, strip and direct-control comparison. Every core goal needs at least seven successful unassisted first attempts. Any unintended purchase or attack blocks acceptance. No participant has been counted.

## K35 and K36

The [engineering record](README.md) documents the changes and repeats. Keep integration review open for any findings from the readers, devices or players. The [decision log](../../../K36/README.md#decision-log) is reserved for the human director and producer. Publication and a wider wheel rollout remain separate decisions.
