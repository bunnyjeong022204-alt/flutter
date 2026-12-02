"""연결음을 assets/sounds/connect.wav 로 만든다. 실행: py tool/make_connect_sound.py

backend/web/index.html 의 playConnection() 과 같은 소리:
420·520·640Hz 사인파를 0.13초 간격으로, 음량 0.0001 → 0.035(25ms) → 0.0001(120ms).
"""
import math
import struct
import wave
from pathlib import Path

RATE = 44100
FREQS = (420, 520, 640)
GAP, ATTACK, DECAY_END, STOP = 0.13, 0.025, 0.12, 0.14
LOW, PEAK = 0.0001, 0.035


def gain(t):
    if t < ATTACK:
        return LOW * (PEAK / LOW) ** (t / ATTACK)
    if t < DECAY_END:
        return PEAK * (LOW / PEAK) ** ((t - ATTACK) / (DECAY_END - ATTACK))
    return LOW


samples = [0.0] * round(RATE * (GAP * (len(FREQS) - 1) + STOP))
for i, freq in enumerate(FREQS):
    start = round(RATE * GAP * i)
    for n in range(round(RATE * STOP)):
        if start + n < len(samples):
            t = n / RATE
            samples[start + n] += gain(t) * math.sin(2 * math.pi * freq * t)

out = Path(__file__).resolve().parent.parent / "assets" / "sounds" / "connect.wav"
out.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(out), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", round(s * 32767)) for s in samples))
print(out, len(samples), "samples")
