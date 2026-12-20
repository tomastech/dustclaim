# K27 · Hear the hit through the wheel

[Watch the 4× exchange](Mix.mp4) · [Watch muted](Silent.mp4) · [Field in stereo](Field.wav) · [With music](Score.wav) · [Quiet mono](Small.wav)

**Listening check** · Play the stereo file once with the screen hidden. Listen for an intake, an outgoing hit and a blow to our own hull. When the three-note alarm sounds, decide whether to interrupt the open order and use Locate. Then try the mono file and compare the [muted replay](Silent.mp4). The [shuffled individual cues](../K12/Audition.html) offer a separate recognition check. Blind listener approval and playback on physical headphones and phone speakers remain open.

## What to listen for

| Field time | Sound | Evidence with the master muted |
| --- | --- | --- |
| 0.23 s | Turbine rises on the left. Refinery comes online. | Tap live and refinery commissioned |
| 3.73 s | A short scoop contact at the right | Working teeth, exposed remnant and load in the bin |
| 5.40 s | Latch and two rising notes at the plant | INTAKE +12 and SHARE +12, emptied bin |
| 6.40 s | Gun on the left, short bright return on the right | Shot reaches the rival, health drops |
| 7.07 s | Gun on the right, descending steel resonance on the left | Friendly health drops and a bearing marks the witnessed hit |
| 7.77–8.67 s | Latch, one focus tick, one alarm for two hits, cancel | Highlight, offscreen crawler report at 94% and Locate |
| 9.03–9.80 s | World sounds stop and restart | Match pause holds the scene |
| 10.07 s | A heavier collapse replaces another success ping | Destruction mark and breakup |
| 11.27–16 s | Scouts, Vanguards and Bastions exchange repeated volleys | Tracers, reactions and damage bars on both sides |

Times use the fixture clock. An alarm refers to the victim. It gives no directional information about a hidden attacker.

## What changed in play

The [Kharos bank](../../../../autoload/KharosMix.gd) runs only on original campaign Kharos IV. [AudioSynth](../../../../autoload/AudioSynth.gd) restores the previous streams and polyphony on departure. The [18 original voices](../K12/README.md) reuse the field's existing shot and reaction events, including the `armor` and `impact` identifiers and discharge metadata. A surviving victim takes one strongest eligible contact per displayed frame, weighted toward the player. A kill displaces its contact. A confirmed outgoing strike and a friendly loss of HP use distinct takes. Hearing the first crowded pass in mono prompted a gain increase on these two cues and 8 dB of momentary gun attenuation.

A moving, visible player crawler drives one nearby motor pair, crossfaded by live load. Tooth contact needs positive extraction. Only positive transfer to a plant earns the intake sound. A generic reward uses the readiness cue. The tap starts on commissioning or power restoration. A local receipt or power event outside the view is centred and 6 dB quieter. Weapons, impacts and digging outside the view are rejected. Short accepted sounds keep their event bearing through decay.

- **Pressure** · Eight concurrent effect voices including the field bed and motors. Each voice is monophonic. A rolling 85 ms window admits four routine attacks, a fifth for a collapse and a sixth for urgent danger. A higher priority arrival can reclaim a quieter role at capacity. The two music stems are separate.
- **Warning** · A grouped report can play once every 2.4 s. An alarm takes 12 dB out of routine sounds and 6 dB out of armour and destruction for 750 ms. Gains recover at 92 dB per second. Kills reserve 470 ms before light contact resumes.
- **Intent** · Wheel focus attenuates ordinary field audio by 8 dB and reduces music. Sector changes, refusal and cancel use wall time. True planning stops world effects. Application blur stops the field voices. On return only the active scene resumes, with no replay queue.

## Measurements and scope

[Dispatch by frame](Dispatch.csv) · [Capture totals](Runs.txt) · [Boundary checks](Boundary.txt) · [Native checks](Checks.txt) · [Browser audio meter](Chrome.txt)

| Capture | Peak voices | Starts per 85 ms at peak | Accepted starts | Integrated audio | True peak |
| --- | ---: | ---: | ---: | ---: | ---: |
| Normal effects, takeE | 6 | 4 | 75 | −26.5 LUFS | −7.6 dBTP |
| 25% effects, Motion Off, soft | 6 | 4 | 74 | −38.4 LUFS | −19.6 dBTP |
| Master muted | 0 | 0 | 0 | 769,600 zero stereo pairs | Silence |
| With music | 6 | 4 | 75 | −23.8 LUFS | −7.4 dBTP |

Godot 4.8 Compatibility, Apple M1 Max, 1280 × 800, 30 fps movie clock at 4×. Every run transferred 12 and cleared the bin. Normal effects included 23 scout, 12 Vanguard and seven Bastion reports in the last exchange, with 19 selected hull contacts. No repeated event and discharge pair appeared. The 25% pass produced 18 contacts under wall-clock limits. Starts exclude looping layers. The first three runs recorded 481 frames at 48 kHz. The mono file folds down the low-volume take and applies a 300–5100 Hz band. This simulates a narrow speaker. In mono the intake and high return remained distinct and the lower incoming sound lost some body. The music run keeps the default score at 75% for the same scene and includes seven extra shutdown frames. The effects-only recording measured zero on both channels throughout the 200 ms window starting at frame 278 during planning.

The [fixture](../../../../tests/KharosMixTest.gd) uses procedural Kinetix, seed 173, 192, Normal, two rivals, original destination zero. AEGIS is held. The staged opening fast-forwards legal buildings, leaves 12 at seam zero, and lets the crawler travel, harvest and unload. The mirrored first shots use the real strike and damage calls at specified frames. The eight added vehicles fight on normal combat ticks. The fixture foregrounds its recording window to isolate it from other tests. The low and muted controls were recorded earlier in this pass. The final generic reward alias and invalid convoy guard affect neither scene. These captures test event timing and sound. Movie encoding is slower than real time and offers no browser performance measurement.

In an isolated Chrome session at 1200 × 750, switching tabs changed focus and kept the document marked visible. An explicit Web Audio suspension then a field click moved the context from suspended back to running. The worklet meter reached zero after M and 0.114 after unmuting. No script or console errors were captured. The score continues during focus loss. Hidden-tab throttling, mobile interruption, hardware output, listener identification and fatigue remain unverified. The [browser probe](focus.mjs.txt) and [local server](focus.py.txt) run from the disposable copy’s `.umpire` directory after removing the final `.txt` suffix.

## Replay

Use a fresh disposable project and isolated HOME for each recording. Import before running the native checks. Then repeat the movie command with `--silent`, `--quiet --off` or `--score` after `--mix`. Give each take its own output path.

```sh
python3 .umpire/game.py import
python3 .umpire/game.py test Sentry Fire Impact Field Combat KharosBattery KharosStrike KharosMine KharosClock KharosHaul FieldWheel KharosMix WheelRescue KharosRecovery
godot --path . --resolution 1200x750 --audio-driver Dummy --write-movie "$HOME/Field.avi" --fixed-fps 30 --disable-vsync --quit-after 500 res://tests/KharosMixTest.tscn -- --mix
```

All 14 native checks passed on rerun. An earlier loaded run completed the Battery assertions and reported six resources at exit. A standalone rerun and six parallel repeats closed cleanly. The first music capture retained two streams at exit. Stopping music and giving the dummy audio driver time to drain cleared the warning in two more captures. Seven targeted tests passed again after that change. The additional controls include a disabled choice, eight simultaneous requests, offscreen rejection and recovery of the original sound bank when leaving Kharos IV.
