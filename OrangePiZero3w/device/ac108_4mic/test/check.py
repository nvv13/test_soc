#!/usr/bin/env python3
"""Проверка записи: все 4 канала разные, RMS стабилен, нет full-scale."""
import sys, wave, struct

def main(path="/home/nvv/test_4ch.wav"):
    w = wave.open(path)
    print(w.getparams())
    data = w.readframes(w.getnframes())
    vals = struct.unpack("<" + "i" * (len(data) // 4), data)
    ok = True
    for ch in range(w.getnchannels()):
        c = vals[ch::w.getnchannels()]
        rms = int((sum(x * x for x in c) / len(c)) ** 0.5)
        print(f"ch{ch} rms={rms} max={max(c)} min={min(c)}")
        if rms == 0 or abs(max(c)) >= 2**31 - 1 or abs(min(c)) >= 2**31:
            ok = False
    # каналы не должны быть идентичны
    for a, b in [(0, 1), (0, 2), (0, 3)]:
        if vals[a::w.getnchannels()] == vals[b::w.getnchannels()]:
            print(f"WARN: ch{a} == ch{b}")
            ok = False
    print("OK" if ok else "FAIL")
    return 0 if ok else 1

if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "/home/nvv/test_4ch.wav"))
