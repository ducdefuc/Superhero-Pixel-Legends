"""Authentic 8-bit NES / Game Boy / SFXR chiptune DSP synthesis engine.

Generates crisp, punchy retro video-game sound effects using phase-accurate
pulse waves, 4-bit quantized triangle waves, stepped 15-bit/7-bit LFSR noise,
frame-quantized pitch sweeps, micro-arpeggios, and retro slapback echo.
Uses only Python stdlib + numpy (48 kHz mono float32).
"""

from __future__ import annotations

import math
import re
import struct
import wave
from pathlib import Path
from typing import Sequence

import numpy as np

SR = 48000

_NOTE_SEMITONES = {
    "C": 0,
    "D": 2,
    "E": 4,
    "F": 5,
    "G": 7,
    "A": 9,
    "B": 11,
}
_NOTE_RE = re.compile(r"^([A-Ga-g])([#b]?)(-?\d)$")


def note(name: str) -> float:
    """Convert scientific pitch notation (e.g. 'C5', 'F#4', 'Bb5') to Hz."""
    m = _NOTE_RE.match(name.strip())
    if not m:
        raise ValueError(f"Invalid note name: {name!r}")
    letter, accidental, octave_str = m.groups()
    semi = _NOTE_SEMITONES[letter.upper()]
    if accidental == "#":
        semi += 1
    elif accidental == "b":
        semi -= 1
    midi = (int(octave_str) + 1) * 12 + semi
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def samples(dur: float) -> int:
    return max(1, int(round(dur * SR)))


def time_axis(dur: float) -> np.ndarray:
    return np.arange(samples(dur), dtype=np.float64) / SR


def freq_sweep(
    dur: float,
    f0: float,
    f1: float,
    curve: str = "exp",
    frame_hz: float | None = None,
    vibrato_hz: float = 0.0,
    vibrato_depth: float = 0.0,
) -> np.ndarray:
    """Generate a frequency trajectory array in Hz.

    curve: 'exp' (musical log glide), 'linear', 'quad_in', 'quad_out'.
    frame_hz: optional retro tick rate (e.g. 60 or 120 Hz) for stepped 8-bit glides.
    vibrato_depth: fractional depth (e.g. 0.04 = +/-4%).
    """
    n = samples(dur)
    u = np.linspace(0.0, 1.0, n, endpoint=False, dtype=np.float64)
    if frame_hz is not None and frame_hz > 0:
        steps = max(1, int(round(dur * frame_hz)))
        u = np.floor(u * steps) / max(1, steps)

    if curve == "exp":
        f0_safe = max(10.0, f0)
        f1_safe = max(10.0, f1)
        freq = f0_safe * ((f1_safe / f0_safe) ** u)
    elif curve == "linear":
        freq = f0 + (f1 - f0) * u
    elif curve == "quad_in":
        freq = f0 + (f1 - f0) * (u * u)
    elif curve == "quad_out":
        inv = 1.0 - u
        freq = f0 + (f1 - f0) * (1.0 - inv * inv)
    else:
        raise ValueError(f"Unknown curve: {curve}")

    if vibrato_hz > 0.0 and vibrato_depth > 0.0:
        t = np.arange(n, dtype=np.float64) / SR
        freq = freq * (1.0 + vibrato_depth * np.sin(2.0 * math.pi * vibrato_hz * t))
    return np.maximum(15.0, freq)


def freq_piecewise(dur: float, points: Sequence[tuple[float, float]], exp: bool = True) -> np.ndarray:
    """Piecewise frequency envelope from normalized (t_frac, hz) knots."""
    n = samples(dur)
    u = np.linspace(0.0, 1.0, n, endpoint=False, dtype=np.float64)
    xs = np.array([p[0] for p in points], dtype=np.float64)
    ys = np.array([max(15.0, p[1]) for p in points], dtype=np.float64)
    if exp:
        return np.exp(np.interp(u, xs, np.log(ys)))
    return np.interp(u, xs, ys)


def _to_freq_array(freq: float | np.ndarray, n: int) -> np.ndarray:
    if isinstance(freq, np.ndarray):
        return freq
    return np.full(n, float(freq), dtype=np.float64)


def pulse(
    dur: float,
    freq: float | np.ndarray,
    duty: float | np.ndarray = 0.25,
    amp: float = 1.0,
) -> np.ndarray:
    """NES / Game Boy pulse wave with arbitrary or swept duty cycle."""
    n = samples(dur)
    f = _to_freq_array(freq, n)
    phase = np.cumsum(f / SR) % 1.0
    if isinstance(duty, np.ndarray):
        d = np.clip(duty, 0.05, 0.95)
    else:
        d = max(0.05, min(0.95, float(duty)))
    # DC-compensated pulse so narrow duty cycles (12.5%) don't lose punch or shift DC
    out = np.where(phase < d, 1.0 - d, -d) * (2.0 * amp)
    # Normalize peak to amp
    peak = max(1e-6, float(np.max(np.abs(out))))
    return (out / peak) * amp


def triangle(
    dur: float,
    freq: float | np.ndarray,
    amp: float = 1.0,
    quantize_bits: int = 4,
) -> np.ndarray:
    """NES 2A03 4-bit quantized staircase triangle wave (warm retro sub/bass)."""
    n = samples(dur)
    f = _to_freq_array(freq, n)
    phase = np.cumsum(f / SR) % 1.0
    tri = 4.0 * np.abs(phase - 0.5) - 1.0
    if quantize_bits > 0:
        levels = float((1 << quantize_bits) - 1)
        tri = np.round((tri + 1.0) * 0.5 * levels) / levels * 2.0 - 1.0
    return tri * amp


def saw(dur: float, freq: float | np.ndarray, amp: float = 1.0, quantize_bits: int = 5) -> np.ndarray:
    """Stepped retro sawtooth wave (great for brassy alerts, lasers, roars)."""
    n = samples(dur)
    f = _to_freq_array(freq, n)
    phase = np.cumsum(f / SR) % 1.0
    out = 2.0 * phase - 1.0
    if quantize_bits > 0:
        levels = float((1 << quantize_bits) - 1)
        out = np.round((out + 1.0) * 0.5 * levels) / levels * 2.0 - 1.0
    return out * amp


def sine(dur: float, freq: float | np.ndarray, amp: float = 1.0) -> np.ndarray:
    """Clean sine wave for sub-punch or crystalline bell harmonics."""
    n = samples(dur)
    f = _to_freq_array(freq, n)
    phase = np.cumsum(f / SR)
    return np.sin(2.0 * math.pi * phase) * amp


def _lfsr_sequence(length: int, short_mode: bool, seed: int = 1) -> np.ndarray:
    """Generate authentic NES 2A03 15-bit LFSR bits (long or 7-bit metallic short mode)."""
    reg = (seed & 0x7FFF) or 1
    tap = 6 if short_mode else 1
    bits = np.empty(length, dtype=np.float64)
    for i in range(length):
        bits[i] = 1.0 if (reg & 1) else -1.0
        fb = (reg ^ (reg >> tap)) & 1
        reg = (reg >> 1) | (fb << 14)
    return bits


_LFSR_LONG_CACHE = _lfsr_sequence(32767, short_mode=False, seed=0x4ACE)
_LFSR_SHORT_CACHE = _lfsr_sequence(512, short_mode=True, seed=0x1337)


def lfsr_noise(
    dur: float,
    rate_hz: float | np.ndarray = 12000.0,
    short_mode: bool = False,
    amp: float = 1.0,
    seed_offset: int = 0,
) -> np.ndarray:
    """Stepped NES LFSR noise with fixed or swept clock rate.

    short_mode=False: classic 15-bit crunchy retro white noise (hits, explosions, wind).
    short_mode=True: metallic tonal 7-bit noise (shields, zaps, lasers, robots).
    """
    n = samples(dur)
    rates = _to_freq_array(rate_hz, n)
    # Accumulate clock ticks and index into precomputed authentic LFSR ring
    ticks = np.floor(np.cumsum(np.maximum(60.0, rates) / SR)).astype(np.int64) + int(seed_offset)
    table = _LFSR_SHORT_CACHE if short_mode else _LFSR_LONG_CACHE
    return table[ticks % len(table)] * amp


def env_ad(
    dur: float,
    attack: float = 0.002,
    decay_pow: float = 1.8,
) -> np.ndarray:
    """Fast arcade attack-decay envelope."""
    n = samples(dur)
    t = np.arange(n, dtype=np.float64) / SR
    a_n = max(1, int(round(attack * SR)))
    env = np.ones(n, dtype=np.float64)
    if a_n < n:
        env[:a_n] = np.linspace(0.0, 1.0, a_n, endpoint=False)
        rem = n - a_n
        decay = np.linspace(1.0, 0.0, rem, endpoint=True) ** decay_pow
        env[a_n:] = decay
    else:
        env = np.linspace(0.0, 1.0, n)
    return env


def env_adsr(
    dur: float,
    attack: float = 0.003,
    decay: float = 0.04,
    sustain: float = 0.65,
    release: float = 0.04,
) -> np.ndarray:
    """Crisp ADSR envelope fitting inside `dur`."""
    n = samples(dur)
    a_n = min(n, max(1, int(round(attack * SR))))
    r_n = min(n - a_n, max(1, int(round(release * SR))))
    d_n = min(max(0, n - a_n - r_n), int(round(decay * SR)))
    s_n = max(0, n - a_n - d_n - r_n)

    parts = [np.linspace(0.0, 1.0, a_n, endpoint=False)]
    if d_n > 0:
        parts.append(np.linspace(1.0, sustain, d_n, endpoint=False))
    if s_n > 0:
        parts.append(np.full(s_n, sustain, dtype=np.float64))
    if r_n > 0:
        start_val = sustain if (d_n > 0 or s_n > 0) else 1.0
        parts.append(np.linspace(start_val, 0.0, r_n, endpoint=True))
    return np.concatenate(parts)[:n]


def env_exp(dur: float, attack: float = 0.001, tau: float | None = None) -> np.ndarray:
    """Exponential percussive decay envelope."""
    n = samples(dur)
    t = np.arange(n, dtype=np.float64) / SR
    if tau is None:
        tau = max(0.008, dur * 0.28)
    env = np.exp(-t / tau)
    a_n = min(n, max(1, int(round(attack * SR))))
    env[:a_n] *= np.linspace(0.0, 1.0, a_n, endpoint=False)
    # Smooth zero tail on final 3ms
    tail = min(n, int(0.003 * SR))
    if tail > 1:
        env[-tail:] *= np.linspace(1.0, 0.0, tail)
    return env


def arp(
    notes: Sequence[str | float],
    step_dur: float,
    duty: float = 0.25,
    amp: float = 1.0,
    note_decay: float = 1.2,
    wave_type: str = "pulse",
    vibrato_hz: float = 0.0,
    vibrato_depth: float = 0.0,
    last_hold: float | None = None,
) -> np.ndarray:
    """Play a sequence of musical notes as a crisp 8-bit arpeggio / jingle."""
    chunks: list[np.ndarray] = []
    for idx, n_val in enumerate(notes):
        d = last_hold if (idx == len(notes) - 1 and last_hold is not None) else step_dur
        if n_val is None or (isinstance(n_val, (int, float)) and n_val <= 0):
            chunks.append(np.zeros(samples(d), dtype=np.float64))
            continue
        hz = note(n_val) if isinstance(n_val, str) else float(n_val)
        f = freq_sweep(d, hz, hz, vibrato_hz=vibrato_hz, vibrato_depth=vibrato_depth)
        if wave_type == "pulse":
            sig = pulse(d, f, duty=duty, amp=amp)
        elif wave_type == "triangle":
            sig = triangle(d, f, amp=amp)
        elif wave_type == "saw":
            sig = saw(d, f, amp=amp)
        else:
            sig = sine(d, f, amp=amp)
        env = env_ad(d, attack=0.002, decay_pow=note_decay)
        chunks.append(sig * env)
    return np.concatenate(chunks) if chunks else np.zeros(1, dtype=np.float64)


def chord(
    notes: Sequence[str | float],
    dur: float,
    duty: float = 0.25,
    amp: float = 1.0,
    arp_hz: float = 30.0,
    mode: str = "layered",
) -> np.ndarray:
    """Render an 8-bit chord either layered (multi-channel) or fast-arpeggiated (NES 1-channel)."""
    hz_list = [note(v) if isinstance(v, str) else float(v) for v in notes]
    n = samples(dur)
    if mode == "arp":
        t = np.arange(n, dtype=np.float64) / SR
        idx = (np.floor(t * arp_hz).astype(np.int64)) % len(hz_list)
        freq = np.array(hz_list, dtype=np.float64)[idx]
        return pulse(dur, freq, duty=duty, amp=amp)
    acc = np.zeros(n, dtype=np.float64)
    for i, hz in enumerate(hz_list):
        if i == 0 and hz < 260:
            acc += triangle(dur, hz, amp=1.0)
        else:
            acc += pulse(dur, hz, duty=duty if i % 2 == 0 else 0.5, amp=0.75)
    return (acc / max(1.0, len(hz_list) * 0.65)) * amp


def mix(*layers: tuple[np.ndarray, float] | np.ndarray) -> np.ndarray:
    """Mix signals at sample-accurate offsets.

    Each item is either a signal array (offset 0.0) or (signal, offset_seconds).
    """
    parsed: list[tuple[np.ndarray, int]] = []
    total = 1
    for item in layers:
        if isinstance(item, tuple):
            sig, offset_s = item
            off = max(0, int(round(offset_s * SR)))
        else:
            sig = item
            off = 0
        arr = np.asarray(sig, dtype=np.float64)
        parsed.append((arr, off))
        total = max(total, off + len(arr))

    out = np.zeros(total, dtype=np.float64)
    for arr, off in parsed:
        out[off : off + len(arr)] += arr
    return out


def fft_filter(sig: np.ndarray, low_hz: float | None = None, high_hz: float | None = None, slope: float = 2.0) -> np.ndarray:
    """Smooth zero-phase Butterworth-style frequency shaping via numpy rFFT."""
    n = len(sig)
    if n < 8:
        return sig
    pad = 1 << int(math.ceil(math.log2(n + 256)))
    spec = np.fft.rfft(sig, n=pad)
    freqs = np.fft.rfftfreq(pad, d=1.0 / SR)
    gain = np.ones_like(freqs)
    if low_hz is not None and low_hz > 0:
        ratio = np.maximum(1e-6, freqs) / low_hz
        gain *= 1.0 / np.sqrt(1.0 + (1.0 / ratio) ** (2.0 * slope))
        gain[0] = 0.0
    if high_hz is not None and high_hz > 0:
        ratio = freqs / high_hz
        gain *= 1.0 / np.sqrt(1.0 + ratio ** (2.0 * slope))
    return np.fft.irfft(spec * gain, n=pad)[:n]


def retro_echo(
    sig: np.ndarray,
    delay_ms: float = 65.0,
    decay: float = 0.36,
    taps: int = 3,
    pitch_step: float = 1.0,
) -> np.ndarray:
    """Authentic chiptune slapback echo (adds arcade space without muddy reverb)."""
    del_n = max(1, int(round(delay_ms * 0.001 * SR)))
    out = np.zeros(len(sig) + del_n * taps, dtype=np.float64)
    out[: len(sig)] += sig
    g = decay
    cur = sig
    for k in range(1, taps + 1):
        if pitch_step != 1.0:
            idx = np.arange(len(cur), dtype=np.float64) * pitch_step
            idx = idx[idx < len(cur) - 1]
            cur = np.interp(idx, np.arange(len(cur)), cur)
        off = del_n * k
        end = min(len(out), off + len(cur))
        out[off:end] += cur[: end - off] * g
        g *= decay
    return out


def bitcrush(sig: np.ndarray, bits: int = 6, rate_div: int = 1) -> np.ndarray:
    """Apply retro DAC quantization and optional sample-rate hold."""
    out = sig.copy()
    if rate_div > 1:
        idx = (np.arange(len(out)) // rate_div) * rate_div
        out = out[idx]
    if bits > 0:
        levels = float((1 << (bits - 1)) - 1)
        out = np.round(np.clip(out, -1.0, 1.0) * levels) / levels
    return out


def retro_punch(dur: float = 0.09, f0: float = 280.0, f1: float = 48.0, noise_amt: float = 0.65, noise_rate: float = 8000.0) -> np.ndarray:
    """Reusable NES-style impact transient (fast pitch-drop triangle + stepped LFSR crunch)."""
    body = triangle(dur, freq_sweep(dur, f0, f1, "exp"), amp=0.9) * env_exp(dur, 0.001, dur * 0.32)
    snap = pulse(min(dur, 0.035), freq_sweep(min(dur, 0.035), f0 * 1.4, f1 * 1.2, "exp"), duty=0.25, amp=0.45) * env_exp(min(dur, 0.035), 0.001, 0.01)
    crunch = lfsr_noise(dur, freq_sweep(dur, noise_rate, noise_rate * 0.25, "exp"), short_mode=False, amp=noise_amt) * env_exp(dur, 0.001, dur * 0.28)
    return mix(body, snap, crunch)


def master(sig: np.ndarray, target_peak: float = 0.84, hpf_hz: float = 45.0, lpf_hz: float = 14500.0) -> np.ndarray:
    """Clean final master: DC removal, gentle retro bandwidth trim, soft clip, click-free edges."""
    arr = np.asarray(sig, dtype=np.float64)
    if len(arr) == 0:
        return np.zeros(1, dtype=np.float32)

    # Trim trailing near-silence past -62 dBFS (keeping at least 20ms)
    peak_raw = float(np.max(np.abs(arr)))
    if peak_raw > 1e-6:
        thresh = peak_raw * 0.0008
        active = np.where(np.abs(arr) > thresh)[0]
        if len(active) > 0:
            end = min(len(arr), int(active[-1]) + int(0.012 * SR))
            arr = arr[: max(int(0.02 * SR), end)]

    arr = arr - np.mean(arr)
    arr = fft_filter(arr, low_hz=hpf_hz, high_hz=lpf_hz, slope=2.0)

    # Gentle warm soft-clip before peak normalization
    peak = float(np.max(np.abs(arr)))
    if peak > 1e-6:
        arr = arr / peak
        arr = np.tanh(arr * 1.22) / math.tanh(1.22)
        arr *= target_peak

    # Click-free micro fades
    fi = min(len(arr), int(0.0015 * SR))
    fo = min(len(arr), int(0.006 * SR))
    if fi > 1:
        arr[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 1:
        arr[-fo:] *= np.linspace(1.0, 0.0, fo)

    return arr.astype(np.float32)


def write_wav(path: Path, sig: np.ndarray) -> float:
    """Write 16-bit PCM mono 48kHz WAV and return duration in seconds."""
    path.parent.mkdir(parents=True, exist_ok=True)
    clipped = np.clip(sig, -1.0, 1.0)
    pcm = (clipped * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    return len(pcm) / SR
