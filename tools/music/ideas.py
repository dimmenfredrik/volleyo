"""Five different ideas for the match music, to choose from. Each is its own tune and style.
Run: python tools/music/ideas.py <output folder>   (nothing here is used by the game yet)
"""
import sys
from pathlib import Path
import numpy as np
import music as M
from music import Song, RATE, hz, tone, pluck, keys, squeeze, whistle, bass, kick, drum, block, burst, snare, brass, tune


def epiano(note, length):
    """A soft electric piano: a sine bent by another sine that dies away."""
    t = np.arange(int((length + .35) * RATE)) / RATE
    w = 2 * np.pi * hz(note) * t
    out = np.sin(w + 1.1 * np.exp(-5 * t) * np.sin(w)) + .18 * np.sin(4 * w) * np.exp(-14 * t)
    return out * np.exp(-1.3 * t) * np.minimum(1, t / .006) * np.clip((length + .35 - t) / .3, 0, 1) * (1 + .1 * np.sin(2 * np.pi * 4.3 * t))


def organ(note, length):
    return tone(note, length, [(1, .8), (2, .6), (3, .3), (4, .2)], .008, .05, .05)


def flute(note, length):
    return tone(note, length * .95, [(1, 1), (2, .22), (3, .06)], .05, .15, .09, .03)


def clarinet(note, length):
    return tone(note, length * .6, [(1, 1), (3, .4), (5, .2), (7, .08)], .015, .1, .05)


def tuba(note, length):
    return tone(note, length, [(1, 1), (2, .8), (3, .5), (4, .25), (5, .1)], .025, 1.2, .07)


def trombone(note, length):
    return brass(note, length) * .9


def funk_bass(note, length):
    return np.tanh(1.8 * tone(note, length, [(1, 1), (2, .7), (3, .45), (4, .3), (5, .2), (6, .12)], .003, 2.2, .03)) * .7


def clav(note, length):
    return tone(note, length, [(1, .6), (2, .8), (3, .6), (4, .4), (5, .3), (6, .2)], .002, 7, .02)


def hat(seed, length=.05):
    return burst(2800, 6000, length, 70, seed)


def agogo(high):
    return tone(88 if high else 83, .16, [(1, 1), (2.42, .4)], .001, 20, .03)


def chords_at(s, at, notes, voice, length, vol, pan=0.0, roll=.0):
    for k, note in enumerate(notes):
        s.add(at + k * roll, voice(note, length), vol, pan)


def beach():
    """1. Beach football: bossa guitar, bells, a big soft drum and a flute."""
    s = Song(16 * 4, 104)
    D, Em, A, Bm = [50, 57, 61, 66], [52, 59, 62, 67], [45, 55, 61, 64], [47, 57, 62, 66]
    prog = [D, D, Em, A, D, Bm, Em, A, [43, 59, 62, 66], [43, 58, 62, 64], [42, 57, 61, 64], [47, 57, 63, 66], Em, A, D, A]
    for b, c in enumerate(prog):
        at = b * 4
        for beat in (0, 1.5, 2, 3.5):
            s.add(at + beat, bass(c[0], .8 * s.beat), .4 if beat % 2 == 0 else .22)
        for beat in ((0, 1, 1.5, 2.5, 3.5) if b % 2 == 0 else (.5, 1.5, 2, 3, 3.5)):
            chords_at(s, at + beat, c[1:], pluck, .4, .13, -.3, .02)
        s.add(at, drum(), .22)
        s.add(at + 2, drum(), .5)
        for beat, high in ((0, 1), (.5, 1), (1.5, 0), (2, 1), (2.5, 0), (3.5, 0)):
            s.add(at + beat, agogo(high), .055, .5)
        for q in range(8):
            s.add(at + q * .5, hat(q), .035 if q % 2 else .02, -.5)
    a = [[(78, 1.5), (76, .5), (74, 1), (69, 1)], [(73, 1.5), (74, .5), (76, 2)], [(79, 1.5), (78, .5), (76, 1), (71, 1)],
         [(73, 1), (76, 1), (79, 1), (76, 1)], [(78, 3), (0, 1)], [(78, .5), (76, .5), (74, 1), (71, 2)],
         [(74, 1), (76, 1), (79, 2)], [(76, 3), (0, 1)]]
    end = [[(71, 1.5), (74, .5), (76, 2)], [(73, 1.5), (76, .5), (79, 2)], [(78, 3), (0, 1)], [(0, 4)]]
    tune(s, a, 0, 4, flute, .24, .1)
    tune(s, end, 48, 4, flute, .24, .1)
    return s, .22


def evening():
    """2. Evening match: slow electric piano and a lazy beat, for long waits."""
    s = Song(16 * 4, 78)
    F, Em, Dm, C, G, Am = [41, 57, 60, 64, 67], [40, 55, 59, 62, 67], [38, 57, 60, 64, 65], [36, 55, 59, 64, 67], [43, 57, 59, 62, 64], [45, 55, 60, 64, 67]
    sw = .16 # how late the off-beats are
    for b, c in enumerate([F, Em, Dm, C, F, G, Am, Am] * 2):
        at = b * 4
        chords_at(s, at, c[1:], epiano, 2.2 * s.beat, .13, -.15, .03)
        chords_at(s, at + 2.5 + sw, c[1:], epiano, 1.0 * s.beat, .08, -.15, .02)
        s.add(at, bass(c[0], 1.7 * s.beat), .42)
        s.add(at + 2.5 + sw, bass(c[0], .9 * s.beat), .3)
        s.add(at + 3.5 + sw, bass(c[0] + 7, .4 * s.beat), .2)
        for beat in (0, 2.5 + sw):
            s.add(at + beat, drum(), .4)
        for beat in (1, 3):
            s.add(at + beat, snare(int(beat) + b), .26, .1)
        for q in range(4):
            s.add(at + q + .5 + sw, hat(q + 9), .05, .35)
    lick = [[(0, 1), (76, .66), (74, .34), (72, 2)], [(74, 1.66), (71, .34), (67, 2)], [(0, 1), (72, .66), (74, .34), (76, 1), (79, 1)], [(76, 3), (0, 1)]]
    lick2 = [[(0, 1), (81, .66), (79, .34), (76, 2)], [(74, 1.66), (76, .34), (74, 2)], [(0, 1), (72, .66), (69, .34), (67, 1), (69, 1)], [(69, 3), (0, 1)]]
    tune(s, lick, 16, 4, epiano, .26, .25)
    tune(s, lick2, 48, 4, epiano, .26, .25)
    return s, .3


def terrace():
    """3. Sunny terrace: reggae organ on the off-beat, a fat bass and a trombone."""
    s = Song(16 * 4, 80)
    A, D, E, Fs = [45, 57, 61, 64], [38, 57, 62, 66], [40, 56, 59, 64], [42, 57, 61, 66]
    riffs = {45: [45, 45, 49, 52], 38: [38, 38, 42, 45], 40: [40, 40, 44, 47], 42: [42, 42, 45, 49]}
    for b, c in enumerate([A, A, D, D, A, A, E, E, Fs, D, A, E, Fs, D, E, A]):
        at = b * 4
        for beat in (.5, 1.5, 2.5, 3.5):
            chords_at(s, at + beat, [n + 12 for n in c[1:]], organ, .13, .075, .3)
            chords_at(s, at + beat, c[1:], pluck, .12, .07, -.4)
        for beat, note in zip((0, 1.5, 2, 3), riffs[c[0]]):
            s.add(at + beat, bass(note, .8 * s.beat), .6)
        s.add(at + 2, drum(), .6) # the one-drop
        s.add(at + 2, block(76), .12, .1)
        for q in range(8):
            s.add(at + q * .5, hat(q + 20), .045 if q % 2 == 0 else .025, .45)
        if b % 4 == 3:
            for k in range(3):
                s.add(at + 3 + k * .333, snare(k), .22 + .06 * k, -.2)
    a = [[(69, 1), (73, .5), (76, 1.5), (73, 1)], [(76, .5), (78, .5), (76, 1), (73, 2)], [(74, 1), (78, .5), (74, 1.5), (71, 1)], [(69, 3), (0, 1)]]
    b_ = [[(73, 1.5), (69, .5), (73, 2)], [(74, 1), (73, .5), (71, .5), (69, 2)], [(71, .5), (73, .5), (71, 1), (68, 1), (64, 1)], [(69, 3), (0, 1)]]
    tune(s, a, 0, 4, trombone, .24, -.05, -12)
    tune(s, b_, 48, 4, trombone, .24, -.05, -12)
    return s, .2


def village():
    """4. The village band: tuba, squeezebox and a cheeky clarinet."""
    s = Song(16 * 4, 112)
    F, C, Bb, Gm = [41, 57, 60, 65], [36, 55, 58, 64], [46, 58, 62, 65], [43, 58, 62, 67]
    for b, c in enumerate([F, F, C, C, C, C, F, F, Bb, Bb, F, F, Gm, C, F, C]):
        at = b * 4
        s.add(at, tuba(c[0], .5 * s.beat), .4)
        s.add(at + 2, tuba(c[0] + (7 if c[0] < 43 else -5), .5 * s.beat), .4)
        for beat in (1, 3):
            chords_at(s, at + beat, c[1:], squeeze, .12, .085, .35)
            s.add(at + beat, snare(b), .13, .2)
        for beat in (0, 2):
            s.add(at + beat, drum(), .25)
        if b % 4 == 3:
            for k, beat in enumerate((2.5, 3, 3.5)):
                s.add(at + beat, block(79 + 3 * k), .11, -.5)
    a = [[(72, .5), (71, .5), (72, .5), (69, .5), (65, 1), (0, 1)], [(69, .5), (68, .5), (69, .5), (72, .5), (77, 1), (0, 1)],
         [(76, .5), (75, .5), (76, .5), (72, .5), (67, 1), (0, 1)], [(70, .5), (69, .5), (67, 1), (0, 2)],
         [(70, .5), (69, .5), (70, .5), (67, .5), (64, 1), (0, 1)], [(67, .5), (66, .5), (67, .5), (70, .5), (76, 1), (0, 1)],
         [(77, .5), (76, .5), (74, .5), (72, .5), (69, 1), (72, 1)], [(65, 1), (0, 3)]]
    b_ = [[(74, 1.5), (70, .5), (74, 1), (77, 1)], [(74, 1), (70, 1), (0, 2)], [(72, 1.5), (69, .5), (72, 1), (77, 1)], [(72, 1), (69, 1), (0, 2)]]
    tune(s, a, 0, 4, clarinet, .27, -.1)
    tune(s, b_, 32, 4, squeeze, .13, .1)
    tune(s, [[(70, .5), (69, .5), (70, .5), (74, .5), (79, 1), (0, 1)], [(76, .5), (75, .5), (76, .5), (70, .5), (67, 1), (0, 1)],
             [(65, .5), (69, .5), (72, .5), (69, .5), (65, 1), (0, 1)], [(0, 4)]], 48, 4, clarinet, .27, -.1)
    return s, .2


def street():
    """5. Street football: a funk bass line carries it, hardly any tune."""
    s = Song(16 * 4, 100)
    for b in range(16):
        at = b * 4
        up = {8: 5, 9: 5, 10: 0, 11: 0, 12: 5, 13: 5, 14: 3, 15: 7}.get(b, 0)
        line = [(0, 40, .5), (.75, 40, .2), (1.5, 43, .25), (1.75, 45, .25), (2.5, 47, .3), (3, 45, .2), (3.5, 43, .3)] if b % 2 == 0 else \
               [(0, 40, .5), (.75, 52, .15), (1.5, 50, .25), (2, 47, .3), (2.75, 45, .2), (3.25, 43, .2), (3.5, 38, .3)]
        for beat, note, d in line:
            s.add(at + beat, funk_bass(note + up, d * s.beat), .42)
        third = 3 if up in (0, 5) else 4
        for beat in (1.25, 1.75, 3.25) if b % 2 == 0 else (.5, 1.25, 2.5):
            chords_at(s, at + beat, [64 + up - 12 + third, 64 + up - 12 + 7, 64 + up - 12 + 10], clav, .09, .09, .4)
        for beat in (0, 2.5) if b % 2 == 0 else (0, 1.75, 2.5):
            s.add(at + beat, drum(), .55)
        for beat in (1, 3):
            s.add(at + beat, snare(b + int(beat)), .42)
        for q in range(8):
            s.add(at + q * .5, hat(q + 40), .06 if q % 2 else .035, -.4)
        if b in (3, 7):
            chords_at(s, at + 3, [67, 71, 74], brass, .1, .1, -.2)
            chords_at(s, at + 3.5, [67, 71, 76], brass, .16, .1, -.2)
        if b >= 8 and b % 4 < 2: # soft keys lift the second half
            chords_at(s, at, [57, 60, 64, 67], epiano, 3.4 * s.beat, .09, .1)
    return s, .12


IDEAS = [("1_strandfotball", beach), ("2_kveldskamp", evening), ("3_solterrasse", terrace), ("4_bygdekorps", village), ("5_gatefotball", street)]


def loudness(x):
    """How loud it sounds: quiet lows count less (A-weighting)."""
    m = x.mean(1)
    f2 = np.fft.rfftfreq(len(m), 1 / RATE) ** 2
    a = 12194 ** 2 * f2 * f2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2)) * 1.26
    return np.sqrt((np.fft.irfft(np.fft.rfft(m) * a, len(m)) ** 2).mean())


if __name__ == "__main__":
    import wave
    M.OUT = Path(sys.argv[1])
    for name, make in IDEAS:
        song, wet = make()
        song.save(name + ".wav", wet)
        with wave.open(str(M.OUT / (name + ".wav"))) as f: # all equally loud, so the choice is fair
            x = np.frombuffer(f.readframes(f.getnframes()), "<i2").reshape(-1, 2) / 32768
        x = x * (.041 / loudness(x))
        top = np.abs(x).max()
        spec = np.abs(np.fft.rfft(x.mean(1))) ** 2
        f_ = np.fft.rfftfreq(len(x), 1 / RATE)
        print("  peak %.2f, seam %.4f, over 5 kHz %.4f" % (top, np.abs(x[0] - x[-1]).max(), spec[f_ > 5000].sum() / spec.sum()))
        with wave.open(str(M.OUT / (name + ".wav")), "wb") as f:
            f.setnchannels(2); f.setsampwidth(2); f.setframerate(RATE)
            f.writeframes((np.clip(x, -1, 1) * 32767).round().astype("<i2").tobytes())
