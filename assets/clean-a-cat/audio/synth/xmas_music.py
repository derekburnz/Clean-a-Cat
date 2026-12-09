#!/usr/bin/env python3
"""Synthesizes Clean a Cat's outdoor Christmas songs: soft, chill takes on four public domain carols (issue 2513).
They play outside the spas and shuffle in game (Audio/init.luau, the "outdoor" playlist, switch xmasMusic).

Run from the repo root:  python assets/clean-a-cat/audio/synth/xmas_music.py [--only XmasBells] [--preview DIR]

  XmasBells  "Jingle Bells"         (J. Pierpont, 1857)     G major, 88 BPM swing: e-piano, sleigh bells, glock
  XmasHalls  "Deck the Halls"       (Welsh, 1700s)          F major, 84 BPM swing: vibraphone, flute, guitar
  XmasWish   "We Wish You a Merry Christmas" (English, trad.) G major waltz, 100 BPM: music box, flute, pizzicato
  XmasNight  "Silent Night"         (F. X. Gruber, 1818)    C major, 66 BPM: soft strings, vibraphone, flute

Every tune is long out of copyright and these arrangements, instruments and mixes are new and ours, made with the
instruments of music.py (ported from the owner's own derekburnz/Roblox-Asset-Library). Each song is a whole number
of passes of its tune and every note, tail and echo wraps around the end, so a looped song is seamless too.
Outputs (overwritten): assets/clean-a-cat/audio/music/CleanACat_Music_<Name>.ogg (stereo, 48 kHz, about -18 LUFS,
like the spa songs). Fixed seeds and a bitexact encode give byte-identical files on every run. Needs numpy and
ffmpeg. Check with .claude/skills/audio-pipeline/scripts/audio_gate.py.
"""

from __future__ import annotations

import argparse
import sys
import tempfile
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import music as m  # noqa: E402  (the shared instruments, room and mixing)

SR = m.SR

# Close voicings round middle C, and each chord's bass root. Triads with a soft added colour where it suits a carol.
CHORDS = {
    "C": ("C2", "E4 G4 C5"), "C7": ("C2", "E4 G4 Bb4"), "Cadd9": ("C2", "E4 G4 D5"),
    "D": ("D2", "D4 F#4 A4"), "D7": ("D2", "D4 F#4 C5"),
    "E7": ("E2", "D4 G#4 B4"), "Em": ("E2", "E4 G4 B4"),
    "F": ("F1", "F4 A4 C5"), "Fadd9": ("F1", "F4 G4 C5"),
    "G": ("G1", "D4 G4 B4"), "G7": ("G1", "D4 F4 B4"), "Gm": ("G1", "D4 G4 Bb4"),
    "A7": ("A1", "C#4 E4 G4"), "Am": ("A1", "E4 A4 C5"),
    "Bb": ("Bb1", "D4 F4 Bb4"),
}
FIFTH = 2 ** (7 / 12)


def bar_chords(text: str) -> list[tuple[str, str]]:
    """'G G C|G ...' -> per bar (first half chord, second half chord)."""
    out = []
    for item in text.split():
        first, _, second = item.partition("|")
        out.append((first, second or first))
    return out


def jingle(seed: int) -> np.ndarray:
    """A small sleigh bell shake: a few bright inharmonic pings over a short jangle of high noise."""
    r = np.random.default_rng(seed)
    t = m.seconds(0.3)
    x = np.zeros_like(t)
    for _ in range(5):
        f = r.uniform(4200, 7800)
        x += np.sin(2 * np.pi * f * t + r.uniform(0, 6.3)) * np.exp(-t / r.uniform(0.04, 0.09)) * r.uniform(0.4, 1)
    noise = m.bandpass(r.standard_normal(len(t)), 5000, 12000) * np.exp(-t / 0.03)
    x += noise / (np.max(np.abs(noise)) + 1e-9) * 0.6
    return x / (np.max(np.abs(x)) + 1e-9) * np.clip(t / 0.003, 0, 1)


def pizz(f: float, seed: int) -> np.ndarray:
    """A plucked string, short and round (pizzicato)."""
    return m.pluck(0.25, f, seed, bright=0.25, ring=0.6)


class Arrangement:
    """One carol: its tune (8+ bars), the chord under each bar, and how each pass of the tune is played."""

    def __init__(self, name: str, bpm: float, meter: int, swing: float, tune: str, chords: str, passes: int,
                 seed: int):
        self.tune = m.melody(tune)
        self.chords = bar_chords(chords)
        self.length = len(self.chords)
        self.passes = passes
        self.song = m.Song(bpm, meter, seed, swing=swing, bars=self.length * passes)
        self.name = name
        self.seed = seed

    def notes_in(self, bar: int):
        return [(beat, length, f) for b, beat, length, f in self.tune if b == bar % self.length]


def comp(a: Arrangement, keys: np.ndarray, bass: np.ndarray, style: str, soft: float = 1.0) -> None:
    """Chords and bass under every bar. 'waltz' for 3/4 (bass, then two light chords), else a slow 4/4 comp."""
    s = a.song
    for bar in range(a.length * a.passes):
        first, second = a.chords[bar % a.length]
        root1, voicing1 = CHORDS[first]
        root2, voicing2 = CHORDS[second]
        f1 = m.chord(voicing1)
        f2 = m.chord(voicing2)
        if style == "waltz":
            s.put(bass, m.upright(1.2 * s.beat, m.note(root1), 0.9), bar, 0.0)
            for beat in (1, 2):
                voicing = f1 if beat == 1 or first == second else f2
                for i, f in enumerate(voicing):
                    s.put(keys, m.epiano(0.45 * s.beat, f, 0.35 * soft), bar, beat, pan=-0.25 + 0.15 * i, loose=0.004)
        elif style == "pad":
            s.put(keys, m.strings(a.song.meter * s.beat * 0.98, f1, a.seed + bar), bar, 0.0, pan=-0.1, gain=soft)
            s.put(bass, m.upright(2.0 * s.beat, m.note(root1), 0.75), bar, 0.0)
        else:
            for i, f in enumerate(f1):
                s.put(keys, m.epiano(1.8 * s.beat, f, 0.55 * soft), bar, 0.0, pan=-0.3 + 0.15 * i, loose=0.004)
            for i, f in enumerate(f2):
                s.put(keys, m.epiano(0.9 * s.beat, f, 0.35 * soft), bar, 2.5, pan=-0.3 + 0.15 * i, loose=0.004)
            s.put(bass, m.upright(1.6 * s.beat, m.note(root1), 0.95), bar, 0.0)
            fifth = m.note(root2) * (FIFTH if first == second else 1.0)
            s.put(bass, m.upright(1.3 * s.beat, fifth, 0.7), bar, 2.0)


def brushes(a: Arrangement, kit: np.ndarray, sleigh: bool) -> None:
    """Soft brushes on every beat, a light rim on the back beats (4/4), sleigh bells on the eighths when asked."""
    s = a.song
    for bar in range(a.length * a.passes):
        for beat in range(s.meter):
            s.put(kit, m.noise_hit(bar * 8 + beat + 500, 0.35, 2500, 9000, 0.03, 0.09), bar, beat, pan=0.2,
                  gain=0.4)
            if s.meter == 4 and beat in (1, 3):
                s.put(kit, m.rim(bar * 4 + beat + 900), bar, beat, pan=-0.2, gain=0.3)
        if sleigh:
            for k in range(s.meter * 2):
                s.put(kit, jingle(a.seed * 31 + bar * 8 + k), bar, k * 0.5, pan=0.4,
                      gain=0.42 if k % 2 == 0 else 0.26, loose=0.008)


def lead(a: Arrangement, stem: np.ndarray, plan: list[str]) -> None:
    """The tune, one instrument (or two, joined with '+') per pass."""
    s = a.song
    for bar in range(a.length * a.passes):
        voices = plan[(bar // a.length) % len(plan)].split("+")
        for beat, length, f in a.notes_in(bar):
            hold = length * s.beat
            seed = a.seed * 100 + bar * 10 + int(beat * 2)
            for voice in voices:
                if voice == "glock":
                    s.put(stem, m.glock(f * 2) * 0.55, bar, beat, pan=0.25)
                elif voice == "box":
                    s.put(stem, m.music_box(f * 2) * 0.8, bar, beat, pan=0.15)
                elif voice == "vibes":
                    s.put(stem, m.vibraphone(hold, f), bar, beat, pan=0.1)
                elif voice == "flute":
                    s.put(stem, m.flute(hold * 0.92, f, seed), bar, beat, pan=0.1)
                elif voice == "piano":
                    s.put(stem, m.epiano(hold, f * 2, 0.7), bar, beat, pan=0.05)
                elif voice == "guitar":
                    s.put(stem, m.pluck(hold, f, seed, bright=0.45, ring=1.6), bar, beat, pan=-0.1)
                elif voice == "pizz":
                    s.put(stem, pizz(f, seed), bar, beat, pan=-0.15)
                elif voice == "soft":
                    s.put(stem, m.vibraphone(hold, f) * 0.55, bar, beat, pan=0.1)


def sparkle(a: Arrangement, stem: np.ndarray, notes: tuple[str, ...], every: int) -> None:
    """A little rising glockenspiel twinkle at the end of every `every` bars, into the next phrase."""
    s = a.song
    for bar in range(a.length * a.passes):
        if bar % every == every - 1:
            start = s.meter - 0.5 * len(notes)
            for k, name in enumerate(notes):
                s.put(stem, m.glock(m.note(name)) * 0.25, bar, start + 0.5 * k, pan=0.35)


# --- the carols ----------------------------------------------------------------------------------


def xmas_bells(tmp: Path) -> np.ndarray:
    """Jingle Bells, slowed to a cosy swing: e-piano chords and brushes with sleigh bells; the tune on a soft
    e-piano, then the flute, then music box and glockenspiel together."""
    a = Arrangement(
        "XmasBells", 88, 4, 0.08,
        "0 0 1 B4; 0 1 1 B4; 0 2 2 B4;"
        "1 0 1 B4; 1 1 1 B4; 1 2 2 B4;"
        "2 0 1 B4; 2 1 1 D5; 2 2 1.5 G4; 2 3.5 0.5 A4;"
        "3 0 4 B4;"
        "4 0 1 C5; 4 1 1 C5; 4 2 1.5 C5; 4 3.5 0.5 C5;"
        "5 0 1 C5; 5 1 1 B4; 5 2 1 B4; 5 3 0.5 B4; 5 3.5 0.5 B4;"
        "6 0 1 B4; 6 1 1 A4; 6 2 1 A4; 6 3 1 B4;"
        "7 0 2 A4; 7 2 2 D5;"
        "8 0 1 B4; 8 1 1 B4; 8 2 2 B4;"
        "9 0 1 B4; 9 1 1 B4; 9 2 2 B4;"
        "10 0 1 B4; 10 1 1 D5; 10 2 1.5 G4; 10 3.5 0.5 A4;"
        "11 0 4 B4;"
        "12 0 1 C5; 12 1 1 C5; 12 2 1.5 C5; 12 3.5 0.5 C5;"
        "13 0 1 C5; 13 1 1 B4; 13 2 1 B4; 13 3 0.5 B4; 13 3.5 0.5 B4;"
        "14 0 1 D5; 14 1 1 D5; 14 2 1 C5; 14 3 1 A4;"
        "15 0 4 G4",
        "G G G|Em G G C|G A7 D|D7 G G G|Em G G C|G D7 G",
        passes=3, seed=401,
    )
    keys, bass, tune, kit, twinkle = (a.song.stem() for _ in range(5))
    comp(a, keys, bass, "comp")
    brushes(a, kit, sleigh=True)
    lead(a, tune, ["piano", "flute", "box+glock"])
    sparkle(a, twinkle, ("D6", "G6", "B6"), 8)
    return m.blend({"lead": (tune, -20, 0.3), "keys": (keys, -23, 0.25), "bass": (bass, -25, 0.05),
                    "kit": (kit, -31, 0.12), "twinkle": (twinkle, -30, 0.4)}, 411, tmp)


def xmas_halls(tmp: Path) -> np.ndarray:
    """Deck the Halls, unhurried: e-piano and bass with brushes; the vibraphone has the tune, then the flute, then
    a nylon guitar with a glockenspiel on top."""
    a = Arrangement(
        "XmasHalls", 84, 4, 0.06,
        "0 0 1.5 C5; 0 1.5 0.5 Bb4; 0 2 1 A4; 0 3 1 G4;"
        "1 0 1 F4; 1 1 1 G4; 1 2 1 A4; 1 3 1 F4;"
        "2 0 0.5 G4; 2 0.5 0.5 A4; 2 1 0.5 Bb4; 2 1.5 0.5 G4; 2 2 1.5 A4; 2 3.5 0.5 G4;"
        "3 0 1 F4; 3 1 1 E4; 3 2 2 F4;"
        "4 0 1.5 C5; 4 1.5 0.5 Bb4; 4 2 1 A4; 4 3 1 G4;"
        "5 0 1 F4; 5 1 1 G4; 5 2 1 A4; 5 3 1 F4;"
        "6 0 0.5 G4; 6 0.5 0.5 A4; 6 1 0.5 Bb4; 6 1.5 0.5 G4; 6 2 1.5 A4; 6 3.5 0.5 G4;"
        "7 0 1 F4; 7 1 1 E4; 7 2 2 F4;"
        "8 0 1.5 G4; 8 1.5 0.5 A4; 8 2 1 Bb4; 8 3 1 G4;"
        "9 0 1.5 A4; 9 1.5 0.5 Bb4; 9 2 1 C5; 9 3 1 G4;"
        "10 0 0.5 A4; 10 0.5 0.5 B4; 10 1 1 C5; 10 2 0.5 D5; 10 2.5 0.5 E5; 10 3 1 F5;"
        "11 0 1 E5; 11 1 1 D5; 11 2 2 C5;"
        "12 0 1.5 C5; 12 1.5 0.5 Bb4; 12 2 1 A4; 12 3 1 G4;"
        "13 0 1 F4; 13 1 1 G4; 13 2 1 A4; 13 3 1 F4;"
        "14 0 0.5 D5; 14 0.5 0.5 D5; 14 1 0.5 D5; 14 1.5 0.5 D5; 14 2 1.5 C5; 14 3.5 0.5 Bb4;"
        "15 0 1 A4; 15 1 1 G4; 15 2 2 F4",
        "F|C7 F Bb|F C7|F F|C7 F Bb|F C7|F Gm|C7 F|C F|G7 C F|C7 F Bb C7|F",
        passes=3, seed=501,
    )
    keys, bass, tune, kit, twinkle = (a.song.stem() for _ in range(5))
    comp(a, keys, bass, "comp")
    brushes(a, kit, sleigh=False)
    lead(a, tune, ["vibes", "flute", "guitar+glock"])
    sparkle(a, twinkle, ("C6", "F6", "A6"), 8)
    return m.blend({"lead": (tune, -20, 0.3), "keys": (keys, -23, 0.25), "bass": (bass, -25, 0.05),
                    "kit": (kit, -33, 0.12), "twinkle": (twinkle, -30, 0.4)}, 511, tmp)


def xmas_wish(tmp: Path) -> np.ndarray:
    """We Wish You a Merry Christmas as a gentle waltz: bass and soft e-piano on the two and three; the tune on a
    music box, the flute, pizzicato strings, then the music box with a glockenspiel."""
    a = Arrangement(
        "XmasWish", 100, 3, 0.0,
        "0 0 1 G4; 0 1 0.5 G4; 0 1.5 0.5 A4; 0 2 0.5 G4; 0 2.5 0.5 F#4;"
        "1 0 1 E4; 1 1 1 E4; 1 2 1 E4;"
        "2 0 1 A4; 2 1 0.5 A4; 2 1.5 0.5 B4; 2 2 0.5 A4; 2 2.5 0.5 G4;"
        "3 0 1 F#4; 3 1 1 D4; 3 2 1 D4;"
        "4 0 1 B4; 4 1 0.5 B4; 4 1.5 0.5 C5; 4 2 0.5 B4; 4 2.5 0.5 A4;"
        "5 0 1 G4; 5 1 1 E4; 5 2 0.5 D4; 5 2.5 0.5 D4;"
        "6 0 1 E4; 6 1 1 A4; 6 2 1 F#4;"
        "7 0 2 G4; 7 2 1 D4",
        "G C A7 D Em C Am|D G",
        passes=6, seed=601,
    )
    keys, bass, tune, kit, twinkle = (a.song.stem() for _ in range(5))
    comp(a, keys, bass, "waltz")
    brushes(a, kit, sleigh=False)
    lead(a, tune, ["box", "flute", "pizz", "box+glock", "flute", "soft"])
    sparkle(a, twinkle, ("G5", "B5", "D6"), 8)
    return m.blend({"lead": (tune, -20, 0.3), "keys": (keys, -24, 0.25), "bass": (bass, -25, 0.05),
                    "kit": (kit, -36, 0.12), "twinkle": (twinkle, -30, 0.4)}, 611, tmp)


def xmas_night(tmp: Path) -> np.ndarray:
    """Silent Night, very still: a soft string pad and bass; the tune on the vibraphone, then the flute with a
    music box an octave up."""
    a = Arrangement(
        "XmasNight", 66, 3, 0.0,
        "0 0 1.5 G4; 0 1.5 0.5 A4; 0 2 1 G4;"
        "1 0 3 E4;"
        "2 0 1.5 G4; 2 1.5 0.5 A4; 2 2 1 G4;"
        "3 0 3 E4;"
        "4 0 2 D5; 4 2 1 D5;"
        "5 0 3 B4;"
        "6 0 2 C5; 6 2 1 C5;"
        "7 0 3 G4;"
        "8 0 2 A4; 8 2 1 A4;"
        "9 0 1.5 C5; 9 1.5 0.5 B4; 9 2 1 A4;"
        "10 0 1.5 G4; 10 1.5 0.5 A4; 10 2 1 G4;"
        "11 0 3 E4;"
        "12 0 2 A4; 12 2 1 A4;"
        "13 0 1.5 C5; 13 1.5 0.5 B4; 13 2 1 A4;"
        "14 0 1.5 G4; 14 1.5 0.5 A4; 14 2 1 G4;"
        "15 0 3 E4;"
        "16 0 2 D5; 16 2 1 D5;"
        "17 0 1.5 F5; 17 1.5 0.5 D5; 17 2 1 B4;"
        "18 0 3 C5;"
        "19 0 3 E5;"
        "20 0 1.5 C5; 20 1.5 0.5 G4; 20 2 1 E4;"
        "21 0 1.5 G4; 21 1.5 0.5 F4; 21 2 1 D4;"
        "22 0 3 C4",
        "C C C C G7 G7 C C F F C C F F C C G7 G7 C C C G7 C C",
        passes=2, seed=701,
    )
    keys, bass, tune, twinkle = (a.song.stem() for _ in range(4))
    comp(a, keys, bass, "pad", soft=0.8)
    lead(a, tune, ["vibes", "flute+box"])
    sparkle(a, twinkle, ("E6", "G6", "C7"), 24)
    return m.blend({"lead": (tune, -20, 0.35), "keys": (keys, -24, 0.3), "bass": (bass, -27, 0.05),
                    "twinkle": (twinkle, -31, 0.45)}, 711, tmp)


SONGS = {"XmasBells": xmas_bells, "XmasHalls": xmas_halls, "XmasWish": xmas_wish, "XmasNight": xmas_night}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--only", help="comma list of names, e.g. XmasBells")
    parser.add_argument("--preview", help="folder for a listening preview mp3")
    args = parser.parse_args()
    names = list(SONGS) if not args.only else [n.strip() for n in args.only.split(",")]
    unknown = [n for n in names if n not in SONGS]
    if unknown:
        print(f"xmas_music: unknown song(s) {', '.join(unknown)}; known: {', '.join(SONGS)}", file=sys.stderr)
        return 2
    rendered: dict[str, np.ndarray] = {}
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        for name in names:
            x = SONGS[name](tmp)
            rendered[name] = x
            wav = tmp / f"{name}.wav"
            m.write_wav(wav, x)
            out = m.ROOT / "music" / f"CleanACat_Music_{name}.ogg"
            m.encode(wav, out, ["-c:a", "libvorbis", "-q:a", "5"])
            print(f"xmas_music: {out.relative_to(m.ROOT.parents[2]).as_posix()}  {len(x) / SR:.1f} s")
        if args.preview:
            folder = Path(args.preview)
            folder.mkdir(parents=True, exist_ok=True)
            out = m.preview(rendered, folder, tmp)
            final = folder / "clean-a-cat-xmas-preview.mp3"
            out.replace(final)
            print(f"xmas_music: preview {final.as_posix()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
