"""Writes the game's own music: eleven-godot/music/menu.wav and match.wav.

Two original pieces built on one tune: a slow harbour waltz for the menus and the map, and
the same tune in a bouncy four for the matches. Everything is tones (plucks, soft keys,
a squeezebox, a whistle, bass, wood block): no noise, so nothing hisses. Both loop without
a seam, because every tail and echo wraps round to the start.
Run: python tools/music/music.py
"""
import wave
from pathlib import Path
import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "eleven-godot" / "music"
CHORDS = {"G": [55, 59, 62, 67], "Em": [52, 59, 64, 67], "C": [48, 60, 64, 67], "D": [50, 57, 62, 66],
          "Am": [45, 57, 60, 64], "Bm": [47, 59, 62, 66], "Cm": [48, 60, 63, 67]}


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


class Song:
    def __init__(self, beats, bpm):
        self.beat = 60.0 / bpm
        self.n = round(beats * self.beat * RATE)
        self.dry = np.zeros((self.n, 2))

    def add(self, at, sound, vol, pan=0.0):
        """Adds a sound at a beat. What runs past the end comes in at the start."""
        i = (round(at * self.beat * RATE) + np.arange(len(sound))) % self.n
        self.dry[i, 0] += sound * vol * np.sqrt((1 - pan) / 2)
        self.dry[i, 1] += sound * vol * np.sqrt((1 + pan) / 2)

    def save(self, name, wet):
        # A small wooden room, wrapped round the loop.
        rng = np.random.default_rng(7)
        t = np.arange(int(1.3 * RATE)) / RATE
        mix = self.dry.copy()
        for ch in range(2):
            room = np.convolve(rng.standard_normal(len(t)) * np.exp(-5.0 * t), np.ones(14) / 14, "same")
            room /= np.sqrt((room ** 2).sum())
            mix[:, ch] += wet * np.fft.irfft(np.fft.rfft(self.dry[:, ch]) * np.fft.rfft(room, self.n), self.n)
        mix *= .72 / np.abs(mix).max()
        OUT.mkdir(exist_ok=True)
        with wave.open(str(OUT / name), "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((mix * 32767).round().astype("<i2").tobytes())
        print(name, "%.1f s" % (self.n / RATE))


def tone(note, length, partials, attack, decay, release=.08, vibrato=0.0):
    """partials: [(multiple, level)]. Higher partials die faster, like a real string."""
    t = np.arange(int((length + release) * RATE)) / RATE
    phase = 2 * np.pi * hz(note) * t + vibrato * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 3)
    out = sum(v * np.sin(m * phase) * np.exp(-decay * (1 + .55 * (m - 1)) * t)
              for m, v in partials if hz(note) * m < 7000)
    return out * np.minimum(1, t / attack) * np.clip((length + release - t) / release, 0, 1)


def pluck(note, length=1.6):
    return tone(note, length, [(1, 1), (2, .5), (3, .26), (4, .12), (5, .06)], .004, 2.6)


def keys(note, length):
    return tone(note, max(length, .5) + .5, [(1, 1), (2, .22), (3, .1), (4, .03)], .012, 1.5, .25)


def squeeze(note, length):
    a = [tone(note + d, length, [(1, .6), (2, .3), (3, .2), (4, .09), (5, .05)], .16, .02, .3) for d in (-.05, .05)]
    return a[0] + a[1]


def whistle(note, length):
    return tone(note, length * .92, [(1, 1), (2, .1), (3, .04)], .03, .25, .07, .05)


def bass(note, length):
    return tone(note, length, [(1, 1), (2, .35), (3, .1)], .008, 1.6, .1)


def kick():
    t = np.arange(int(.22 * RATE)) / RATE
    return np.sin(2 * np.pi * (52 * t + 2.4 * (1 - np.exp(-32 * t)))) * np.exp(-17 * t) * np.minimum(1, t / .002)


def block(note=84):
    return tone(note, .09, [(1, 1), (2.7, .3)], .001, 38, .02)


# One bar per entry: (note, beats). 0 is a rest.
WALTZ_A = [[(71, 1.5), (74, .5), (71, 1)], [(67, 2), (71, 1)], [(72, 1.5), (71, .5), (69, 1)], [(69, 3)],
           [(71, 1.5), (74, .5), (79, 1)], [(76, 2), (74, 1)], [(72, 1), (71, 1), (69, 1)], [(66, 2), (69, 1)],
           [(71, 1.5), (74, .5), (71, 1)], [(74, 2), (78, 1)], [(76, 1.5), (74, .5), (72, 1)], [(75, 2), (72, 1)],
           [(71, 1), (74, 1), (71, 1)], [(69, 1.5), (71, .5), (69, 1)], [(67, 3)], [(0, 3)]]
WALTZ_B = [[(76, 1), (79, 1), (76, 1)], [(78, 2), (74, 1)], [(74, 1), (71, 1), (74, 1)], [(76, 3)],
           [(76, 1), (79, 1), (76, 1)], [(78, 1.5), (76, .5), (78, 1)], [(79, 3)], [(74, 2), (71, 1)],
           [(72, 1), (76, 1), (72, 1)], [(74, 2), (69, 1)], [(71, 1), (74, 1), (71, 1)], [(67, 2), (71, 1)],
           [(72, 1.5), (71, .5), (72, 1)], [(75, 2), (72, 1)], [(71, 2), (67, 1)], [(69, 3)]]
CH_A = "G Em C D G Em Am D G Bm C Cm G D G G".split()
CH_B = "C D Bm Em C D G G Am D Bm Em C Cm G D".split()

# The same tune in four, with skips.
FOUR_A = [[(71, 1), (71, .5), (74, 1), (71, .5), (67, 1)], [(67, 1), (71, .5), (74, .5), (71, 2)],
          [(72, 1), (72, .5), (71, 1), (69, .5), (67, 1)], [(69, 3), (0, 1)],
          [(71, 1), (71, .5), (74, 1), (79, .5), (79, 1)], [(76, 1), (79, .5), (76, .5), (74, 2)],
          [(72, .5), (71, .5), (69, 1), (72, .5), (71, .5), (69, 1)], [(66, 1), (69, 1), (74, 2)]]
FOUR_A2 = FOUR_A[:4] + [[(71, 1), (71, .5), (74, 1), (79, .5), (79, 1)], [(76, 1), (79, .5), (76, .5), (72, 2)],
                        [(71, .5), (74, .5), (71, .5), (69, .5), (66, 1), (69, 1)], [(67, 3), (0, 1)]]
FOUR_B = [[(76, 1.5), (79, .5), (76, 1), (72, 1)], [(78, 1.5), (76, .5), (74, 2)],
          [(74, 1.5), (78, .5), (74, 1), (71, 1)], [(76, 3), (0, 1)],
          [(76, 1.5), (79, .5), (76, 1), (72, 1)], [(78, 1), (78, .5), (76, .5), (78, 1), (81, 1)],
          [(79, 3), (0, 1)], [(74, 1), (71, 1), (69, 2)]]
CH_FA = "G Em C D G Em Am D".split()
CH_FA2 = "G Em C D G C D G".split()
CH_FB = "C D Bm Em C D G D".split()


def tune(song, bars, start, size, voice, vol, pan=0.0, shift=0):
    for b, bar in enumerate(bars):
        assert abs(sum(d for _, d in bar) - size) < 1e-6, (b, bar)
        at = start + b * size
        for note, d in bar:
            if note:
                song.add(at, voice(note + shift, d * song.beat), vol, pan)
            at += d


def menu():
    s = Song(48 * 3, 96)
    chords = CH_A + CH_B + CH_A
    for b, name in enumerate(chords):
        c = CHORDS[name]
        at = b * 3
        s.add(at, bass(c[0] - 12 if c[0] > 47 else c[0], 2.4 * s.beat), .5)
        for k, (note, beat) in enumerate([(c[1], 0), (c[2], 1), (c[3], 1.5), (c[2], 2), (c[1] + 12, 2.5)]):
            s.add(at + beat, pluck(note), .2 if k else .24, -.35)
        if b >= 16: # the squeezebox joins from the middle part
            for note in c[1:]:
                s.add(at, squeeze(note, 2.9 * s.beat), .035, .4)
    tune(s, WALTZ_A, 0, 3, keys, .42, .15)
    tune(s, WALTZ_B, 48, 3, keys, .4, .15)
    tune(s, WALTZ_A, 96, 3, whistle, .2, .1, 12)
    s.save("menu.wav", .28)


def match():
    s = Song(32 * 4, 116)
    for b, name in enumerate(CH_FA + CH_FA2 + CH_FB + CH_FA2):
        c = CHORDS[name]
        at = b * 4
        low = c[0] - 12 if c[0] > 47 else c[0]
        for beat, note in [(0, low), (1.5, low), (2, low + 7), (3.5, low)]:
            s.add(at + beat, bass(note, .45 * s.beat + .1), .5)
        for beat in (.5, 1, 1.5, 2.5, 3, 3.5): # a small strummed guitar on the off-beats
            for k, note in enumerate(c[1:]):
                s.add(at + beat + k * .02, pluck(note + 12, .35), .11 if beat % 1 else .07, -.4)
        for beat in (0, 2):
            s.add(at + beat, kick(), .55)
        for beat, note in [(1, 84), (3, 84), (3.5, 79)]:
            s.add(at + beat, block(note), .13, .5)
        if 16 <= b < 24:
            for note in c[1:]:
                s.add(at, squeeze(note, 3.8 * s.beat), .035, .4)
    tune(s, FOUR_A, 0, 4, keys, .36, .1)
    tune(s, FOUR_A2, 32, 4, whistle, .2, .1, 12)
    tune(s, FOUR_B, 64, 4, keys, .36, .1)
    tune(s, FOUR_A2, 96, 4, whistle, .2, .1, 12)
    tune(s, FOUR_A2, 96, 4, keys, .2, -.1)
    s.save("match.wav", .16)


if __name__ == "__main__":
    menu()
    match()
