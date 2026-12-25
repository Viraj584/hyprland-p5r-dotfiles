#!/usr/bin/env python3
"""Synthesize crisp Persona 5 Royal-inspired micro UI SFX (WAV) for pw-play."""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path("/home/chivda/.local/share/p5r-phantom/assets/sfx")
OUT.mkdir(parents=True, exist_ok=True)
SR = 44100


def write_wav(name: str, samples: list[float]) -> None:
    path = OUT / name
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        peak = max((abs(s) for s in samples), default=1.0)
        scale = min(1.0, 0.85 / peak) if peak > 0 else 1.0
        frames = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * scale * 32767)))
            frames += struct.pack("<h", v)
        wf.writeframes(frames)


def gen_snap():
    """Crisp Persona menu tick/snap (55ms)."""
    n = int(SR * 0.055)
    out = []
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 85.0)
        freq = 1480.0 - 820.0 * (t / 0.055)
        sig = math.sin(2 * math.pi * freq * t) * 0.65
        sig += math.sin(2 * math.pi * (freq * 2.02) * t) * 0.25
        sig += (random.uniform(-1, 1) * math.exp(-t * 240.0)) * 0.35
        out.append(sig * env * 0.55)
    write_wav("snap.wav", out)


def gen_slash():
    """Whip-slash transition for Calendar / Power / Cut-In (190ms)."""
    n = int(SR * 0.19)
    out = []
    rng = random.Random(42)
    lp = 0.0
    for i in range(n):
        t = i / SR
        u = t / 0.19
        env = math.sin(math.pi * min(1.0, u * 1.15)) * math.exp(-u * 2.2)
        # Pitch sweep + filtered comic whoosh
        freq = 920.0 * ((1.0 - u) ** 1.4) + 170.0
        tone = math.sin(2 * math.pi * freq * t) * 0.45
        tone += math.sin(2 * math.pi * (freq * 1.5) * t) * 0.18
        noise = rng.uniform(-1, 1)
        alpha = 0.08 + 0.32 * (1.0 - u)
        lp = lp + alpha * (noise - lp)
        hi = noise - lp
        out.append((tone + hi * 0.55) * env * 0.6)
    write_wav("slash.wav", out)


def gen_flip():
    """Snappy two-tone rising whip for Bar orientation flip (140ms)."""
    n = int(SR * 0.14)
    out = []
    for i in range(n):
        t = i / SR
        if t < 0.06:
            env = math.exp(-t * 48.0)
            sig = math.sin(2 * math.pi * (520.0 + t * 4800.0) * t) * env
        else:
            dt = t - 0.06
            env = math.exp(-dt * 36.0)
            sig = (math.sin(2 * math.pi * 1046.5 * dt) * 0.65
                   + math.sin(2 * math.pi * 1568.0 * dt) * 0.35) * env
        out.append(sig * 0.55)
    write_wav("flip.wav", out)


def gen_showtime():
    """Dramatic P5R acid-jazz brass/chord stab for Showtime Power overlay (260ms)."""
    n = int(SR * 0.26)
    out = []
    # Acid-jazz minor9 chord hit (A3, C4, E4, G4, B4)
    freqs = [220.0, 261.63, 329.63, 392.0, 493.88]
    for i in range(n):
        t = i / SR
        attack = min(1.0, t / 0.008)
        env = attack * math.exp(-t * 11.5)
        sig = 0.0
        for idx, f in enumerate(freqs):
            w = 0.32 if idx < 2 else 0.18
            # Slight brassy saw-ish harmonics
            sig += w * (math.sin(2 * math.pi * f * t) + 0.35 * math.sin(4 * math.pi * f * t))
        out.append(sig * env * 0.5)
    write_wav("showtime.wav", out)


def gen_close():
    """Reverse crisp swoosh for dismissing overlays (110ms)."""
    n = int(SR * 0.11)
    out = []
    for i in range(n):
        t = i / SR
        u = t / 0.11
        env = math.exp(-u * 4.2)
        freq = 780.0 - 480.0 * u
        sig = math.sin(2 * math.pi * freq * t) * 0.55 + math.sin(2 * math.pi * (freq * 0.5) * t) * 0.35
        out.append(sig * env * 0.5)
    write_wav("close.wav", out)


if __name__ == "__main__":
    gen_snap()
    gen_slash()
    gen_flip()
    gen_showtime()
    gen_close()
    print("Generated P5R SFX pack in", OUT)
