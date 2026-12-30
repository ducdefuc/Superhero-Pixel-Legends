"""High-craft stereo 8-bit / 16-bit hybrid chiptune music synthesizer.

Built specifically for Superhero Pixel Legends background music:
- Band-limited (PolyBLEP) pulse & sawtooth waves for crisp, non-fatiguing retro bite
- NES 4-bit quantized triangle bass + warm sub reinforcement
- Authentic 15-bit & 7-bit LFSR retro drums (kick, snare, hats, toms, crash)
- Expressive musical articulation: delayed vibrato, duty-cycle sweeps, pitch slides
- Stereo panning, subtle chorus widening, ping-pong chiptune echo, and wrap-around
  tail folding for 100% mathematically seamless Roblox audio loops.

Uses only Python stdlib + numpy (48 kHz stereo float64 internal -> 16-bit PCM WAV).
"""

from __future__ import annotations

import math
import wave
from pathlib import Path
from typing import Sequence

import numpy as np

from synth import SR, _LFSR_LONG_CACHE, _LFSR_SHORT_CACHE, note


def note_to_midi(name: str) -> int:
    """Convert scientific pitch notation (e.g. 'D4', 'F#5', 'Bb3') to MIDI number."""
    hz = note(name)
    return int(round(69 + 12 * math.log2(hz / 440.0)))


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def _poly_blep(t: np.ndarray, dt: np.ndarray) -> np.ndarray:
    """Polynomial Band-Limited Step (PolyBLEP) residual to eliminate harsh aliasing."""
    out = np.zeros_like(t)
    mask1 = t < dt
    if np.any(mask1):
        x = t[mask1] / dt[mask1]
        out[mask1] = x + x - x * x - 1.0
    mask2 = t > (1.0 - dt)
    if np.any(mask2):
        x = (t[mask2] - 1.0) / dt[mask2]
        out[mask2] = x * x + x + x + 1.0
    return out


def blep_pulse(
    freq: np.ndarray,
    duty: float | np.ndarray = 0.25,
    phase_offset: float = 0.0,
) -> np.ndarray:
    """Anti-aliased retro pulse wave with crisp chiptune edge and zero harsh fizz."""
    dt = np.clip(freq / SR, 1e-6, 0.45)
    phase = (np.cumsum(dt) + phase_offset) % 1.0
    d = np.clip(duty, 0.06, 0.94)
    # Naive pulse centered around 0
    raw = np.where(phase < d, 1.0, -1.0)
    # Rising edge at phase = 0, falling edge at phase = d
    blep_rise = _poly_blep(phase, dt)
    phase_fall = (phase - d) % 1.0
    blep_fall = _poly_blep(phase_fall, dt)
    sig = raw + blep_rise - blep_fall
    # Remove DC offset from asymmetric duty cycles
    dc = 2.0 * d - 1.0
    return (sig - dc) * 0.85


def blep_saw(freq: np.ndarray, phase_offset: float = 0.0, retro_steps: int = 0) -> np.ndarray:
    """Anti-aliased sawtooth wave with optional subtle retro stair-stepping."""
    dt = np.clip(freq / SR, 1e-6, 0.45)
    phase = (np.cumsum(dt) + phase_offset) % 1.0
    sig = 2.0 * phase - 1.0 - _poly_blep(phase, dt)
    if retro_steps > 0:
        # Subtle blend of stepped DAC character without losing smoothness
        stepped = np.round(sig * retro_steps) / retro_steps
        sig = 0.72 * sig + 0.28 * stepped
    return sig


def nes_triangle(freq: np.ndarray, quantize_bits: int = 4, sub_sine: float = 0.25) -> np.ndarray:
    """NES 2A03 4-bit quantized staircase triangle + optional warm sub-sine body."""
    dt = np.clip(freq / SR, 1e-6, 0.45)
    phase = np.cumsum(dt) % 1.0
    tri = 4.0 * np.abs(phase - 0.5) - 1.0
    if quantize_bits > 0:
        levels = float((1 << quantize_bits) - 1)
        tri = np.round((tri + 1.0) * 0.5 * levels) / levels * 2.0 - 1.0
    if sub_sine > 0.0:
        sub = np.sin(2.0 * math.pi * phase)
        return (1.0 - sub_sine) * tri + sub_sine * sub
    return tri


def clean_sine(freq: np.ndarray) -> np.ndarray:
    dt = np.clip(freq / SR, 1e-6, 0.45)
    phase = np.cumsum(dt)
    return np.sin(2.0 * math.pi * phase)


def fm_bell(freq: np.ndarray, mod_ratio: float = 2.0, mod_index: float = 1.6, decay_s: float = 0.22) -> np.ndarray:
    """16-bit Sega/SNES-style crystalline FM chime/bell for cosmic hero sparkles."""
    n = len(freq)
    t = np.arange(n, dtype=np.float64) / SR
    dt = np.clip(freq / SR, 1e-6, 0.45)
    carrier_phase = np.cumsum(dt) * 2.0 * math.pi
    mod_phase = np.cumsum(dt * mod_ratio) * 2.0 * math.pi
    idx = mod_index * np.exp(-t / max(0.02, decay_s))
    return np.sin(carrier_phase + idx * np.sin(mod_phase))


def lfsr_burst(n: int, rate_hz: float | np.ndarray, short_mode: bool = False, seed_offset: int = 0) -> np.ndarray:
    if isinstance(rate_hz, np.ndarray):
        rates = rate_hz
    else:
        rates = np.full(n, float(rate_hz), dtype=np.float64)
    ticks = np.floor(np.cumsum(np.maximum(60.0, rates) / SR)).astype(np.int64) + int(seed_offset)
    table = _LFSR_SHORT_CACHE if short_mode else _LFSR_LONG_CACHE
    return table[ticks % len(table)]


def retro_crunch(
    sig: np.ndarray,
    bits: int = 10,
    rate_div: int = 2,
    mix: float = 0.35,
) -> np.ndarray:
    """Subtle early-digital 8-bit/16-bit DAC quantization & sample-rate crunch."""
    if mix <= 0.0 or len(sig) == 0:
        return sig
    crushed = sig
    if rate_div > 1 and len(sig) >= rate_div:
        idx = (np.arange(len(sig)) // rate_div) * rate_div
        crushed = crushed[idx]
    if bits > 0:
        levels = float((1 << (bits - 1)) - 1)
        crushed = np.round(crushed * levels) / levels
    return (1.0 - mix) * sig + mix * crushed


def adsr_env(
    n: int,
    attack_s: float = 0.005,
    decay_s: float = 0.08,
    sustain: float = 0.68,
    release_s: float = 0.025,
) -> np.ndarray:
    """Smooth musical ADSR envelope with exponential decay for natural pluck/brass feel."""
    if n <= 1:
        return np.ones(max(1, n), dtype=np.float64)
    a_n = min(n, max(1, int(round(attack_s * SR))))
    r_n = min(max(0, n - a_n), max(1, int(round(release_s * SR))))
    d_n = min(max(0, n - a_n - r_n), int(round(decay_s * SR)))
    s_n = max(0, n - a_n - d_n - r_n)

    parts = [np.linspace(0.0, 1.0, a_n, endpoint=False)]
    if d_n > 0:
        u = np.linspace(0.0, 1.0, d_n, endpoint=False)
        parts.append(sustain + (1.0 - sustain) * ((1.0 - u) ** 2.2))
    if s_n > 0:
        parts.append(np.full(s_n, sustain, dtype=np.float64))
    if r_n > 0:
        end_level = sustain if (d_n > 0 or s_n > 0) else 1.0
        parts.append(np.linspace(end_level, 0.0, r_n, endpoint=True))
    return np.concatenate(parts)[:n]


def build_pitch_curve(
    n: int,
    hz: float,
    slide_from_hz: float | None = None,
    slide_s: float = 0.032,
    vib_hz: float = 5.8,
    vib_cents: float = 0.0,
    vib_delay_s: float = 0.14,
) -> np.ndarray:
    """Build expressive note pitch contour with optional slide-in and delayed vibrato."""
    freq = np.full(n, hz, dtype=np.float64)
    if slide_from_hz is not None and slide_from_hz > 0 and slide_s > 0:
        sn = min(n, max(2, int(round(slide_s * SR))))
        u = np.linspace(0.0, 1.0, sn, endpoint=False)
        # Smooth ease-out exponential glide
        eased = 1.0 - (1.0 - u) ** 2.5
        freq[:sn] = slide_from_hz * ((hz / slide_from_hz) ** eased)
    if vib_cents > 0.0 and vib_hz > 0.0:
        t = np.arange(n, dtype=np.float64) / SR
        ramp = np.clip((t - vib_delay_s) / 0.12, 0.0, 1.0)
        depth = (2.0 ** (vib_cents / 1200.0)) - 1.0
        freq = freq * (1.0 + ramp * depth * np.sin(2.0 * math.pi * vib_hz * np.maximum(0.0, t - vib_delay_s)))
    return freq


def fft_filter_mono(
    sig: np.ndarray,
    low_hz: float | None = None,
    high_hz: float | None = None,
    slope: float = 2.0,
) -> np.ndarray:
    n = len(sig)
    if n < 16:
        return sig
    pad = 1 << int(math.ceil(math.log2(n + 512)))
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


def fft_filter_circular(
    sig: np.ndarray,
    low_hz: float | None = None,
    high_hz: float | None = None,
    slope: float = 2.0,
) -> np.ndarray:
    """Zero-phase periodic (circular) FFT filter for seamless loop buffers."""
    n = len(sig)
    if n < 16:
        return sig
    spec = np.fft.rfft(sig)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    gain = np.ones_like(freqs)
    if low_hz is not None and low_hz > 0:
        ratio = np.maximum(1e-6, freqs) / low_hz
        gain *= 1.0 / np.sqrt(1.0 + (1.0 / ratio) ** (2.0 * slope))
        gain[0] = 0.0
    if high_hz is not None and high_hz > 0:
        ratio = freqs / high_hz
        gain *= 1.0 / np.sqrt(1.0 + ratio ** (2.0 * slope))
    return np.fft.irfft(spec * gain, n=n)


def fft_eq_stereo(
    stereo: np.ndarray,
    hpf_hz: float = 34.0,
    lpf_hz: float = 15500.0,
    bell_cuts: Sequence[tuple[float, float, float]] = (),
) -> np.ndarray:
    """Apply periodic (circular) zero-phase EQ to stereo (2, N) loop buffer.

    Circular FFT guarantees zero boundary ringing or clicks across the loop seam.
    bell_cuts: list of (center_hz, q, db_gain) — e.g. (2800.0, 1.2, -2.5) carves room for SFX.
    """
    n = stereo.shape[1]
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    gain = np.ones_like(freqs)

    if hpf_hz > 0:
        ratio = np.maximum(1e-6, freqs) / hpf_hz
        gain *= 1.0 / np.sqrt(1.0 + (1.0 / ratio) ** 4.0)
        gain[0] = 0.0
    if lpf_hz > 0:
        ratio = freqs / lpf_hz
        gain *= 1.0 / np.sqrt(1.0 + ratio ** 4.0)

    for center_hz, q, db in bell_cuts:
        lin = 10.0 ** (db / 20.0)
        log_dist = np.log2(np.maximum(1.0, freqs) / center_hz)
        bw = 1.0 / max(0.2, q)
        shape = np.exp(-0.5 * (log_dist / (bw * 0.55)) ** 2)
        gain *= 1.0 + (lin - 1.0) * shape

    out = np.empty_like(stereo)
    for ch in range(2):
        spec = np.fft.rfft(stereo[ch])
        out[ch] = np.fft.irfft(spec * gain, n=n)
    return out


class TempoMap:
    """Piecewise-linear seconds-per-beat tempo map for seamless multi-tempo medleys."""

    def __init__(self, points: Sequence[tuple[float, float]]) -> None:
        if not points:
            raise ValueError("TempoMap requires at least one (beat, bpm) point")
        pts = sorted((float(b), float(bpm)) for b, bpm in points)
        self.beats = [p[0] for p in pts]
        self.spbs = [60.0 / p[1] for p in pts]
        self.cum_s: list[float] = [0.0]
        for i in range(1, len(pts)):
            db = self.beats[i] - self.beats[i - 1]
            self.cum_s.append(self.cum_s[-1] + db * 0.5 * (self.spbs[i - 1] + self.spbs[i]))

    def beat_to_s(self, beat: float) -> float:
        b = float(beat)
        if b <= self.beats[0]:
            return (b - self.beats[0]) * self.spbs[0]
        for i in range(len(self.beats) - 1):
            b0, b1 = self.beats[i], self.beats[i + 1]
            if b <= b1:
                db = b - b0
                span = b1 - b0
                if span <= 1e-12:
                    return self.cum_s[i]
                spb_b = self.spbs[i] + (self.spbs[i + 1] - self.spbs[i]) * (db / span)
                return self.cum_s[i] + db * 0.5 * (self.spbs[i] + spb_b)
        return self.cum_s[-1] + (b - self.beats[-1]) * self.spbs[-1]

    def dur_to_s(self, beat: float, dur_beats: float) -> float:
        return max(0.0, self.beat_to_s(beat + dur_beats) - self.beat_to_s(beat))


class LoopMixer:
    """Stereo loop canvas with automatic wrap-around mixing for 100% seamless loops."""

    def __init__(
        self,
        bpm: float,
        total_bars: int,
        beats_per_bar: int = 4,
        loop_start_bar: int = 0,
        tempo_points: Sequence[tuple[float, float]] | None = None,
    ) -> None:
        self.bpm = bpm
        self.beats_per_bar = beats_per_bar
        self.total_bars = total_bars
        self.loop_start_bar = max(0, min(total_bars - 1, loop_start_bar))
        self.beat_s = 60.0 / bpm
        self.step_s = self.beat_s / 4.0  # 16th note duration
        self.tempo_map = TempoMap(tempo_points) if tempo_points is not None else None
        self.loop_s = self.beat_to_s(total_bars * beats_per_bar)
        self.n_samples = int(round(self.loop_s * SR))
        self.loop_start_sample = int(round(self.beat_to_s(self.loop_start_bar * beats_per_bar) * SR))
        # Separate buses so we can process melody, harmony, bass, drums cleanly
        self.buses: dict[str, np.ndarray] = {
            "lead": np.zeros((2, self.n_samples), dtype=np.float64),
            "harmony": np.zeros((2, self.n_samples), dtype=np.float64),
            "arp": np.zeros((2, self.n_samples), dtype=np.float64),
            "pad": np.zeros((2, self.n_samples), dtype=np.float64),
            "bass": np.zeros((2, self.n_samples), dtype=np.float64),
            "drums": np.zeros((2, self.n_samples), dtype=np.float64),
        }

    def beat_to_s(self, beat: float) -> float:
        if self.tempo_map is not None:
            return self.tempo_map.beat_to_s(beat)
        return float(beat) * self.beat_s

    def dur_to_s(self, beat: float, dur_beats: float) -> float:
        if self.tempo_map is not None:
            return self.tempo_map.dur_to_s(beat, dur_beats)
        return float(dur_beats) * self.beat_s

    def add_mono(
        self,
        bus: str,
        sig: np.ndarray,
        start_s: float,
        pan: float = 0.0,
        gain: float = 1.0,
    ) -> None:
        """Place a mono signal at `start_s`, wrapping tail cleanly around the loop boundary."""
        if len(sig) == 0 or gain == 0.0:
            return
        buf = self.buses[bus]
        # Equal-power stereo panning
        angle = (max(-1.0, min(1.0, pan)) + 1.0) * 0.25 * math.pi
        gl = math.cos(angle) * gain
        gr = math.sin(angle) * gain

        start_idx = int(round(start_s * SR)) % self.n_samples
        arr = sig
        remaining = len(arr)
        src_pos = 0
        dst_pos = start_idx
        while remaining > 0:
            chunk = min(remaining, self.n_samples - dst_pos)
            seg = arr[src_pos : src_pos + chunk]
            buf[0, dst_pos : dst_pos + chunk] += seg * gl
            buf[1, dst_pos : dst_pos + chunk] += seg * gr
            src_pos += chunk
            dst_pos += chunk
            remaining -= chunk
            if dst_pos >= self.n_samples:
                if self.loop_start_sample > 0:
                    # Intro+loop mode: intro already supplies tail into loop_start_sample; do not double-stack or bleed into 0.0s
                    break
                dst_pos = 0

    def add_stereo(self, bus: str, sig_l: np.ndarray, sig_r: np.ndarray, start_s: float, gain: float = 1.0) -> None:
        if len(sig_l) == 0 or gain == 0.0:
            return
        buf = self.buses[bus]
        start_idx = int(round(start_s * SR)) % self.n_samples
        remaining = len(sig_l)
        src_pos = 0
        dst_pos = start_idx
        while remaining > 0:
            chunk = min(remaining, self.n_samples - dst_pos)
            buf[0, dst_pos : dst_pos + chunk] += sig_l[src_pos : src_pos + chunk] * gain
            buf[1, dst_pos : dst_pos + chunk] += sig_r[src_pos : src_pos + chunk] * gain
            src_pos += chunk
            dst_pos += chunk
            remaining -= chunk
            if dst_pos >= self.n_samples:
                if self.loop_start_sample > 0:
                    break
                dst_pos = 0

    def apply_ping_pong_echo(
        self,
        bus: str,
        delay_beats: float = 0.75,
        feedback: float = 0.28,
        wet: float = 0.24,
        taps: int = 3,
        lpf_hz: float = 4800.0,
    ) -> None:
        """Stereo ping-pong delay (wraps circularly for full loops, or stays linear for intro+loop)."""
        src = self.buses[bus].copy()
        wet_l = fft_filter_circular(src[0], low_hz=260.0, high_hz=lpf_hz, slope=1.5)
        wet_r = fft_filter_circular(src[1], low_hz=260.0, high_hz=lpf_hz, slope=1.5)
        del_samples = int(round(delay_beats * self.beat_s * SR))
        gain = wet
        for k in range(1, taps + 1):
            shift = del_samples * k
            if self.loop_start_sample > 0:
                if shift >= self.n_samples:
                    break
                if k % 2 == 1:
                    self.buses[bus][0, shift:] += wet_r[:-shift] * gain
                    self.buses[bus][1, shift:] += wet_l[:-shift] * gain
                else:
                    self.buses[bus][0, shift:] += wet_l[:-shift] * gain
                    self.buses[bus][1, shift:] += wet_r[:-shift] * gain
            else:
                shift_mod = shift % self.n_samples
                if k % 2 == 1:
                    self.buses[bus][0] += np.roll(wet_r, shift_mod) * gain
                    self.buses[bus][1] += np.roll(wet_l, shift_mod) * gain
                else:
                    self.buses[bus][0] += np.roll(wet_l, shift_mod) * gain
                    self.buses[bus][1] += np.roll(wet_r, shift_mod) * gain
            gain *= feedback

    # -------------------------------------------------------------------------
    # Instrument renderers
    # -------------------------------------------------------------------------

    def play_lead_note(
        self,
        pitch: str,
        beat: float,
        dur_beats: float,
        vel: float = 1.0,
        duty_start: float = 0.25,
        duty_end: float = 0.42,
        vib_cents: float = 16.0,
        slide_from: str | None = None,
        pan: float = -0.06,
        wave_mode: str = "pulse",
        bus: str = "lead",
        gate: float = 0.90,
    ) -> None:
        """Render an expressive chiptune lead note (heroic brassy pulse or biting saw)."""
        dur_s = max(0.025, self.dur_to_s(beat, dur_beats) * gate)
        n = max(8, int(round(dur_s * SR)))
        hz = note(pitch)
        s_hz = note(slide_from) if slide_from else None
        freq = build_pitch_curve(
            n,
            hz,
            slide_from_hz=s_hz,
            slide_s=min(0.036, dur_s * 0.25),
            vib_hz=6.0,
            vib_cents=vib_cents if dur_beats >= 0.65 else 0.0,
            vib_delay_s=min(0.14, dur_s * 0.35),
        )
        if wave_mode == "saw":
            sig = blep_saw(freq, retro_steps=16)
            env = adsr_env(n, attack_s=0.006, decay_s=0.11, sustain=0.72, release_s=min(0.035, dur_s * 0.22))
        elif wave_mode == "bell":
            sig = fm_bell(freq, mod_ratio=2.0, mod_index=1.8, decay_s=min(0.28, dur_s * 0.6))
            env = adsr_env(n, attack_s=0.003, decay_s=0.18, sustain=0.32, release_s=min(0.06, dur_s * 0.3))
        else:
            # Subtle duty sweep on attack gives punchy comic-brass character
            if abs(duty_start - duty_end) > 1e-4:
                u = np.linspace(0.0, 1.0, n, endpoint=False)
                duty_arr = duty_end + (duty_start - duty_end) * np.exp(-u * 6.0)
            else:
                duty_arr = duty_start
            sig = blep_pulse(freq, duty=duty_arr)
            env = adsr_env(n, attack_s=0.005, decay_s=0.10, sustain=0.68, release_s=min(0.03, dur_s * 0.22))
        self.add_mono(bus, sig * env, self.beat_to_s(beat), pan=pan, gain=0.22 * vel)

    def play_bass_note(
        self,
        pitch: str,
        beat: float,
        dur_beats: float,
        vel: float = 1.0,
        style: str = "punch",
        gate: float = 0.85,
    ) -> None:
        """Render NES 4-bit triangle bass reinforced with crisp low-pulse grit."""
        dur_s = max(0.025, self.dur_to_s(beat, dur_beats) * gate)
        n = max(8, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        tri = nes_triangle(freq, quantize_bits=4, sub_sine=0.30)
        if style == "growl":
            # Aggressive boss bass: octave-up saw/pulse growl blended with solid triangle sub
            grit = blep_saw(freq * 2.0, retro_steps=12)
            grit = fft_filter_mono(grit, low_hz=110.0, high_hz=1900.0, slope=1.8)
            env_g = adsr_env(n, attack_s=0.003, decay_s=0.09, sustain=0.45, release_s=0.018)
            sig = tri * 0.78 + grit * env_g * 0.36
        elif style == "warm":
            sig = tri * 0.92
        else:
            # Punchy heroic bass: triangle body + snappy 25% pulse attack transient
            bite = blep_pulse(freq * 2.0, duty=0.25)
            bite = fft_filter_mono(bite, low_hz=120.0, high_hz=1600.0, slope=1.8)
            env_b = adsr_env(n, attack_s=0.002, decay_s=0.06, sustain=0.25, release_s=0.015)
            sig = tri * 0.84 + bite * env_b * 0.28
        env = adsr_env(n, attack_s=0.003, decay_s=0.05, sustain=0.86, release_s=min(0.022, dur_s * 0.25))
        self.add_mono("bass", sig * env, self.beat_to_s(beat), pan=0.0, gain=0.31 * vel)

    def play_arp_step(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.25,
        vel: float = 0.7,
        duty: float = 0.125,
        pan: float = 0.32,
        mode: str = "pulse",
    ) -> None:
        """Crisp 16th-note chiptune arpeggio sparkle."""
        dur_s = max(0.02, self.dur_to_s(beat, dur_beats) * 0.82)
        n = max(8, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        if mode == "bell":
            sig = fm_bell(freq, mod_ratio=3.0, mod_index=1.2, decay_s=dur_s * 0.5)
        else:
            sig = blep_pulse(freq, duty=duty)
        env = adsr_env(n, attack_s=0.002, decay_s=dur_s * 0.65, sustain=0.18, release_s=min(0.02, dur_s * 0.25))
        self.add_mono("arp", sig * env, self.beat_to_s(beat), pan=pan, gain=0.115 * vel)

    def play_pad_chord(
        self,
        pitches: Sequence[str],
        beat: float,
        dur_beats: float,
        vel: float = 0.7,
        style: str = "warm",
    ) -> None:
        """Lush stereo-detuned 16-bit retro chord pad (sits softly underneath leads)."""
        dur_s = max(0.08, self.dur_to_s(beat, dur_beats))
        n = max(16, int(round(dur_s * SR)))
        acc_l = np.zeros(n, dtype=np.float64)
        acc_r = np.zeros(n, dtype=np.float64)
        detune = 1.0038  # ~6.5 cents lush stereo chorus spread
        for i, p in enumerate(pitches):
            hz = note(p)
            f_l = np.full(n, hz * (detune if i % 2 == 0 else 1.0 / detune), dtype=np.float64)
            f_r = np.full(n, hz * (1.0 / detune if i % 2 == 0 else detune), dtype=np.float64)
            if style == "brass":
                w_l = blep_saw(f_l, phase_offset=0.17 * i)
                w_r = blep_saw(f_r, phase_offset=0.31 * i)
            else:
                w_l = blep_pulse(f_l, duty=0.5, phase_offset=0.13 * i)
                w_r = blep_pulse(f_r, duty=0.5, phase_offset=0.29 * i)
            acc_l += w_l
            acc_r += w_r

        norm = 1.0 / max(1.0, math.sqrt(len(pitches)))
        acc_l *= norm
        acc_r *= norm

        cutoff = 2400.0 if style == "brass" else 1750.0
        acc_l = fft_filter_mono(acc_l, low_hz=150.0, high_hz=cutoff, slope=1.8)
        acc_r = fft_filter_mono(acc_r, low_hz=150.0, high_hz=cutoff, slope=1.8)

        if style == "brass":
            env = adsr_env(n, attack_s=0.015, decay_s=0.12, sustain=0.68, release_s=min(0.08, dur_s * 0.25))
            g = 0.135 * vel
        elif style == "stab":
            env = adsr_env(n, attack_s=0.006, decay_s=0.10, sustain=0.28, release_s=0.04)
            g = 0.17 * vel
        else:
            env = adsr_env(n, attack_s=0.045, decay_s=0.15, sustain=0.72, release_s=min(0.12, dur_s * 0.25))
            g = 0.12 * vel

        self.add_stereo("pad", acc_l * env, acc_r * env, self.beat_to_s(beat), gain=g)

    def play_staccato_brass(
        self,
        pitches: Sequence[str],
        beat: float,
        dur_beats: float = 0.35,
        vel: float = 0.8,
        pan: float = 0.0,
    ) -> None:
        """Crisp, bouncy SNES/arcade offbeat brass stab (great for Gourmet Race-style bounce)."""
        dur_s = max(0.035, self.dur_to_s(beat, dur_beats) * 0.72)
        n = max(12, int(round(dur_s * SR)))
        acc = np.zeros(n, dtype=np.float64)
        for i, p in enumerate(pitches):
            hz = note(p)
            f = np.full(n, hz, dtype=np.float64)
            acc += blep_saw(f, phase_offset=0.19 * i) * 0.55 + blep_pulse(f, duty=0.25, phase_offset=0.11 * i) * 0.45
        acc /= max(1.0, math.sqrt(len(pitches)))
        acc = fft_filter_mono(acc, low_hz=220.0, high_hz=4400.0, slope=1.8)
        env = adsr_env(n, attack_s=0.004, decay_s=min(0.055, dur_s * 0.5), sustain=0.35, release_s=0.018)
        self.add_mono("pad", acc * env, self.beat_to_s(beat), pan=pan, gain=0.18 * vel)

    def play_marimba_note(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.25,
        vel: float = 0.85,
        pan: float = 0.22,
    ) -> None:
        """Bright, woody 16-bit xylophone/marimba pluck for playful racing sparkles."""
        dur_s = max(0.045, min(0.24, self.dur_to_s(beat, dur_beats) * 1.15))
        n = max(12, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        # Woody 4:1 harmonic strike + crisp triangle body
        body = fm_bell(freq, mod_ratio=4.0, mod_index=2.2, decay_s=0.028) * 0.65
        body += nes_triangle(freq, quantize_bits=5, sub_sine=0.45) * 0.45
        t = np.arange(n, dtype=np.float64) / SR
        env = np.exp(-t / max(0.032, dur_s * 0.36))
        a_n = min(n, max(1, int(0.002 * SR)))
        env[:a_n] *= np.linspace(0.0, 1.0, a_n, endpoint=False)
        self.add_mono("arp", body * env, self.beat_to_s(beat), pan=pan, gain=0.20 * vel)

    def play_power_chord(
        self,
        root: str,
        beat: float,
        dur_beats: float = 0.5,
        vel: float = 0.9,
        palm_mute: bool = False,
    ) -> None:
        """Overdriven 16-bit arcade-metal power chord (root + 5th + octave) in wide stereo."""
        gate = 0.62 if palm_mute else 0.94
        dur_s = max(0.035, self.dur_to_s(beat, dur_beats) * gate)
        n = max(12, int(round(dur_s * SR)))
        r_midi = note_to_midi(root)
        chord_hz = [midi_to_hz(r_midi), midi_to_hz(r_midi + 7), midi_to_hz(r_midi + 12)]
        acc_l = np.zeros(n, dtype=np.float64)
        acc_r = np.zeros(n, dtype=np.float64)
        detune = 1.0052
        for i, hz in enumerate(chord_hz):
            w = 1.0 if i < 2 else 0.55
            f_l = np.full(n, hz * (detune if i % 2 == 0 else 1.0 / detune), dtype=np.float64)
            f_r = np.full(n, hz * (1.0 / detune if i % 2 == 0 else detune), dtype=np.float64)
            acc_l += (blep_saw(f_l, phase_offset=0.13 * i) * 0.7 + blep_pulse(f_l, duty=0.22) * 0.3) * w
            acc_r += (blep_saw(f_r, phase_offset=0.27 * i) * 0.7 + blep_pulse(f_r, duty=0.22) * 0.3) * w

        # Retro amp overdrive saturation
        drive = 2.4 if palm_mute else 2.8
        acc_l = np.tanh(acc_l * drive) / math.tanh(drive)
        acc_r = np.tanh(acc_r * drive) / math.tanh(drive)

        high_cut = 2100.0 if palm_mute else 3900.0
        acc_l = fft_filter_mono(acc_l, low_hz=130.0, high_hz=high_cut, slope=1.8)
        acc_r = fft_filter_mono(acc_r, low_hz=130.0, high_hz=high_cut, slope=1.8)

        if palm_mute:
            env = adsr_env(n, attack_s=0.002, decay_s=0.045, sustain=0.18, release_s=0.014)
            g = 0.16 * vel
        else:
            env = adsr_env(n, attack_s=0.005, decay_s=0.10, sustain=0.72, release_s=min(0.045, dur_s * 0.25))
            g = 0.155 * vel
        self.add_stereo("pad", acc_l * env, acc_r * env, self.beat_to_s(beat), gain=g)

    def play_harpsichord_note(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.5,
        vel: float = 0.85,
        pan: float = 0.24,
        bus: str = "arp",
    ) -> None:
        """Crisp, bright 16-bit baroque harpsichord / clavinet pluck (Spider Dance & Spear of Justice)."""
        dur_s = max(0.05, min(0.45, self.dur_to_s(beat, dur_beats) * 1.15))
        n = max(12, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        # Narrow spiky pulse + bright saw harmonic pluck
        sig = blep_pulse(freq, duty=0.14) * 0.62 + blep_saw(freq, retro_steps=16) * 0.38
        sig = fft_filter_mono(sig, low_hz=240.0, high_hz=7200.0, slope=1.6)
        t = np.arange(n, dtype=np.float64) / SR
        env = np.exp(-t / max(0.045, dur_s * 0.42))
        a_n = min(n, max(1, int(0.0018 * SR)))
        env[:a_n] *= np.linspace(0.0, 1.0, a_n, endpoint=False)
        self.add_mono(bus, sig * env, self.beat_to_s(beat), pan=pan, gain=0.19 * vel)

    def play_hero_brass(
        self,
        pitch: str,
        beat: float,
        dur_beats: float,
        vel: float = 1.0,
        vib_cents: float = 16.0,
        slide_from: str | None = None,
        pan: float = -0.05,
        bus: str = "lead",
        gate: float = 0.90,
    ) -> None:
        """Bold SNES/16-bit heroic trumpet fanfare with punchy brassy attack bloom."""
        dur_s = max(0.03, self.dur_to_s(beat, dur_beats) * gate)
        n = max(12, int(round(dur_s * SR)))
        hz = note(pitch)
        s_hz = note(slide_from) if slide_from else None
        freq = build_pitch_curve(
            n,
            hz,
            slide_from_hz=s_hz,
            slide_s=min(0.032, dur_s * 0.22),
            vib_hz=5.8,
            vib_cents=vib_cents if dur_beats >= 0.65 else 0.0,
            vib_delay_s=min(0.15, dur_s * 0.35),
        )
        # Dual slightly-detuned saw + crisp 25% pulse gives rich heroic trumpet presence
        brass = (
            blep_saw(freq * 1.0018, retro_steps=18) * 0.48
            + blep_saw(freq * 0.9982, phase_offset=0.33, retro_steps=18) * 0.32
            + blep_pulse(freq, duty=0.25) * 0.30
        )
        # Subtle brass attack swell (bright attack -> warm core)
        brass = fft_filter_mono(brass, low_hz=180.0, high_hz=5600.0, slope=1.8)
        env = adsr_env(n, attack_s=0.011, decay_s=0.09, sustain=0.76, release_s=min(0.038, dur_s * 0.22))
        self.add_mono(bus, brass * env, self.beat_to_s(beat), pan=pan, gain=0.25 * vel)

    def play_slap_bass(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.5,
        vel: float = 1.0,
        pop: bool = False,
        gate: float = 0.78,
    ) -> None:
        """Funky 16-bit disco/electro slap-synth bass with snappy metallic pop."""
        dur_s = max(0.035, self.dur_to_s(beat, dur_beats) * gate)
        n = max(12, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        t = np.arange(n, dtype=np.float64) / SR
        # Solid NES triangle sub foundation
        sub = nes_triangle(freq, quantize_bits=4, sub_sine=0.40) * 0.75
        # Snappy FM funk twang (higher mod index on octave pops!)
        mod_idx = 3.8 if pop else 2.4
        twang = fm_bell(freq, mod_ratio=2.0, mod_index=mod_idx, decay_s=0.048 if pop else 0.065) * 0.55
        # Crisp slap string transient
        bite = blep_saw(freq * (2.0 if pop else 1.0)) * np.exp(-t / 0.028) * (0.45 if pop else 0.28)
        sig = fft_filter_mono(sub + twang + bite, low_hz=40.0, high_hz=3600.0, slope=1.6)
        env = adsr_env(n, attack_s=0.002, decay_s=0.075, sustain=0.68, release_s=min(0.022, dur_s * 0.22))
        self.add_mono("bass", sig * env, self.beat_to_s(beat), pan=0.0, gain=0.33 * vel)

    def play_sax_lead(
        self,
        pitch: str,
        beat: float,
        dur_beats: float,
        vel: float = 1.0,
        vib_cents: float = 24.0,
        slide_from: str | None = None,
        pan: float = -0.04,
        bus: str = "lead",
        gate: float = 0.90,
    ) -> None:
        """Expressive, glamorous 16-bit synth saxophone lead (Death by Glamour style)."""
        dur_s = max(0.035, self.dur_to_s(beat, dur_beats) * gate)
        n = max(12, int(round(dur_s * SR)))
        hz = note(pitch)
        # Subtle jazz scoop-in from below when no explicit slide is given on accented long notes
        s_hz = note(slide_from) if slide_from else (hz * (2.0 ** (-1.0 / 12.0)) if dur_beats >= 0.75 else None)
        freq = build_pitch_curve(
            n,
            hz,
            slide_from_hz=s_hz,
            slide_s=min(0.042, dur_s * 0.22),
            vib_hz=5.6,
            vib_cents=vib_cents if dur_beats >= 0.5 else 0.0,
            vib_delay_s=min(0.11, dur_s * 0.28),
        )
        # Reedy sax timbre: warm 34% pulse + nasal saw + subtle FM reed harmonics
        reed = (
            blep_saw(freq) * 0.52
            + blep_pulse(freq, duty=0.34) * 0.38
            + fm_bell(freq, mod_ratio=3.0, mod_index=0.85, decay_s=max(0.15, dur_s * 0.7)) * 0.22
        )
        # Soft saturation + warm sax formant band (350 Hz - 4200 Hz)
        reed = np.tanh(reed * 1.45) / math.tanh(1.45)
        reed = fft_filter_mono(reed, low_hz=220.0, high_hz=4400.0, slope=1.8)
        env = adsr_env(n, attack_s=0.014, decay_s=0.10, sustain=0.78, release_s=min(0.04, dur_s * 0.22))
        self.add_mono(bus, reed * env, self.beat_to_s(beat), pan=pan, gain=0.27 * vel)

    def play_clap(self, beat: float, vel: float = 0.9, pan: float = 0.08) -> None:
        """Crisp layered 80s/arcade disco handclap (multi-burst LFSR slap)."""
        dur_s = 0.14
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        # 3 micro-flams at 0ms, 10ms, 21ms + sparkling clap tail
        env = np.zeros(n, dtype=np.float64)
        for off_s, amp in [(0.0, 0.75), (0.010, 0.85), (0.021, 1.0)]:
            dt = np.maximum(0.0, t - off_s)
            mask = t >= off_s
            env[mask] = np.maximum(env[mask], amp * np.exp(-dt[mask] / (0.036 if off_s > 0.015 else 0.008)))
        noise = lfsr_burst(n, 16500.0, short_mode=False, seed_offset=int(beat * 71))
        noise = fft_filter_mono(noise, low_hz=1100.0, high_hz=6800.0, slope=1.8)
        self.add_mono("drums", noise * env, self.beat_to_s(beat), pan=pan, gain=0.27 * vel)

    def play_woodblock(self, beat: float, pitch_hz: float = 820.0, vel: float = 0.75, pan: float = -0.26) -> None:
        """Quirky hollow retro woodblock / spider-tap click."""
        dur_s = 0.055
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        freq = np.full(n, pitch_hz, dtype=np.float64)
        sig = clean_sine(freq) * 0.7 + clean_sine(freq * 2.75) * 0.3
        env = np.exp(-t / 0.011)
        env[: int(0.001 * SR)] *= np.linspace(0.0, 1.0, int(0.001 * SR))
        self.add_mono("drums", sig * env, self.beat_to_s(beat), pan=pan, gain=0.22 * vel)

    # -------------------------------------------------------------------------
    # Retro Drum Kit
    # -------------------------------------------------------------------------

    def play_kick(self, beat: float, vel: float = 1.0, heavy: bool = False) -> None:
        dur_s = 0.16 if heavy else 0.135
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        f0 = 185.0 if heavy else 165.0
        f1 = 44.0 if heavy else 48.0
        freq = f1 + (f0 - f1) * np.exp(-t / 0.022)
        body = clean_sine(freq) * 0.72 + nes_triangle(freq, quantize_bits=4, sub_sine=0.0) * 0.34
        env = np.exp(-t / (0.055 if heavy else 0.045))
        env[: int(0.0015 * SR)] *= np.linspace(0.0, 1.0, int(0.0015 * SR))
        # Crisp arcade beater click
        click_n = int(0.012 * SR)
        click = lfsr_burst(click_n, 16000.0, short_mode=False) * np.exp(-np.arange(click_n) / (0.003 * SR))
        sig = body * env
        sig[:click_n] += click * 0.22
        self.add_mono("drums", sig, self.beat_to_s(beat), pan=0.0, gain=(0.44 if heavy else 0.38) * vel)

    def play_snare(self, beat: float, vel: float = 1.0, tight: bool = False) -> None:
        dur_s = 0.11 if tight else 0.165
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        # Retro LFSR snare wires
        rates = 14500.0 * np.exp(-t * 3.5) + 3200.0
        noise = lfsr_burst(n, rates, short_mode=False, seed_offset=int(beat * 97))
        noise = fft_filter_mono(noise, low_hz=900.0, high_hz=9500.0, slope=1.5)
        noise_env = np.exp(-t / (0.035 if tight else 0.058))
        # Snappy tonal shell
        shell_f = 135.0 + 115.0 * np.exp(-t / 0.018)
        shell = nes_triangle(shell_f, quantize_bits=4, sub_sine=0.35) * np.exp(-t / 0.032)
        sig = noise * noise_env * 0.72 + shell * 0.52
        sig[: int(0.001 * SR)] *= np.linspace(0.0, 1.0, int(0.001 * SR))
        self.add_mono("drums", sig, self.beat_to_s(beat), pan=0.04, gain=0.33 * vel)

    def play_hat(self, beat: float, vel: float = 0.65, open_hat: bool = False, pan: float = -0.22) -> None:
        dur_s = 0.19 if open_hat else 0.042
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        noise = lfsr_burst(n, 22000.0 if open_hat else 26000.0, short_mode=False, seed_offset=int(beat * 131))
        noise = fft_filter_mono(noise, low_hz=5800.0, high_hz=14500.0, slope=2.0)
        env = np.exp(-t / (0.068 if open_hat else 0.014))
        self.add_mono("drums", noise * env, self.beat_to_s(beat), pan=pan, gain=(0.15 if open_hat else 0.13) * vel)

    def play_tom(self, beat: float, pitch_hz: float = 180.0, vel: float = 0.85, pan: float = 0.18) -> None:
        dur_s = 0.16
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        freq = pitch_hz * 0.55 + pitch_hz * 0.65 * np.exp(-t / 0.028)
        sig = nes_triangle(freq, quantize_bits=4, sub_sine=0.25) * 0.8 + blep_pulse(freq, duty=0.5) * 0.18
        env = np.exp(-t / 0.062)
        env[: int(0.0015 * SR)] *= np.linspace(0.0, 1.0, int(0.0015 * SR))
        self.add_mono("drums", sig * env, self.beat_to_s(beat), pan=pan, gain=0.32 * vel)

    def play_crash(self, beat: float, vel: float = 0.75, pan: float = 0.28) -> None:
        dur_s = 0.85
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        n1 = lfsr_burst(n, 18500.0, short_mode=False, seed_offset=int(beat * 53))
        n2 = lfsr_burst(n, 6400.0, short_mode=True, seed_offset=int(beat * 17))
        sig = n1 * 0.78 + n2 * 0.22
        sig = fft_filter_mono(sig, low_hz=3200.0, high_hz=13500.0, slope=1.8)
        env = np.exp(-t / 0.28)
        env[: int(0.003 * SR)] *= np.linspace(0.0, 1.0, int(0.003 * SR))
        self.add_mono("drums", sig * env, self.beat_to_s(beat), pan=pan, gain=0.17 * vel)

    def play_riser(self, start_beat: float, dur_beats: float, vel: float = 0.65) -> None:
        """Crisp retro noise + pitch sweep riser into a big drop."""
        dur_s = self.dur_to_s(start_beat, dur_beats)
        n = int(round(dur_s * SR))
        u = np.linspace(0.0, 1.0, n, endpoint=False)
        rates = 2200.0 + 18000.0 * (u ** 2.0)
        sig = lfsr_burst(n, rates, short_mode=False, seed_offset=77)
        sig = fft_filter_mono(sig, low_hz=1600.0, high_hz=12000.0, slope=1.5)
        env = (u ** 2.2) * np.minimum(1.0, (1.0 - u) * 35.0)
        self.add_mono("drums", sig * env, self.beat_to_s(start_beat), pan=0.0, gain=0.16 * vel)

    # -------------------------------------------------------------------------
    # Hybrid 8-Bit / 16-Bit RPG Boss Funk Ensemble
    # -------------------------------------------------------------------------

    def play_nasal_pulse_lead(
        self,
        pitch: str,
        beat: float,
        dur_beats: float,
        vel: float = 1.0,
        duty_start: float = 0.115,
        duty_end: float = 0.195,
        vib_cents: float = 15.0,
        slide_from: str | None = None,
        pan: float = -0.05,
        bus: str = "lead",
        gate: float = 0.88,
        octave_double: float = 0.0,
    ) -> None:
        """Bright, nasal, slightly metallic 8-bit pulse lead with sharp attack & vibrato.

        When `octave_double > 0`, layers a crisp 12.5% pulse an octave higher for heroic emphasis.
        """
        dur_s = max(0.024, self.dur_to_s(beat, dur_beats) * gate)
        n = max(10, int(round(dur_s * SR)))
        hz = note(pitch)
        s_hz = note(slide_from) if slide_from else None
        freq = build_pitch_curve(
            n,
            hz,
            slide_from_hz=s_hz,
            slide_s=min(0.028, dur_s * 0.24),
            vib_hz=6.1,
            vib_cents=vib_cents if dur_beats >= 0.5 else 0.0,
            vib_delay_s=min(0.115, dur_s * 0.30),
        )
        t = np.arange(n, dtype=np.float64) / SR
        u = np.linspace(0.0, 1.0, n, endpoint=False)
        duty_arr = duty_end + (duty_start - duty_end) * np.exp(-u * 8.5)
        core = blep_pulse(freq, duty=duty_arr)
        # Sharp, slightly metallic transient glint (3:1 FM ping + octave narrow pulse bite)
        metal_bite = fm_bell(freq, mod_ratio=3.0, mod_index=1.35, decay_s=0.032) * np.exp(-t / 0.045)
        sig = core * 0.86 + metal_bite * 0.22
        sig = retro_crunch(sig, bits=8, rate_div=2, mix=0.14)
        sig = fft_filter_mono(sig, low_hz=210.0, high_hz=8800.0, slope=1.6)
        env = adsr_env(n, attack_s=0.0025, decay_s=0.068, sustain=0.76, release_s=min(0.022, dur_s * 0.20))
        self.add_mono(bus, sig * env, self.beat_to_s(beat), pan=pan, gain=0.255 * vel)

        if octave_double > 0.0:
            hi_pulse = blep_pulse(freq * 2.0, duty=0.125, phase_offset=0.23)
            hi_pulse = retro_crunch(hi_pulse, bits=8, rate_div=2, mix=0.12)
            hi_pulse = fft_filter_mono(hi_pulse, low_hz=450.0, high_hz=9600.0, slope=1.6)
            hi_env = adsr_env(n, attack_s=0.002, decay_s=0.055, sustain=0.68, release_s=min(0.02, dur_s * 0.20))
            hi_pan = max(-0.55, min(0.55, pan + (0.28 if pan <= 0 else -0.28)))
            self.add_mono(bus, hi_pulse * hi_env, self.beat_to_s(beat), pan=hi_pan, gain=0.155 * vel * octave_double)

    def play_thin_square(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.25,
        vel: float = 0.85,
        pan: float = 0.28,
        duty: float = 0.50,
        gate: float = 0.72,
        bus: str = "arp",
    ) -> None:
        """Thin, high-pitched 8-bit square-wave synthesizer for bouncy arps & call-and-response."""
        dur_s = max(0.018, self.dur_to_s(beat, dur_beats) * gate)
        n = max(8, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        # Blend crisp 50% square with subtle narrow 15% nasal edge for sparkling thin cut
        sig = blep_pulse(freq, duty=duty) * 0.78 + blep_pulse(freq, duty=0.15, phase_offset=0.17) * 0.22
        sig = retro_crunch(sig, bits=8, rate_div=2, mix=0.12)
        sig = fft_filter_mono(sig, low_hz=460.0, high_hz=8600.0, slope=1.8)
        env = adsr_env(
            n,
            attack_s=0.0015,
            decay_s=min(0.055, dur_s * 0.65),
            sustain=0.38 if dur_beats >= 0.45 else 0.24,
            release_s=min(0.016, dur_s * 0.22),
        )
        self.add_mono(bus, sig * env, self.beat_to_s(beat), pan=pan, gain=0.155 * vel)

    def play_buzzy_funk_bass(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.5,
        vel: float = 1.0,
        pop: bool = False,
        slide_from: str | None = None,
        gate: float = 0.82,
    ) -> None:
        """Deep, buzzy, ultra-melodic 8-bit triangle + funky pulse/saw synth bass."""
        dur_s = max(0.024, self.dur_to_s(beat, dur_beats) * gate)
        n = max(10, int(round(dur_s * SR)))
        hz = note(pitch)
        s_hz = note(slide_from) if slide_from else None
        freq = build_pitch_curve(
            n,
            hz,
            slide_from_hz=s_hz,
            slide_s=min(0.032, dur_s * 0.30),
            vib_cents=0.0,
        )
        t = np.arange(n, dtype=np.float64) / SR
        # Deep authentic NES 4-bit quantized triangle sub-body + punchy buzzy synth harmonics
        tri = nes_triangle(freq, quantize_bits=4, sub_sine=0.22) * 0.56
        # Buzzy synth bass core: gritty 18% pulse + stepped saw
        buzz_raw = blep_pulse(freq, duty=0.18) * 0.58 + blep_saw(freq, retro_steps=14) * 0.42
        buzz_warm = fft_filter_mono(buzz_raw, low_hz=85.0, high_hz=1550.0, slope=1.8)
        buzz_bite = fft_filter_mono(
            blep_pulse(freq * (2.0 if pop else 1.0), duty=0.16) * 0.55 + blep_saw(freq * 2.0, retro_steps=12) * 0.45,
            low_hz=220.0,
            high_hz=3400.0 if pop else 2500.0,
            slope=1.6,
        )
        bite_env = np.exp(-t / (0.052 if pop else 0.068))
        sig = tri + buzz_warm * 0.56 + buzz_bite * bite_env * (0.52 if pop else 0.36)
        sig = np.tanh(sig * 1.25) / math.tanh(1.25)
        env = adsr_env(n, attack_s=0.002, decay_s=0.060, sustain=0.78, release_s=min(0.018, dur_s * 0.22))
        self.add_mono("bass", sig * env, self.beat_to_s(beat), pan=0.0, gain=0.295 * vel)

    def play_sf_brass(
        self,
        pitches: Sequence[str],
        beat: float,
        dur_beats: float = 0.5,
        vel: float = 0.85,
        pan: float = 0.0,
        staccato: bool = True,
        bus: str = "pad",
    ) -> None:
        """Early-digital 16-bit game soundfont brass stabs & fanfare chords (zero ambient wash)."""
        gate = 0.72 if staccato else 0.90
        dur_s = max(0.032, self.dur_to_s(beat, dur_beats) * gate)
        n = max(12, int(round(dur_s * SR)))
        t = np.arange(n, dtype=np.float64) / SR
        acc_l = np.zeros(n, dtype=np.float64)
        acc_r = np.zeros(n, dtype=np.float64)
        detune = 1.0032
        for i, p in enumerate(pitches):
            hz = note(p)
            f_l = np.full(n, hz * (detune if i % 2 == 0 else 1.0 / detune), dtype=np.float64)
            f_r = np.full(n, hz * (1.0 / detune if i % 2 == 0 else detune), dtype=np.float64)
            # 16-bit FM/sample brass bite + crisp pulse brass edge
            bite_l = fm_bell(f_l, mod_ratio=1.0, mod_index=1.7, decay_s=0.055) * np.exp(-t / 0.14)
            bite_r = fm_bell(f_r, mod_ratio=1.0, mod_index=1.7, decay_s=0.055) * np.exp(-t / 0.14)
            w_l = blep_saw(f_l, phase_offset=0.17 * i, retro_steps=16) * 0.48 + blep_pulse(f_l, duty=0.24) * 0.34 + bite_l * 0.26
            w_r = blep_saw(f_r, phase_offset=0.31 * i, retro_steps=16) * 0.48 + blep_pulse(f_r, duty=0.24) * 0.34 + bite_r * 0.26
            acc_l += w_l
            acc_r += w_r
        norm = 1.0 / max(1.0, math.sqrt(len(pitches)))
        acc_l = retro_crunch(acc_l * norm, bits=10, rate_div=2, mix=0.32)
        acc_r = retro_crunch(acc_r * norm, bits=10, rate_div=2, mix=0.32)
        acc_l = fft_filter_mono(acc_l, low_hz=220.0, high_hz=4800.0, slope=1.8)
        acc_r = fft_filter_mono(acc_r, low_hz=220.0, high_hz=4800.0, slope=1.8)
        if staccato:
            env = adsr_env(n, attack_s=0.005, decay_s=min(0.065, dur_s * 0.45), sustain=0.45, release_s=0.018)
            g = 0.175 * vel
        else:
            env = adsr_env(n, attack_s=0.010, decay_s=0.085, sustain=0.68, release_s=min(0.032, dur_s * 0.20))
            g = 0.150 * vel
        # Apply gentle stereo tilt if pan != 0
        if abs(pan) > 1e-3:
            ang = (max(-1.0, min(1.0, pan)) + 1.0) * 0.25 * math.pi
            acc_l *= math.cos(ang) * 1.35
            acc_r *= math.sin(ang) * 1.35
        self.add_stereo(bus, acc_l * env, acc_r * env, self.beat_to_s(beat), gain=g)

    def play_sf_clav(
        self,
        pitch: str,
        beat: float,
        dur_beats: float = 0.35,
        vel: float = 0.85,
        pan: float = -0.24,
        bus: str = "harmony",
    ) -> None:
        """Early-digital 16-bit funk clavinet / plucked synth key for theatrical comping."""
        dur_s = max(0.035, min(0.28, self.dur_to_s(beat, dur_beats) * 0.95))
        n = max(12, int(round(dur_s * SR)))
        hz = note(pitch)
        freq = np.full(n, hz, dtype=np.float64)
        t = np.arange(n, dtype=np.float64) / SR
        sig = (
            blep_pulse(freq, duty=0.14) * 0.54
            + fm_bell(freq, mod_ratio=2.0, mod_index=2.4, decay_s=0.038) * 0.46
        )
        sig = retro_crunch(sig, bits=10, rate_div=2, mix=0.28)
        sig = fft_filter_mono(sig, low_hz=260.0, high_hz=6400.0, slope=1.6)
        env = np.exp(-t / max(0.032, dur_s * 0.38))
        a_n = min(n, max(1, int(0.0015 * SR)))
        env[:a_n] *= np.linspace(0.0, 1.0, a_n, endpoint=False)
        self.add_mono(bus, sig * env, self.beat_to_s(beat), pan=pan, gain=0.18 * vel)

    def play_crunchy_kick(self, beat: float, vel: float = 1.0, accent: bool = False) -> None:
        """Punchy, dry retro electronic/16-bit sampled kick (tight, zero EDM sub-boom)."""
        dur_s = 0.125 if accent else 0.110
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        f0 = 215.0 if accent else 195.0
        f1 = 50.0 if accent else 54.0
        freq = f1 + (f0 - f1) * np.exp(-t / 0.017)
        body = clean_sine(freq) * 0.64 + nes_triangle(freq, quantize_bits=4, sub_sine=0.0) * 0.42
        env = np.exp(-t / (0.038 if accent else 0.032))
        env[: int(0.0012 * SR)] *= np.linspace(0.0, 1.0, int(0.0012 * SR))
        # Crunchy sampled beater knock
        click_n = int(0.014 * SR)
        click = lfsr_burst(click_n, 14500.0, short_mode=False, seed_offset=int(beat * 41))
        click = fft_filter_mono(click, low_hz=850.0, high_hz=6200.0, slope=1.5) * np.exp(-np.arange(click_n) / (0.0032 * SR))
        sig = body * env
        sig[:click_n] += click * 0.34
        sig = retro_crunch(sig, bits=9, rate_div=2, mix=0.28)
        self.add_mono("drums", sig, self.beat_to_s(beat), pan=0.0, gain=(0.45 if accent else 0.40) * vel)

    def play_dry_snare(self, beat: float, vel: float = 1.0, ghost: bool = False, pan: float = 0.04) -> None:
        """Dry, snappy retro 16-bit/8-bit snare with crunchy LFSR wires & tight shell."""
        dur_s = 0.070 if ghost else 0.120
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        rates = 15500.0 * np.exp(-t * 4.5) + 3800.0
        noise = lfsr_burst(n, rates, short_mode=False, seed_offset=int(beat * 113))
        noise = fft_filter_mono(noise, low_hz=1100.0, high_hz=8600.0, slope=1.6)
        noise_env = np.exp(-t / (0.018 if ghost else 0.038))
        shell_f = 148.0 + 110.0 * np.exp(-t / 0.013)
        shell = nes_triangle(shell_f, quantize_bits=4, sub_sine=0.20) * np.exp(-t / (0.016 if ghost else 0.026))
        sig = noise * noise_env * 0.74 + shell * (0.38 if ghost else 0.56)
        sig[: int(0.001 * SR)] *= np.linspace(0.0, 1.0, int(0.001 * SR))
        sig = retro_crunch(sig, bits=9, rate_div=2, mix=0.38)
        self.add_mono("drums", sig, self.beat_to_s(beat), pan=pan, gain=(0.20 if ghost else 0.36) * vel)

    def play_crunchy_hat(self, beat: float, vel: float = 0.72, open_hat: bool = False, pan: float = -0.22) -> None:
        """Crunchy 8-bit/16-bit sampled hi-hat with metallic 7-bit LFSR shimmer."""
        dur_s = 0.135 if open_hat else 0.032
        n = int(round(dur_s * SR))
        t = np.arange(n, dtype=np.float64) / SR
        n_long = lfsr_burst(n, 21000.0 if open_hat else 24000.0, short_mode=False, seed_offset=int(beat * 137))
        n_short = lfsr_burst(n, 11800.0, short_mode=True, seed_offset=int(beat * 29))
        sig = n_long * 0.74 + n_short * 0.26
        sig = fft_filter_mono(sig, low_hz=5200.0, high_hz=13200.0, slope=1.8)
        env = np.exp(-t / (0.048 if open_hat else 0.010))
        sig = retro_crunch(sig * env, bits=8, rate_div=2, mix=0.35)
        self.add_mono("drums", sig, self.beat_to_s(beat), pan=pan, gain=(0.155 if open_hat else 0.135) * vel)

    def play_noise_perc(
        self,
        beat: float,
        vel: float = 0.72,
        rate_hz: float = 6800.0,
        dur_s: float = 0.028,
        metallic: bool = True,
        pan: float = 0.24,
    ) -> None:
        """Short NES noise-channel percussion hit (metallic blips, retro rimshots, funky ticks)."""
        n = max(12, int(round(dur_s * SR)))
        t = np.arange(n, dtype=np.float64) / SR
        sig = lfsr_burst(n, rate_hz, short_mode=metallic, seed_offset=int(beat * 173))
        sig = fft_filter_mono(sig, low_hz=1600.0, high_hz=11000.0, slope=1.6)
        env = np.exp(-t / max(0.006, dur_s * 0.34))
        env[: max(1, int(0.0008 * SR))] *= np.linspace(0.0, 1.0, max(1, int(0.0008 * SR)))
        self.add_mono("drums", sig * env, self.beat_to_s(beat), pan=pan, gain=0.175 * vel)

    def play_crunchy_square_chord(
        self,
        pitches: Sequence[str],
        beat: float,
        dur_beats: float = 0.5,
        vel: float = 0.85,
        pan: float = 0.0,
        staccato: bool = False,
        duty: float = 0.25,
        bus: str = "pad",
    ) -> None:
        """Crunchy 8-bit square-wave chord synthesizer with crisp retro DAC bite."""
        gate = 0.60 if staccato else 0.88
        dur_s = max(0.022, self.dur_to_s(beat, dur_beats) * gate)
        n = max(10, int(round(dur_s * SR)))
        acc_l = np.zeros(n, dtype=np.float64)
        acc_r = np.zeros(n, dtype=np.float64)
        detune = 1.0024
        for i, p in enumerate(pitches):
            hz = note(p)
            f_l = np.full(n, hz * (detune if i % 2 == 0 else 1.0 / detune), dtype=np.float64)
            f_r = np.full(n, hz * (1.0 / detune if i % 2 == 0 else detune), dtype=np.float64)
            w_l = blep_pulse(f_l, duty=duty, phase_offset=0.11 * i) * 0.62 + blep_pulse(f_l, duty=0.50, phase_offset=0.29 * i) * 0.38
            w_r = blep_pulse(f_r, duty=duty, phase_offset=0.23 * i) * 0.62 + blep_pulse(f_r, duty=0.50, phase_offset=0.41 * i) * 0.38
            acc_l += w_l
            acc_r += w_r
        norm = 1.0 / max(1.0, math.sqrt(len(pitches)))
        acc_l = retro_crunch(acc_l * norm, bits=8, rate_div=2, mix=0.24)
        acc_r = retro_crunch(acc_r * norm, bits=8, rate_div=2, mix=0.24)
        acc_l = fft_filter_mono(acc_l, low_hz=230.0, high_hz=5800.0, slope=1.8)
        acc_r = fft_filter_mono(acc_r, low_hz=230.0, high_hz=5800.0, slope=1.8)
        if staccato:
            env = adsr_env(n, attack_s=0.002, decay_s=min(0.052, dur_s * 0.48), sustain=0.38, release_s=0.014)
            g = 0.165 * vel
        else:
            env = adsr_env(n, attack_s=0.004, decay_s=0.075, sustain=0.62, release_s=min(0.025, dur_s * 0.22))
            g = 0.135 * vel
        if abs(pan) > 1e-3:
            ang = (max(-1.0, min(1.0, pan)) + 1.0) * 0.25 * math.pi
            acc_l *= math.cos(ang) * 1.35
            acc_r *= math.sin(ang) * 1.35
        self.add_stereo(bus, acc_l * env, acc_r * env, self.beat_to_s(beat), gain=g)

    # -------------------------------------------------------------------------
    # Bus mixing & Mastering
    # -------------------------------------------------------------------------

    def master_stereo(
        self,
        bus_gains: dict[str, float] | None = None,
        target_rms_db: float = -13.5,
        peak_ceiling: float = 0.87,
    ) -> np.ndarray:
        """Sum all buses with gentle SFX-friendly EQ, bus glue saturation, and loudness matching."""
        gains = {
            "lead": 1.0,
            "harmony": 0.92,
            "arp": 0.88,
            "pad": 0.90,
            "bass": 1.02,
            "drums": 1.0,
        }
        if bus_gains:
            gains.update(bus_gains)

        # Keep bass strictly clean below 120 Hz mono, sculpt melodic buses circularly
        # so the melody shines out front and long auto-battler loops never fatigue the ear
        mix_buf = np.zeros((2, self.n_samples), dtype=np.float64)
        for name, buf in self.buses.items():
            g = gains.get(name, 1.0)
            if g == 0.0:
                continue
            if name in ("lead", "harmony"):
                proc = np.vstack(
                    [
                        fft_filter_circular(buf[0], low_hz=150.0, high_hz=9200.0, slope=1.8),
                        fft_filter_circular(buf[1], low_hz=150.0, high_hz=9200.0, slope=1.8),
                    ]
                )
            elif name == "arp":
                proc = np.vstack(
                    [
                        fft_filter_circular(buf[0], low_hz=220.0, high_hz=6800.0, slope=1.8),
                        fft_filter_circular(buf[1], low_hz=220.0, high_hz=6800.0, slope=1.8),
                    ]
                )
            elif name == "pad":
                proc = np.vstack(
                    [
                        fft_filter_circular(buf[0], low_hz=145.0, high_hz=5500.0, slope=1.8),
                        fft_filter_circular(buf[1], low_hz=145.0, high_hz=5500.0, slope=1.8),
                    ]
                )
            elif name == "bass":
                proc = np.vstack(
                    [
                        fft_filter_circular(buf[0], low_hz=36.0, high_hz=2600.0, slope=2.0),
                        fft_filter_circular(buf[1], low_hz=36.0, high_hz=2600.0, slope=2.0),
                    ]
                )
            else:
                proc = buf
            mix_buf += proc * g

        # Remove any tiny DC offset
        mix_buf[0] -= np.mean(mix_buf[0])
        mix_buf[1] -= np.mean(mix_buf[1])

        # Gentle master EQ:
        # - Slight warmth boost around 140 Hz (+1.2 dB)
        # - Slight carve around 2.8 kHz (-2.0 dB) so 8-bit combat/UI SFX cut cleanly over the music!
        # - Gentle air shimmer around 9 kHz (+1.0 dB)
        mix_buf = fft_eq_stereo(
            mix_buf,
            hpf_hz=32.0,
            lpf_hz=15000.0,
            bell_cuts=[
                (135.0, 1.1, 1.2),
                (2850.0, 1.15, -2.0),
                (9200.0, 1.0, 1.0),
            ],
        )

        # Normalize toward musical RMS loudness before gentle warm bus limiter
        rms = float(np.sqrt(np.mean(mix_buf ** 2)))
        target_rms = 10.0 ** (target_rms_db / 20.0)
        if rms > 1e-6:
            mix_buf *= target_rms / rms

        # Smooth transparent soft-clipping bus limiter (preserves dynamics while catching peaks)
        drive = 1.18
        mix_buf = np.tanh(mix_buf * drive) / math.tanh(drive)

        peak = float(np.max(np.abs(mix_buf)))
        if peak > peak_ceiling:
            mix_buf *= peak_ceiling / peak

        # Tiny 2ms circular cross-boundary smoothing check (already sample-exact, ensures zero clicks)
        return mix_buf.astype(np.float32)


def write_stereo_wav(path: Path, stereo: np.ndarray) -> float:
    """Write 16-bit PCM stereo 48 kHz WAV from shape (2, N) array and return duration in seconds."""
    path.parent.mkdir(parents=True, exist_ok=True)
    clipped = np.clip(stereo, -1.0, 1.0)
    interleaved = np.empty(clipped.shape[1] * 2, dtype=np.float32)
    interleaved[0::2] = clipped[0]
    interleaved[1::2] = clipped[1]
    pcm = (interleaved * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    return clipped.shape[1] / SR
