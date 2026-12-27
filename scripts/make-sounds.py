#!/usr/bin/env python3
"""Draws the app's sounds into ios/App/Sounds. Run it after changing a tune: python3 scripts/make-sounds.py

All of them use one struck, bell-like voice, so they are recognisably the app's. Those that call the user back
are long, loud and each has its own rhythm, to be told apart over a gym's music; the rest are short and quiet.
"""
import math
import wave
from array import array
from pathlib import Path

RATE = 44100
D5, A5, D6, FS6, A6, D7 = 587.33, 880.0, 1174.66, 1479.98, 1760.0, 2349.32


def note(frequency, length):
    """A struck bar: the tone, its octave for body and an inharmonic ring that dies first."""
    partials = ((1.0, 1.0, 1.0), (2.0, 0.35, 0.6), (2.76, 0.3, 0.25))
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        attack = min(1.0, t / 0.004)
        release = min(1.0, (length - t) / 0.02)
        value = sum(level * math.sin(2 * math.pi * frequency * ratio * t) * math.exp(-t / (length * 0.45 * ring))
                    for ratio, level, ring in partials)
        out.append(value * attack * release)
    return out


def tune(notes, peak, drive=0.0):
    """Notes as (start in seconds, frequency, length). `drive` presses the wave flatter, which sounds louder."""
    samples = [0.0] * int(max(start + length for start, _, length in notes) * RATE)
    for start, frequency, length in notes:
        offset = int(start * RATE)
        for i, value in enumerate(note(frequency, length)):
            samples[offset + i] += value
    highest = max(map(abs, samples))
    samples = [value / highest for value in samples]
    if drive:
        samples = [math.tanh(drive * value) / math.tanh(drive) for value in samples]
    return array("h", (int(value * peak * 32767) for value in samples))


def call(start):
    """The end of a rest: two quick knocks and a long rise."""
    return [(start, A5, 0.14), (start + 0.13, A5, 0.14), (start + 0.26, D6, 0.16), (start + 0.42, A6, 0.55)]


SOUNDS = {
    "timer-done": tune(call(0) + call(1.15), 0.97, drive=2.2),
    # Two notes rocking: turn over.
    "switch-sides": tune([(0, A6, 0.16), (0.17, D6, 0.16), (0.34, A6, 0.16), (0.51, D6, 0.35)], 0.95, drive=2.0),
    # Falling and settling: let go.
    "hold-done": tune([(0, D7, 0.18), (0.18, A6, 0.18), (0.36, D6, 0.8)], 0.95, drive=2.0),
    "countdown-tick": tune([(0, D6, 0.12)], 0.45),
    "set-logged": tune([(0, A5, 0.1), (0.08, D6, 0.22)], 0.4),
    "exercise-done": tune([(0, D6, 0.14), (0.1, FS6, 0.14), (0.2, A6, 0.35)], 0.5),
    "workout-start": tune([(0, D5, 0.2), (0.16, A5, 0.2), (0.32, D6, 0.4)], 0.5),
    "workout-done": tune([(0, D5, 0.2), (0.14, A5, 0.2), (0.28, D6, 0.2), (0.42, FS6, 0.2), (0.56, A6, 0.2),
                          (0.78, D7, 0.8), (0.78, A6, 0.8), (0.78, FS6, 0.8)], 0.6),
}

if __name__ == "__main__":
    folder = Path(__file__).resolve().parent.parent / "ios/App/Sounds"
    for name, samples in SOUNDS.items():
        with wave.open(str(folder / f"{name}.wav"), "wb") as file:
            file.setparams((1, 2, RATE, len(samples), "NONE", "not compressed"))
            file.writeframes(samples.tobytes())
        print(f"{name}: {len(samples) / RATE:.2f} s")
