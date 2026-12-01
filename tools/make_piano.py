"""Synthesize soft piano-like notes C4..B5 (MIDI 60-83) into assets/audio/piano/n<midi>.ogg.

Additive synthesis with slight string inharmonicity, per-partial decay and a short hammer
transient. Needs ffmpeg on PATH for the OGG encode.

    python tools/make_piano.py
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "piano")
SR = 44100
DUR = 1.7
rng = np.random.default_rng(7)


def note(midi):
    f0 = 440.0 * 2 ** ((midi - 69) / 12)
    t = np.arange(int(DUR * SR)) / SR
    y = np.zeros_like(t)
    B = 0.0004
    for k in range(1, 10):
        fk = k * f0 * np.sqrt(1 + B * k * k)
        if fk > SR / 2.2:
            break
        amp = 1 / k ** 1.4
        decay = 1.6 + 0.55 * k + (midi - 60) * 0.03
        y += amp * np.sin(2 * np.pi * fk * t + rng.uniform(0, 0.4)) * np.exp(-t * decay)
    # Hammer: a few ms of soft noise.
    n = int(0.012 * SR)
    hammer = rng.standard_normal(n) * np.linspace(1, 0, n) ** 2 * 0.08
    y[:n] += np.convolve(hammer, np.ones(6) / 6, mode="same")
    attack = np.minimum(1, t / 0.004)
    release = np.clip((DUR - t) / 0.25, 0, 1)
    y *= attack * release
    return y / np.abs(y).max() * 0.7


def main():
    os.makedirs(OUT, exist_ok=True)
    for m in range(60, 84):
        pcm = (note(m) * 32767).astype(np.int16)
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
            path = tmp.name
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, f"n{m}.ogg")],
            check=True,
        )
        os.remove(path)
    print("wrote", len(os.listdir(OUT)), "notes")


if __name__ == "__main__":
    main()
