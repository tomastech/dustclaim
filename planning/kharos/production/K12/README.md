# K12 · Listen for the handoff

[Open the listening bench](Audition.html) · [Blind sequence](Blind.wav) · [Crossing in stereo](Crossing.wav) · [Quiet mono simulation](Quiet-mono.wav)

First listen for an ore delivery, damage to our armour and a successful strike on a rival. The delivery has a latch and two ascending notes. A blow to our hull bends downward. A verified outgoing strike leaves a short bright ping. A separate three-note warning means a crew needs help away from the camera.

This is an original [bank of 18 sounds](../../../../assets/audio/kharos) and an offline mix for Kharos IV. [The synthesizer](score.py) builds every voice from oscillators, short envelopes and shaped noise at 48 kHz, mono 16-bit PCM. No recordings or live dispatch were added to AudioSynth. The [event sheet](bank.csv) lists every duration, starting gain and minimum interval. The intervals use wall time, even at 4×.

## Cue sheet for K27

The visual column describes the matching event to retain with audio muted. Field changes and new wheel feedback belong to their integration steps. A sound never creates an event.

| Voice | Trigger and contour | Visual equivalent |
| --- | --- | --- |
| idle / laden | Crossfade the rolling motor from 78 Hz to 60 Hz with actual load. The shaft slows from 16 to 12 pulses per second. | Hub travel and bin fill |
| bite / bite_b | Actual material removed. A blunt tool strike loosens three small chips. | Scoop at face, mineral recedes, bin gains a stage |
| deposit / deposit_b | One positive transfer at the intake. The coupler seats, then 663 and 991 Hz mark receipt. | Gate closes, bin clears and one receipt records the transfer |
| power | A live power transition starts a rising turbine from 65 toward 403 Hz. | Lit fascia and live rotor, static lamps with Motion Off |
| received / received_b | Friendly hull loses HP and survives. Falling steel resonance, 410 ms. | Lost health, armour mark and known direction only |
| confirmed / confirmed_b | An outgoing shot deals witnessed damage to a surviving target. Short ceramic ping, 180 ms. | Contact at the visible victim and lost HP |
| collapse | One confirmed major loss. Low body, breakup, isolated settling metal. | Fracture X and wreck |
| warning | A grouped incident needs attention. Three notes, high then low return. | Persistent alert and Locate at the friendly victim |
| open / focus | Rising latch on wheel entry and a 64 ms click on actual sector change | Open wheel, highlighted sector and caption |
| disabled / cancel | Two low descending stops for refusal, one closing stroke for dismissal | Refusal reason and price, or wheel closes with the order intact |
| bed | Quiet 124 Hz undercurrent with moving grit | Ambient only. No required information |

## Mixing decisions and measurements

The [14 s scripted stress mix](Crossing.wav) starts with power, rolling, extraction and a receipt at 4.36 s. The wheel opens at 5.16 s during a burst of confirmation and armour requests. Alerts play at 5.65 and 8.15 s. A second receipt falls under fire at 8.49 s, a heavy collapse at 9.57 s and a final receipt at 11.68 s. These are synthetic requests resembling 4× pressure.

- **Priority** · The centred alarm ducks armour and collapse by 6 dB, all other sounds by 12 dB. Armour or collapse ducks routine events by 4 dB. The offline ramp is 22 ms in and 130 ms out. Use immediate attack at a witnessed event in live play. Never delay a hit to anticipate a sound.
- **Limits** · The [request log](events.csv) records 72 accepted of 184 requests with 7 concurrent voices at peak. Fifteen alarm requests became two plays at least 2.4 s apart. The mock alternates takes for 15 armour and 27 outgoing contacts. One of two heavy losses sounded. Its first 470 ms suppress new contacts to give the bass room. Real incidents need the existing spatial grouping and acknowledgement rules above this cadence cap.
- **Headroom** · The first warning measured 9.7 dB above the stereo sum of all other buses from 5.65 to 6.20 s. FFmpeg EBU R128 measured −25.9 LUFS integrated and −9.2 dBTP. The sample peak was −9.2 dBFS. The 8.49 s receipt may be hard to hear under the second warning. Preserve its visual receipt. The 170 ms minimum success interval is a candidate for thinning in sustained fights if listening reveals fatigue.
- **Distance and privacy** · For integration, keep at most one nearby motor pair, bound aggregate voices to eight and favour the strongest visible contact in a burst. Pan to the known victim, remove routine tails outside the viewport, and shorten a distant collapse after 0.5 s. Preserve the centred alarm across camera moves. Never locate a hidden shooter in stereo. Mute and effects gain must apply to every voice. These live rules still need K27 verification.

## Audition and replay evidence

The shuffled run uses seed 951060807, twelve different signals at common gain and a two-second spacing. [Answer key](Answer-key.txt) contains the reveal. Chrome decoded all 23 recordings and verified the selector scores a known answer on a 320 px layout. The [quiet render](Quiet-mono.wav) sums to mono with a nominal 300–5100 Hz band and another 12 dB attenuation. This is a speaker simulation. Recognition, fatigue, physical speakers and listener approval are **unverified**. For a human check, run the blind sequence before opening individual sounds, record confusions and repeat the busy section quietly on a phone.

The following pair captures the **current** game as a comparison. The new bank has no live connection yet. In a disposable copy with isolated HOME, `python3 .umpire/game.py test Sentry Fire Impact Field` passed all four checks after import. Two earlier attempts reported a Sentry shutdown warning for seven objects and three resources after its behavioural checks passed. The warning did not repeat on the final two full runs. No change was made to Sentry.

| Existing FireTest | 1× shots / scheduled contacts / scars | 4× shots / scheduled contacts / scars | PCM |
| --- | --- | --- | --- |
| [Effects on](Current-mix.wav) | 4 / 4 / 0 | 123 / 26 / 3 | Peak 0.491 full scale |
| [Muted](Current-muted.wav) | 4 / 0 / 0 | 123 / 0 / 3 | Every sample zero |

The two Godot 4.8 movie runs recorded 571 frames at 60 fps, 456800 stereo sample frames each. At 1× the first gun and opposite hull registered at X 441.67 and 758.33 on frame 30. The positions reversed on frame 74 and repeated on 121 and 165. Five-frame left / right RMS windows in dBFS were −21.09 / −23.19, −19.92 / −18.84, −19.06 / −20.54 and −21.66 / −20.62. This captures the combined gun and contact. Separate voice audibility still requires listening.

To regenerate the bank, shuffled run, logs and stress renders in a disposable copy, run `python3 planning/kharos/production/K12/score.py` with NumPy 2.5.5. It checks finite samples, peak, distinct takes, limits and warning lead. For the existing comparison run `godot --path . --resolution 1280x800 --audio-driver Dummy --write-movie /tmp/fire.avi --fixed-fps 60 --quit-after 650 res://tests/FireTest.tscn -- --mix`. Repeat in an isolated copy with the mix fixture’s mute flag set and the scheduled contact assertion expecting zero. The game and workspace fixture remain unchanged.

