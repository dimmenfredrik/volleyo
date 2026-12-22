"""Writes the match music, eleven-godot/music/match.wav, crowd.wav and ultras.wav: street football,
built on idea 5 in ideas.py. match.wav is the calm song, crowd.wav the football ground on top of it, in
step with it, and ultras.wav the end behind the goal at kick-off (see sound.gd). Run: python tools/music/street.py
"""
import music as M
from music import Song, pluck, whistle, drum, snare, brass, tune
from ideas import chords_at, clarinet, clav, epiano, funk_bass, hat

STREET_BPM = 112
# How many semitones up from E the bass sits, bar by bar, for the four kinds of eight bars.
GROOVE = [0] * 8
LIFT = [5, 5, 0, 0, 5, 5, 3, 7]
GLIDE = [8, 8, 10, 10, 0, 0, 0, 0]
STREET_FORM = [GROOVE, LIFT, GLIDE, LIFT] # 32 bars; the match song goes round it twice


def match():
    """Street football, well over two minutes: the bass line carries it, and what lies on
    top changes every eight bars, so no part comes straight back."""
    s = Song(64 * 4, STREET_BPM)
    line_a = [(0, 40, .5), (.75, 40, .2), (1.5, 43, .25), (1.75, 45, .25), (2.5, 47, .3), (3, 45, .2), (3.5, 43, .3)]
    line_b = [(0, 40, .5), (.75, 52, .15), (1.5, 50, .25), (2, 47, .3), (2.75, 45, .2), (3.25, 43, .2), (3.5, 38, .3)]
    line_c = [(0, 40, .9), (1.5, 40, .2), (2, 47, .5), (3.5, 45, .3)] # leaves room
    line_major = [(0, 40, .5), (.75, 40, .2), (1.5, 44, .25), (1.75, 45, .25), (2.5, 47, .3), (3, 45, .2), (3.5, 44, .3)]
    for b in range(64):
        at = b * 4
        part, bar = divmod(b, 8)
        up = STREET_FORM[part % 4][bar]
        calm = part in (2, 5) # hardly any drums
        root = 40 + up
        if part % 4 == 2:
            line = line_c
        elif up in (3, 8, 10): # major chords
            line = line_major
        else:
            line = line_a if b % 2 == 0 else line_b
        for beat, note, d in line:
            s.add(at + beat, funk_bass(note + up - (12 if up > 7 else 0), d * s.beat), .4)
        third = 3 if up in (0, 5) else 4
        chord = [root + 12 + third, root + 19, root + 22 if up != 8 else root + 23]
        if up > 7:
            chord = [n - 12 for n in chord]
        chord = [n + 12 if n < 52 else n for n in chord]
        if part not in (0, 2, 5): # the scratchy clavinet, sometimes
            for beat in (1.25, 1.75, 3.25) if b % 2 == 0 else (.5, 1.25, 2.5):
                chords_at(s, at + beat, chord, clav, .09, .075, .4)
        if part in (1, 2, 5, 7): # soft keys
            chords_at(s, at, chord, epiano, 3.4 * s.beat, .085, .1, .02)
        if part == 6 and b % 2 == 0: # a plucked guitar answers instead
            for k, note in enumerate((chord[0], chord[1], chord[2], chord[1])):
                s.add(at + 2 + k * .5, pluck(note + 12, .5), .15, -.35)
        for beat in ((0, 2.5) if b % 2 == 0 else (0, 1.75, 2.5)) if not calm else (0,):
            s.add(at + beat, drum(), .5 if not calm else .35)
        if not calm:
            for beat in (1, 3):
                s.add(at + beat, snare(b % 4 * 4 + int(beat)), .34)
            if bar == 7: # a small fill into the next part
                for k, beat in enumerate((3.25, 3.5, 3.75)):
                    s.add(at + beat, snare(70 + k), .12 + .05 * k, -.2)
        for q in range(8):
            if q % 2 or not calm:
                s.add(at + q * .5, hat(q + 40), .05 if q % 2 else .028, -.4)
    # Short phrases with long gaps, never two parts in a row and never the same voice
    a = [[(0, 2), (67, .5), (69, .5), (71, 1)], [(74, .75), (71, .75), (69, .5), (67, 2)], [(0, 4)], [(0, 2), (71, .5), (69, .5), (67, .5), (64, .5)]]
    lift = [[(76, 1.5), (72, .5), (69, 2)], [(0, 4)], [(71, 1.5), (67, .5), (64, 2)], [(0, 4)]]
    glide = [[(67, 3), (0, 1)], [(72, 2), (71, 2)], [(69, 3), (0, 1)], [(74, 2), (69, 2)], [(71, 4)]]
    tune(s, glide, 16 * 4, 4, epiano, .2, .25)
    tune(s, lift, 24 * 4, 4, clarinet, .17, -.15)
    tune(s, a, 32 * 4 + 16, 4, lambda n, d: pluck(n, d + .5), .26, .2)
    tune(s, glide, 48 * 4, 4, whistle, .07, .2, 12)
    s.save("match.wav", .14)


def crowd():
    """The football ground on top, 32 bars, on the same chords: a stand drumming and clapping,
    brass shouts and singing. The game only turns it up when something happens."""
    s = Song(32 * 4, STREET_BPM)
    for b in range(32):
        at = b * 4
        part, bar = divmod(b, 8)
        up = STREET_FORM[part][bar]
        third = 3 if up in (0, 5) else 4
        chord = [n + 12 if n < 55 else n for n in (40 + up + 12, 40 + up + 12 + third, 40 + up + 7)]
        for beat in (0, .75, 1.5, 2.5, 3):
            s.add(at + beat, drum(), .75 if beat in (0, 2.5) else .45)
        for k, beat in enumerate((0, 1, 2, 2.5, 3) if bar % 2 else (1, 3)):
            s.add(at + beat, M.claps(b * 5 + k), .6, -.15)
        if bar == 7:
            for k in range(8):
                s.add(at + 2 + k * .25, snare(50 + k), .22 + .05 * k, .1)
        for beat, d in ((0, .2), (1.5, .3)) if bar % 2 == 0 else ((2.5, .2), (3, .4)):
            chords_at(s, at + beat, chord, brass, d * s.beat + .05, .085, .4)
        for k, note in enumerate(chord): # "oh... oh-oh"
            s.add(at, M.crowd(note, 1.6 * s.beat), .3, -.3 + .3 * k)
            if bar % 2:
                s.add(at + 2, M.crowd(note, .8 * s.beat), .26, -.3 + .3 * k)
                s.add(at + 3, M.crowd(note, .8 * s.beat), .26, -.3 + .3 * k)
    s.save("crowd.wav", .16)


def horn(note, length):
    """A supporter's air horn, kept soft: two reeds a little apart."""
    return (M.tone(note, length, [(1, .8), (2, .6), (3, .45), (4, .25)], .02, .1, .06)
            + M.tone(note + .12, length, [(1, .6), (2, .5), (3, .3)], .03, .1, .06)) * .5


def choir(s, at, note, length, vol):
    """The whole end in unison: low and high voices, spread out and never quite together."""
    for shift, late, v, pan in ((-12, 0, .9, -.35), (-12, .03, .8, .4), (0, .015, .55, 0), (0, .05, .35, -.6)):
        s.add(at + late, M.crowd(note + shift, length), vol * v, pan)


CHANT = [ # (note, beats) a bar: a call, its answer, and the long one everybody knows by the second time
    [(64, 1), (64, .5), (67, .5), (69, 1), (0, 1)], [(67, .5), (69, .5), (67, .5), (64, .5), (64, 1), (0, 1)],
    [(64, 1), (64, .5), (67, .5), (71, 1), (0, 1)], [(69, .5), (67, .5), (69, .5), (71, .5), (64, 1), (0, 1)]]
LONG = [[(71, 2), (69, 1), (67, 1)], [(69, 3), (0, 1)], [(67, 2), (69, 1), (67, 1)], [(64, 3), (0, 1)]]


def ultras():
    """Kick-off with the ultras, 32 bars in step with the others. The match song starts with the
    match, so the first eight bars are the build-up: lone drum hits, claps that close in, a roll,
    and then everybody sings."""
    s = Song(32 * 4, STREET_BPM)
    for b in range(32):
        at = b * 4
        part, bar = divmod(b, 8)
        up = STREET_FORM[part][bar]
        opening = b < 4
        if opening:
            beats = [(0,), (0, 2), (0, 1, 2, 3), ()][b]
        else:
            beats = (0, 1, 2, 2.5, 3) if bar % 2 else (0, 1.5, 2, 3)
        for beat in beats: # two big drums
            s.add(at + beat, drum(), .95, -.2)
            s.add(at + beat + .02, drum(), .6, .3)
        if b == 3: # the roll that lets go
            for k in range(16):
                s.add(at + k * .25, snare(90 + k), .1 + .03 * k, .1)
                if k % 2 == 0:
                    s.add(at + k * .25, drum(), .4 + .035 * k)
        elif opening:
            for k, beat in enumerate([(2,), (1, 3), (.5, 1.5, 2.5, 3.5)][b]):
                s.add(at + beat, M.claps(b * 7 + k), .7, .1)
        else:
            for k, beat in enumerate((1, 3) if bar % 2 == 0 else (0, 1, 2, 2.5, 3)):
                s.add(at + beat, M.claps(b * 7 + k), .7, .1)
                s.add(at + beat, snare(b % 4 * 3 + k), .3, -.1)
        if b in (3, 11, 19, 27):
            s.add(at + 2, horn(71, 1.7 * s.beat), .13, .5)
        if b in (4, 12, 20, 28):
            s.add(at, horn(76, .9 * s.beat), .13, .5)
        if not opening:
            third = 3 if up in (0, 5) else 4
            chord = [n + 12 if n < 55 else n for n in (52 + up, 52 + up + third, 47 + up)]
            for beat, d in ((0, .3), (1.5, .3)) if bar % 2 == 0 else ((0, .3), (2.5, .25), (3, .5)):
                chords_at(s, at + beat, chord, brass, d * s.beat + .05, .075, .35)
            beat = 0
            for note, d in (LONG if part in (1, 3) and bar >= 4 else CHANT)[b % 4]:
                if note:
                    choir(s, at + beat, note, d * s.beat, .62)
                beat += d
    s.save("ultras.wav", .24)


if __name__ == "__main__":
    match()
    crowd()
    ultras()
