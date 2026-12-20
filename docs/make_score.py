"""Prints in the Glass • original 92 BPM score for DUSTCLAIM.
Run python3 docs/make_score.py with NumPy and ffmpeg to render both game stems.
"""
from pathlib import Path
import subprocess
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets/audio"
OUT.mkdir(exist_ok=True, parents=True)
RATE = 44100
BEAT = 60 / 92
BARS = 64
N = round(BEAT * 4 * BARS * RATE)
rng = np.random.default_rng(815)
tau = 2*np.pi
time = np.arange(20*RATE, dtype=np.float64) / RATE
s = np.sin


def wave(note):
    return 440 * 2 ** ((note - 69) / 12)


def tap(position, tone, amp=1., pan=0.):
    start = round(position*RATE*BEAT) % N
    tone[:110] *= np.linspace(0, 1, 110)
    tone[-320:] *= np.linspace(1, 0, 320)
    count = min(len(tone), N-start)
    for i, volume in enumerate((amp*np.sqrt(1-pan), amp*np.sqrt(1+pan))):
        mix[start:start+count, i] += tone[:count] * volume
        if count < len(tone):
            mix[:len(tone)-count, i] += tone[count:] * volume


def note(at, pitch, size, volume, instrument="wire", pan=0.):
    t = time[:round(size*RATE*BEAT)]
    f = wave(pitch)
    x = tau*f*t
    if instrument == "veil":
        # A breath of detuned reeds, drifting in from opposite sides.
        x += .07*s(2.6*t) + .13*s(4.5*t)
        env = s(np.pi*t/size/BEAT)**1.5
        a = rng.uniform(0, tau)
        y = (.6*s(x+a) + .4*s(1.003*x) + .24*s(1.997*x) + .11*s(3.008*x+a))*env
    elif instrument == "sub":
        env = np.minimum(t*26, 1)*np.minimum((t[-1]-t)*7, 1)
        y = (s(x+.35*s(x)*np.exp(-4*t))+.22*s(x*2)+.09*s(x*3))*env*(.67+.33*np.exp(-2*t))
    elif instrument == "glass":
        y = s(x + 2.8*s(2.001*x)*np.exp(-10*t)) + .29*s(2.014*x) + .18*s(4.007*x)
        y *= np.exp(-2*t)*np.minimum((t[-1]-t)*4, 1)
    elif instrument == "horn":
        x += .065*s(29*t)+.18*s(4*t)-.43*(1-np.exp(-19*t))
        y = (s(x)+.55*s(x*1.996)+.32*s(x*3.001)+.21*s(4*x))
        y *= (1-np.exp(-10*t))*np.exp(-.6*t)*np.minimum(4*(t[-1]-t), 1)
    else:
        # Sympathetic strings on the plucked lead.
        x += .028*s(32*t) - .34*np.exp(-35*t)
        y = s(x) + .49*s(2.004*x) + .38*s(3.009*x)*np.exp(-1.9*t) + .15*s(5.021*x)*np.exp(-3*t)
        y += .18*rng.normal(size=len(t))*np.exp(-120*t)
        y *= np.exp(-2.75*t)*np.minimum((t[-1]-t)*8, 1)
    tap(at, y, volume, pan)


def hit(at, root, volume, pan=0., fizz=0.):
    t = time[:round(RATE*(.92 if root < 115 else .36))]
    x = tau*(root*t + 1.16*(1-np.exp(-65*t)))
    noise = rng.normal(size=t.size)
    y = (s(x)*np.exp(-6*t)+.46*s(x*1.54)*np.exp(-13*t)+.21*s(2.62*x)*np.exp(-25*t))
    y += .21*noise*np.exp(-135*t)
    y += fizz*(noise - np.roll(noise, 1))*np.exp(-25*t)
    tap(at, y, volume, pan)


def render(name, loudness):
    # Short cross echoes and stereo reflections, wrapped to keep the bar line clean.
    for offset, level in [(0.117,.06), (.183,.052), (BEAT*.75,.16), (BEAT*1.5,.075), (1.773,.04)]:
        mix[:] += np.roll(mix[:,::-1], round(offset*RATE), axis=0)*level
    mix[:] *= loudness / np.sqrt(np.mean(mix**2))
    mix[:] = .87*np.tanh(mix/.87)
    print(name, round(np.max(abs(mix)),3), np.round(np.sqrt(np.mean(mix**2,axis=0)),4))
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(RATE),"-ac","2","-i","-",
                    "-codec:a","libmp3lame","-b:a","144k","-metadata","title=Prints in the Glass / "+name,
                    str(OUT/(name+".mp3"))], input=mix.tobytes(), check=True)
    mix.fill(0)


mix = np.zeros((N,2), dtype=np.float32)
# Two-bar harmonies. D pedal opens onto the relative major, then narrows to a suspended A.
chords = [
    (38,45,53,60,64), (34,48,53,57,62), (38,45,53,58,65), (36,43,52,55,62),
    (31,46,50,57,62), (34,48,53,57,65), (38,45,53,57,64), (33,45,52,58,62),
    (41,48,55,57,64), (36,48,52,55,62), (31,46,53,57,62), (34,41,53,60,65),
    (38,45,52,57,65), (36,43,52,57,62), (34,41,50,57,60), (33,45,52,58,61)]
sections = [0,1,2,3, 0,1,4,7, 8,9,10,11, 12,13,14,7,
            0,4,2,3, 12,11,10,15, 8,9,11,7, 12,3,14,7]
# Four responses to the falling fifth. Leave space for field radio and effects.
motifs = [
    [(0,69,2),(.75,65,.75),(1.5,62,3),(4.5,64,.8),(5,65,1.8),(6.75,60,2.4)],
    [(0,62,2.6),(1.75,57,1.5),(3,60,.75),(3.5,62,2),(5.5,69,1.2),(6.25,67,2.5)],
    [(.5,65,2.5),(2,72,1.5),(3.25,69,2.2),(5.5,67,1),(6.25,64,2)],
    [(0,69,2),(1.5,70,2),(3,65,1.8),(4.75,64,2.5),(6,62,3.8)]]
for i, key in enumerate(sections):
    b = i*8
    root, *tones = chords[key]
    for j, p in enumerate(tones):
        note(b-1.6+j*.19, p, 11.6, [.125,.105,.08,.063][j], "veil", [-.64,.52,-.4,.78][j])
    note(b, root, 6.95 if i in (0,1,16,17,30,31) else 3.75, .17, "sub")
    if i not in (0,1,16,17,30,31):
        note(b+4, root, 2.95, .15, "sub")
        note(b+7.25, root+12, .5, .08, "sub")
    if i in [0,4,6,8,12,16,20,22,24,26,28]:
        for j,(offset, pitch, length) in enumerate(motifs[(i//2)%4]):
            note(b+offset, pitch, length, .105+.018*(j%3), "wire", -.21)
            if j in [0,3] and i > 1:
                note(b+offset+.74, pitch+12, 2.5, .036, "glass", .44)
    if i in [1,5,9,11,13,17,19,21,23,25,29,31]:
        note(b+.25, tones[2]-12, 3.55, .082, "horn", .12)
        note(b+3.75, tones[1], 3.3, .069, "horn", .19)
    if i in range(4,16) or i in range(20,30):
        for j, slot in enumerate([0,2,1,3,2,1,0,2, 0,2,1,2,3,1,2,1]):
            if j in (3,10) or (i%2 and j in [1,8,13]): continue
            note(b+j*.5, tones[slot]+12, .86, .026 if j%3 else .04, "glass", .52*s(.83*j))
    if 2 <= i <= 14 or 18 <= i <= 29:
        for j in [0,3.5,5,6.75]:
            hit(b+j, 78 if not j else 150, .09 if not j else .038, .24, .12)
        for j in range(8):
            if j%3: hit(b+j+.51, 304, .017, -.4 if j%2 else .65, .74)
    if i%4 == 3:
        # Filtered sand wash through the transition.
        t = time[:round(5*RATE*BEAT)]
        drift = np.cumsum(rng.normal(size=len(t)))
        y = (drift-np.roll(drift, 50))*.14*s(np.pi*t/t[-1])**4
        tap(b+5, y, .018, -.32)
render("traverse", .128)

for i,key in enumerate(sections):
    b = i*8
    root, *tones = chords[key]
    for j in [0,1.5,2.75,4,5.5,6.5]:
        hit(b+j, 56 if j in (0,4) else 88, .33 if j in (0,4) else .19, -.1)
        note(b+j+.015, root+12, .62, .096, "sub")
    for j in [1,2.5,3,5,5.75,7]:
        hit(b+j, 133 if int(j)==j else 202, .13 if j in (1,5) else .08, .35, .29)
    for j in range(16):
        if j%4 in (0,3): continue
        hit(b+j*.5+.02, 386, .032, -.52 if j%3 else .57, .81)
    if i%4 != 2:
        for j in [0,1.5,3.5,4.75,6.5]:
            note(b+j, tones[0] if j!=4.75 else tones[1], .64, .102, "horn", -.4)
    if i%4 == 3:
        for j in range(5): hit(b+6.75+j*.25, 122-j*9, .125, -.4+.18*j, .13)
render("contact", .105)
