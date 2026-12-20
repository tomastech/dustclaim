# K24 · Three guns on the firing line

[Play the four volleys](Volley.mp4) · [Wind-up, contact and reverse](Contact.png) · [Fixture](../../../../tests/KharosBatteryTest.gd) · [Checks](Checks.txt)

The Kestrel is at the top, the Vanguard fires through the middle at a moving SkyCrane, and the Bastion is below. The second pair reverses the camera. Each pair shows motion enabled at 34 m then disabled at 52 m. Watch the barrel settle, then the armour. The heavy mount lifts into position before it recoils. A closing arc at the next barrel is readiness, never confirmation. The indicators stay static with Motion Off. An already-ready first shot still fires immediately.

| 60 Hz native | Scout aim frames | Rover | Heavy |
|---|---:|---:|---:|
| 1× | 8 | 19 | 39 |
| 4× | 2 | 5 | 10 |

The lightest streaks fade sooner when five or more shots overlap at strategic zoom. The stronger recoil, coloured discharge, contact, lost health, direction and confirmed kill stay independent. No added delay to damage, reload or movement. The charge cue runs on visible unit duels and defensive sites acquiring a unit. It does not expose a concealed target. Static site bombardment retains its existing facing and firing sequence.

A local shot number joins paired visible reports, muzzle, confirmed contact and the scheduled sound. Firing alone never creates a hit. Unpaired, hidden and restored events cannot provide a new firing direction. The test matched the first 12 discharges and the strongest scheduled armour contact in each volley. It also checked a separate lethal shot in each run, no wind-up out of range, unchanged health before contact, and moving endpoints within 0.01 screen pixel. The ground initially dropped 2.17 cm ahead of the tracer in one run. Reattaching the contact on a relief change fixed that frame.

Run `python3 .umpire/game.py test KharosBattery Sentry Fire Impact Field Combat KharosHistory KharosMine` and `python3 .umpire/game.py sentry` with local dependencies. All passed. In a disposable checkout, record `Godot --resolution 1280x800 --audio-driver Dummy --write-movie /tmp/Volley.avi --fixed-fps 60 res://tests/KharosBatteryTest.tscn -- --film` with isolated HOME. The native movie uses an open patch at (+10, −31) from HQ. Normal tests use (+19, −25), where changing relief exposed the timing issue. The test stages three opponents, a moving air target, synchronised readiness and one finishing shot. Its audio cooldowns are cleared before each comparison. This records timing, not the live sustained mix. Blind class recognition and browser frame budgets remain open.
