"""Render the original Capybara City score with Python 3 and FFmpeg."""

from array import array
from dataclasses import dataclass
from functools import lru_cache
from math import exp, sin, sqrt, tau
from pathlib import Path
from random import Random
from subprocess import run
from tempfile import TemporaryDirectory
import wave


RATE = 44100
OUTPUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "score"

# Bass, fifth, then four notes for the accompaniment.
CHORDS = {
    "C": (48, 55, 60, 64, 67, 74),
    "Am": (45, 52, 57, 60, 64, 67),
    "F": (41, 48, 53, 57, 60, 64),
    "G": (43, 50, 55, 59, 62, 65),
    "Em": (40, 47, 55, 59, 62, 64),
    "Dm": (50, 57, 62, 65, 69, 72),
    "C/E": (40, 55, 60, 64, 67, 72),
    "G/B": (47, 55, 62, 65, 67, 71),
}

# The four-bar preview melody returns in the morning, daytime and evening cues.
PHRASES = {
    "preview": (
        ("C", (72, 76, 79, 76, 74)), ("Am", (72, 76, 81, 79, 76)),
        ("F", (72, 77, 76, 72, 69)), ("G", (71, 74, 77, 79, 74)),
    ),
    "garden": (
        ("F", (69, 72, 76, 77, 76)), ("C/E", (76, 74, 72, None, 67)),
        ("Dm", (69, 72, 74, 77, 76)), ("G", (74, 71, 67, 69, 71)),
    ),
    "market": (
        ("C", (76, 74, 72, 67, 72)), ("G/B", (74, 77, 79, 77, 74)),
        ("Am", (76, 79, 81, None, 76)), ("F", (77, 76, 72, 69, 72)),
    ),
    "picnic": (
        ("F", (77, 81, 79, 76, 72)), ("C", (76, 79, 76, 74, 72)),
        ("Dm", (74, 77, 81, 77, 76)), ("G", (74, 71, 74, None, 67)),
    ),
    "evening": (
        ("Am", (69, None, 72, 76, 74)), ("Em", (71, None, 67, 64, None)),
        ("F", (69, 72, 76, None, 77)), ("G", (74, None, 71, 67, None)),
    ),
    "moon": (
        ("Am", (76, None, 72, None, 69)), ("F", (72, None, 69, None, 65)),
        ("C/E", (67, 72, 76, None, None)), ("G", (74, None, 71, None, 67)),
    ),
    "lullaby": (
        ("C", (72, None, 76, 74, None)), ("Em", (71, None, 67, None, None)),
        ("F", (69, None, 72, 76, None)), ("Dm", (74, 72, 69, None, None)),
    ),
}

ARPEGGIOS = {
    "open": ((0, 2), (1, 3), (2, 4), (3.5, 3)),
    "skip": ((0, 2), (.5, 3), (1.25, 4), (2, 3), (2.75, 2), (3.5, 4)),
    "swing": ((0, 3), (.66, 2), (1.66, 4), (2.66, 3), (3.33, 5)),
    "sparse": ((0, 2), (1.5, 4), (3, 3)),
}

# Attack in seconds, decay per second, release in seconds, and pitched partials.
VOICES = {
    "felt": (.009, 1.9, .22, ((1, 1, 0), (2.005, .29, 4), (3.015, .065, 7))),
    "bell": (.006, 3.25, .22, ((1, 1, 0), (2.005, .29, 4), (4.06, .11, 7))),
    "nylon": (.004, 2.8, .16, ((1, 1, 0), (2, .38, 3), (3, .17, 5), (5, .07, 9))),
    "mallet": (.004, 3.9, .18, ((1, 1, 0), (3.98, .19, 11), (8.92, .05, 21))),
    "celeste": (.023, 1.65, .32, ((1, 1, 0), (2, .14, 3), (3.01, .07, 4))),
    "bass": (.024, 1.25, .26, ((1, 1, 0), (2, .27, 2), (3, .09, 4))),
    "air": (.30, .33, .50, ((1, .68, 0), (1.003, .32, 0), (2, .13, .2))),
    "wood": (.003, 26, .05, ((1, 1, 0), (1.6, .34, 18), (3.1, .29, 24))),
}


@dataclass(frozen=True)
class Cue:
    name: str
    bpm: int
    lead: str
    keys: str
    arpeggio: str
    phrases: tuple[str, ...]
    timing: tuple[float, ...]
    air: float = 0.0
    taps: float = 0.0
    octave: int = 0


GENTLE = (.5, 1.5, 2.5, 3.2, 3.62)
PLAYFUL = (.5, 1.5, 2.0, 3.0, 3.5)
NIGHT = (0, .85, 1.75, 2.65, 3.38)
CUES = (
    Cue("first-light", 92, "felt", "felt", "open", ("preview", "garden", "preview"), GENTLE, air=.008),
    Cue("morning-market", 98, "mallet", "nylon", "swing", ("market", "garden", "market"),
        (.33, 1.33, 2, 2.66, 3.66), taps=.018),
    Cue("blossom-crossing", 108, "bell", "felt", "skip", ("preview", "picnic", "market"), PLAYFUL, taps=.021),
    Cue("pondside-picnic", 102, "nylon", "mallet", "swing", ("picnic", "market", "picnic"),
        (.66, 1.66, 2.33, 3, 3.66), taps=.025),
    Cue("lantern-walk", 88, "felt", "felt", "open", ("preview", "evening", "garden"), GENTLE, air=.015),
    Cue("last-bus-home", 78, "nylon", "celeste", "sparse", ("evening", "garden", "evening"),
        (.3, 1.15, 2.1, 2.85, 3.4), air=.012),
    Cue("under-the-moon", 68, "celeste", "felt", "sparse", ("moon", "lullaby", "moon"), NIGHT, air=.016),
    Cue("willow-lullaby", 72, "bell", "nylon", "sparse", ("lullaby", "moon", "evening"), NIGHT, air=.021, octave=-12),
)


@lru_cache(maxsize=240)
def sound(voice: str, pitch: int, samples: int) -> array:
    attack, decay, release, partials = VOICES[voice]
    radians = tau * 440 * 2 ** ((pitch - 69) / 12) / RATE
    sustain = []
    for i in range(samples):
        t = i / RATE
        tail = min(1.0, (samples - 1 - i) / (RATE * release))
        envelope = (1 - exp(-t / attack)) * exp(-t * decay) * tail * tail
        body = sum(gain * exp(-t * damping) * sin(i * radians * harmonic) for harmonic, gain, damping in partials)
        sustain.append(body * envelope)
    return array("f", sustain)


def write_mix(cue: Cue, path: Path) -> None:
    beat = 60 / cue.bpm
    bars_per_section = 8
    samples = round(len(cue.phrases) * bars_per_section * 4 * beat * RATE)
    left = array("f", [0.0]) * samples
    right = array("f", [0.0]) * samples
    rng = Random(cue.name)

    def note(at: float, pitch: int, beats: float, gain: float, pan: float, voice: str) -> None:
        start = round(at * beat * RATE)
        tone = sound(voice, pitch, round(beats * beat * RATE))
        gain_l = sqrt(1 - pan) * gain
        gain_r = sqrt(pan) * gain
        for i in range(min(len(tone), samples - start)):
            value = tone[i]
            left[start + i] += value * gain_l
            right[start + i] += value * gain_r

    for section, name in enumerate(cue.phrases):
        phrase = PHRASES[name]
        for bar in range(bars_per_section):
            chord_name, melody = phrase[bar % len(phrase)]
            chord = CHORDS[chord_name]
            start = (section * bars_per_section + bar) * 4
            answer = bar >= len(phrase)
            note(start, chord[0], 3.85, .080, .46, "bass")
            if cue.arpeggio != "sparse":
                note(start + 2, chord[1], 2.2, .035, .42, "bass")
            if cue.air:
                note(start, chord[3], 4.5, cue.air, .15, "air")
                note(start + .12, chord[4], 4.4, cue.air, .83, "air")
            for at, tone in ARPEGGIOS[cue.arpeggio]:
                if answer and tone == 4:
                    tone = 5
                note(start + at + rng.uniform(.002, .022), chord[tone], 2.65, .042, .29, cue.keys)
            for index, (at, pitch) in enumerate(zip(cue.timing, melody)):
                if pitch is not None:
                    gain = .070 * (1 - .04 * index) * rng.uniform(.92, 1.05)
                    note(start + at + .025, pitch + cue.octave, 3.1 if cue.timing == NIGHT else 2.4, gain, .65, cue.lead)
            if answer and bar % 2 == 1:
                note(start + 2.75, chord[4] + 12, 1.9, .024, .34, "celeste")
            if cue.taps and (section != 1 or bar >= 4):
                for at, pitch, weight in ((1, 52, .80), (2.54, 59, .45), (3, 55, 1.0)):
                    note(start + at, pitch, .26, cue.taps * weight, .54, "wood")

    # Room reflections and short edge fades keep cues clean when crossfading.
    pcm = array("h")
    delay_l, delay_r = round(RATE * .17), round(RATE * .23)
    for i in range(samples):
        edge = min(1.0, i / (RATE * .035), (samples - 1 - i) / (RATE * .18))
        echo_l = .20 * right[i - delay_l] if i >= delay_l else 0.0
        echo_r = .16 * left[i - delay_r] if i >= delay_r else 0.0
        for channel in (left[i] + echo_l, right[i] + echo_r):
            pcm.append(round(max(-1.0, min(1.0, channel * 2.6 * edge)) * 32767))
    with wave.open(str(path), "wb") as output:
        output.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(pcm.tobytes())


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory() as temp:
        mix = Path(temp) / "mix.wav"
        for cue in CUES:
            print(f"Rendering {cue.name}", flush=True)
            write_mix(cue, mix)
            run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", "-i", str(mix), "-c:a", "libvorbis",
                 "-q:a", "4", str(OUTPUT / f"{cue.name}.ogg")], check=True)


if __name__ == "__main__":
    main()
