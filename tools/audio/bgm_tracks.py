"""Two original seamlessly-looping 8-bit / 16-bit superhero chiptune BGM tracks
composed specifically for Superhero Pixel Legends.

1. BgmBattle ("HEROES ON PATROL")
   - 136 BPM, D Major / B Minor, 40 bars (~70.6s seamless loop)
   - Upbeat, heroic comic-book arcade theme for Infinite Waves, Story Mode stages,
     and browsing Heroes / Summon / Pets / Gear overlays.

2. BgmBoss ("COSMIC SHOWDOWN")
   - 154 BPM, E Minor (with Phrygian bII & Cosmic C-Minor bridge), 48 bars (~74.8s seamless loop)
   - Urgent, high-stakes boss battle & Celestial Boss Rush theme balancing ominous
     villain brass power with soaring, defiant superhero counter-melodies.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Callable, Sequence

import numpy as np

from bgm_synth import LoopMixer, TempoMap, midi_to_hz, note_to_midi


@dataclass(frozen=True)
class BgmSection:
    name: str
    start_bar: int
    end_bar: int
    mood: str


@dataclass(frozen=True)
class BgmTrackDef:
    id: str
    file_stem: str
    title: str
    subtitle: str
    bpm: float
    bars: int
    key: str
    where_used: str
    description: str
    sections: tuple[BgmSection, ...]
    build: Callable[[], np.ndarray]
    loop_start_bar: int = 0
    tempo_points: tuple[tuple[float, float], ...] | None = None


# Helper type: (pitch_or_None, dur_beats[, vel[, slide_from]])
NoteEvent = tuple


def _render_melody(
    m: LoopMixer,
    start_beat: float,
    events: Sequence[NoteEvent],
    *,
    duty_start: float = 0.25,
    duty_end: float = 0.42,
    vib_cents: float = 15.0,
    pan: float = -0.06,
    wave_mode: str = "pulse",
    bus: str = "lead",
    gain_scale: float = 1.0,
    gate: float = 0.90,
) -> float:
    """Render a sequential list of melodic events starting at `start_beat`."""
    cursor = start_beat
    for ev in events:
        pitch = ev[0]
        dur = float(ev[1])
        vel = float(ev[2]) if len(ev) > 2 else 1.0
        slide_from = ev[3] if len(ev) > 3 else None
        if pitch is not None:
            if wave_mode == "brass":
                m.play_hero_brass(
                    pitch,
                    cursor,
                    dur,
                    vel=vel * gain_scale,
                    vib_cents=vib_cents,
                    slide_from=slide_from,
                    pan=pan,
                    bus=bus,
                    gate=gate,
                )
            elif wave_mode == "sax":
                m.play_sax_lead(
                    pitch,
                    cursor,
                    dur,
                    vel=vel * gain_scale,
                    vib_cents=vib_cents,
                    slide_from=slide_from,
                    pan=pan,
                    bus=bus,
                    gate=gate,
                )
            elif wave_mode == "harpsichord":
                m.play_harpsichord_note(
                    pitch,
                    cursor,
                    dur_beats=dur,
                    vel=vel * gain_scale,
                    pan=pan,
                    bus=bus,
                )
            else:
                m.play_lead_note(
                    pitch,
                    cursor,
                    dur,
                    vel=vel * gain_scale,
                    duty_start=duty_start,
                    duty_end=duty_end,
                    vib_cents=vib_cents,
                    slide_from=slide_from,
                    pan=pan,
                    wave_mode=wave_mode,
                    bus=bus,
                    gate=gate,
                )
        cursor += dur
    return cursor


def _transpose_note(pitch: str, semitones: int) -> str:
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    midi = note_to_midi(pitch) + semitones
    octave = (midi // 12) - 1
    return f"{names[midi % 12]}{octave}"


def _render_arp_bar(
    m: LoopMixer,
    bar: int,
    chord_notes: Sequence[str],
    *,
    pattern: Sequence[int] = (0, 1, 2, 1, 0, 1, 2, 3, 2, 1, 2, 3, 2, 1, 2, 1),
    vel: float = 0.72,
    duty: float = 0.125,
    mode: str = "pulse",
    pan_left: float = -0.36,
    pan_right: float = 0.36,
) -> None:
    """Render a 16th-note stereo-shimmering arpeggio across 1 bar (16 steps)."""
    base_beat = bar * 4.0
    notes_ext = list(chord_notes)
    while len(notes_ext) < 4:
        notes_ext.append(_transpose_note(notes_ext[0], 12))
    for step in range(16):
        idx = pattern[step % len(pattern)] % len(notes_ext)
        # Subtle metric accenting so the arpeggio breathes instead of sounding mechanical
        accent = 1.0 if step % 4 == 0 else (0.82 if step % 2 == 0 else 0.68)
        pan = pan_left if (step // 2) % 2 == 0 else pan_right
        m.play_arp_step(
            notes_ext[idx],
            base_beat + step * 0.25,
            dur_beats=0.25,
            vel=vel * accent,
            duty=duty,
            pan=pan,
            mode=mode,
        )


# =============================================================================
# TRACK 1: BgmBattle — "HEROES ON PATROL" (136 BPM, D Major, 40 Bars)
# =============================================================================


def _battle_drums(m: LoopMixer, bar: int, style: str = "drive") -> None:
    b = bar * 4.0
    if style == "halftime":
        # Airy cosmic breakdown groove
        m.play_kick(b + 0.0, vel=0.92)
        m.play_kick(b + 1.5, vel=0.65)
        m.play_snare(b + 2.0, vel=0.88)
        for s in range(8):
            m.play_hat(b + s * 0.5, vel=0.55 if s % 2 == 0 else 0.36, open_hat=(s == 7))
        return

    if style == "build":
        # Rising heroic build-up
        m.play_kick(b + 0.0, vel=0.95)
        m.play_kick(b + 1.0, vel=0.82)
        m.play_kick(b + 2.0, vel=0.95)
        m.play_kick(b + 3.0, vel=0.88)
        m.play_snare(b + 1.0, vel=0.72)
        m.play_snare(b + 3.0, vel=0.85)
        for s in range(8):
            m.play_hat(b + s * 0.5, vel=0.65 if s % 2 == 0 else 0.48)
        return

    if style == "roll_out":
        # Exciting snare roll turnaround into Finale
        m.play_kick(b + 0.0, vel=1.0)
        m.play_kick(b + 1.0, vel=0.9)
        m.play_snare(b + 1.0, vel=0.95)
        for step in range(8):
            v = 0.55 + 0.07 * step
            m.play_snare(b + 2.0 + step * 0.25, vel=v, tight=(step < 6))
        m.play_kick(b + 3.5, vel=0.95)
        return

    # Standard energetic superhero rock-arcade groove
    m.play_kick(b + 0.0, vel=1.0)
    m.play_kick(b + 1.5, vel=0.78)
    m.play_kick(b + 2.5, vel=0.88)
    m.play_snare(b + 1.0, vel=0.96)
    m.play_snare(b + 3.0, vel=1.0)

    if style == "intense":
        m.play_kick(b + 2.0, vel=0.72)
        # 16th-note energetic hi-hat shimmer
        for s in range(16):
            accent = 0.68 if s % 4 == 0 else (0.50 if s % 2 == 0 else 0.30)
            m.play_hat(b + s * 0.25, vel=accent, open_hat=(s == 14))
    else:
        for s in range(8):
            accent = 0.66 if s % 2 == 0 else 0.44
            m.play_hat(b + s * 0.5, vel=accent, open_hat=(s == 7 and bar % 2 == 1))

    # Crisp superhero fills on phrase boundaries
    if bar in (7, 23):
        m.play_snare(b + 3.5, vel=0.82, tight=True)
        m.play_tom(b + 3.75, pitch_hz=210.0, vel=0.88, pan=0.20)
    elif bar in (15, 39):
        m.play_snare(b + 3.0, vel=1.0)
        m.play_tom(b + 3.25, pitch_hz=240.0, vel=0.88, pan=-0.22)
        m.play_tom(b + 3.50, pitch_hz=185.0, vel=0.92, pan=0.04)
        m.play_tom(b + 3.75, pitch_hz=140.0, vel=0.96, pan=0.26)


def _battle_bass_bar(m: LoopMixer, bar: int, root: str, style: str = "octave") -> None:
    b = bar * 4.0
    oct_up = _transpose_note(root, 12)
    fifth = _transpose_note(root, 7)

    if style == "halftime":
        m.play_bass_note(root, b + 0.0, 1.5, vel=0.92, style="warm")
        m.play_bass_note(fifth, b + 1.5, 0.5, vel=0.75, style="warm")
        m.play_bass_note(oct_up, b + 2.0, 1.25, vel=0.82, style="warm")
        m.play_bass_note(fifth, b + 3.5, 0.5, vel=0.78, style="warm")
        return

    if style == "gallop":
        # Driving rooftop-chase rhythm
        pattern = [
            (root, 0.0, 0.5, 1.0),
            (oct_up, 0.5, 0.5, 0.80),
            (root, 1.0, 0.5, 0.94),
            (root, 1.5, 0.25, 0.72),
            (oct_up, 1.75, 0.25, 0.78),
            (root, 2.0, 0.5, 0.98),
            (fifth, 2.5, 0.5, 0.82),
            (oct_up, 3.0, 0.5, 0.88),
            (fifth, 3.5, 0.5, 0.84),
        ]
        for p, off, dur, vel in pattern:
            m.play_bass_note(p, b + off, dur, vel=vel, style="punch")
        return

    # Classic upbeat NES superhero octave bounce
    pattern = [
        (root, 0.0, 0.5, 1.0),
        (oct_up, 0.5, 0.5, 0.80),
        (root, 1.0, 0.5, 0.92),
        (oct_up, 1.5, 0.5, 0.78),
        (root, 2.0, 0.5, 0.96),
        (oct_up, 2.5, 0.5, 0.80),
        (fifth, 3.0, 0.5, 0.88),
        (oct_up, 3.5, 0.5, 0.82),
    ]
    for p, off, dur, vel in pattern:
        m.play_bass_note(p, b + off, dur, vel=vel, style="punch")


def build_bgm_battle() -> np.ndarray:
    """Build Track 1: HEROES ON PATROL (136 BPM, D Major, 40 bars)."""
    m = LoopMixer(bpm=136.0, total_bars=40)

    # Chord progression per bar: (bass_root, chord_pitches, arp_pitches)
    chords: list[tuple[str, list[str], list[str]]] = [
        # Section A (Bars 0-7): Assemble the Squad
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("B2", ["D4", "F#4", "B4"], ["D5", "F#5", "B5", "D6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        # Section A' (Bars 8-15): Full Team Combo
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("B2", ["D4", "F#4", "B4"], ["D5", "F#5", "B5", "D6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("A2", ["E4", "G4", "C#5"], ["E5", "G5", "A5", "C#6"]),
        # Section B (Bars 16-23): Rooftop Chase
        ("B2", ["D4", "F#4", "B4"], ["D5", "F#5", "B5", "D6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("F#2", ["C#4", "F#4", "A4"], ["C#5", "F#5", "A5", "C#6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("F#2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "D6"]),
        ("A2", ["E4", "G4", "A4", "C#5"], ["E5", "G5", "A5", "C#6"]),
        # Section C (Bars 24-31): Ultimate Charge!
        ("G2", ["D4", "F#4", "G4", "B4"], ["D5", "F#5", "B5", "D6"]),
        ("A2", ["E4", "F#4", "A4", "C#5"], ["E5", "A5", "C#6", "E6"]),
        ("B2", ["D4", "F#4", "A4", "B4"], ["D5", "F#5", "A5", "D6"]),
        ("F#2", ["C#4", "E4", "F#4", "A4"], ["C#5", "E5", "A5", "C#6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("A2", ["E4", "A4", "C#5"], ["E5", "A5", "C#6", "E6"]),
        ("C3", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),  # Heroic bVII lift!
        ("A2", ["E4", "G4", "A4", "C#5"], ["E5", "A5", "C#6", "E6"]),
        # Section A'' (Bars 32-39): Pixel Legends Finale
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("B2", ["D4", "F#4", "B4"], ["D5", "F#5", "B5", "D6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("A2", ["C#4", "E4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("A2", ["E4", "G4", "C#5"], ["E5", "A5", "C#6", "E6"]),
    ]

    # 1) Rhythm section, pads & sparkling arps across all 40 bars
    for bar, (root, pad_notes, arp_notes) in enumerate(chords):
        b = bar * 4.0
        # Crashes on major section starts
        if bar in (0, 8, 16, 24, 28, 32):
            m.play_crash(b, vel=0.78 if bar in (0, 16, 32) else 0.58)

        if 24 <= bar <= 27:
            _battle_drums(m, bar, style="halftime")
            _battle_bass_bar(m, bar, root, style="halftime")
            m.play_pad_chord(pad_notes, b, 3.85, vel=0.82, style="warm")
            _render_arp_bar(m, bar, arp_notes, vel=0.74, mode="bell")
        elif 28 <= bar <= 30:
            _battle_drums(m, bar, style="build")
            _battle_bass_bar(m, bar, root, style="gallop")
            m.play_pad_chord(pad_notes, b, 1.8, vel=0.82, style="brass")
            m.play_pad_chord(pad_notes, b + 2.0, 1.8, vel=0.86, style="brass")
            _render_arp_bar(m, bar, arp_notes, vel=0.70, duty=0.125)
        elif bar == 31:
            _battle_drums(m, bar, style="roll_out")
            _battle_bass_bar(m, bar, root, style="gallop")
            m.play_pad_chord(pad_notes, b, 3.5, vel=0.90, style="brass")
            m.play_riser(b + 1.5, 2.5, vel=0.72)
            _render_arp_bar(m, bar, arp_notes, vel=0.76, duty=0.125)
        elif 16 <= bar <= 23:
            _battle_drums(m, bar, style="intense")
            _battle_bass_bar(m, bar, root, style="gallop")
            # Syncopated superhero brass stabs
            m.play_pad_chord(pad_notes, b + 0.0, 1.25, vel=0.78, style="stab")
            m.play_pad_chord(pad_notes, b + 1.5, 0.9, vel=0.72, style="stab")
            m.play_pad_chord(pad_notes, b + 2.5, 1.25, vel=0.76, style="stab")
            _render_arp_bar(m, bar, arp_notes, vel=0.66, duty=0.125)
        else:
            intense = bar >= 32
            _battle_drums(m, bar, style="intense" if intense else "drive")
            _battle_bass_bar(m, bar, root, style="octave")
            if bar >= 8:
                m.play_pad_chord(pad_notes, b, 3.6, vel=0.66 if intense else 0.56, style="warm")
            _render_arp_bar(
                m,
                bar,
                arp_notes,
                vel=0.64 if intense else 0.52,
                duty=0.125,
            )

    # 2) Heroic Main Melody (Section A: Bars 0-7)
    melody_a: list[NoteEvent] = [
        # Bar 0 (D) — Iconic heroic triad leap!
        ("D5", 0.75, 1.0), ("F#5", 0.75, 0.96), ("A5", 1.0, 1.05, "G5"), ("F#5", 0.5, 0.9), ("A5", 1.0, 1.0),
        # Bar 1 (A)
        ("B5", 0.5, 0.98), ("A5", 0.5, 0.94), ("E5", 1.5, 0.96), ("C#5", 0.5, 0.88), ("E5", 1.0, 0.94),
        # Bar 2 (Bm)
        ("F#5", 0.75, 1.0), ("E5", 0.75, 0.92), ("D5", 1.0, 0.96), ("B4", 0.5, 0.88), ("D5", 1.0, 0.95),
        # Bar 3 (G)
        ("G5", 1.0, 1.02), ("F#5", 0.5, 0.92), ("E5", 0.5, 0.90), ("D5", 1.0, 0.95), ("B4", 0.5, 0.86), ("C#5", 0.5, 0.90),
        # Bar 4 (D) — Octave heroic peak!
        ("D5", 0.75, 1.0), ("F#5", 0.75, 0.98), ("A5", 0.5, 1.02), ("D6", 1.0, 1.08, "B5"), ("B5", 0.5, 0.95), ("A5", 0.5, 0.94),
        # Bar 5 (A)
        ("C#6", 1.0, 1.04), ("B5", 0.5, 0.95), ("A5", 0.5, 0.94), ("E5", 1.5, 0.96), ("F#5", 0.5, 0.92),
        # Bar 6 (G)
        ("G5", 0.75, 1.0), ("A5", 0.75, 0.98), ("B5", 1.0, 1.04), ("A5", 0.5, 0.94), ("G5", 1.0, 0.94),
        # Bar 7 (A) — Crisp pickup into A'
        ("A5", 1.5, 1.02), ("G5", 0.5, 0.90), ("F#5", 0.5, 0.90), ("E5", 0.5, 0.92), ("F#5", 0.5, 0.94), ("G5", 0.5, 0.96),
    ]
    _render_melody(m, 0.0, melody_a, duty_start=0.25, duty_end=0.40, vib_cents=15.0)

    # 3) Section A' (Bars 8-15): Elevated Melody + Harmonized Counter-Voice!
    melody_a2: list[NoteEvent] = [
        # Bar 8 (D)
        ("A5", 0.75, 1.04, "F#5"), ("F#5", 0.75, 0.96), ("A5", 1.0, 1.04), ("B5", 0.5, 0.98), ("A5", 1.0, 1.0),
        # Bar 9 (A)
        ("C#6", 0.5, 1.02), ("B5", 0.5, 0.96), ("A5", 1.0, 1.0), ("E5", 1.0, 0.94), ("A5", 1.0, 0.98),
        # Bar 10 (Bm)
        ("B5", 0.75, 1.04), ("A5", 0.75, 0.96), ("F#5", 1.0, 0.98), ("D5", 0.5, 0.90), ("F#5", 1.0, 0.96),
        # Bar 11 (G)
        ("G5", 0.5, 0.98), ("A5", 0.5, 1.0), ("B5", 1.0, 1.04), ("A5", 0.5, 0.95), ("G5", 0.5, 0.92), ("F#5", 0.5, 0.90), ("E5", 0.5, 0.90),
        # Bar 12 (D)
        ("D5", 0.75, 1.0), ("F#5", 0.75, 0.98), ("A5", 0.5, 1.02), ("D6", 1.25, 1.10, "A5"), ("C#6", 0.25, 0.94), ("B5", 0.5, 0.96),
        # Bar 13 (A)
        ("C#6", 0.75, 1.04), ("B5", 0.75, 0.96), ("A5", 1.0, 1.0), ("E5", 0.75, 0.94), ("A5", 0.75, 0.96),
        # Bar 14 (G)
        ("B5", 1.0, 1.06), ("A5", 0.5, 0.96), ("G5", 0.5, 0.94), ("F#5", 0.5, 0.92), ("G5", 0.5, 0.96), ("A5", 1.0, 1.02),
        # Bar 15 (A7) — Triumph lift into B section
        ("E5", 0.5, 0.94), ("G5", 0.5, 0.96), ("A5", 0.5, 1.0), ("C#6", 1.5, 1.06), ("B5", 0.5, 0.96), ("A5", 0.5, 0.98),
    ]
    harmony_a2: list[NoteEvent] = [
        ("F#5", 0.75, 0.8), ("D5", 0.75, 0.78), ("F#5", 1.0, 0.82), ("G5", 0.5, 0.78), ("F#5", 1.0, 0.80),
        ("A5", 0.5, 0.82), ("G5", 0.5, 0.78), ("E5", 1.0, 0.80), ("C#5", 1.0, 0.76), ("E5", 1.0, 0.78),
        ("F#5", 0.75, 0.82), ("F#5", 0.75, 0.76), ("D5", 1.0, 0.78), ("B4", 0.5, 0.72), ("D5", 1.0, 0.76),
        ("D5", 0.5, 0.78), ("F#5", 0.5, 0.80), ("G5", 1.0, 0.82), ("F#5", 0.5, 0.76), ("D5", 0.5, 0.74), ("D5", 0.5, 0.72), ("B4", 0.5, 0.72),
        ("A4", 0.75, 0.78), ("D5", 0.75, 0.78), ("F#5", 0.5, 0.82), ("A5", 1.25, 0.86), ("A5", 0.25, 0.76), ("G5", 0.5, 0.78),
        ("A5", 0.75, 0.82), ("G5", 0.75, 0.78), ("E5", 1.0, 0.80), ("C#5", 0.75, 0.76), ("E5", 0.75, 0.78),
        ("G5", 1.0, 0.84), ("F#5", 0.5, 0.78), ("D5", 0.5, 0.76), ("D5", 0.5, 0.76), ("D5", 0.5, 0.78), ("F#5", 1.0, 0.80),
        ("C#5", 0.5, 0.76), ("E5", 0.5, 0.78), ("G5", 0.5, 0.80), ("A5", 1.5, 0.84), ("G5", 0.5, 0.78), ("G5", 0.5, 0.78),
    ]
    _render_melody(m, 32.0, melody_a2, duty_start=0.25, duty_end=0.42, vib_cents=16.0)
    _render_melody(
        m,
        32.0,
        harmony_a2,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=10.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.68,
    )

    # 4) Section B (Bars 16-23): Rooftop Chase — Urgent Comic-Book Heroic Stakes
    melody_b: list[NoteEvent] = [
        # Bar 16 (Bm)
        ("B5", 1.0, 1.06, "A5"), ("A5", 0.5, 0.96), ("F#5", 0.5, 0.94), ("B5", 1.0, 1.02), ("D6", 1.0, 1.08),
        # Bar 17 (G)
        ("B5", 0.75, 1.0), ("A5", 0.75, 0.96), ("G5", 1.0, 0.98), ("D5", 0.5, 0.90), ("G5", 1.0, 0.96),
        # Bar 18 (D)
        ("A5", 1.0, 1.04), ("G5", 0.5, 0.94), ("F#5", 0.5, 0.92), ("A5", 1.0, 1.0), ("D6", 1.0, 1.08),
        # Bar 19 (F#m) — Emotional superhero lift!
        ("C#6", 1.5, 1.06), ("B5", 0.5, 0.96), ("A5", 1.0, 1.0), ("F#5", 0.5, 0.92), ("A5", 0.5, 0.94),
        # Bar 20 (G)
        ("B5", 0.75, 1.04), ("C#6", 0.75, 1.02), ("D6", 1.0, 1.08), ("B5", 0.5, 0.96), ("G5", 1.0, 0.96),
        # Bar 21 (D/F#)
        ("A5", 0.75, 1.02), ("B5", 0.75, 1.0), ("A5", 1.0, 1.0), ("F#5", 0.5, 0.92), ("D5", 1.0, 0.94),
        # Bar 22 (Em7)
        ("E5", 0.5, 0.94), ("F#5", 0.5, 0.96), ("G5", 0.5, 1.0), ("A5", 0.5, 1.02), ("B5", 1.0, 1.06), ("G5", 1.0, 0.98),
        # Bar 23 (A7)
        ("A5", 1.5, 1.06), ("B5", 0.5, 1.0), ("C#6", 1.0, 1.08), ("A5", 1.0, 0.98),
    ]
    harmony_b: list[NoteEvent] = [
        ("F#5", 1.0, 0.8), ("F#5", 0.5, 0.76), ("D5", 0.5, 0.74), ("F#5", 1.0, 0.8), ("B5", 1.0, 0.84),
        ("G5", 0.75, 0.78), ("F#5", 0.75, 0.76), ("D5", 1.0, 0.78), ("B4", 0.5, 0.72), ("D5", 1.0, 0.76),
        ("F#5", 1.0, 0.80), ("E5", 0.5, 0.76), ("D5", 0.5, 0.74), ("F#5", 1.0, 0.80), ("A5", 1.0, 0.84),
        ("A5", 1.5, 0.84), ("A5", 0.5, 0.76), ("F#5", 1.0, 0.78), ("C#5", 0.5, 0.72), ("F#5", 0.5, 0.74),
        ("G5", 0.75, 0.82), ("A5", 0.75, 0.80), ("B5", 1.0, 0.84), ("G5", 0.5, 0.76), ("D5", 1.0, 0.76),
        ("F#5", 0.75, 0.80), ("G5", 0.75, 0.78), ("F#5", 1.0, 0.78), ("D5", 0.5, 0.74), ("A4", 1.0, 0.74),
        ("B4", 0.5, 0.74), ("D5", 0.5, 0.76), ("E5", 0.5, 0.78), ("F#5", 0.5, 0.80), ("G5", 1.0, 0.82), ("E5", 1.0, 0.78),
        ("E5", 1.5, 0.82), ("G5", 0.5, 0.78), ("A5", 1.0, 0.84), ("G5", 1.0, 0.78),
    ]
    _render_melody(m, 64.0, melody_b, duty_start=0.18, duty_end=0.32, vib_cents=18.0)
    _render_melody(
        m,
        64.0,
        harmony_b,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=10.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.66,
    )

    # 5) Section C (Bars 24-31): Ultimate Charge! — Bright Bell Breather -> Heroic Lift
    melody_c_soft: list[NoteEvent] = [
        # Bar 24 (Gmaj7)
        ("F#5", 1.5, 0.92), ("G5", 0.5, 0.88), ("B5", 1.5, 0.96), ("A5", 0.5, 0.88),
        # Bar 25 (A6)
        ("E5", 1.5, 0.90), ("F#5", 0.5, 0.88), ("A5", 2.0, 0.96),
        # Bar 26 (Bm7)
        ("D6", 1.5, 0.98, "B5"), ("C#6", 0.5, 0.90), ("B5", 1.0, 0.94), ("A5", 1.0, 0.90),
        # Bar 27 (F#m7)
        ("A5", 2.0, 0.95), ("F#5", 1.0, 0.88), ("E5", 1.0, 0.86),
    ]
    _render_melody(m, 96.0, melody_c_soft, wave_mode="bell", vib_cents=8.0, pan=-0.10, gain_scale=1.08, gate=0.96)
    _render_melody(
        m,
        96.0,
        melody_c_soft,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=14.0,
        pan=0.12,
        bus="harmony",
        gain_scale=0.56,
        gate=0.94,
    )

    # Bars 28-31: Rising Heroic Charge (G -> A -> C (bVII!) -> A7!)
    melody_c_build: list[NoteEvent] = [
        # Bar 28 (G)
        ("G5", 0.5, 0.98), ("A5", 0.5, 1.0), ("B5", 1.0, 1.05), ("D6", 1.0, 1.08), ("B5", 1.0, 1.0),
        # Bar 29 (A)
        ("A5", 0.5, 1.0), ("B5", 0.5, 1.02), ("C#6", 1.0, 1.06), ("E6", 1.0, 1.10), ("C#6", 1.0, 1.02),
        # Bar 30 (C major bVII superhero surprise!)
        ("C6", 0.75, 1.08), ("D6", 0.75, 1.08), ("E6", 1.5, 1.12, "D6"), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0),
        # Bar 31 (A7) — Climactic launch into Finale!
        ("C#6", 1.0, 1.08), ("A5", 0.5, 0.98), ("B5", 0.5, 1.0), ("C#6", 0.5, 1.04), ("B5", 0.5, 1.02), ("A5", 0.5, 1.02), ("G5", 0.5, 1.04),
    ]
    _render_melody(m, 112.0, melody_c_build, duty_start=0.22, duty_end=0.38, vib_cents=18.0)

    # 6) Section A'' (Bars 32-39): Pixel Legends Finale (Full Power + Sparkle Bell Accents!)
    _render_melody(m, 128.0, melody_a, duty_start=0.22, duty_end=0.40, vib_cents=17.0, gain_scale=1.04)
    # Harmonize Finale with rich counter-melody
    harmony_finale: list[NoteEvent] = [
        ("A4", 0.75, 0.8), ("D5", 0.75, 0.8), ("F#5", 1.0, 0.85), ("D5", 0.5, 0.78), ("F#5", 1.0, 0.84),
        ("G5", 0.5, 0.82), ("E5", 0.5, 0.78), ("C#5", 1.5, 0.80), ("A4", 0.5, 0.74), ("C#5", 1.0, 0.78),
        ("D5", 0.75, 0.82), ("C#5", 0.75, 0.78), ("B4", 1.0, 0.80), ("F#4", 0.5, 0.72), ("B4", 1.0, 0.78),
        ("D5", 1.0, 0.82), ("D5", 0.5, 0.76), ("B4", 0.5, 0.74), ("B4", 1.0, 0.78), ("G4", 0.5, 0.72), ("A4", 0.5, 0.76),
        ("A4", 0.75, 0.82), ("D5", 0.75, 0.82), ("F#5", 0.5, 0.84), ("A5", 1.0, 0.90), ("G5", 0.5, 0.80), ("F#5", 0.5, 0.80),
        ("A5", 1.0, 0.86), ("G5", 0.5, 0.80), ("E5", 0.5, 0.78), ("C#5", 1.5, 0.80), ("D5", 0.5, 0.78),
        ("D5", 0.75, 0.82), ("F#5", 0.75, 0.82), ("G5", 1.0, 0.86), ("F#5", 0.5, 0.80), ("D5", 1.0, 0.80),
        ("E5", 1.5, 0.86), ("E5", 0.5, 0.78), ("D5", 0.5, 0.78), ("C#5", 0.5, 0.80), ("D5", 0.5, 0.82), ("E5", 0.5, 0.86),
    ]
    _render_melody(
        m,
        128.0,
        harmony_finale,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=12.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.72,
    )
    # Sparkling comic chime bell accents on heroic peaks in Finale
    bell_peaks: list[tuple[str, float, float]] = [
        ("A5", 129.5, 0.75),
        ("D6", 146.0, 1.0),
        ("C#6", 148.0, 0.75),
        ("B5", 153.5, 1.0),
        ("A5", 156.0, 1.25),
    ]
    for p, bt, dur in bell_peaks:
        m.play_lead_note(p, bt, dur, vel=0.72, wave_mode="bell", pan=0.18, bus="harmony")

    # Stereo slapback ping-pong echo on lead & arp (wraps cleanly around loop!)
    m.apply_ping_pong_echo("lead", delay_beats=0.75, feedback=0.24, wet=0.22, taps=3, lpf_hz=4600.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.20, wet=0.18, taps=2, lpf_hz=5200.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.90,
            "arp": 0.72,
            "pad": 0.88,
            "bass": 1.06,
            "drums": 1.00,
        },
        target_rms_db=-13.8,
        peak_ceiling=0.86,
    )


# =============================================================================
# TRACK 2: BgmBoss — "COSMIC SHOWDOWN" (154 BPM, E Minor, 48 Bars)
# =============================================================================


def _boss_drums(m: LoopMixer, bar: int, style: str = "drive") -> None:
    b = bar * 4.0
    if style == "cosmic_half":
        # Heavy stomping Celestial half-time beat
        m.play_kick(b + 0.0, vel=1.08, heavy=True)
        m.play_kick(b + 0.75, vel=0.72, heavy=True)
        m.play_kick(b + 1.5, vel=0.86, heavy=True)
        m.play_snare(b + 2.0, vel=1.04)
        m.play_tom(b + 3.5, pitch_hz=155.0, vel=0.82, pan=-0.18)
        m.play_tom(b + 3.75, pitch_hz=125.0, vel=0.88, pan=0.20)
        for s in range(8):
            m.play_hat(b + s * 0.5, vel=0.58 if s % 2 == 0 else 0.38, open_hat=(s == 7))
        return

    if style == "roll_out":
        # Relentless boss snare + double-kick build into Overdrive!
        for k in range(4):
            m.play_kick(b + k * 1.0, vel=1.0, heavy=True)
        for step in range(12):
            v = 0.45 + 0.055 * step
            m.play_snare(b + 1.0 + step * 0.25, vel=v, tight=(step < 10))
        return

    # Driving urgent boss battle beat
    m.play_kick(b + 0.0, vel=1.05, heavy=True)
    m.play_kick(b + 0.5, vel=0.76, heavy=True)
    m.play_kick(b + 1.5, vel=0.84, heavy=True)
    m.play_kick(b + 2.0, vel=0.98, heavy=True)
    m.play_kick(b + 2.5, vel=0.82, heavy=True)
    m.play_snare(b + 1.0, vel=1.02)
    m.play_snare(b + 3.0, vel=1.05)

    if style == "overdrive":
        m.play_kick(b + 1.75, vel=0.72, heavy=True)
        m.play_kick(b + 3.5, vel=0.85, heavy=True)
        for s in range(16):
            accent = 0.72 if s % 4 == 0 else (0.54 if s % 2 == 0 else 0.34)
            m.play_hat(b + s * 0.25, vel=accent, open_hat=(s in (6, 14)))
    else:
        for s in range(8):
            accent = 0.70 if s % 2 == 0 else 0.48
            m.play_hat(b + s * 0.5, vel=accent, open_hat=(s == 7))

    # Dramatic boss fills at phrase endings
    if bar in (7, 23, 39):
        m.play_snare(b + 3.25, vel=0.86, tight=True)
        m.play_tom(b + 3.50, pitch_hz=210.0, vel=0.92, pan=-0.16)
        m.play_tom(b + 3.75, pitch_hz=150.0, vel=0.96, pan=0.22)
    elif bar in (15, 47):
        m.play_snare(b + 2.5, vel=0.92, tight=True)
        m.play_snare(b + 2.75, vel=0.95, tight=True)
        m.play_tom(b + 3.0, pitch_hz=260.0, vel=0.94, pan=-0.26)
        m.play_tom(b + 3.25, pitch_hz=210.0, vel=0.96, pan=-0.08)
        m.play_tom(b + 3.50, pitch_hz=165.0, vel=0.98, pan=0.10)
        m.play_tom(b + 3.75, pitch_hz=125.0, vel=1.02, pan=0.28)


def _boss_bass_bar(m: LoopMixer, bar: int, root: str, style: str = "gallop") -> None:
    b = bar * 4.0
    oct_up = _transpose_note(root, 12)
    fifth = _transpose_note(root, 7)

    if style == "cosmic_stomp":
        m.play_bass_note(root, b + 0.0, 1.5, vel=1.02, style="growl")
        m.play_bass_note(root, b + 1.5, 0.5, vel=0.86, style="growl")
        m.play_bass_note(oct_up, b + 2.0, 1.0, vel=0.90, style="growl")
        m.play_bass_note(fifth, b + 3.0, 0.5, vel=0.88, style="growl")
        m.play_bass_note(root, b + 3.5, 0.5, vel=0.92, style="growl")
        return

    if style == "shred":
        # Blazing 8th-note driving bass with octave pops
        notes_8 = [root, root, oct_up, root, fifth, root, oct_up, fifth]
        for i, p in enumerate(notes_8):
            m.play_bass_note(p, b + i * 0.5, 0.5, vel=0.98 if i % 2 == 0 else 0.82, style="growl")
        return

    # Classic heavy arcade boss gallop (1 - a - 2 - & - 3 - a - 4 - &)
    pattern = [
        (root, 0.0, 0.5, 1.04),
        (root, 0.5, 0.25, 0.78),
        (oct_up, 0.75, 0.25, 0.86),
        (root, 1.0, 0.5, 0.96),
        (fifth, 1.5, 0.5, 0.84),
        (root, 2.0, 0.5, 1.02),
        (root, 2.5, 0.25, 0.78),
        (oct_up, 2.75, 0.25, 0.86),
        (root, 3.0, 0.5, 0.94),
        (oct_up, 3.5, 0.5, 0.88),
    ]
    for p, off, dur, vel in pattern:
        m.play_bass_note(p, b + off, dur, vel=vel, style="growl")


def build_bgm_boss() -> np.ndarray:
    """Build Track 2: COSMIC SHOWDOWN (154 BPM, E Minor, 48 bars; loops bars 16-48)."""
    m = LoopMixer(bpm=154.0, total_bars=48, loop_start_bar=16)

    # Chord map: (bass_root, pad_pitches, arp_pitches)
    chords: list[tuple[str, list[str], list[str]]] = [
        # Section A (Bars 0-7): Villain Arrival
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "B5", "G5", "E6"]),
        ("C2", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),  # Phrygian villain menace!
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "A5", "B5"]),
        # Section A' (Bars 8-15): Clash of Titans
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "B5", "G5", "E6"]),
        ("C2", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("B1", ["D#4", "F#4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        # Section B (Bars 16-23): Heroic Stand!
        ("C2", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("D2", ["F#4", "A4", "D5"], ["F#5", "A5", "D6", "F#6"]),
        ("E2", ["G4", "B4", "E5"], ["E5", "G5", "B5", "E6"]),
        ("G2", ["G4", "B4", "D5"], ["G5", "B5", "D6", "G6"]),
        ("C2", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("D2", ["F#4", "A4", "D5"], ["F#5", "A5", "D6", "F#6"]),
        ("B1", ["D#4", "F#4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "A5", "B5"]),
        # Section C (Bars 24-31): Celestial Judgment (Cosmic Modulation to C Minor!)
        ("C2", ["Eb4", "G4", "C5"], ["Eb5", "G5", "C6", "Eb6"]),
        ("Ab1", ["Eb4", "Ab4", "C5"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["F4", "Bb4", "D5"], ["F5", "Bb5", "D6", "F6"]),
        ("G1", ["F4", "G4", "B4", "D5"], ["F5", "G5", "B5", "D6"]),
        ("C2", ["Eb4", "G4", "C5"], ["Eb5", "G5", "C6", "Eb6"]),
        ("Ab1", ["Eb4", "Ab4", "C5"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("A1", ["E4", "A4", "C5"], ["E5", "A5", "C6", "E6"]),   # Pivot back to E Minor!
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        # Section D (Bars 32-39): Overdrive Phase (Shredding Boss Duel!)
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("C2", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("B1", ["D#4", "F#4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("G2", ["D4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("A1", ["E4", "A4", "C5"], ["E5", "A5", "C6", "E6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "A5", "B5"]),
        # Section A'' (Bars 40-47): Final Strike
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "B5", "G5", "E6"]),
        ("C2", ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
        ("E2", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),
        ("D2", ["D4", "F#4", "A4"], ["D5", "F#5", "A5", "D6"]),
        ("B1", ["D#4", "F#4", "A4", "B4"], ["D#5", "F#5", "B5", "D#6"]),
    ]

    # 1) Rhythm section, ominous brass pads & cosmic 16th arps
    for bar, (root, pad_notes, arp_notes) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 8, 16, 24, 32, 40):
            m.play_crash(b, vel=0.86)

        if 24 <= bar <= 27:
            _boss_drums(m, bar, style="cosmic_half")
            _boss_bass_bar(m, bar, root, style="cosmic_stomp")
            m.play_pad_chord(pad_notes, b, 3.8, vel=0.90, style="brass")
            _render_arp_bar(m, bar, arp_notes, vel=0.76, mode="bell")
        elif 28 <= bar <= 30:
            _boss_drums(m, bar, style="drive")
            _boss_bass_bar(m, bar, root, style="gallop")
            m.play_pad_chord(pad_notes, b, 1.75, vel=0.84, style="stab")
            m.play_pad_chord(pad_notes, b + 2.0, 1.75, vel=0.88, style="stab")
            _render_arp_bar(m, bar, arp_notes, vel=0.72, duty=0.125)
        elif bar == 31:
            _boss_drums(m, bar, style="roll_out")
            _boss_bass_bar(m, bar, root, style="shred")
            m.play_pad_chord(pad_notes, b, 3.6, vel=0.96, style="brass")
            m.play_riser(b + 1.0, 3.0, vel=0.82)
            _render_arp_bar(m, bar, arp_notes, vel=0.78, duty=0.125)
        elif 32 <= bar <= 47:
            _boss_drums(m, bar, style="overdrive")
            _boss_bass_bar(m, bar, root, style="shred" if bar < 40 else "gallop")
            m.play_pad_chord(pad_notes, b + 0.0, 1.3, vel=0.82, style="stab")
            m.play_pad_chord(pad_notes, b + 2.0, 1.5, vel=0.80, style="stab")
            _render_arp_bar(m, bar, arp_notes, vel=0.72, duty=0.125)
        elif 16 <= bar <= 23:
            _boss_drums(m, bar, style="drive")
            _boss_bass_bar(m, bar, root, style="shred")
            m.play_pad_chord(pad_notes, b, 3.7, vel=0.84, style="brass")
            _render_arp_bar(m, bar, arp_notes, vel=0.66, duty=0.125)
        else:
            _boss_drums(m, bar, style="drive")
            _boss_bass_bar(m, bar, root, style="gallop")
            if bar >= 8:
                m.play_pad_chord(pad_notes, b + 0.0, 1.4, vel=0.78, style="stab")
                m.play_pad_chord(pad_notes, b + 2.5, 1.2, vel=0.74, style="stab")
            _render_arp_bar(
                m,
                bar,
                arp_notes,
                vel=0.68 if bar >= 8 else 0.56,
                duty=0.125,
            )

    # 2) Section A (Bars 0-7): Iconic Villain Arrival / Boss Riff
    boss_a: list[NoteEvent] = [
        # Bar 0 (Em)
        ("E5", 0.5, 1.05), ("G5", 0.5, 0.98), ("B5", 1.0, 1.08, "A5"), ("A5", 0.5, 0.96), ("G5", 0.5, 0.96), ("F#5", 0.5, 0.94), ("G5", 0.5, 0.98),
        # Bar 1 (Em)
        ("E5", 1.0, 1.02), ("B4", 0.5, 0.92), ("E5", 0.5, 0.96), ("G5", 0.75, 1.02), ("F#5", 0.75, 0.96), ("E5", 0.5, 0.94),
        # Bar 2 (C)
        ("C6", 1.0, 1.08, "B5"), ("B5", 0.5, 0.98), ("A5", 0.5, 0.96), ("G5", 1.0, 1.02), ("E5", 0.5, 0.94), ("G5", 0.5, 0.96),
        # Bar 3 (B7)
        ("F#5", 1.5, 1.04), ("D#5", 0.5, 0.94), ("F#5", 0.5, 0.98), ("A5", 0.5, 1.02), ("B5", 1.0, 1.06),
        # Bar 4 (Em)
        ("E5", 0.5, 1.04), ("G5", 0.5, 0.98), ("B5", 1.0, 1.08), ("E6", 1.0, 1.12, "B5"), ("D6", 0.5, 1.0), ("B5", 0.5, 0.98),
        # Bar 5 (F — Phrygian Villain Bite!!)
        ("C6", 1.0, 1.08), ("A5", 0.5, 1.0), ("F5", 0.5, 0.98), ("A5", 0.75, 1.02), ("C6", 0.75, 1.06), ("A5", 0.5, 0.98),
        # Bar 6 (D)
        ("A5", 1.0, 1.04), ("G5", 0.5, 0.96), ("F#5", 0.5, 0.96), ("D5", 1.0, 0.96), ("F#5", 0.5, 0.94), ("A5", 0.5, 0.98),
        # Bar 7 (B7) — Fierce turn into A'
        ("B5", 1.5, 1.08), ("A5", 0.5, 0.96), ("G5", 0.5, 0.96), ("F#5", 0.5, 0.98), ("D#5", 0.5, 0.96), ("F#5", 0.5, 1.0),
    ]
    _render_melody(m, 0.0, boss_a, duty_start=0.14, duty_end=0.28, vib_cents=18.0)

    # 3) Section A' (Bars 8-15): Clash of Titans — Dual-Lead Harmony!
    boss_a_harm: list[NoteEvent] = [
        ("B4", 0.5, 0.82), ("E5", 0.5, 0.80), ("G5", 1.0, 0.86), ("F#5", 0.5, 0.78), ("E5", 0.5, 0.78), ("D#5", 0.5, 0.76), ("E5", 0.5, 0.80),
        ("B4", 1.0, 0.80), ("G4", 0.5, 0.74), ("B4", 0.5, 0.78), ("E5", 0.75, 0.82), ("D#5", 0.75, 0.78), ("B4", 0.5, 0.76),
        ("G5", 1.0, 0.86), ("G5", 0.5, 0.80), ("E5", 0.5, 0.78), ("E5", 1.0, 0.82), ("C5", 0.5, 0.76), ("E5", 0.5, 0.78),
        ("D#5", 1.5, 0.84), ("B4", 0.5, 0.76), ("D#5", 0.5, 0.78), ("F#5", 0.5, 0.82), ("F#5", 1.0, 0.86),
        ("B4", 0.5, 0.82), ("E5", 0.5, 0.80), ("G5", 1.0, 0.86), ("B5", 1.0, 0.90), ("B5", 0.5, 0.82), ("G5", 0.5, 0.80),
        ("A5", 1.0, 0.88), ("F5", 0.5, 0.80), ("C5", 0.5, 0.78), ("F5", 0.75, 0.84), ("A5", 0.75, 0.86), ("F5", 0.5, 0.80),
        ("F#5", 1.0, 0.84), ("E5", 0.5, 0.78), ("D5", 0.5, 0.78), ("A4", 1.0, 0.78), ("D5", 0.5, 0.76), ("F#5", 0.5, 0.80),
        ("F#5", 1.5, 0.86), ("F#5", 0.5, 0.80), ("E5", 0.5, 0.78), ("D#5", 0.5, 0.80), ("B4", 0.5, 0.78), ("D#5", 0.5, 0.82),
    ]
    _render_melody(m, 32.0, boss_a, duty_start=0.14, duty_end=0.28, vib_cents=18.0)
    _render_melody(
        m,
        32.0,
        boss_a_harm,
        wave_mode="saw",
        vib_cents=12.0,
        pan=0.30,
        bus="harmony",
        gain_scale=0.66,
    )

    # 4) Section B (Bars 16-23): Heroic Stand! — Soaring Defiant Superhero Chorus
    boss_b: list[NoteEvent] = [
        # Bar 16 (C)
        ("G5", 1.0, 1.06, "E5"), ("A5", 0.5, 1.0), ("B5", 0.5, 1.04), ("C6", 1.5, 1.10), ("B5", 0.5, 0.98),
        # Bar 17 (D)
        ("A5", 1.0, 1.04), ("B5", 0.5, 1.0), ("C6", 0.5, 1.04), ("D6", 1.5, 1.12, "C6"), ("C6", 0.5, 1.0),
        # Bar 18 (Em)
        ("B5", 1.5, 1.08), ("A5", 0.5, 0.98), ("G5", 1.0, 1.02), ("E5", 0.5, 0.94), ("G5", 0.5, 0.96),
        # Bar 19 (G)
        ("B5", 1.5, 1.08), ("A5", 0.5, 0.98), ("G5", 1.0, 1.0), ("D5", 1.0, 0.96),
        # Bar 20 (C)
        ("E5", 0.5, 0.96), ("G5", 0.5, 1.0), ("C6", 1.0, 1.08), ("E6", 1.5, 1.14, "C6"), ("D6", 0.5, 1.04),
        # Bar 21 (D)
        ("D6", 1.0, 1.10), ("C6", 0.5, 1.02), ("B5", 0.5, 1.0), ("A5", 1.5, 1.04), ("G5", 0.5, 0.96),
        # Bar 22 (B7)
        ("F#5", 1.0, 1.04), ("A5", 0.5, 1.0), ("B5", 0.5, 1.04), ("D#6", 1.5, 1.12, "B5"), ("C#6", 0.5, 1.02),
        # Bar 23 (B7 -> dramatic descent into Cosmic C Minor!)
        ("B5", 1.5, 1.10), ("A5", 0.5, 1.0), ("G5", 0.5, 0.98), ("F#5", 0.5, 0.98), ("D#5", 0.5, 0.96), ("F#5", 0.5, 1.0),
    ]
    boss_b_harm: list[NoteEvent] = [
        ("E5", 1.0, 0.84), ("E5", 0.5, 0.78), ("G5", 0.5, 0.80), ("G5", 1.5, 0.86), ("G5", 0.5, 0.78),
        ("F#5", 1.0, 0.84), ("G5", 0.5, 0.80), ("A5", 0.5, 0.82), ("A5", 1.5, 0.88), ("A5", 0.5, 0.80),
        ("G5", 1.5, 0.86), ("F#5", 0.5, 0.78), ("E5", 1.0, 0.82), ("B4", 0.5, 0.74), ("E5", 0.5, 0.78),
        ("G5", 1.5, 0.86), ("F#5", 0.5, 0.78), ("D5", 1.0, 0.80), ("B4", 1.0, 0.76),
        ("C5", 0.5, 0.78), ("E5", 0.5, 0.80), ("G5", 1.0, 0.86), ("C6", 1.5, 0.90), ("B5", 0.5, 0.82),
        ("A5", 1.0, 0.86), ("A5", 0.5, 0.80), ("G5", 0.5, 0.78), ("F#5", 1.5, 0.84), ("E5", 0.5, 0.78),
        ("D#5", 1.0, 0.84), ("F#5", 0.5, 0.80), ("F#5", 0.5, 0.82), ("B5", 1.5, 0.88), ("A5", 0.5, 0.80),
        ("F#5", 1.5, 0.86), ("F#5", 0.5, 0.80), ("E5", 0.5, 0.78), ("D#5", 0.5, 0.78), ("B4", 0.5, 0.76), ("D#5", 0.5, 0.80),
    ]
    _render_melody(m, 64.0, boss_b, duty_start=0.25, duty_end=0.45, vib_cents=20.0)
    _render_melody(
        m,
        64.0,
        boss_b_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=12.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.72,
    )

    # 5) Section C (Bars 24-31): Celestial Judgment — Cosmic C Minor Breakdown & Build
    boss_c: list[NoteEvent] = [
        # Bar 24 (Cm) — Ominous Celestial Fanfare
        ("C6", 1.5, 1.06), ("Bb5", 0.5, 0.96), ("G5", 1.0, 1.0), ("Eb5", 0.5, 0.92), ("G5", 0.5, 0.96),
        # Bar 25 (Ab)
        ("Ab5", 1.5, 1.04), ("G5", 0.5, 0.96), ("Eb5", 1.5, 0.98), ("C5", 0.5, 0.92),
        # Bar 26 (Bb)
        ("D5", 0.5, 0.96), ("F5", 0.5, 0.98), ("Bb5", 1.0, 1.04), ("D6", 1.5, 1.10, "Bb5"), ("C6", 0.5, 1.0),
        # Bar 27 (G7)
        ("B5", 2.0, 1.08), ("G5", 1.0, 1.0), ("F5", 0.5, 0.96), ("G5", 0.5, 0.98),
        # Bar 28 (Cm) — Energy surges back!
        ("C6", 0.75, 1.06), ("D6", 0.75, 1.06), ("Eb6", 1.5, 1.12, "D6"), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0),
        # Bar 29 (Ab)
        ("Ab5", 0.75, 1.04), ("Bb5", 0.75, 1.04), ("C6", 1.5, 1.08), ("Bb5", 0.5, 1.0), ("Ab5", 0.5, 0.98),
        # Bar 30 (Am — Pivot back to E Minor!)
        ("A5", 0.5, 1.02), ("B5", 0.5, 1.04), ("C6", 1.0, 1.08), ("E6", 1.0, 1.12), ("C6", 1.0, 1.04),
        # Bar 31 (B7 — Screaming heroic climb into Overdrive!)
        ("B5", 0.5, 1.06), ("C#6", 0.5, 1.08), ("D#6", 1.0, 1.12), ("F#6", 1.0, 1.14), ("D#6", 0.5, 1.06), ("B5", 0.5, 1.06),
    ]
    _render_melody(m, 96.0, boss_c, wave_mode="saw", vib_cents=18.0, gain_scale=0.96)
    # Cosmic FM bell shimmer doubling bars 24-27
    _render_melody(
        m,
        96.0,
        boss_c[:15],
        wave_mode="bell",
        vib_cents=6.0,
        pan=0.22,
        bus="harmony",
        gain_scale=0.72,
    )

    # 6) Section D (Bars 32-39): Overdrive Phase — Blistering 16th/8th Arcade Boss Solo!
    boss_d: list[NoteEvent] = [
        # Bar 32 (Em)
        ("E6", 0.5, 1.08), ("B5", 0.25, 0.94), ("G5", 0.25, 0.94), ("E5", 0.5, 1.0), ("G5", 0.25, 0.96), ("B5", 0.25, 0.98),
        ("E6", 0.5, 1.08), ("D6", 0.5, 1.02), ("B5", 0.5, 1.0), ("G5", 0.5, 0.98),
        # Bar 33 (D)
        ("D6", 0.5, 1.08), ("A5", 0.25, 0.94), ("F#5", 0.25, 0.94), ("D5", 0.5, 1.0), ("F#5", 0.25, 0.96), ("A5", 0.25, 0.98),
        ("D6", 0.5, 1.08), ("C6", 0.5, 1.02), ("A5", 0.5, 1.0), ("F#5", 0.5, 0.98),
        # Bar 34 (C)
        ("C6", 0.5, 1.08), ("G5", 0.25, 0.94), ("E5", 0.25, 0.94), ("C5", 0.5, 1.0), ("E5", 0.25, 0.96), ("G5", 0.25, 0.98),
        ("C6", 0.5, 1.08), ("B5", 0.5, 1.02), ("A5", 0.5, 1.0), ("G5", 0.5, 0.98),
        # Bar 35 (B7)
        ("F#5", 0.5, 1.02), ("A5", 0.5, 1.04), ("B5", 0.5, 1.06), ("D#6", 0.5, 1.10),
        ("F#6", 1.0, 1.14, "D#6"), ("D#6", 0.5, 1.04), ("B5", 0.5, 1.02),
        # Bar 36 (Em)
        ("E6", 0.75, 1.10), ("D6", 0.25, 1.0), ("B5", 0.5, 1.02), ("E6", 0.5, 1.08),
        ("G6", 0.75, 1.14, "E6"), ("F#6", 0.25, 1.04), ("E6", 0.5, 1.06), ("B5", 0.5, 1.02),
        # Bar 37 (G)
        ("D6", 0.75, 1.08), ("C6", 0.25, 1.0), ("B5", 0.5, 1.02), ("G5", 0.5, 1.0),
        ("B5", 0.5, 1.04), ("D6", 0.5, 1.08), ("G6", 0.5, 1.12), ("D6", 0.5, 1.04),
        # Bar 38 (Am)
        ("E6", 0.5, 1.10), ("C6", 0.5, 1.04), ("A5", 0.5, 1.02), ("C6", 0.5, 1.04),
        ("E6", 0.5, 1.10), ("D6", 0.5, 1.06), ("C6", 0.5, 1.04), ("A5", 0.5, 1.02),
        # Bar 39 (B7) — Climactic launch into Final Strike!
        ("B5", 0.5, 1.08), ("D#6", 0.5, 1.10), ("F#6", 1.0, 1.14), ("D#6", 0.5, 1.06), ("B5", 0.5, 1.04), ("A5", 0.5, 1.04), ("F#5", 0.5, 1.04),
    ]
    _render_melody(m, 128.0, boss_d, duty_start=0.125, duty_end=0.22, vib_cents=16.0, gate=0.86)

    # 7) Section A'' (Bars 40-47): Final Strike — Full Ensemble Reprise!
    _render_melody(m, 160.0, boss_a, duty_start=0.14, duty_end=0.28, vib_cents=19.0, gain_scale=1.05)
    _render_melody(
        m,
        160.0,
        boss_a_harm,
        wave_mode="saw",
        vib_cents=12.0,
        pan=0.30,
        bus="harmony",
        gain_scale=0.72,
    )
    # Dramatic Cosmic Bell hits on key downbeats of Final Strike
    for p, bt in [("E6", 160.0), ("C6", 168.0), ("E6", 176.0), ("F6", 180.0), ("B5", 188.0)]:
        m.play_lead_note(p, bt, 1.0, vel=0.76, wave_mode="bell", pan=-0.20, bus="harmony")

    # Stereo ping-pong echo on lead & arp (wraps cleanly across loop seam!)
    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.26, wet=0.22, taps=3, lpf_hz=4800.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.22, wet=0.18, taps=2, lpf_hz=5400.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.92,
            "arp": 0.72,
            "pad": 0.92,
            "bass": 1.08,
            "drums": 1.05,
        },
        target_rms_db=-13.2,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 3: BgmDash — "PIXEL DASH!" (176 BPM, G Minor / Bb Major, 48 Bars)
# Joyful, breathless, bouncy Kirby Gourmet Race–inspired superhero sprint!
# =============================================================================


def _dash_drums(m: LoopMixer, bar: int, style: str = "sprint") -> None:
    b = bar * 4.0
    if style == "roll_out":
        # Exciting racing snare-roll launch into next lap!
        m.play_kick(b + 0.0, vel=1.0)
        m.play_kick(b + 1.0, vel=0.92)
        m.play_kick(b + 2.0, vel=0.98)
        m.play_kick(b + 3.0, vel=1.0)
        for step in range(8):
            m.play_snare(b + 2.0 + step * 0.25, vel=0.52 + 0.07 * step, tight=(step < 6))
        return

    # Brisk bouncy cut-time arcade sprint beat!
    m.play_kick(b + 0.0, vel=1.02)
    m.play_kick(b + 2.0, vel=0.98)
    m.play_snare(b + 1.0, vel=0.96, tight=True)
    m.play_snare(b + 3.0, vel=1.00, tight=True)
    if style == "hyper":
        m.play_kick(b + 1.5, vel=0.72)
        m.play_kick(b + 3.5, vel=0.76)

    for s in range(8):
        accent = 0.66 if s % 2 == 0 else 0.44
        m.play_hat(b + s * 0.5, vel=accent, open_hat=(s == 7 and bar % 2 == 1), pan=-0.20)

    # Playful racing fills on phrase boundaries
    if bar in (7, 23, 39):
        m.play_snare(b + 3.0, vel=1.0, tight=True)
        m.play_snare(b + 3.25, vel=0.74, tight=True)
        m.play_snare(b + 3.5, vel=0.88, tight=True)
        m.play_tom(b + 3.75, pitch_hz=235.0, vel=0.92, pan=0.20)
    elif bar in (15, 47):
        m.play_snare(b + 2.5, vel=0.86, tight=True)
        m.play_tom(b + 3.0, pitch_hz=280.0, vel=0.90, pan=-0.22)
        m.play_tom(b + 3.25, pitch_hz=225.0, vel=0.92, pan=-0.04)
        m.play_tom(b + 3.50, pitch_hz=180.0, vel=0.95, pan=0.12)
        m.play_tom(b + 3.75, pitch_hz=145.0, vel=0.98, pan=0.26)


def _dash_bass_bar(m: LoopMixer, bar: int, root: str, style: str = "oompah") -> None:
    b = bar * 4.0
    fifth = _transpose_note(root, 7)
    oct_up = _transpose_note(root, 12)
    if style == "climb":
        for i, p in enumerate([root, oct_up, root, oct_up, fifth, oct_up, fifth, oct_up]):
            m.play_bass_note(p, b + i * 0.5, 0.5, vel=0.98 if i % 2 == 0 else 0.80, style="punch", gate=0.74)
        return
    # Classic bouncy arcade oom-pah sprint bass (Root - Oct - 5th - Oct)
    notes_bar = [
        (root, 0.0, 0.5, 1.02),
        (oct_up, 0.5, 0.5, 0.78),
        (fifth, 1.0, 0.5, 0.94),
        (oct_up, 1.5, 0.5, 0.78),
        (root, 2.0, 0.5, 1.00),
        (oct_up, 2.5, 0.5, 0.78),
        (fifth, 3.0, 0.5, 0.92),
        (oct_up, 3.5, 0.5, 0.82),
    ]
    for p, off, dur, vel in notes_bar:
        m.play_bass_note(p, b + off, dur, vel=vel, style="punch", gate=0.72)


def _dash_marimba_bar(m: LoopMixer, bar: int, chord_notes: Sequence[str], vel: float = 0.78) -> None:
    """Sparkling offbeat/running woody xylophone sparkles."""
    b = bar * 4.0
    ext = list(chord_notes)
    while len(ext) < 4:
        ext.append(_transpose_note(ext[0], 12))
    pat = (0, 2, 1, 3, 2, 3, 1, 2)
    for i, idx in enumerate(pat):
        pan = -0.32 if i % 2 == 0 else 0.32
        m.play_marimba_note(ext[idx % len(ext)], b + i * 0.5, dur_beats=0.35, vel=vel * (1.0 if i % 2 == 0 else 0.82), pan=pan)


def build_bgm_dash() -> np.ndarray:
    """Build Track 3: PIXEL DASH! (176 BPM, G Minor / Bb Major, 48 bars)."""
    m = LoopMixer(bpm=176.0, total_bars=48)

    # Chord progression: (bass_root, offbeat_brass_chord, marimba_sparkle_notes)
    chords: list[tuple[str, list[str], list[str]]] = [
        # Section A (Bars 0-7): Turbo Dash! (G Minor)
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "D6", "Bb5", "G6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "D5"], ["D5", "F#5", "A5", "D6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "C5", "D5"], ["D5", "F#5", "A5", "C6"]),
        # Section A' (Bars 8-15): Sidekick Sprint
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "D6", "Bb5", "G6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "D5"], ["D5", "F#5", "A5", "D6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),
        ("F2", ["F4", "A4", "C5", "Eb5"], ["F5", "A5", "C6", "Eb6"]),  # Dominant lift into Bb Major!
        # Section B (Bars 16-23): Superstar Chorus! (Sunny Bb Major!)
        ("Bb2", ["F4", "Bb4", "D5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("D2", ["F4", "A4", "D5"], ["D5", "F5", "A5", "D6"]),
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("Bb2", ["F4", "Bb4", "D5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("F2", ["F4", "A4", "C5", "Eb5"], ["F5", "A5", "C6", "F6"]),
        # Section C (Bars 24-31): Speedster Scramble!
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("G2", ["G4", "Bb4", "D5"], ["D5", "G5", "Bb5", "D6"]),
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "D5"], ["D5", "F#5", "A5", "D6"]),
        ("F2", ["F4", "A4", "C5", "Eb5"], ["F5", "A5", "C6", "F6"]),
        # Section D (Bars 32-39): Hyper Lap! (Bb Major Victory Sprint)
        ("Bb2", ["F4", "Bb4", "D5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("F2", ["F4", "A4", "C5"], ["F5", "A5", "C6", "F6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("D2", ["F4", "A4", "D5"], ["D5", "F5", "A5", "D6"]),
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("Bb2", ["F4", "Bb4", "D5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "C5", "D5"], ["D5", "F#5", "A5", "D6"]),  # Pivot right back to Gm!
        # Section A'' (Bars 40-47): Photo Finish!
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "D6", "Bb5", "G6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "D5"], ["D5", "F#5", "A5", "D6"]),
        ("G2", ["G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "G6"]),
        ("Eb2", ["G4", "Bb4", "Eb5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("C2", ["G4", "C5", "Eb5"], ["C5", "Eb5", "G5", "C6"]),
        ("D2", ["F#4", "A4", "C5", "D5"], ["D5", "F#5", "A5", "C6"]),
    ]

    # 1) Bouncy oom-pah brass stabs, bass, marimba sparkles & racing drums
    for bar, (root, brass_notes, marimba_notes) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 8, 16, 24, 32, 40):
            m.play_crash(b, vel=0.76)

        if bar == 31:
            _dash_drums(m, bar, style="roll_out")
            _dash_bass_bar(m, bar, root, style="climb")
            m.play_riser(b + 1.5, 2.5, vel=0.72)
            m.play_pad_chord(brass_notes, b, 3.6, vel=0.88, style="brass")
        else:
            hyper = bar >= 32
            _dash_drums(m, bar, style="hyper" if hyper else "sprint")
            _dash_bass_bar(m, bar, root, style="climb" if 24 <= bar <= 30 else "oompah")
            # Signature bouncy offbeat staccato brass ("boom-CHICK boom-CHICK!")
            for off in (0.5, 1.5, 2.5, 3.5):
                m.play_staccato_brass(
                    brass_notes,
                    b + off,
                    dur_beats=0.38,
                    vel=0.84 if off in (1.5, 3.5) else 0.72,
                    pan=-0.24 if off in (0.5, 2.5) else 0.24,
                )
            if 16 <= bar <= 23 or 32 <= bar <= 39:
                m.play_pad_chord(brass_notes, b, 3.5, vel=0.58, style="warm")

        _dash_marimba_bar(m, bar, marimba_notes, vel=0.82 if bar >= 8 else 0.68)

    # 2) Section A (Bars 0-7): Infectious Playful Bouncy Hero Sprint Hook!
    dash_a: list[NoteEvent] = [
        # Bar 0 (Gm) — Snappy staccato racing motif!
        ("G5", 0.5, 1.04), ("Bb5", 0.5, 1.0), ("D6", 0.5, 1.08), ("C6", 0.5, 0.98),
        ("Bb5", 0.5, 1.02), ("A5", 0.5, 0.96), ("G5", 0.5, 1.0), ("F#5", 0.5, 0.94),
        # Bar 1 (Gm) — Cheeky chromatic bounce!
        ("G5", 0.5, 1.04), ("D5", 0.5, 0.94), ("G5", 0.5, 1.0), ("Bb5", 0.5, 1.04),
        ("D6", 1.0, 1.08, "C#6"), ("Bb5", 0.5, 0.96), ("G5", 0.5, 0.96),
        # Bar 2 (Cm)
        ("C6", 0.5, 1.06), ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.0), ("C6", 0.5, 0.98),
        ("Bb5", 0.5, 0.98), ("A5", 0.5, 0.96), ("G5", 0.5, 0.98), ("C6", 0.5, 1.02),
        # Bar 3 (D7) — Crisp comic stop & hop!
        ("A5", 0.75, 1.04), ("F#5", 0.25, 0.92), ("D5", 0.5, 0.94), ("F#5", 0.5, 0.96),
        ("A5", 0.5, 1.02), ("C6", 0.5, 1.06), ("A5", 0.5, 0.98), ("F#5", 0.5, 0.96),
        # Bar 4 (Gm) — Higher sprint leap!
        ("G5", 0.5, 1.04), ("Bb5", 0.5, 1.0), ("D6", 0.5, 1.08), ("F6", 0.5, 1.12),
        ("Eb6", 0.5, 1.04), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0), ("Bb5", 0.5, 0.98),
        # Bar 5 (Eb)
        ("Eb6", 1.0, 1.10, "D6"), ("Bb5", 0.5, 0.98), ("G5", 0.5, 0.96),
        ("Bb5", 0.5, 1.0), ("Eb6", 0.5, 1.06), ("D6", 0.5, 1.02), ("Bb5", 0.5, 0.98),
        # Bar 6 (Cm)
        ("C6", 0.5, 1.04), ("G5", 0.5, 0.96), ("Eb5", 0.5, 0.94), ("G5", 0.5, 0.98),
        ("C6", 0.5, 1.04), ("D6", 0.5, 1.06), ("Eb6", 0.5, 1.08), ("C6", 0.5, 1.02),
        # Bar 7 (D7) — Cheeky ascending pickup!
        ("D6", 1.0, 1.10), ("A5", 0.5, 0.98), ("F#5", 0.5, 0.96),
        ("D5", 0.5, 0.96), ("E5", 0.5, 0.98), ("F#5", 0.5, 1.02), ("A5", 0.5, 1.06),
    ]
    _render_melody(m, 0.0, dash_a, duty_start=0.22, duty_end=0.36, vib_cents=12.0, gate=0.78)

    # 3) Section A' (Bars 8-15): Sidekick Sprint — Harmonized + Lift into Bb Major!
    dash_a2 = list(dash_a[:46]) + [
        # Bar 14 (F) — Joyous lift into Bb Major!
        ("A5", 0.5, 1.04), ("C6", 0.5, 1.06), ("F6", 1.0, 1.12),
        ("E6", 0.5, 1.04), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0), ("A5", 0.5, 0.98),
        # Bar 15 (F7)
        ("C6", 0.5, 1.06), ("D6", 0.5, 1.08), ("Eb6", 1.0, 1.12),
        ("C6", 0.5, 1.02), ("A5", 0.5, 1.0), ("G5", 0.5, 1.0), ("A5", 0.5, 1.04),
    ]
    dash_a_harm: list[NoteEvent] = [
        ("D5", 0.5, 0.80), ("G5", 0.5, 0.80), ("Bb5", 0.5, 0.86), ("A5", 0.5, 0.78),
        ("G5", 0.5, 0.80), ("F#5", 0.5, 0.76), ("D5", 0.5, 0.78), ("D5", 0.5, 0.74),
        ("D5", 0.5, 0.80), ("Bb4", 0.5, 0.74), ("D5", 0.5, 0.78), ("G5", 0.5, 0.82),
        ("Bb5", 1.0, 0.86), ("G5", 0.5, 0.78), ("D5", 0.5, 0.78),
        ("G5", 0.5, 0.82), ("C6", 0.5, 0.86), ("Bb5", 0.5, 0.80), ("G5", 0.5, 0.78),
        ("G5", 0.5, 0.78), ("F5", 0.5, 0.76), ("Eb5", 0.5, 0.78), ("G5", 0.5, 0.80),
        ("F#5", 0.75, 0.82), ("D5", 0.25, 0.74), ("A4", 0.5, 0.74), ("D5", 0.5, 0.76),
        ("F#5", 0.5, 0.80), ("A5", 0.5, 0.84), ("F#5", 0.5, 0.78), ("D5", 0.5, 0.76),
        ("D5", 0.5, 0.80), ("G5", 0.5, 0.80), ("Bb5", 0.5, 0.86), ("D6", 0.5, 0.88),
        ("C6", 0.5, 0.82), ("Bb5", 0.5, 0.80), ("A5", 0.5, 0.78), ("G5", 0.5, 0.78),
        ("Bb5", 1.0, 0.86), ("G5", 0.5, 0.78), ("Eb5", 0.5, 0.76),
        ("G5", 0.5, 0.78), ("Bb5", 0.5, 0.84), ("Bb5", 0.5, 0.80), ("G5", 0.5, 0.78),
    ]
    dash_a2_harm = dash_a_harm + [
        ("F5", 0.5, 0.82), ("A5", 0.5, 0.84), ("C6", 1.0, 0.88),
        ("C6", 0.5, 0.82), ("Bb5", 0.5, 0.80), ("A5", 0.5, 0.78), ("F5", 0.5, 0.78),
        ("A5", 0.5, 0.82), ("Bb5", 0.5, 0.84), ("C6", 1.0, 0.88),
        ("A5", 0.5, 0.80), ("F5", 0.5, 0.78), ("Eb5", 0.5, 0.78), ("F5", 0.5, 0.82),
    ]
    _render_melody(m, 32.0, dash_a2, duty_start=0.22, duty_end=0.36, vib_cents=13.0, gate=0.78)
    _render_melody(
        m,
        32.0,
        dash_a2_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=8.0,
        pan=0.26,
        bus="harmony",
        gain_scale=0.68,
        gate=0.78,
    )

    # 4) Section B (Bars 16-23): Superstar Chorus! (Sunny, Triumphant Bb Major!)
    dash_b: list[NoteEvent] = [
        # Bar 16 (Bb) — Soaring joyful leap!
        ("Bb5", 0.75, 1.08), ("D6", 0.75, 1.08), ("F6", 1.0, 1.14, "Eb6"), ("D6", 0.5, 1.02), ("F6", 1.0, 1.08),
        # Bar 17 (F)
        ("E6", 0.5, 1.04), ("F6", 0.5, 1.06), ("C6", 1.0, 1.04), ("A5", 0.5, 0.96), ("C6", 0.5, 1.0), ("F6", 1.0, 1.08),
        # Bar 18 (Gm)
        ("D6", 0.75, 1.06), ("C6", 0.75, 1.02), ("Bb5", 1.0, 1.04), ("G5", 0.5, 0.96), ("Bb5", 1.0, 1.02),
        # Bar 19 (Dm)
        ("A5", 1.0, 1.04), ("F5", 0.5, 0.96), ("A5", 0.5, 0.98), ("D6", 1.0, 1.08), ("C6", 0.5, 1.0), ("A5", 0.5, 0.98),
        # Bar 20 (Eb)
        ("Bb5", 0.5, 1.02), ("Eb6", 0.5, 1.08), ("G6", 1.0, 1.14, "F6"), ("F6", 0.5, 1.06), ("Eb6", 0.5, 1.04), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0),
        # Bar 21 (Bb)
        ("D6", 1.0, 1.08), ("Bb5", 0.5, 1.0), ("F5", 0.5, 0.96), ("Bb5", 0.5, 1.02), ("D6", 0.5, 1.06), ("F6", 1.0, 1.10),
        # Bar 22 (Cm)
        ("Eb6", 0.5, 1.06), ("D6", 0.5, 1.02), ("C6", 0.5, 1.02), ("G5", 0.5, 0.98),
        ("C6", 0.5, 1.04), ("D6", 0.5, 1.06), ("Eb6", 0.5, 1.08), ("G6", 0.5, 1.12),
        # Bar 23 (F7)
        ("F6", 1.5, 1.12), ("Eb6", 0.5, 1.02), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0), ("Bb5", 0.5, 1.0), ("A5", 0.5, 1.02),
    ]
    dash_b_harm: list[NoteEvent] = [
        ("F5", 0.75, 0.84), ("Bb5", 0.75, 0.84), ("D6", 1.0, 0.88), ("Bb5", 0.5, 0.80), ("D6", 1.0, 0.86),
        ("C6", 0.5, 0.82), ("C6", 0.5, 0.82), ("A5", 1.0, 0.82), ("F5", 0.5, 0.76), ("A5", 0.5, 0.78), ("C6", 1.0, 0.84),
        ("Bb5", 0.75, 0.84), ("A5", 0.75, 0.80), ("G5", 1.0, 0.82), ("D5", 0.5, 0.76), ("G5", 1.0, 0.80),
        ("F5", 1.0, 0.82), ("D5", 0.5, 0.76), ("F5", 0.5, 0.78), ("A5", 1.0, 0.84), ("A5", 0.5, 0.78), ("F5", 0.5, 0.76),
        ("G5", 0.5, 0.80), ("Bb5", 0.5, 0.84), ("Eb6", 1.0, 0.88), ("D6", 0.5, 0.82), ("C6", 0.5, 0.80), ("Bb5", 0.5, 0.80), ("G5", 0.5, 0.78),
        ("Bb5", 1.0, 0.84), ("F5", 0.5, 0.78), ("D5", 0.5, 0.76), ("F5", 0.5, 0.80), ("Bb5", 0.5, 0.84), ("D6", 1.0, 0.86),
        ("C6", 0.5, 0.82), ("Bb5", 0.5, 0.80), ("G5", 0.5, 0.78), ("Eb5", 0.5, 0.76),
        ("G5", 0.5, 0.80), ("Bb5", 0.5, 0.82), ("C6", 0.5, 0.84), ("Eb6", 0.5, 0.86),
        ("C6", 1.5, 0.86), ("C6", 0.5, 0.80), ("Bb5", 0.5, 0.80), ("A5", 0.5, 0.78), ("G5", 0.5, 0.78), ("F5", 0.5, 0.80),
    ]
    _render_melody(m, 64.0, dash_b, duty_start=0.25, duty_end=0.42, vib_cents=16.0, gate=0.84)
    _render_melody(
        m,
        64.0,
        dash_b_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=10.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.68,
        gate=0.84,
    )

    # 5) Section C (Bars 24-31): Speedster Scramble! — Playful Comic Chase & Chromatic Giggles
    dash_c: list[NoteEvent] = [
        # Bar 24 (Eb)
        ("G5", 0.5, 1.02), ("Bb5", 0.5, 1.04), ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.02),
        ("Eb6", 0.5, 1.06), ("Bb5", 0.5, 1.0), ("G5", 0.5, 0.98), ("Bb5", 0.5, 1.0),
        # Bar 25 (F)
        ("A5", 0.5, 1.04), ("C6", 0.5, 1.06), ("F6", 0.5, 1.10), ("E6", 0.5, 1.04),
        ("F6", 0.5, 1.08), ("C6", 0.5, 1.02), ("A5", 0.5, 0.98), ("C6", 0.5, 1.02),
        # Bar 26 (Gm) — Cheeky chromatic hop!
        ("G5", 0.25, 1.0), ("F#5", 0.25, 0.94), ("G5", 0.25, 1.0), ("A5", 0.25, 1.02),
        ("Bb5", 0.5, 1.06), ("D6", 0.5, 1.10), ("G6", 1.0, 1.14), ("D6", 0.5, 1.02), ("Bb5", 0.5, 1.0),
        # Bar 27 (Gm) — Playful descending cascade!
        ("D6", 0.5, 1.06), ("C#6", 0.5, 1.02), ("C6", 0.5, 1.02), ("B5", 0.5, 1.0),
        ("Bb5", 0.5, 1.02), ("A5", 0.5, 1.0), ("G5", 1.0, 1.04),
        # Bar 28 (Eb)
        ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.04), ("Bb5", 0.5, 1.0), ("G5", 0.5, 0.98),
        ("Eb6", 0.5, 1.08), ("F6", 0.5, 1.10), ("G6", 1.0, 1.14),
        # Bar 29 (Cm)
        ("C6", 0.5, 1.06), ("D6", 0.5, 1.06), ("Eb6", 0.5, 1.08), ("G6", 0.5, 1.12),
        ("F6", 0.5, 1.06), ("Eb6", 0.5, 1.04), ("D6", 0.5, 1.02), ("C6", 0.5, 1.0),
        # Bar 30 (D7)
        ("D6", 0.5, 1.08), ("A5", 0.5, 1.0), ("F#5", 0.5, 0.98), ("A5", 0.5, 1.02),
        ("D6", 0.5, 1.08), ("C6", 0.5, 1.04), ("A5", 0.5, 1.02), ("F#5", 0.5, 1.0),
        # Bar 31 (F7) — Rocket launch into Hyper Lap!
        ("F5", 0.5, 1.02), ("G5", 0.5, 1.04), ("A5", 0.5, 1.06), ("Bb5", 0.5, 1.08),
        ("C6", 0.5, 1.10), ("D6", 0.5, 1.12), ("Eb6", 0.5, 1.14), ("F6", 0.5, 1.16),
    ]
    _render_melody(m, 96.0, dash_c, duty_start=0.18, duty_end=0.30, vib_cents=12.0, gate=0.76)

    # 6) Section D (Bars 32-39): Hyper Lap! (Bb Major Victory Sprint + Chime Bell Doubles!)
    dash_d = list(dash_b[:-6]) + [
        # Bar 39 (D7) — Pivot straight back into Photo Finish (G Minor)!
        ("D6", 1.0, 1.12), ("C6", 0.5, 1.04), ("A5", 0.5, 1.02),
        ("F#5", 0.5, 1.0), ("G5", 0.5, 1.04), ("A5", 0.5, 1.06), ("F#5", 0.5, 1.04),
    ]
    dash_d_harm = list(dash_b_harm[:-6]) + [
        ("A5", 1.0, 0.86), ("A5", 0.5, 0.80), ("F#5", 0.5, 0.78),
        ("D5", 0.5, 0.78), ("E5", 0.5, 0.80), ("F#5", 0.5, 0.82), ("D5", 0.5, 0.82),
    ]
    _render_melody(m, 128.0, dash_d, duty_start=0.22, duty_end=0.38, vib_cents=16.0, gain_scale=1.04, gate=0.84)
    _render_melody(
        m,
        128.0,
        dash_d_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=10.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.70,
        gate=0.84,
    )
    # Sparkling bell highlights on Hyper Lap peaks
    for p, bt in [("F6", 129.5), ("F6", 135.0), ("G6", 145.0), ("F6", 151.0), ("G6", 155.5)]:
        m.play_lead_note(p, bt, 0.75, vel=0.74, wave_mode="bell", pan=-0.22, bus="harmony")

    # 7) Section A'' (Bars 40-47): Photo Finish! (Full Ensemble Return to Turbo Dash)
    dash_a_full_harm = dash_a_harm + [
        ("G5", 0.5, 0.82), ("Eb5", 0.5, 0.76), ("C5", 0.5, 0.74), ("Eb5", 0.5, 0.78),
        ("G5", 0.5, 0.82), ("Bb5", 0.5, 0.84), ("C6", 0.5, 0.86), ("G5", 0.5, 0.80),
        ("A5", 1.0, 0.86), ("F#5", 0.5, 0.78), ("D5", 0.5, 0.76),
        ("A4", 0.5, 0.76), ("C5", 0.5, 0.78), ("D5", 0.5, 0.82), ("F#5", 0.5, 0.86),
    ]
    _render_melody(m, 160.0, dash_a, duty_start=0.20, duty_end=0.34, vib_cents=14.0, gain_scale=1.05, gate=0.78)
    _render_melody(
        m,
        160.0,
        dash_a_full_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=8.0,
        pan=0.26,
        bus="harmony",
        gain_scale=0.72,
        gate=0.78,
    )

    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.20, wet=0.18, taps=2, lpf_hz=4800.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.16, wet=0.14, taps=2, lpf_hz=5600.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.08,
            "harmony": 0.90,
            "arp": 0.80,
            "pad": 0.88,
            "bass": 1.06,
            "drums": 1.02,
        },
        target_rms_db=-13.3,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 4: BgmOverdrive — "OMEGA OVERDRIVE" (172 BPM, D Minor, 48 Bars)
# Blistering Final Boss / Cosmic Apocalypse arcade-metal chiptune!
# =============================================================================


def _overdrive_drums(m: LoopMixer, bar: int, style: str = "thrash") -> None:
    b = bar * 4.0
    if style == "breakdown":
        # Crushing syncopated half-time boss stomp!
        for k_off in (0.0, 0.25, 0.75, 1.5, 2.5, 2.75):
            m.play_kick(b + k_off, vel=1.05 if k_off in (0.0, 1.5) else 0.82, heavy=True)
        m.play_snare(b + 2.0, vel=1.10)
        for s in range(8):
            m.play_hat(b + s * 0.5, vel=0.62 if s % 2 == 0 else 0.40, open_hat=(s == 7))
        if bar % 2 == 1:
            m.play_tom(b + 3.5, pitch_hz=150.0, vel=0.92, pan=-0.20)
            m.play_tom(b + 3.75, pitch_hz=118.0, vel=0.98, pan=0.22)
        return

    if style == "blast_build":
        # Insane double-kick + accelerating snare blast into Shred Solo!
        for step in range(16):
            m.play_kick(b + step * 0.25, vel=0.92 if step % 2 == 0 else 0.74, heavy=True)
        for step in range(12):
            m.play_snare(b + 1.0 + step * 0.25, vel=0.52 + 0.055 * step, tight=(step < 10))
        return

    # Relentless power-metal / arcade-thrash double-kick drum assault!
    if style == "double_kick":
        for step in range(16):
            if step in (0, 1, 2, 3, 6, 7, 8, 9, 10, 11, 14, 15):
                m.play_kick(b + step * 0.25, vel=1.04 if step % 4 == 0 else 0.76, heavy=True)
    else:
        for k_off in (0.0, 0.25, 0.5, 1.5, 1.75, 2.0, 2.25, 2.5, 3.5):
            m.play_kick(b + k_off, vel=1.05 if k_off in (0.0, 2.0) else 0.78, heavy=True)

    m.play_snare(b + 1.0, vel=1.08)
    m.play_snare(b + 3.0, vel=1.10)

    for s in range(8):
        m.play_hat(b + s * 0.5, vel=0.74 if s % 2 == 0 else 0.52, open_hat=(s in (3, 7)), pan=-0.22)

    # Explosive phrase fills
    if bar in (7, 23, 39):
        m.play_snare(b + 3.0, vel=1.08)
        m.play_snare(b + 3.25, vel=0.92, tight=True)
        m.play_tom(b + 3.50, pitch_hz=215.0, vel=0.96, pan=-0.18)
        m.play_tom(b + 3.75, pitch_hz=145.0, vel=1.02, pan=0.22)
    elif bar in (15, 47):
        for step in range(4):
            m.play_snare(b + 2.0 + step * 0.25, vel=0.88 + 0.05 * step, tight=True)
        m.play_tom(b + 3.0, pitch_hz=270.0, vel=0.96, pan=-0.28)
        m.play_tom(b + 3.25, pitch_hz=215.0, vel=0.98, pan=-0.10)
        m.play_tom(b + 3.50, pitch_hz=165.0, vel=1.00, pan=0.10)
        m.play_tom(b + 3.75, pitch_hz=120.0, vel=1.04, pan=0.28)


def _overdrive_rhythm_bar(m: LoopMixer, bar: int, root: str, style: str = "chug") -> None:
    """Pair snarling growl bass with overdriven palm-mute / open power-chord guitar."""
    b = bar * 4.0
    oct_up = _transpose_note(root, 12)
    fifth = _transpose_note(root, 7)
    chord_root = _transpose_note(root, 12)  # D3/Bb2 power-chord register

    if style == "breakdown":
        # Crushing syncopated power-chord slams!
        for off, dur, pm in [(0.0, 0.5, False), (0.75, 0.5, True), (1.5, 0.5, False), (2.5, 0.25, True), (2.75, 0.75, False)]:
            m.play_power_chord(chord_root, b + off, dur_beats=dur, vel=1.02, palm_mute=pm)
            m.play_bass_note(root, b + off, dur, vel=1.04, style="growl")
        return

    if style == "open_chorus":
        # Huge roaring sustained power chords for heroic chorus!
        m.play_power_chord(chord_root, b + 0.0, dur_beats=2.0, vel=0.96, palm_mute=False)
        m.play_power_chord(chord_root, b + 2.0, dur_beats=2.0, vel=0.98, palm_mute=False)
        for i, p in enumerate([root, root, oct_up, root, fifth, root, oct_up, fifth]):
            m.play_bass_note(p, b + i * 0.5, 0.5, vel=1.02 if i % 2 == 0 else 0.84, style="growl")
        return

    # Relentless thrash gallop chug: OPEN - pm - pm - OPEN - pm - pm - OPEN - pm!
    chugs = [
        (0.0, 0.5, False, 1.0),
        (0.5, 0.25, True, 0.82),
        (0.75, 0.25, True, 0.86),
        (1.0, 0.5, False, 0.96),
        (1.5, 0.25, True, 0.82),
        (1.75, 0.25, True, 0.86),
        (2.0, 0.5, False, 1.02),
        (2.5, 0.25, True, 0.84),
        (2.75, 0.25, True, 0.88),
        (3.0, 0.5, False, 0.98),
        (3.5, 0.5, True, 0.90),
    ]
    for off, dur, pm, vel in chugs:
        m.play_power_chord(chord_root, b + off, dur_beats=dur, vel=vel, palm_mute=pm)
        m.play_bass_note(oct_up if (off in (0.75, 2.75)) else root, b + off, dur, vel=vel, style="growl")


def build_bgm_overdrive() -> np.ndarray:
    """Build Track 4: OMEGA OVERDRIVE (172 BPM, D Minor / Phrygian, 48 bars)."""
    m = LoopMixer(bpm=172.0, total_bars=48)

    # Chord map: (bass_root, arp_pitches)
    chords: list[tuple[str, list[str]]] = [
        # Section A (Bars 0-7): Omega Threat (D Minor / Phrygian)
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("D2", ["D5", "A5", "F5", "D6"]),
        ("Bb1", ["D5", "F5", "Bb5", "D6"]),
        ("A1", ["C#5", "E5", "G5", "A5"]),
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("Eb2", ["Eb5", "G5", "Bb5", "Eb6"]),  # Ferocious Phrygian bII!
        ("C2", ["C5", "E5", "G5", "C6"]),
        ("A1", ["C#5", "E5", "A5", "C#6"]),
        # Section A' (Bars 8-15): Limit Break
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("D2", ["D5", "A5", "F5", "D6"]),
        ("Bb1", ["D5", "F5", "Bb5", "D6"]),
        ("A1", ["C#5", "E5", "G5", "A5"]),
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("Eb2", ["Eb5", "G5", "Bb5", "Eb6"]),
        ("C2", ["C5", "E5", "G5", "C6"]),
        ("A1", ["C#5", "E5", "A5", "C#6"]),
        # Section B (Bars 16-23): No Surrender! (Epic Heroic Power-Metal Chorus)
        ("Bb1", ["D5", "F5", "Bb5", "D6"]),
        ("C2", ["E5", "G5", "C6", "E6"]),
        ("D2", ["F5", "A5", "D6", "F6"]),
        ("F2", ["F5", "A5", "C6", "F6"]),
        ("Bb1", ["D5", "F5", "Bb5", "D6"]),
        ("C2", ["E5", "G5", "C6", "E6"]),
        ("A1", ["C#5", "E5", "A5", "C#6"]),
        ("A1", ["C#5", "E5", "G5", "A5"]),
        # Section C (Bars 24-31): Reality Shatter (Brutal Eb-Minor Breakdown -> Pivot to Dm!)
        ("Eb2", ["Eb5", "Gb5", "Bb5", "Eb6"]),
        ("B1", ["Eb5", "Gb5", "B5", "Eb6"]),
        ("Db2", ["F5", "Ab5", "Db6", "F6"]),
        ("Bb1", ["D5", "F5", "Ab5", "Bb5"]),
        ("Eb2", ["Eb5", "Gb5", "Bb5", "Eb6"]),
        ("B1", ["Eb5", "Gb5", "B5", "Eb6"]),
        ("G1", ["D5", "G5", "Bb5", "D6"]),   # Pivot back to D Minor!
        ("A1", ["C#5", "E5", "G5", "A5"]),
        # Section D (Bars 32-39): Infinity Overdrive (Blistering 16th-Note Neo-Classical Shred!)
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("C2", ["E5", "G5", "C6", "E6"]),
        ("Bb1", ["D5", "F5", "Bb5", "D6"]),
        ("A1", ["C#5", "E5", "A5", "C#6"]),
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("F2", ["F5", "A5", "C6", "F6"]),
        ("G1", ["D5", "G5", "Bb5", "D6"]),
        ("A1", ["C#5", "E5", "A5", "C#6"]),
        # Section A'' (Bars 40-47): Final Reckoning
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("D2", ["D5", "A5", "F5", "D6"]),
        ("Bb1", ["D5", "F5", "Bb5", "D6"]),
        ("A1", ["C#5", "E5", "G5", "A5"]),
        ("D2", ["D5", "F5", "A5", "D6"]),
        ("Eb2", ["Eb5", "G5", "Bb5", "Eb6"]),
        ("C2", ["C5", "E5", "G5", "C6"]),
        ("A1", ["C#5", "E5", "A5", "C#6"]),
    ]

    # 1) Crushing power-chord guitars, double-kick drums & furious 16th-note sweeps
    for bar, (root, arp_notes) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44):
            m.play_crash(b, vel=0.90 if bar in (0, 16, 24, 32, 40) else 0.64)

        if 24 <= bar <= 27:
            _overdrive_drums(m, bar, style="breakdown")
            _overdrive_rhythm_bar(m, bar, root, style="breakdown")
            _render_arp_bar(m, bar, arp_notes, vel=0.72, mode="bell")
        elif 28 <= bar <= 30:
            _overdrive_drums(m, bar, style="double_kick")
            _overdrive_rhythm_bar(m, bar, root, style="chug")
            _render_arp_bar(m, bar, arp_notes, vel=0.74, duty=0.125)
        elif bar == 31:
            _overdrive_drums(m, bar, style="blast_build")
            _overdrive_rhythm_bar(m, bar, root, style="chug")
            m.play_riser(b + 0.5, 3.5, vel=0.88)
            _render_arp_bar(m, bar, arp_notes, vel=0.80, duty=0.125)
        elif 16 <= bar <= 23:
            _overdrive_drums(m, bar, style="double_kick")
            _overdrive_rhythm_bar(m, bar, root, style="open_chorus")
            _render_arp_bar(m, bar, arp_notes, vel=0.68, duty=0.125)
        elif 32 <= bar <= 47:
            _overdrive_drums(m, bar, style="double_kick")
            _overdrive_rhythm_bar(m, bar, root, style="chug")
            _render_arp_bar(m, bar, arp_notes, vel=0.74, duty=0.125)
        else:
            _overdrive_drums(m, bar, style="double_kick" if bar >= 8 else "thrash")
            _overdrive_rhythm_bar(m, bar, root, style="chug")
            _render_arp_bar(m, bar, arp_notes, vel=0.68 if bar >= 8 else 0.58, duty=0.125)

    # 2) Section A (Bars 0-7): Omega Threat — Ferocious Harmonic-Minor Assault Riff!
    od_a: list[NoteEvent] = [
        # Bar 0 (Dm)
        ("D5", 0.5, 1.08), ("F5", 0.25, 0.98), ("A5", 0.25, 1.02), ("D6", 0.75, 1.14, "A5"), ("C#6", 0.25, 1.02),
        ("D6", 0.5, 1.08), ("A5", 0.5, 1.02), ("Bb5", 0.5, 1.04), ("A5", 0.5, 1.0),
        # Bar 1 (Dm)
        ("G5", 0.5, 1.02), ("F5", 0.5, 1.0), ("E5", 0.5, 0.98), ("D5", 0.5, 1.02),
        ("F5", 0.5, 1.02), ("A5", 0.5, 1.06), ("G5", 0.5, 1.0), ("F5", 0.5, 0.98),
        # Bar 2 (Bb)
        ("Bb5", 0.75, 1.10, "A5"), ("A5", 0.25, 0.98), ("G5", 0.5, 1.0), ("F5", 0.5, 0.98),
        ("D6", 1.0, 1.12), ("C6", 0.5, 1.04), ("Bb5", 0.5, 1.02),
        # Bar 3 (A7) — Razor harmonic-minor C# bite!
        ("A5", 0.5, 1.06), ("E5", 0.5, 0.98), ("G5", 0.5, 1.02), ("A5", 0.5, 1.06),
        ("C#6", 1.0, 1.14, "B5"), ("A5", 0.5, 1.02), ("G5", 0.5, 1.0),
        # Bar 4 (Dm)
        ("D5", 0.5, 1.08), ("F5", 0.25, 0.98), ("A5", 0.25, 1.02), ("D6", 0.5, 1.12), ("F6", 0.5, 1.16),
        ("E6", 0.5, 1.08), ("D6", 0.5, 1.06), ("C#6", 0.5, 1.04), ("D6", 0.5, 1.08),
        # Bar 5 (Eb — Ferocious Phrygian bII Clash!)
        ("Eb6", 1.0, 1.14, "D6"), ("Bb5", 0.5, 1.02), ("G5", 0.5, 1.0),
        ("Bb5", 0.5, 1.04), ("Eb6", 0.5, 1.10), ("D6", 0.5, 1.06), ("Bb5", 0.5, 1.02),
        # Bar 6 (C)
        ("C6", 0.5, 1.08), ("G5", 0.5, 1.0), ("E5", 0.5, 0.98), ("G5", 0.5, 1.02),
        ("C6", 0.5, 1.08), ("D6", 0.5, 1.10), ("E6", 0.5, 1.12), ("C6", 0.5, 1.04),
        # Bar 7 (A7) — Screaming turnaround!
        ("C#6", 1.0, 1.14), ("A5", 0.5, 1.04), ("G5", 0.5, 1.0),
        ("F5", 0.5, 1.0), ("E5", 0.5, 1.0), ("F5", 0.5, 1.04), ("G5", 0.5, 1.08),
    ]
    _render_melody(m, 0.0, od_a, duty_start=0.125, duty_end=0.24, vib_cents=20.0, gate=0.88)

    # 3) Section A' (Bars 8-15): Limit Break — Screaming Dual-Lead Power-Metal Harmony!
    od_a_harm: list[NoteEvent] = [
        ("A4", 0.5, 0.84), ("D5", 0.25, 0.78), ("F5", 0.25, 0.80), ("A5", 0.75, 0.90), ("A5", 0.25, 0.80),
        ("A5", 0.5, 0.86), ("F5", 0.5, 0.82), ("G5", 0.5, 0.84), ("F5", 0.5, 0.80),
        ("E5", 0.5, 0.82), ("D5", 0.5, 0.80), ("C#5", 0.5, 0.78), ("A4", 0.5, 0.80),
        ("D5", 0.5, 0.82), ("F5", 0.5, 0.84), ("E5", 0.5, 0.80), ("D5", 0.5, 0.78),
        ("F5", 0.75, 0.86), ("F5", 0.25, 0.78), ("D5", 0.5, 0.80), ("D5", 0.5, 0.78),
        ("Bb5", 1.0, 0.90), ("A5", 0.5, 0.82), ("F5", 0.5, 0.80),
        ("E5", 0.5, 0.84), ("C#5", 0.5, 0.78), ("E5", 0.5, 0.80), ("E5", 0.5, 0.84),
        ("A5", 1.0, 0.90), ("G5", 0.5, 0.82), ("E5", 0.5, 0.80),
        ("A4", 0.5, 0.84), ("D5", 0.25, 0.78), ("F5", 0.25, 0.80), ("A5", 0.5, 0.88), ("D6", 0.5, 0.92),
        ("C#6", 0.5, 0.86), ("A5", 0.5, 0.84), ("A5", 0.5, 0.82), ("A5", 0.5, 0.86),
        ("Bb5", 1.0, 0.90), ("G5", 0.5, 0.82), ("Eb5", 0.5, 0.80),
        ("G5", 0.5, 0.82), ("Bb5", 0.5, 0.88), ("Bb5", 0.5, 0.84), ("G5", 0.5, 0.80),
        ("G5", 0.5, 0.84), ("E5", 0.5, 0.80), ("C5", 0.5, 0.78), ("E5", 0.5, 0.80),
        ("G5", 0.5, 0.84), ("Bb5", 0.5, 0.86), ("C6", 0.5, 0.88), ("G5", 0.5, 0.82),
        ("A5", 1.0, 0.90), ("G5", 0.5, 0.82), ("E5", 0.5, 0.80),
        ("D5", 0.5, 0.80), ("C#5", 0.5, 0.80), ("D5", 0.5, 0.82), ("E5", 0.5, 0.86),
    ]
    _render_melody(m, 32.0, od_a, duty_start=0.125, duty_end=0.24, vib_cents=20.0, gate=0.88)
    _render_melody(
        m,
        32.0,
        od_a_harm,
        wave_mode="saw",
        vib_cents=14.0,
        pan=0.30,
        bus="harmony",
        gain_scale=0.74,
        gate=0.88,
    )

    # 4) Section B (Bars 16-23): No Surrender! — Soaring Heroic Desperation Chorus
    od_b: list[NoteEvent] = [
        # Bar 16 (Bb)
        ("F5", 0.75, 1.08), ("A5", 0.75, 1.08), ("Bb5", 1.0, 1.14, "A5"), ("D6", 1.5, 1.16),
        # Bar 17 (C)
        ("C6", 1.0, 1.12), ("Bb5", 0.5, 1.04), ("A5", 0.5, 1.04), ("G5", 1.0, 1.08), ("C6", 1.0, 1.14),
        # Bar 18 (Dm)
        ("D6", 1.5, 1.16, "C6"), ("C6", 0.5, 1.04), ("A5", 1.0, 1.08), ("F5", 0.5, 1.0), ("A5", 0.5, 1.04),
        # Bar 19 (F)
        ("C6", 1.5, 1.14), ("Bb5", 0.5, 1.04), ("A5", 1.0, 1.08), ("F5", 1.0, 1.02),
        # Bar 20 (Bb)
        ("D6", 0.75, 1.12), ("Eb6", 0.75, 1.14), ("F6", 1.5, 1.18, "Eb6"), ("D6", 1.0, 1.10),
        # Bar 21 (C)
        ("E6", 1.0, 1.16), ("D6", 0.5, 1.08), ("C6", 0.5, 1.06), ("G5", 1.0, 1.08), ("C6", 1.0, 1.12),
        # Bar 22 (A7)
        ("C#6", 1.5, 1.16, "B5"), ("A5", 0.5, 1.06), ("E6", 1.5, 1.18), ("D6", 0.5, 1.08),
        # Bar 23 (A7 -> drop into Brutal Eb-Minor Breakdown!)
        ("C#6", 1.0, 1.16), ("B5", 0.5, 1.06), ("A5", 0.5, 1.06), ("G5", 0.5, 1.04), ("F5", 0.5, 1.04), ("E5", 0.5, 1.04), ("G5", 0.5, 1.08),
    ]
    od_b_harm: list[NoteEvent] = [
        ("D5", 0.75, 0.86), ("F5", 0.75, 0.86), ("F5", 1.0, 0.90), ("Bb5", 1.5, 0.92),
        ("G5", 1.0, 0.88), ("G5", 0.5, 0.82), ("E5", 0.5, 0.82), ("E5", 1.0, 0.86), ("G5", 1.0, 0.90),
        ("A5", 1.5, 0.92), ("A5", 0.5, 0.82), ("F5", 1.0, 0.86), ("D5", 0.5, 0.78), ("F5", 0.5, 0.82),
        ("A5", 1.5, 0.90), ("G5", 0.5, 0.82), ("F5", 1.0, 0.84), ("C5", 1.0, 0.80),
        ("Bb5", 0.75, 0.88), ("Bb5", 0.75, 0.88), ("D6", 1.5, 0.94), ("Bb5", 1.0, 0.86),
        ("C6", 1.0, 0.92), ("Bb5", 0.5, 0.84), ("G5", 0.5, 0.82), ("E5", 1.0, 0.84), ("G5", 1.0, 0.88),
        ("A5", 1.5, 0.92), ("G5", 0.5, 0.84), ("C#6", 1.5, 0.94), ("B5", 0.5, 0.86),
        ("A5", 1.0, 0.92), ("G5", 0.5, 0.84), ("E5", 0.5, 0.82), ("E5", 0.5, 0.82), ("D5", 0.5, 0.82), ("C#5", 0.5, 0.82), ("E5", 0.5, 0.86),
    ]
    _render_melody(m, 64.0, od_b, duty_start=0.22, duty_end=0.42, vib_cents=22.0, gate=0.92)
    _render_melody(
        m,
        64.0,
        od_b_harm,
        wave_mode="saw",
        vib_cents=14.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.72,
        gate=0.92,
    )

    # 5) Section C (Bars 24-31): Reality Shatter — Brutal Eb-Minor Breakdown -> Blast Build
    od_c: list[NoteEvent] = [
        # Bar 24 (Ebm)
        ("Eb6", 1.5, 1.14), ("Db6", 0.5, 1.04), ("Bb5", 1.0, 1.08), ("Gb5", 0.5, 1.0), ("Bb5", 0.5, 1.04),
        # Bar 25 (B)
        ("B5", 1.5, 1.12), ("Bb5", 0.5, 1.04), ("Gb5", 1.5, 1.06), ("Eb5", 0.5, 1.0),
        # Bar 26 (Db)
        ("F5", 0.5, 1.04), ("Ab5", 0.5, 1.06), ("Db6", 1.0, 1.12), ("F6", 1.5, 1.16, "Db6"), ("Eb6", 0.5, 1.06),
        # Bar 27 (Bb7)
        ("D6", 2.0, 1.14), ("Bb5", 1.0, 1.06), ("Ab5", 0.5, 1.02), ("Bb5", 0.5, 1.06),
        # Bar 28 (Ebm) — Speed slams back in!
        ("Eb6", 0.5, 1.12), ("F6", 0.5, 1.14), ("Gb6", 1.0, 1.18), ("F6", 0.5, 1.10), ("Eb6", 0.5, 1.08), ("Db6", 0.5, 1.06), ("Bb5", 0.5, 1.04),
        # Bar 29 (B)
        ("B5", 0.5, 1.10), ("Db6", 0.5, 1.12), ("Eb6", 1.0, 1.16), ("Gb6", 1.0, 1.18), ("Eb6", 0.5, 1.10), ("B5", 0.5, 1.06),
        # Bar 30 (Gm — Pivot back to D Minor!)
        ("G5", 0.5, 1.08), ("Bb5", 0.5, 1.10), ("D6", 0.5, 1.14), ("G6", 0.5, 1.18),
        ("F6", 0.5, 1.12), ("D6", 0.5, 1.10), ("Bb5", 0.5, 1.06), ("G5", 0.5, 1.06),
        # Bar 31 (A7 — Chromatic shred ascent into Infinity Overdrive!)
        ("A5", 0.25, 1.06), ("Bb5", 0.25, 1.08), ("B5", 0.25, 1.10), ("C6", 0.25, 1.12),
        ("C#6", 0.5, 1.14), ("E6", 0.5, 1.16), ("G6", 1.0, 1.20), ("E6", 0.5, 1.12), ("C#6", 0.5, 1.12),
    ]
    _render_melody(m, 96.0, od_c, wave_mode="saw", vib_cents=20.0, gain_scale=1.02)
    # Ominous cosmic bells on breakdown hits (bars 24-27)
    _render_melody(m, 96.0, od_c[:15], wave_mode="bell", vib_cents=6.0, pan=-0.24, bus="harmony", gain_scale=0.76)

    # 6) Section D (Bars 32-39): Infinity Overdrive — Blistering 16th-Note Neo-Classical Shred!
    od_d: list[NoteEvent] = [
        # Bar 32 (Dm) — 16th-note Castlevania/DragonForce sweep run!
        ("D6", 0.25, 1.12), ("A5", 0.25, 1.0), ("F5", 0.25, 0.98), ("A5", 0.25, 1.02),
        ("D6", 0.25, 1.12), ("F6", 0.25, 1.16), ("E6", 0.25, 1.08), ("D6", 0.25, 1.06),
        ("C#6", 0.25, 1.08), ("D6", 0.25, 1.10), ("F6", 0.5, 1.16), ("D6", 0.5, 1.08), ("A5", 0.5, 1.04),
        # Bar 33 (C)
        ("C6", 0.25, 1.12), ("G5", 0.25, 1.0), ("E5", 0.25, 0.98), ("G5", 0.25, 1.02),
        ("C6", 0.25, 1.12), ("E6", 0.25, 1.16), ("D6", 0.25, 1.08), ("C6", 0.25, 1.06),
        ("B5", 0.25, 1.06), ("C6", 0.25, 1.08), ("E6", 0.5, 1.16), ("C6", 0.5, 1.08), ("G5", 0.5, 1.04),
        # Bar 34 (Bb)
        ("Bb5", 0.25, 1.10), ("F5", 0.25, 0.98), ("D5", 0.25, 0.96), ("F5", 0.25, 1.0),
        ("Bb5", 0.25, 1.10), ("D6", 0.25, 1.14), ("C6", 0.25, 1.06), ("Bb5", 0.25, 1.04),
        ("A5", 0.25, 1.06), ("Bb5", 0.25, 1.08), ("D6", 0.5, 1.14), ("F6", 0.5, 1.18), ("D6", 0.5, 1.08),
        # Bar 35 (A7) — Harmonic minor sweep!
        ("E6", 0.25, 1.14), ("C#6", 0.25, 1.06), ("A5", 0.25, 1.04), ("G5", 0.25, 1.02),
        ("E5", 0.25, 1.0), ("G5", 0.25, 1.04), ("A5", 0.25, 1.06), ("C#6", 0.25, 1.10),
        ("E6", 0.75, 1.18, "C#6"), ("G6", 0.75, 1.20), ("E6", 0.5, 1.10),
        # Bar 36 (Dm) — High octave shred peak!
        ("F6", 0.5, 1.16), ("E6", 0.25, 1.08), ("D6", 0.25, 1.08), ("A5", 0.5, 1.06), ("D6", 0.5, 1.12),
        ("F6", 0.5, 1.18), ("G6", 0.5, 1.20), ("A6", 0.5, 1.22), ("F6", 0.5, 1.14),
        # Bar 37 (F)
        ("F6", 0.5, 1.16), ("E6", 0.25, 1.08), ("D6", 0.25, 1.08), ("C6", 0.5, 1.10), ("A5", 0.5, 1.06),
        ("C6", 0.5, 1.12), ("F6", 0.5, 1.16), ("E6", 0.5, 1.14), ("C6", 0.5, 1.10),
        # Bar 38 (Gm)
        ("D6", 0.25, 1.12), ("Bb5", 0.25, 1.04), ("G5", 0.25, 1.02), ("Bb5", 0.25, 1.06),
        ("D6", 0.25, 1.12), ("G6", 0.25, 1.18), ("F6", 0.25, 1.12), ("D6", 0.25, 1.10),
        ("G6", 0.5, 1.18), ("F6", 0.5, 1.14), ("D6", 0.5, 1.10), ("Bb5", 0.5, 1.06),
        # Bar 39 (A7) — Climactic shred launch into Final Reckoning!
        ("A5", 0.25, 1.08), ("C#6", 0.25, 1.10), ("E6", 0.25, 1.14), ("G6", 0.25, 1.18),
        ("A6", 1.0, 1.22, "G6"), ("G6", 0.5, 1.14), ("E6", 0.5, 1.12), ("C#6", 0.5, 1.10), ("A5", 0.5, 1.10),
    ]
    _render_melody(m, 128.0, od_d, duty_start=0.125, duty_end=0.20, vib_cents=16.0, gate=0.84)

    # 7) Section A'' (Bars 40-47): Final Reckoning — Maximum-Overload Reprise!
    _render_melody(m, 160.0, od_a, duty_start=0.125, duty_end=0.24, vib_cents=22.0, gain_scale=1.08, gate=0.88)
    _render_melody(
        m,
        160.0,
        od_a_harm,
        wave_mode="saw",
        vib_cents=14.0,
        pan=0.30,
        bus="harmony",
        gain_scale=0.78,
        gate=0.88,
    )
    # Thunderous cosmic bell octave accents on downbeats
    for p, bt in [("D6", 160.0), ("Bb5", 168.0), ("D6", 176.0), ("Eb6", 180.0), ("C#6", 188.0)]:
        m.play_lead_note(p, bt, 1.0, vel=0.82, wave_mode="bell", pan=-0.22, bus="harmony")

    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.26, wet=0.22, taps=3, lpf_hz=4800.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.20, wet=0.16, taps=2, lpf_hz=5200.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.94,
            "arp": 0.70,
            "pad": 0.96,
            "bass": 1.08,
            "drums": 1.08,
        },
        target_rms_db=-12.6,
        peak_ceiling=0.88,
    )


# =============================================================================
# TRACK 5: BgmWeb — "WEB-SLINGER WALTZ" (120 BPM, F Minor / Ab Major, 36 Bars)
# Quirky, mischievous, skittering Spider Dance–inspired trickster groove!
# =============================================================================


def _web_drums(m: LoopMixer, bar: int, style: str = "skitter") -> None:
    b = bar * 4.0
    if style == "solo_break":
        # Cheeky skittering woodblocks + handclap pulse!
        m.play_kick(b + 0.0, vel=0.88)
        m.play_kick(b + 2.0, vel=0.86)
        m.play_clap(b + 1.0, vel=0.92, pan=0.14)
        m.play_clap(b + 3.0, vel=0.96, pan=-0.14)
        for s in range(8):
            pitch = 940.0 if s % 2 == 0 else 720.0
            m.play_woodblock(b + s * 0.5, pitch_hz=pitch, vel=0.72 if s % 2 == 0 else 0.52, pan=-0.28 if s % 2 == 0 else 0.28)
        if bar == 27:
            for step in range(4):
                m.play_snare(b + 3.0 + step * 0.25, vel=0.68 + 0.09 * step, tight=True)
        return

    # Bouncy mischievous trickster beat with offbeat claps & skittering woodblocks!
    m.play_kick(b + 0.0, vel=0.98)
    m.play_kick(b + 1.75, vel=0.68)
    m.play_kick(b + 2.0, vel=0.94)
    m.play_kick(b + 3.5, vel=0.74)
    m.play_snare(b + 1.0, vel=0.88, tight=True)
    m.play_snare(b + 3.0, vel=0.94, tight=True)
    m.play_clap(b + 1.0, vel=0.78, pan=0.16)
    m.play_clap(b + 3.0, vel=0.84, pan=-0.16)

    # Skittering 16th-note spider-leg hats & sneaky woodblock ticks!
    for s in range(16):
        accent = 0.62 if s % 4 == 0 else (0.44 if s % 2 == 0 else 0.26)
        m.play_hat(b + s * 0.25, vel=accent, open_hat=(s in (6, 14)), pan=-0.24)
    if style == "skitter":
        m.play_woodblock(b + 0.5, pitch_hz=880.0, vel=0.64, pan=-0.30)
        m.play_woodblock(b + 2.5, pitch_hz=710.0, vel=0.60, pan=0.30)
        if bar % 2 == 1:
            m.play_woodblock(b + 3.75, pitch_hz=1040.0, vel=0.66, pan=-0.22)

    if bar in (7, 15, 23, 35):
        m.play_clap(b + 3.5, vel=0.88, pan=0.18)
        m.play_tom(b + 3.5, pitch_hz=240.0, vel=0.84, pan=-0.16)
        m.play_tom(b + 3.75, pitch_hz=175.0, vel=0.90, pan=0.20)


def _web_harpsichord_skitter(m: LoopMixer, bar: int, chord_notes: Sequence[str], vel: float = 0.72) -> None:
    """Tip-toeing 16th-note stereo harpsichord arpeggio (like tiny pixel spider legs!)."""
    b = bar * 4.0
    ext = list(chord_notes)
    while len(ext) < 4:
        ext.append(_transpose_note(ext[0], 12))
    pat = (0, 2, 1, 3, 2, 0, 1, 2, 0, 2, 3, 1, 2, 3, 2, 1)
    for step in range(16):
        acc = 1.0 if step % 4 == 0 else (0.78 if step % 2 == 0 else 0.60)
        pan = -0.34 if (step // 2) % 2 == 0 else 0.34
        m.play_harpsichord_note(ext[pat[step] % len(ext)], b + step * 0.25, dur_beats=0.28, vel=vel * acc, pan=pan)


def _web_bass_bar(m: LoopMixer, bar: int, root: str, walk_note: str | None = None) -> None:
    """Bouncy staccato mischievous bass with sneaky chromatic walk-downs."""
    b = bar * 4.0
    oct_up = _transpose_note(root, 12)
    fifth = _transpose_note(root, 7)
    end_note = walk_note if walk_note else fifth
    pat = [
        (root, 0.0, 0.5, 1.0),
        (oct_up, 0.5, 0.25, 0.78),
        (fifth, 1.0, 0.5, 0.90),
        (oct_up, 1.5, 0.25, 0.76),
        (root, 2.0, 0.5, 0.98),
        (oct_up, 2.5, 0.25, 0.78),
        (fifth, 3.0, 0.5, 0.88),
        (end_note, 3.5, 0.5, 0.86),
    ]
    for p, off, dur, vel in pat:
        m.play_bass_note(p, b + off, dur, vel=vel, style="punch", gate=0.68)


def build_bgm_web() -> np.ndarray:
    """Build Track 5: WEB-SLINGER WALTZ (120 BPM, F Minor / Ab Major, 36 bars)."""
    m = LoopMixer(bpm=120.0, total_bars=36)

    # Mischievous harmonic-minor chromatic descent progression:
    # (bass_root, walk_note_at_3.5, stab_chord, harpsichord_notes)
    chords: list[tuple[str, str | None, list[str], list[str]]] = [
        # Section A (Bars 0-7): Sneaky Skitter (Fm -> C7/E -> Eb -> Bb7/D -> Db -> C7 -> Fm)
        ("F2", "E2", ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("E2", "Eb2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        ("Eb2", "D2", ["Eb4", "G4", "Bb4"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("D2", "Db2", ["F4", "Ab4", "Bb4", "D5"], ["F5", "Ab5", "Bb5", "D6"]),
        ("Db2", "C2", ["F4", "Ab4", "Db5"], ["F5", "Ab5", "Db6", "F6"]),
        ("C2", "G2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("F2", "C2", ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("C2", "E2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        # Section A' (Bars 8-15): Silk Trap Groove
        ("F2", "E2", ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("E2", "Eb2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        ("Eb2", "D2", ["Eb4", "G4", "Bb4"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("D2", "Db2", ["F4", "Ab4", "Bb4", "D5"], ["F5", "Ab5", "Bb5", "D6"]),
        ("Db2", "C2", ["F4", "Ab4", "Db5"], ["F5", "Ab5", "Db6", "F6"]),
        ("C2", "G2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("Bb1", "C2", ["F4", "Bb4", "Db5"], ["F5", "Bb5", "Db6", "F6"]),
        ("C2", "C2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        # Section B (Bars 16-23): Web-Swing Showtime! (Theatrical Db -> Eb -> Fm -> Ab!)
        ("Db2", "Eb2", ["F4", "Ab4", "Db5"], ["F5", "Ab5", "Db6", "F6"]),
        ("Eb2", "F2", ["G4", "Bb4", "Eb5"], ["G5", "Bb5", "Eb6", "G6"]),
        ("F2", "G2", ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("Ab2", "G2", ["Eb4", "Ab4", "C5"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Db2", "Eb2", ["F4", "Ab4", "Db5"], ["F5", "Ab5", "Db6", "F6"]),
        ("Eb2", "E2", ["G4", "Bb4", "Eb5"], ["G5", "Bb5", "Eb6", "G6"]),
        ("C2", "G2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        ("C2", "E2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "C6", "E6"]),
        # Section C (Bars 24-27): Eight-Legged Solo! (Cheeky Harpsichord Breakdown)
        ("F2", None, ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("Db2", None, ["F4", "Ab4", "Db5"], ["F5", "Ab5", "Db6", "F6"]),
        ("Bb1", None, ["F4", "Bb4", "Db5"], ["F5", "Bb5", "Db6", "F6"]),
        ("C2", "E2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        # Section A'' (Bars 28-35): Tangled Finale!
        ("F2", "E2", ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("E2", "Eb2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
        ("Eb2", "D2", ["Eb4", "G4", "Bb4"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("D2", "Db2", ["F4", "Ab4", "Bb4", "D5"], ["F5", "Ab5", "Bb5", "D6"]),
        ("Db2", "C2", ["F4", "Ab4", "Db5"], ["F5", "Ab5", "Db6", "F6"]),
        ("C2", "G2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("F2", "Db2", ["F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "F6"]),
        ("C2", "E2", ["E4", "G4", "Bb4", "C5"], ["E5", "G5", "Bb5", "C6"]),
    ]

    for bar, (root, walk, stab, harp_notes) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 8, 16, 28):
            m.play_crash(b, vel=0.68)

        if 24 <= bar <= 27:
            _web_drums(m, bar, style="solo_break")
            _web_bass_bar(m, bar, root, walk)
            _web_harpsichord_skitter(m, bar, harp_notes, vel=0.78)
        else:
            _web_drums(m, bar, style="skitter")
            _web_bass_bar(m, bar, root, walk)
            _web_harpsichord_skitter(m, bar, harp_notes, vel=0.70 if bar >= 8 else 0.60)
            # Playful offbeat staccato brass/clav punches!
            for off in (0.5, 1.5, 2.5, 3.5):
                m.play_staccato_brass(stab, b + off, dur_beats=0.32, vel=0.72, pan=-0.22 if off in (0.5, 2.5) else 0.22)
            if 16 <= bar <= 23:
                m.play_pad_chord(stab, b, 3.6, vel=0.58, style="warm")

    # 1) Section A (Bars 0-7): Quirky Mischievous Staccato Spider-Dance Hook!
    web_a: list[NoteEvent] = [
        # Bar 0 (Fm) — Snappy sneaky staccato leaps!
        ("C6", 0.25, 1.04), ("Ab5", 0.25, 0.96), ("F5", 0.5, 1.02), ("C5", 0.25, 0.92), ("F5", 0.25, 0.96), ("Ab5", 0.5, 1.04),
        ("G5", 0.25, 0.96), ("Ab5", 0.25, 1.02), ("C6", 0.5, 1.08), ("Ab5", 0.5, 0.98), ("F5", 0.5, 0.98),
        # Bar 1 (C7/E) — Cheeky chromatic wink!
        ("E5", 0.5, 1.02), ("G5", 0.25, 0.96), ("Bb5", 0.25, 1.02), ("C6", 0.5, 1.08), ("Bb5", 0.25, 0.98), ("G5", 0.25, 0.94),
        ("E5", 0.5, 1.0), ("F5", 0.25, 0.96), ("G5", 0.25, 1.0), ("Bb5", 0.5, 1.04), ("G5", 0.5, 0.96),
        # Bar 2 (Eb)
        ("Eb5", 0.25, 0.98), ("G5", 0.25, 1.0), ("Bb5", 0.5, 1.06), ("G5", 0.25, 0.96), ("Bb5", 0.25, 1.0), ("Eb6", 0.5, 1.10),
        ("D6", 0.25, 1.02), ("C6", 0.25, 1.0), ("Bb5", 0.5, 1.04), ("G5", 0.5, 0.96), ("Eb5", 0.5, 0.94),
        # Bar 3 (Bb7/D)
        ("D5", 0.5, 1.0), ("F5", 0.25, 0.96), ("Ab5", 0.25, 1.02), ("Bb5", 0.5, 1.06), ("Ab5", 0.25, 0.98), ("F5", 0.25, 0.94),
        ("D6", 0.5, 1.08), ("C6", 0.25, 1.0), ("Bb5", 0.25, 0.98), ("Ab5", 0.5, 1.02), ("F5", 0.5, 0.96),
        # Bar 4 (Db) — Playful bounce up!
        ("Db6", 0.5, 1.08), ("C6", 0.25, 1.0), ("Ab5", 0.25, 0.96), ("F5", 0.5, 1.0), ("Ab5", 0.5, 1.02),
        ("Db6", 0.25, 1.06), ("Eb6", 0.25, 1.08), ("F6", 0.5, 1.14), ("Eb6", 0.5, 1.04), ("Db6", 0.5, 1.02),
        # Bar 5 (C7)
        ("C6", 0.5, 1.08), ("Bb5", 0.25, 1.0), ("G5", 0.25, 0.96), ("E5", 0.5, 1.0), ("G5", 0.5, 1.02),
        ("Bb5", 0.25, 1.04), ("C6", 0.25, 1.06), ("E6", 0.5, 1.12), ("C6", 0.5, 1.04), ("Bb5", 0.5, 1.0),
        # Bar 6 (Fm)
        ("Ab5", 0.5, 1.04), ("G5", 0.25, 0.96), ("F5", 0.25, 0.98), ("C5", 0.5, 0.96), ("F5", 0.5, 1.0),
        ("Ab5", 0.5, 1.04), ("C6", 0.5, 1.08), ("F6", 0.5, 1.12), ("C6", 0.5, 1.04),
        # Bar 7 (C7) — Cheeky chromatic giggle pickup!
        ("E5", 0.25, 0.96), ("F5", 0.25, 0.98), ("F#5", 0.25, 1.0), ("G5", 0.25, 1.02),
        ("Ab5", 0.25, 1.04), ("A5", 0.25, 1.06), ("Bb5", 0.25, 1.08), ("B5", 0.25, 1.10),
        ("C6", 0.5, 1.12), ("G5", 0.5, 1.02), ("E5", 0.5, 1.0), ("G5", 0.5, 1.04),
    ]
    _render_melody(m, 0.0, web_a, duty_start=0.16, duty_end=0.22, vib_cents=10.0, gate=0.68)

    # 2) Section A' (Bars 8-15): Silk Trap Groove — Harmonized Quirky Call & Response!
    web_a_harm: list[NoteEvent] = [
        ("Ab5", 0.25, 0.80), ("F5", 0.25, 0.76), ("C5", 0.5, 0.78), ("Ab4", 0.25, 0.72), ("C5", 0.25, 0.76), ("F5", 0.5, 0.80),
        ("E5", 0.25, 0.76), ("F5", 0.25, 0.78), ("Ab5", 0.5, 0.84), ("F5", 0.5, 0.78), ("C5", 0.5, 0.76),
        ("C5", 0.5, 0.78), ("E5", 0.25, 0.76), ("G5", 0.25, 0.80), ("Bb5", 0.5, 0.84), ("G5", 0.25, 0.78), ("E5", 0.25, 0.74),
        ("C5", 0.5, 0.78), ("D5", 0.25, 0.76), ("E5", 0.25, 0.78), ("G5", 0.5, 0.82), ("E5", 0.5, 0.76),
        ("Bb4", 0.25, 0.76), ("Eb5", 0.25, 0.78), ("G5", 0.5, 0.82), ("Eb5", 0.25, 0.76), ("G5", 0.25, 0.78), ("Bb5", 0.5, 0.86),
        ("Bb5", 0.25, 0.80), ("Ab5", 0.25, 0.78), ("G5", 0.5, 0.80), ("Eb5", 0.5, 0.76), ("Bb4", 0.5, 0.74),
        ("Bb4", 0.5, 0.78), ("D5", 0.25, 0.76), ("F5", 0.25, 0.80), ("Ab5", 0.5, 0.84), ("F5", 0.25, 0.78), ("D5", 0.25, 0.74),
        ("Bb5", 0.5, 0.84), ("Ab5", 0.25, 0.78), ("G5", 0.25, 0.78), ("F5", 0.5, 0.80), ("D5", 0.5, 0.76),
        ("Ab5", 0.5, 0.84), ("Ab5", 0.25, 0.78), ("F5", 0.25, 0.76), ("Db5", 0.5, 0.78), ("F5", 0.5, 0.80),
        ("Ab5", 0.25, 0.82), ("C6", 0.25, 0.84), ("Db6", 0.5, 0.88), ("C6", 0.5, 0.82), ("Ab5", 0.5, 0.80),
        ("G5", 0.5, 0.84), ("G5", 0.25, 0.78), ("E5", 0.25, 0.76), ("C5", 0.5, 0.78), ("E5", 0.5, 0.80),
        ("G5", 0.25, 0.80), ("Bb5", 0.25, 0.82), ("C6", 0.5, 0.86), ("Bb5", 0.5, 0.82), ("G5", 0.5, 0.78),
        ("F5", 0.5, 0.82), ("E5", 0.25, 0.76), ("Db5", 0.25, 0.76), ("Bb4", 0.5, 0.76), ("Db5", 0.5, 0.78),
        ("F5", 0.5, 0.82), ("Bb5", 0.5, 0.86), ("Db6", 0.5, 0.88), ("Bb5", 0.5, 0.82),
        ("C5", 0.25, 0.76), ("D5", 0.25, 0.78), ("Eb5", 0.25, 0.80), ("E5", 0.25, 0.82),
        ("F5", 0.25, 0.82), ("F#5", 0.25, 0.84), ("G5", 0.25, 0.86), ("Ab5", 0.25, 0.88),
        ("Bb5", 0.5, 0.88), ("E5", 0.5, 0.80), ("C5", 0.5, 0.78), ("E5", 0.5, 0.82),
    ]
    _render_melody(m, 32.0, web_a, duty_start=0.16, duty_end=0.22, vib_cents=12.0, gate=0.68)
    _render_melody(
        m,
        32.0,
        web_a_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=8.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.68,
        gate=0.68,
    )

    # 3) Section B (Bars 16-23): Web-Swing Showtime! (Playful Theatrical Dance Chorus)
    web_b: list[NoteEvent] = [
        # Bar 16 (Db)
        ("F5", 0.5, 1.04), ("Ab5", 0.5, 1.04), ("Db6", 1.0, 1.12, "C6"), ("C6", 0.5, 1.02), ("Bb5", 0.5, 1.0), ("Ab5", 0.5, 1.0), ("F5", 0.5, 0.98),
        # Bar 17 (Eb)
        ("G5", 0.5, 1.04), ("Bb5", 0.5, 1.04), ("Eb6", 1.0, 1.14, "D6"), ("D6", 0.5, 1.04), ("C6", 0.5, 1.02), ("Bb5", 0.5, 1.0), ("G5", 0.5, 0.98),
        # Bar 18 (Fm)
        ("Ab5", 0.75, 1.08), ("G5", 0.25, 0.98), ("F5", 0.5, 1.02), ("C6", 0.5, 1.08),
        ("F6", 1.0, 1.14, "Eb6"), ("Eb6", 0.5, 1.04), ("C6", 0.5, 1.02),
        # Bar 19 (Ab)
        ("Eb6", 1.0, 1.12), ("C6", 0.5, 1.02), ("Ab5", 0.5, 1.0), ("C6", 0.5, 1.04), ("Eb6", 0.5, 1.08), ("C6", 0.5, 1.02), ("Ab5", 0.5, 0.98),
        # Bar 20 (Db)
        ("Db6", 0.5, 1.08), ("F6", 0.5, 1.12), ("Ab6", 1.0, 1.16, "G6"), ("F6", 0.5, 1.08), ("Eb6", 0.5, 1.04), ("Db6", 0.5, 1.04), ("C6", 0.5, 1.02),
        # Bar 21 (Eb)
        ("Eb6", 0.5, 1.10), ("G6", 0.5, 1.14), ("F6", 0.5, 1.08), ("Eb6", 0.5, 1.04),
        ("D6", 0.5, 1.04), ("Eb6", 0.5, 1.06), ("Bb5", 1.0, 1.04),
        # Bar 22 (C7)
        ("C6", 0.5, 1.08), ("B5", 0.25, 1.0), ("C6", 0.25, 1.04), ("E6", 0.5, 1.12), ("G6", 0.5, 1.14),
        ("E6", 0.5, 1.08), ("C6", 0.5, 1.04), ("Bb5", 0.5, 1.02), ("G5", 0.5, 1.0),
        # Bar 23 (C7) — Theatrical pause & snap into Spider Solo!
        ("E5", 0.5, 1.02), ("G5", 0.5, 1.04), ("Bb5", 0.5, 1.08), ("C6", 1.0, 1.12), ("Bb5", 0.5, 1.0), ("G5", 0.5, 1.0), ("E5", 0.5, 0.98),
    ]
    _render_melody(m, 64.0, web_b, duty_start=0.22, duty_end=0.38, vib_cents=16.0, gate=0.82)
    # Sparkling bell doubles on Chorus accents
    for p, bt in [("Db6", 65.0), ("Eb6", 69.0), ("F6", 74.0), ("Ab6", 81.0), ("G6", 89.5)]:
        m.play_lead_note(p, bt, 0.75, vel=0.72, wave_mode="bell", pan=0.24, bus="harmony")

    # 4) Section C (Bars 24-27): Eight-Legged Solo! (Virtuoso Harpsichord Spider Run!)
    web_solo: list[NoteEvent] = [
        # Bar 24 (Fm)
        ("F5", 0.25, 1.06), ("G5", 0.25, 1.02), ("Ab5", 0.25, 1.06), ("C6", 0.25, 1.10),
        ("F6", 0.25, 1.14), ("E6", 0.25, 1.06), ("F6", 0.25, 1.12), ("C6", 0.25, 1.06),
        ("Ab5", 0.25, 1.04), ("G5", 0.25, 1.0), ("Ab5", 0.25, 1.04), ("F5", 0.25, 1.02),
        ("C5", 0.25, 0.98), ("F5", 0.25, 1.02), ("Ab5", 0.25, 1.06), ("C6", 0.25, 1.08),
        # Bar 25 (Db)
        ("Db6", 0.25, 1.10), ("C6", 0.25, 1.04), ("Db6", 0.25, 1.08), ("F6", 0.25, 1.14),
        ("Ab6", 0.5, 1.16), ("F6", 0.25, 1.08), ("Db6", 0.25, 1.06),
        ("C6", 0.25, 1.04), ("Bb5", 0.25, 1.02), ("Ab5", 0.25, 1.02), ("F5", 0.25, 1.0),
        ("Db5", 0.25, 0.98), ("F5", 0.25, 1.02), ("Ab5", 0.25, 1.06), ("Db6", 0.25, 1.10),
        # Bar 26 (Bbm)
        ("Bb5", 0.25, 1.08), ("Db6", 0.25, 1.08), ("F6", 0.25, 1.14), ("Eb6", 0.25, 1.06),
        ("Db6", 0.25, 1.06), ("C6", 0.25, 1.04), ("Bb5", 0.25, 1.04), ("Ab5", 0.25, 1.02),
        ("G5", 0.25, 1.02), ("Ab5", 0.25, 1.04), ("Bb5", 0.25, 1.08), ("Db6", 0.25, 1.10),
        ("F6", 0.5, 1.14), ("Db6", 0.5, 1.06),
        # Bar 27 (C7) — Rapid chromatic launch into Finale!
        ("C6", 0.25, 1.10), ("B5", 0.25, 1.04), ("Bb5", 0.25, 1.04), ("A5", 0.25, 1.02),
        ("G5", 0.25, 1.04), ("Ab5", 0.25, 1.06), ("A5", 0.25, 1.08), ("Bb5", 0.25, 1.10),
        ("B5", 0.25, 1.12), ("C6", 0.25, 1.14), ("D6", 0.25, 1.14), ("E6", 0.25, 1.16),
        ("G6", 0.5, 1.18), ("E6", 0.25, 1.10), ("C6", 0.25, 1.10),
    ]
    _render_melody(m, 96.0, web_solo, wave_mode="harpsichord", pan=-0.06, bus="lead", gain_scale=1.22)

    # 5) Section A'' (Bars 28-35): Tangled Finale! (Full Dual-Clav Reprise!)
    _render_melody(m, 112.0, web_a, duty_start=0.16, duty_end=0.22, vib_cents=12.0, gain_scale=1.05, gate=0.68)
    _render_melody(
        m,
        112.0,
        web_a_harm,
        duty_start=0.50,
        duty_end=0.50,
        vib_cents=10.0,
        pan=0.28,
        bus="harmony",
        gain_scale=0.72,
        gate=0.68,
    )

    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.22, wet=0.18, taps=2, lpf_hz=4600.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.375, feedback=0.18, wet=0.16, taps=2, lpf_hz=5200.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.90,
            "arp": 0.82,
            "pad": 0.84,
            "bass": 1.05,
            "drums": 1.00,
        },
        target_rms_db=-13.3,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 6: BgmJustice — "SPEAR OF VALOR" (136 BPM, C Minor, 40 Bars)
# Heroic marching brass fanfare & baroque harpsichord (Spear of Justice inspired)!
# =============================================================================


def _justice_drums(m: LoopMixer, bar: int, style: str = "march") -> None:
    b = bar * 4.0
    if style == "roll_out":
        # Thunderous military snare gallop into Justice Prevails!
        for k in range(4):
            m.play_kick(b + k * 1.0, vel=1.04, heavy=True)
        for step in range(16):
            m.play_snare(b + step * 0.25, vel=0.48 + 0.042 * step, tight=(step < 14))
        return

    # Iconic Spear-of-Justice heroic warrior march cadence!
    m.play_kick(b + 0.0, vel=1.04, heavy=True)
    m.play_kick(b + 1.5, vel=0.82, heavy=True)
    m.play_kick(b + 2.0, vel=0.98, heavy=True)
    m.play_kick(b + 3.5, vel=0.84, heavy=True)
    # Crisp military snare + 16th ghost drag ("ta-ka-DA ... ta-ka-DA")
    m.play_snare(b + 0.75, vel=0.56, tight=True)
    m.play_snare(b + 1.0, vel=1.04)
    m.play_snare(b + 2.75, vel=0.58, tight=True)
    m.play_snare(b + 3.0, vel=1.06)
    if style == "glory":
        m.play_snare(b + 1.75, vel=0.52, tight=True)
        m.play_snare(b + 3.75, vel=0.62, tight=True)

    for s in range(8):
        m.play_hat(b + s * 0.5, vel=0.68 if s % 2 == 0 else 0.44, open_hat=(s == 7), pan=-0.20)

    if bar in (7, 23):
        m.play_snare(b + 3.25, vel=0.86, tight=True)
        m.play_tom(b + 3.50, pitch_hz=205.0, vel=0.92, pan=-0.16)
        m.play_tom(b + 3.75, pitch_hz=145.0, vel=0.98, pan=0.20)
    elif bar in (15, 39):
        m.play_snare(b + 2.5, vel=0.90, tight=True)
        m.play_tom(b + 3.0, pitch_hz=255.0, vel=0.94, pan=-0.24)
        m.play_tom(b + 3.25, pitch_hz=200.0, vel=0.96, pan=-0.06)
        m.play_tom(b + 3.50, pitch_hz=155.0, vel=0.98, pan=0.10)
        m.play_tom(b + 3.75, pitch_hz=120.0, vel=1.02, pan=0.26)


def _justice_bass_bar(m: LoopMixer, bar: int, root: str) -> None:
    b = bar * 4.0
    oct_up = _transpose_note(root, 12)
    fifth = _transpose_note(root, 7)
    # Galloping warrior bass!
    pat = [
        (root, 0.0, 0.5, 1.04),
        (root, 0.5, 0.25, 0.78),
        (oct_up, 0.75, 0.25, 0.86),
        (root, 1.0, 0.5, 0.96),
        (fifth, 1.5, 0.5, 0.86),
        (root, 2.0, 0.5, 1.02),
        (root, 2.5, 0.25, 0.78),
        (oct_up, 2.75, 0.25, 0.86),
        (fifth, 3.0, 0.5, 0.94),
        (oct_up, 3.5, 0.5, 0.88),
    ]
    for p, off, dur, vel in pat:
        m.play_bass_note(p, b + off, dur, vel=vel, style="punch")


def _justice_baroque_bar(m: LoopMixer, bar: int, chord_notes: Sequence[str], vel: float = 0.74) -> None:
    """Rapid 16th-note baroque harpsichord cascades (classic Undyne intensity!)."""
    b = bar * 4.0
    ext = list(chord_notes)
    while len(ext) < 4:
        ext.append(_transpose_note(ext[0], 12))
    pat = (0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 1, 0, 2)
    for step in range(16):
        acc = 1.0 if step % 4 == 0 else (0.80 if step % 2 == 0 else 0.64)
        pan = -0.34 if (step // 4) % 2 == 0 else 0.34
        m.play_harpsichord_note(ext[pat[step] % len(ext)], b + step * 0.25, dur_beats=0.30, vel=vel * acc, pan=pan)


def build_bgm_justice() -> np.ndarray:
    """Build Track 6: SPEAR OF VALOR (136 BPM, C Minor, 40 bars)."""
    m = LoopMixer(bpm=136.0, total_bars=40)

    # Noble warrior minor progression: (bass_root, brass_pad, baroque_notes)
    chords: list[tuple[str, list[str], list[str]]] = [
        # Section A (Bars 0-7): Stand Your Ground!
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # Section A' (Bars 8-15): Unbreakable Shield
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # Section B (Bars 16-23): Rally the Legends! (Soaring Defiant Anthem)
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Eb2", ["Eb4", "G4", "Bb4"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # Section C (Bars 24-31): Baroque Duel (Descending Warrior Bass Cascade!)
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("B1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("A1", ["C4", "F4", "A4"], ["C5", "F5", "A5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("G1", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # Section A'' (Bars 32-39): Justice Prevails! (Full Glory Finale)
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
    ]

    for bar, (root, pad_notes, baroq) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 8, 16, 24, 32):
            m.play_crash(b, vel=0.86)
        if bar == 31:
            _justice_drums(m, bar, style="roll_out")
            m.play_riser(b + 1.0, 3.0, vel=0.78)
        else:
            _justice_drums(m, bar, style="glory" if bar >= 16 else "march")
        _justice_bass_bar(m, bar, root)
        _justice_baroque_bar(m, bar, baroq, vel=0.78 if bar >= 24 else 0.68)
        m.play_pad_chord(pad_notes, b, 3.7, vel=0.78 if bar >= 16 else 0.66, style="brass")

    # 1) Section A (Bars 0-7): Iconic Bold Heroic Trumpet Fanfare!
    jus_a: list[NoteEvent] = [
        # Bar 0 (Cm) — Commanding trumpet warrior call!
        ("C5", 0.5, 1.06), ("G5", 1.0, 1.12, "F5"), ("F5", 0.5, 1.0), ("Eb5", 0.5, 1.0), ("D5", 0.5, 0.98), ("Eb5", 0.5, 1.02), ("G5", 0.5, 1.06),
        # Bar 1 (Ab)
        ("Ab5", 1.0, 1.10), ("G5", 0.5, 1.0), ("Eb5", 0.5, 0.98), ("C5", 1.0, 1.0), ("Eb5", 0.5, 0.98), ("Ab5", 0.5, 1.04),
        # Bar 2 (Bb)
        ("Bb5", 1.0, 1.12, "Ab5"), ("Ab5", 0.5, 1.02), ("G5", 0.5, 1.0), ("F5", 1.0, 1.04), ("D5", 0.5, 0.96), ("F5", 0.5, 1.0),
        # Bar 3 (G7)
        ("G5", 1.5, 1.10), ("F5", 0.5, 1.0), ("D5", 0.5, 0.98), ("G5", 0.5, 1.04), ("B5", 1.0, 1.12),
        # Bar 4 (Cm) — Triumphant octave trumpet leap!
        ("C6", 1.0, 1.14, "B5"), ("G5", 0.5, 1.02), ("Eb5", 0.5, 1.0), ("G5", 0.5, 1.04), ("C6", 0.5, 1.10), ("D6", 0.5, 1.12), ("Eb6", 0.5, 1.14),
        # Bar 5 (Ab)
        ("C6", 1.5, 1.12), ("Bb5", 0.5, 1.02), ("Ab5", 1.0, 1.06), ("Eb5", 0.5, 0.98), ("Ab5", 0.5, 1.02),
        # Bar 6 (Fm)
        ("F5", 0.5, 1.02), ("Ab5", 0.5, 1.04), ("C6", 1.0, 1.10), ("Bb5", 0.5, 1.02), ("Ab5", 0.5, 1.0), ("G5", 0.5, 1.0), ("F5", 0.5, 0.98),
        # Bar 7 (G7) — Crisp marching pickup!
        ("G5", 1.5, 1.12), ("F5", 0.5, 1.0), ("G5", 0.5, 1.04), ("Ab5", 0.5, 1.06), ("B5", 0.5, 1.10), ("G5", 0.5, 1.04),
    ]
    _render_melody(m, 0.0, jus_a, wave_mode="brass", vib_cents=18.0, gate=0.90)

    # 2) Section A' (Bars 8-15): Unbreakable Shield — Dual-Trumpet Harmonized Fanfare!
    jus_a_harm: list[NoteEvent] = [
        ("G4", 0.5, 0.84), ("Eb5", 1.0, 0.88), ("D5", 0.5, 0.80), ("C5", 0.5, 0.80), ("B4", 0.5, 0.78), ("C5", 0.5, 0.82), ("Eb5", 0.5, 0.84),
        ("Eb5", 1.0, 0.86), ("Eb5", 0.5, 0.80), ("C5", 0.5, 0.78), ("Ab4", 1.0, 0.78), ("C5", 0.5, 0.78), ("Eb5", 0.5, 0.82),
        ("F5", 1.0, 0.88), ("F5", 0.5, 0.80), ("Eb5", 0.5, 0.80), ("D5", 1.0, 0.82), ("Bb4", 0.5, 0.76), ("D5", 0.5, 0.80),
        ("D5", 1.5, 0.86), ("D5", 0.5, 0.80), ("B4", 0.5, 0.78), ("D5", 0.5, 0.82), ("G5", 1.0, 0.88),
        ("G5", 1.0, 0.90), ("Eb5", 0.5, 0.82), ("C5", 0.5, 0.80), ("Eb5", 0.5, 0.82), ("G5", 0.5, 0.86), ("Bb5", 0.5, 0.88), ("C6", 0.5, 0.90),
        ("Ab5", 1.5, 0.88), ("G5", 0.5, 0.82), ("Eb5", 1.0, 0.84), ("C5", 0.5, 0.78), ("Eb5", 0.5, 0.82),
        ("C5", 0.5, 0.80), ("F5", 0.5, 0.82), ("Ab5", 1.0, 0.86), ("G5", 0.5, 0.82), ("F5", 0.5, 0.80), ("Eb5", 0.5, 0.80), ("D5", 0.5, 0.78),
        ("D5", 1.5, 0.88), ("D5", 0.5, 0.80), ("D5", 0.5, 0.82), ("F5", 0.5, 0.84), ("G5", 0.5, 0.88), ("D5", 0.5, 0.82),
    ]
    _render_melody(m, 32.0, jus_a, wave_mode="brass", vib_cents=18.0, gate=0.90)
    _render_melody(m, 32.0, jus_a_harm, wave_mode="brass", vib_cents=12.0, pan=0.28, bus="harmony", gain_scale=0.72, gate=0.90)

    # 3) Section B (Bars 16-23): Rally the Legends! (Soaring Emotional Warrior Chorus)
    jus_b: list[NoteEvent] = [
        # Bar 16 (Ab)
        ("Ab5", 1.0, 1.12, "G5"), ("Bb5", 0.5, 1.04), ("C6", 0.5, 1.08), ("Eb6", 1.5, 1.16), ("D6", 0.5, 1.06),
        # Bar 17 (Bb)
        ("D6", 1.0, 1.14), ("C6", 0.5, 1.04), ("Bb5", 0.5, 1.04), ("F5", 1.0, 1.04), ("Bb5", 1.0, 1.10),
        # Bar 18 (Cm)
        ("C6", 1.5, 1.16, "Bb5"), ("Bb5", 0.5, 1.04), ("G5", 1.0, 1.06), ("Eb5", 0.5, 1.0), ("G5", 0.5, 1.04),
        # Bar 19 (Eb)
        ("Bb5", 1.5, 1.14), ("Ab5", 0.5, 1.04), ("G5", 1.0, 1.06), ("Eb5", 1.0, 1.02),
        # Bar 20 (Fm)
        ("F5", 0.5, 1.04), ("Ab5", 0.5, 1.06), ("C6", 1.0, 1.14), ("F6", 1.5, 1.18, "Eb6"), ("Eb6", 0.5, 1.08),
        # Bar 21 (Cm)
        ("Eb6", 1.0, 1.14), ("D6", 0.5, 1.06), ("C6", 0.5, 1.06), ("G5", 1.5, 1.08), ("C6", 0.5, 1.06),
        # Bar 22 (Ab)
        ("Ab5", 1.0, 1.10), ("Bb5", 0.5, 1.04), ("C6", 0.5, 1.08), ("Eb6", 1.0, 1.14), ("C6", 1.0, 1.08),
        # Bar 23 (G7)
        ("D6", 1.5, 1.16), ("C6", 0.5, 1.06), ("B5", 1.0, 1.12), ("G5", 1.0, 1.06),
    ]
    jus_b_harm: list[NoteEvent] = [
        ("Eb5", 1.0, 0.86), ("G5", 0.5, 0.82), ("Ab5", 0.5, 0.84), ("C6", 1.5, 0.90), ("Bb5", 0.5, 0.82),
        ("Bb5", 1.0, 0.88), ("Ab5", 0.5, 0.82), ("F5", 0.5, 0.82), ("D5", 1.0, 0.80), ("F5", 1.0, 0.84),
        ("G5", 1.5, 0.90), ("G5", 0.5, 0.82), ("Eb5", 1.0, 0.84), ("C5", 0.5, 0.78), ("Eb5", 0.5, 0.82),
        ("G5", 1.5, 0.88), ("F5", 0.5, 0.82), ("Eb5", 1.0, 0.84), ("Bb4", 1.0, 0.78),
        ("C5", 0.5, 0.82), ("F5", 0.5, 0.84), ("Ab5", 1.0, 0.88), ("C6", 1.5, 0.92), ("C6", 0.5, 0.84),
        ("C6", 1.0, 0.88), ("Bb5", 0.5, 0.82), ("G5", 0.5, 0.82), ("Eb5", 1.5, 0.84), ("G5", 0.5, 0.82),
        ("Eb5", 1.0, 0.86), ("G5", 0.5, 0.82), ("Ab5", 0.5, 0.84), ("C6", 1.0, 0.88), ("Ab5", 1.0, 0.84),
        ("B5", 1.5, 0.90), ("Ab5", 0.5, 0.82), ("G5", 1.0, 0.86), ("D5", 1.0, 0.82),
    ]
    _render_melody(m, 64.0, jus_b, wave_mode="brass", vib_cents=20.0, gate=0.92)
    _render_melody(m, 64.0, jus_b_harm, duty_start=0.25, duty_end=0.45, vib_cents=14.0, pan=0.28, bus="harmony", gain_scale=0.72, gate=0.92)

    # 4) Section C (Bars 24-31): Baroque Duel — Fast Call-and-Response Escalation!
    jus_c: list[NoteEvent] = [
        # Bar 24 (Cm)
        ("C6", 0.5, 1.08), ("G5", 0.25, 0.98), ("Eb5", 0.25, 0.98), ("C5", 0.5, 1.02), ("Eb5", 0.25, 0.98), ("G5", 0.25, 1.02),
        ("C6", 0.5, 1.10), ("D6", 0.5, 1.10), ("Eb6", 1.0, 1.14),
        # Bar 25 (G7/B)
        ("D6", 0.5, 1.08), ("B5", 0.25, 0.98), ("G5", 0.25, 0.98), ("D5", 0.5, 1.02), ("G5", 0.25, 1.0), ("B5", 0.25, 1.04),
        ("D6", 0.5, 1.10), ("F6", 0.5, 1.14), ("D6", 1.0, 1.10),
        # Bar 26 (Bb)
        ("Bb5", 0.5, 1.06), ("F5", 0.25, 0.98), ("D5", 0.25, 0.96), ("Bb4", 0.5, 1.0), ("D5", 0.25, 0.98), ("F5", 0.25, 1.02),
        ("Bb5", 0.5, 1.08), ("C6", 0.5, 1.10), ("D6", 1.0, 1.14),
        # Bar 27 (F/A)
        ("C6", 0.5, 1.08), ("A5", 0.25, 0.98), ("F5", 0.25, 0.98), ("C5", 0.5, 1.0), ("F5", 0.25, 1.0), ("A5", 0.25, 1.04),
        ("C6", 0.5, 1.10), ("Eb6", 0.5, 1.14), ("C6", 1.0, 1.10),
        # Bar 28 (Ab)
        ("Ab5", 0.5, 1.06), ("C6", 0.5, 1.08), ("Eb6", 1.0, 1.14), ("D6", 0.5, 1.06), ("C6", 0.5, 1.06), ("Bb5", 0.5, 1.04), ("Ab5", 0.5, 1.02),
        # Bar 29 (Cm/G)
        ("G5", 0.5, 1.06), ("C6", 0.5, 1.08), ("Eb6", 1.0, 1.14), ("F6", 0.5, 1.14), ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.06), ("C6", 0.5, 1.04),
        # Bar 30 (Fm)
        ("F5", 0.5, 1.06), ("Ab5", 0.5, 1.08), ("C6", 0.5, 1.12), ("Eb6", 0.5, 1.14),
        ("F6", 1.0, 1.18), ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.08),
        # Bar 31 (G7) — Glorious Fanfare Launch into Justice Prevails!
        ("G5", 0.5, 1.08), ("B5", 0.5, 1.10), ("D6", 0.5, 1.14), ("F6", 0.5, 1.16),
        ("G6", 1.0, 1.20, "F6"), ("F6", 0.5, 1.10), ("D6", 0.5, 1.10),
    ]
    _render_melody(m, 96.0, jus_c, duty_start=0.18, duty_end=0.34, vib_cents=16.0, gate=0.86)

    # 5) Section A'' (Bars 32-39): Justice Prevails! — Full Glory Fanfare + Chime Doubles!
    _render_melody(m, 128.0, jus_a, wave_mode="brass", vib_cents=20.0, gain_scale=1.06, gate=0.90)
    _render_melody(m, 128.0, jus_a_harm, wave_mode="brass", vib_cents=14.0, pan=0.28, bus="harmony", gain_scale=0.76, gate=0.90)
    for p, bt in [("G5", 128.5), ("Bb5", 136.0), ("C6", 144.0), ("Eb6", 147.5), ("C6", 153.0), ("G5", 156.0)]:
        m.play_lead_note(p, bt, 0.85, vel=0.76, wave_mode="bell", pan=-0.22, bus="harmony")

    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.24, wet=0.20, taps=3, lpf_hz=4600.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.18, wet=0.15, taps=2, lpf_hz=5200.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.92,
            "arp": 0.78,
            "pad": 0.88,
            "bass": 1.06,
            "drums": 1.04,
        },
        target_rms_db=-13.0,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 7: BgmGlamour — "STARLIGHT SHOWTIME" (148 BPM, B Minor, 48 Bars)
# Fabulous neon-disco-funk superhero showstopper (Death by Glamour inspired)!
# =============================================================================


def _glamour_drums(m: LoopMixer, bar: int, style: str = "disco") -> None:
    b = bar * 4.0
    if style == "clap_build":
        # Glittering disco clap & kick buildup into Grand Encore!
        for k in range(4):
            m.play_kick(b + k * 1.0, vel=1.04, heavy=True)
        for step in range(8):
            m.play_clap(b + step * 0.5, vel=0.68 + 0.05 * step, pan=-0.16 if step % 2 == 0 else 0.16)
        for step in range(8):
            m.play_snare(b + 2.0 + step * 0.25, vel=0.52 + 0.07 * step, tight=(step < 6))
        return

    # Classic FOUR-ON-THE-FLOOR Disco-House Kick + Crisp Handclap+Snare + Offbeat Open Hats!
    m.play_kick(b + 0.0, vel=1.06, heavy=True)
    m.play_kick(b + 1.0, vel=0.98, heavy=True)
    m.play_kick(b + 2.0, vel=1.04, heavy=True)
    m.play_kick(b + 3.0, vel=1.00, heavy=True)

    m.play_snare(b + 1.0, vel=0.94, tight=True)
    m.play_snare(b + 3.0, vel=0.98, tight=True)
    m.play_clap(b + 1.0, vel=0.96, pan=0.14)
    m.play_clap(b + 3.0, vel=1.00, pan=-0.14)

    # Signature disco sparkling hi-hat pattern (closed on beat, crisp OPEN hat on every '&'!)
    for beat_i in range(4):
        m.play_hat(b + beat_i * 1.0, vel=0.54, open_hat=False, pan=-0.22)
        m.play_hat(b + beat_i * 1.0 + 0.5, vel=0.78, open_hat=True, pan=-0.20)
        if style == "encore":
            m.play_hat(b + beat_i * 1.0 + 0.25, vel=0.34, open_hat=False, pan=-0.24)
            m.play_hat(b + beat_i * 1.0 + 0.75, vel=0.36, open_hat=False, pan=-0.24)

    # Funky disco fills on phrase turns!
    if bar in (7, 23, 31):
        m.play_clap(b + 3.5, vel=0.92, pan=0.18)
        m.play_tom(b + 3.5, pitch_hz=230.0, vel=0.88, pan=-0.16)
        m.play_tom(b + 3.75, pitch_hz=170.0, vel=0.94, pan=0.20)
    elif bar in (15, 47):
        m.play_clap(b + 2.5, vel=0.88, pan=-0.16)
        m.play_tom(b + 3.0, pitch_hz=265.0, vel=0.92, pan=-0.24)
        m.play_tom(b + 3.25, pitch_hz=215.0, vel=0.94, pan=-0.06)
        m.play_tom(b + 3.50, pitch_hz=170.0, vel=0.96, pan=0.12)
        m.play_tom(b + 3.75, pitch_hz=135.0, vel=1.00, pan=0.28)


def _glamour_slap_bass_bar(m: LoopMixer, bar: int, root: str, next_root: str | None = None) -> None:
    """Juicy funk-disco slap-and-pop octave bassline (Death by Glamour groove!)."""
    b = bar * 4.0
    oct_up = _transpose_note(root, 12)
    flat7 = _transpose_note(root, 10)
    fifth = _transpose_note(root, 7)
    turn = next_root if next_root else flat7
    # Classic slap-disco syncopation: thump - POP - thump - thump - POP - funk walk!
    pat = [
        (root, 0.0, 0.5, 1.04, False),
        (oct_up, 0.5, 0.35, 0.92, True),
        (root, 1.0, 0.5, 0.96, False),
        (root, 1.5, 0.25, 0.80, False),
        (oct_up, 1.75, 0.25, 0.90, True),
        (root, 2.0, 0.5, 1.02, False),
        (oct_up, 2.5, 0.35, 0.92, True),
        (fifth, 3.0, 0.5, 0.92, False),
        (turn, 3.5, 0.5, 0.94, True),
    ]
    for p, off, dur, vel, pop in pat:
        m.play_slap_bass(p, b + off, dur_beats=dur, vel=vel, pop=pop)


def build_bgm_glamour() -> np.ndarray:
    """Build Track 7: STARLIGHT SHOWTIME (148 BPM, B Minor, 48 bars)."""
    m = LoopMixer(bpm=148.0, total_bars=48)

    # Fabulous disco-funk chord progression: (bass_root, disco_chord, arp_sparkle)
    chords: list[tuple[str, list[str], list[str]]] = [
        # Section A (Bars 0-7): Lights, Camera, Action! (Bm7 -> Gmaj7 -> Em7 -> F#7)
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("E2", ["E4", "G4", "B4", "D5"], ["E5", "G5", "B5", "D6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("A1", ["E4", "G4", "A4", "C#5"], ["A5", "C#6", "E6", "G6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        # Section A' (Bars 8-15): Center Stage
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("E2", ["E4", "G4", "B4", "D5"], ["E5", "G5", "B5", "D6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("E2", ["E4", "G4", "B4", "D5"], ["E5", "G5", "B5", "D6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        # Section B (Bars 16-23): Neon Spotlight! (Glam-Disco Chorus!)
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("A1", ["E4", "A4", "C#5", "E5"], ["A5", "C#6", "E6", "A6"]),
        ("F#1", ["F#4", "A4", "C#5", "E5"], ["F#5", "A5", "C#6", "E6"]),
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("E2", ["E4", "G4", "B4", "D5"], ["E5", "G5", "B5", "D6"]),
        ("A1", ["E4", "G4", "A4", "C#5"], ["A5", "C#6", "E6", "G6"]),
        ("D2", ["D4", "F#4", "A4", "C#5"], ["D5", "F#5", "A5", "D6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        # Section C (Bars 24-31): Fabulous Sax Solo! (Funky Dorian-Disco Vamp)
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("E2", ["E4", "G#4", "B4", "D5"], ["E5", "G#5", "B5", "D6"]),  # Jazzy Dorian E7!
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("E2", ["E4", "G#4", "B4", "D5"], ["E5", "G#5", "B5", "D6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("A1", ["E4", "A4", "C#5", "E5"], ["A5", "C#6", "E6", "A6"]),
        ("E2", ["E4", "G4", "B4", "D5"], ["E5", "G5", "B5", "D6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        # Section D (Bars 32-39): Disco Hyperdrive! (Glittering Synth-Arp Lift)
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("A1", ["E4", "A4", "C#5", "E5"], ["A5", "C#6", "E6", "A6"]),
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("D2", ["D4", "F#4", "A4", "C#5"], ["D5", "F#5", "A5", "D6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("A1", ["E4", "A4", "C#5", "E5"], ["A5", "C#6", "E6", "A6"]),
        ("C#2", ["E4", "G4", "B4", "C#5"], ["C#5", "E5", "G5", "B5"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        # Section A'' (Bars 40-47): Grand Encore!
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("E2", ["E4", "G4", "B4", "D5"], ["E5", "G5", "B5", "D6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        ("B1", ["D4", "F#4", "A4", "B4"], ["B5", "D6", "F#6", "A6"]),
        ("G1", ["D4", "F#4", "G4", "B4"], ["G5", "B5", "D6", "F#6"]),
        ("A1", ["E4", "G4", "A4", "C#5"], ["A5", "C#6", "E6", "G6"]),
        ("F#1", ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
    ]

    for bar, (root, disco_chord, arp_notes) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 8, 16, 24, 32, 40):
            m.play_crash(b, vel=0.80)

        if bar == 39:
            _glamour_drums(m, bar, style="clap_build")
            m.play_riser(b + 1.0, 3.0, vel=0.78)
        else:
            _glamour_drums(m, bar, style="encore" if bar >= 40 else "disco")

        next_root = chords[(bar + 1) % len(chords)][0]
        _glamour_slap_bass_bar(m, bar, root, next_root=next_root)

        # Syncopated funky disco synth-brass stabs ("1 ... & of 2 ... & of 3")!
        for off, d in [(0.0, 0.55), (1.5, 0.45), (2.5, 0.50), (3.5, 0.40)]:
            m.play_staccato_brass(
                disco_chord,
                b + off,
                dur_beats=d,
                vel=0.82 if off in (0.0, 2.5) else 0.72,
                pan=-0.26 if off in (0.0, 2.5) else 0.26,
            )

        if 16 <= bar <= 23 or 32 <= bar <= 39:
            m.play_pad_chord(disco_chord, b, 3.6, vel=0.64, style="warm")
        _render_arp_bar(
            m,
            bar,
            arp_notes,
            vel=0.72 if bar >= 32 else 0.62,
            mode="bell" if 32 <= bar <= 39 else "pulse",
            duty=0.125,
        )

    # 1) Section A (Bars 0-7): Funky Glittering Disco-Glam Hook!
    glam_a: list[NoteEvent] = [
        # Bar 0 (Bm7)
        ("B5", 0.5, 1.08), ("D6", 0.5, 1.06), ("F#6", 0.75, 1.14, "E6"), ("E6", 0.25, 1.02),
        ("D6", 0.5, 1.04), ("B5", 0.5, 1.02), ("A5", 0.5, 1.0), ("B5", 0.5, 1.04),
        # Bar 1 (Gmaj7)
        ("B5", 0.75, 1.06), ("A5", 0.25, 0.98), ("G5", 0.5, 1.02), ("F#5", 0.5, 1.0),
        ("G5", 0.5, 1.02), ("B5", 0.5, 1.06), ("D6", 1.0, 1.12),
        # Bar 2 (Em7)
        ("E6", 0.75, 1.12, "D6"), ("D6", 0.25, 1.02), ("B5", 0.5, 1.02), ("G5", 0.5, 0.98),
        ("A5", 0.5, 1.02), ("B5", 0.5, 1.06), ("D6", 0.5, 1.08), ("B5", 0.5, 1.02),
        # Bar 3 (F#7) — Sassy disco lick!
        ("C#6", 1.0, 1.12), ("A#5", 0.5, 1.02), ("F#5", 0.5, 1.0),
        ("A#5", 0.5, 1.04), ("C#6", 0.5, 1.08), ("E6", 0.5, 1.12), ("C#6", 0.5, 1.06),
        # Bar 4 (Bm7)
        ("F#6", 0.5, 1.14), ("E6", 0.5, 1.06), ("D6", 0.5, 1.06), ("B5", 0.5, 1.02),
        ("A5", 0.5, 1.02), ("B5", 0.5, 1.06), ("D6", 0.5, 1.10), ("F#6", 0.5, 1.14),
        # Bar 5 (Gmaj7)
        ("G6", 1.0, 1.16, "F#6"), ("F#6", 0.5, 1.08), ("D6", 0.5, 1.04),
        ("B5", 0.5, 1.02), ("D6", 0.5, 1.06), ("F#6", 1.0, 1.12),
        # Bar 6 (A7)
        ("E6", 0.75, 1.12), ("D6", 0.25, 1.02), ("C#6", 0.5, 1.04), ("A5", 0.5, 1.0),
        ("C#6", 0.5, 1.06), ("E6", 0.5, 1.10), ("G6", 1.0, 1.14),
        # Bar 7 (F#7) — Stylish turnaround!
        ("F#6", 1.0, 1.14), ("E6", 0.5, 1.06), ("C#6", 0.5, 1.04),
        ("A#5", 0.5, 1.02), ("B5", 0.5, 1.04), ("C#6", 0.5, 1.08), ("E6", 0.5, 1.10),
    ]
    _render_melody(m, 0.0, glam_a, duty_start=0.22, duty_end=0.38, vib_cents=16.0, gate=0.84)

    # 2) Section A' (Bars 8-15): Center Stage — Harmonized Neon-Glam Dual Lead!
    glam_a_harm: list[NoteEvent] = [
        ("F#5", 0.5, 0.84), ("B5", 0.5, 0.84), ("D6", 0.75, 0.90), ("C#6", 0.25, 0.80),
        ("B5", 0.5, 0.82), ("F#5", 0.5, 0.80), ("F#5", 0.5, 0.78), ("F#5", 0.5, 0.82),
        ("G5", 0.75, 0.84), ("F#5", 0.25, 0.78), ("D5", 0.5, 0.80), ("D5", 0.5, 0.78),
        ("D5", 0.5, 0.80), ("G5", 0.5, 0.84), ("B5", 1.0, 0.88),
        ("B5", 0.75, 0.88), ("B5", 0.25, 0.80), ("G5", 0.5, 0.80), ("E5", 0.5, 0.78),
        ("G5", 0.5, 0.80), ("G5", 0.5, 0.84), ("B5", 0.5, 0.86), ("G5", 0.5, 0.80),
        ("A#5", 1.0, 0.88), ("F#5", 0.5, 0.80), ("C#5", 0.5, 0.78),
        ("F#5", 0.5, 0.82), ("A#5", 0.5, 0.84), ("C#6", 0.5, 0.88), ("A#5", 0.5, 0.82),
        ("D6", 0.5, 0.90), ("C#6", 0.5, 0.84), ("B5", 0.5, 0.84), ("F#5", 0.5, 0.80),
        ("F#5", 0.5, 0.80), ("F#5", 0.5, 0.84), ("B5", 0.5, 0.86), ("D6", 0.5, 0.90),
        ("D6", 1.0, 0.90), ("D6", 0.5, 0.84), ("B5", 0.5, 0.82),
        ("G5", 0.5, 0.80), ("B5", 0.5, 0.84), ("D6", 1.0, 0.88),
        ("C#6", 0.75, 0.88), ("B5", 0.25, 0.80), ("A5", 0.5, 0.82), ("E5", 0.5, 0.78),
        ("A5", 0.5, 0.84), ("C#6", 0.5, 0.86), ("E6", 1.0, 0.90),
        ("C#6", 1.0, 0.90), ("C#6", 0.5, 0.84), ("A#5", 0.5, 0.82),
        ("F#5", 0.5, 0.80), ("G5", 0.5, 0.82), ("A#5", 0.5, 0.84), ("C#6", 0.5, 0.86),
    ]
    _render_melody(m, 32.0, glam_a, duty_start=0.22, duty_end=0.38, vib_cents=16.0, gate=0.84)
    _render_melody(m, 32.0, glam_a_harm, wave_mode="sax", vib_cents=14.0, pan=0.28, bus="harmony", gain_scale=0.68, gate=0.84)

    # 3) Section B (Bars 16-23): Neon Spotlight! (Dazzling Glam-Disco Chorus!)
    glam_b: list[NoteEvent] = [
        # Bar 16 (Gmaj7)
        ("D6", 1.0, 1.12, "B5"), ("E6", 0.5, 1.06), ("F#6", 0.5, 1.10), ("G6", 1.5, 1.16), ("F#6", 0.5, 1.06),
        # Bar 17 (A)
        ("E6", 1.0, 1.12), ("D6", 0.5, 1.04), ("C#6", 0.5, 1.04), ("A5", 1.0, 1.04), ("C#6", 1.0, 1.08),
        # Bar 18 (F#m7)
        ("C#6", 1.0, 1.10), ("E6", 0.5, 1.06), ("F#6", 0.5, 1.10), ("A6", 1.5, 1.16, "F#6"), ("F#6", 0.5, 1.06),
        # Bar 19 (Bm7)
        ("F#6", 1.0, 1.14), ("E6", 0.5, 1.06), ("D6", 0.5, 1.06), ("B5", 1.5, 1.08), ("D6", 0.5, 1.04),
        # Bar 20 (Em7)
        ("E6", 0.5, 1.08), ("F#6", 0.5, 1.10), ("G6", 1.0, 1.16), ("B6", 1.0, 1.18, "A6"), ("A6", 0.5, 1.08), ("G6", 0.5, 1.08),
        # Bar 21 (A7)
        ("G6", 1.0, 1.14), ("F#6", 0.5, 1.06), ("E6", 0.5, 1.06), ("C#6", 1.5, 1.08), ("E6", 0.5, 1.06),
        # Bar 22 (Dmaj7)
        ("F#6", 1.5, 1.16), ("E6", 0.5, 1.06), ("D6", 1.0, 1.10), ("A5", 1.0, 1.04),
        # Bar 23 (F#7) — Dramatic spotlight cue for the SAX SOLO!
        ("C#6", 1.0, 1.14), ("E6", 0.5, 1.08), ("F#6", 1.5, 1.16), ("E6", 0.5, 1.06), ("C#6", 0.5, 1.04),
    ]
    _render_melody(m, 64.0, glam_b, duty_start=0.25, duty_end=0.45, vib_cents=18.0, gate=0.88)
    for p, bt in [("G6", 66.0), ("A6", 74.0), ("B6", 82.0), ("F#6", 88.0)]:
        m.play_lead_note(p, bt, 0.85, vel=0.72, wave_mode="bell", pan=-0.26, bus="harmony")

    # 4) Section C (Bars 24-31): FABULOUS SYNTH-SAXOPHONE SOLO! (Iconic Death by Glamour centerpiece!)
    glam_sax_solo: list[NoteEvent] = [
        # Bar 24 (Bm7) — Sassy blues-scooped sax entrance!
        ("F#5", 0.5, 1.08), ("A5", 0.5, 1.10), ("B5", 1.0, 1.18, "A#5"), ("D6", 0.5, 1.12), ("B5", 0.5, 1.06), ("A5", 0.5, 1.04), ("F#5", 0.5, 1.04),
        # Bar 25 (E7 Dorian!) — Jazzy G# sparkle!
        ("G#5", 0.75, 1.14, "G5"), ("B5", 0.75, 1.14), ("D6", 1.0, 1.18, "C#6"), ("B5", 0.5, 1.08), ("G#5", 0.5, 1.06), ("E5", 0.5, 1.04),
        # Bar 26 (Bm7) — Cheeky bluesy F-natural grace bend!
        ("F#5", 0.25, 1.06), ("F5", 0.25, 1.02), ("E5", 0.5, 1.04), ("D5", 0.5, 1.02), ("B4", 0.5, 1.04),
        ("D5", 0.5, 1.06), ("F#5", 0.5, 1.10), ("A5", 0.5, 1.12), ("B5", 0.5, 1.16),
        # Bar 27 (E7) — Showstopping high sax wail!
        ("D6", 0.5, 1.14), ("E6", 0.5, 1.16), ("F#6", 1.5, 1.22, "F6"), ("E6", 0.5, 1.10), ("D6", 0.5, 1.08), ("B5", 0.5, 1.06),
        # Bar 28 (Gmaj7)
        ("D6", 0.75, 1.14), ("B5", 0.25, 1.04), ("G5", 0.5, 1.06), ("B5", 0.5, 1.08),
        ("D6", 0.5, 1.12), ("F#6", 1.0, 1.18, "E6"), ("D6", 0.5, 1.08),
        # Bar 29 (A)
        ("E6", 0.75, 1.16), ("C#6", 0.25, 1.06), ("A5", 0.5, 1.06), ("C#6", 0.5, 1.10),
        ("E6", 0.5, 1.14), ("A6", 1.0, 1.20, "G6"), ("E6", 0.5, 1.10),
        # Bar 30 (Em7) — Blazing jazz-funk sax flourish!
        ("G6", 0.5, 1.18), ("F#6", 0.25, 1.08), ("E6", 0.25, 1.08), ("D6", 0.5, 1.10), ("B5", 0.5, 1.08),
        ("D6", 0.5, 1.12), ("E6", 0.5, 1.14), ("G6", 0.5, 1.18), ("E6", 0.5, 1.10),
        # Bar 31 (F#7) — Glamorous high-note hold & slide into Disco Hyperdrive!
        ("F#6", 1.5, 1.22, "F6"), ("E6", 0.5, 1.10), ("C#6", 0.5, 1.08), ("A#5", 0.5, 1.06), ("C#6", 0.5, 1.08), ("E6", 0.5, 1.12),
    ]
    _render_melody(m, 96.0, glam_sax_solo, wave_mode="sax", vib_cents=26.0, gain_scale=1.10, gate=0.92)

    # 5) Section D (Bars 32-39): Disco Hyperdrive! (Glittering Synth + Sax Build)
    glam_d: list[NoteEvent] = [
        # Bar 32 (Gmaj7)
        ("B5", 0.5, 1.08), ("D6", 0.5, 1.10), ("F#6", 1.0, 1.14), ("G6", 1.0, 1.16), ("F#6", 1.0, 1.10),
        # Bar 33 (A)
        ("C#6", 0.5, 1.08), ("E6", 0.5, 1.10), ("G6", 1.0, 1.14), ("A6", 1.0, 1.18), ("E6", 1.0, 1.10),
        # Bar 34 (Bm7)
        ("D6", 0.5, 1.10), ("F#6", 0.5, 1.12), ("B6", 1.5, 1.20, "A6"), ("A6", 0.5, 1.10), ("F#6", 1.0, 1.12),
        # Bar 35 (Dmaj7)
        ("A6", 1.0, 1.18), ("G6", 0.5, 1.08), ("F#6", 0.5, 1.08), ("E6", 1.0, 1.10), ("D6", 1.0, 1.08),
        # Bar 36 (Gmaj7)
        ("G6", 0.5, 1.14), ("F#6", 0.5, 1.10), ("D6", 0.5, 1.08), ("B5", 0.5, 1.06),
        ("D6", 0.5, 1.10), ("F#6", 0.5, 1.14), ("G6", 1.0, 1.16),
        # Bar 37 (A)
        ("A6", 0.5, 1.16), ("G6", 0.5, 1.10), ("E6", 0.5, 1.08), ("C#6", 0.5, 1.06),
        ("E6", 0.5, 1.10), ("G6", 0.5, 1.14), ("A6", 1.0, 1.18),
        # Bar 38 (C#m7b5)
        ("G6", 0.5, 1.14), ("E6", 0.5, 1.10), ("C#6", 0.5, 1.08), ("B5", 0.5, 1.06),
        ("C#6", 0.5, 1.10), ("E6", 0.5, 1.14), ("G6", 1.0, 1.18),
        # Bar 39 (F#7) — Showstopper climb into Grand Encore!
        ("F#5", 0.5, 1.06), ("A#5", 0.5, 1.08), ("C#6", 0.5, 1.12), ("E6", 0.5, 1.14),
        ("F#6", 1.0, 1.20), ("E6", 0.5, 1.12), ("C#6", 0.5, 1.12),
    ]
    _render_melody(m, 128.0, glam_d, duty_start=0.20, duty_end=0.38, vib_cents=18.0, gate=0.86)

    # 6) Section A'' (Bars 40-47): Grand Encore! (Pulse Lead + Saxophone Showstopper Harmony!)
    _render_melody(m, 160.0, glam_a, duty_start=0.22, duty_end=0.38, vib_cents=18.0, gain_scale=1.06, gate=0.84)
    _render_melody(m, 160.0, glam_a_harm, wave_mode="sax", vib_cents=20.0, pan=0.26, bus="harmony", gain_scale=0.80, gate=0.86)

    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.24, wet=0.20, taps=3, lpf_hz=4800.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.20, wet=0.16, taps=2, lpf_hz=5400.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.94,
            "arp": 0.74,
            "pad": 0.88,
            "bass": 1.08,
            "drums": 1.04,
        },
        target_rms_db=-13.0,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 8: BgmMedley — "JUSTICE BY GLAMOUR" (140 BPM, C Minor / Eb Major, 44 Bars)
# Cohesive superhero medley blending:
#   - 0:00–0:27: Bold martial trumpet & baroque harpsichord (Spear of Justice 0:00–0:30 feel)
#   - 0:27–0:55: Soaring disco-funk chorus + expressive sax solo (Death by Glamour 1:00–1:50 feel)
#   - 0:55–1:02: Cheeky 7-second skittering trickster break (Spider Dance 0:19–0:26 feel)
#   - 1:02–1:15: Euphoric Glamour × Justice brass climax looping seamlessly back to 0:00!
# =============================================================================


def build_bgm_medley() -> np.ndarray:
    """Build Track 8: JUSTICE BY GLAMOUR (140 BPM, C Minor / Eb Major, 44 bars = 75.43s)."""
    m = LoopMixer(bpm=140.0, total_bars=44)

    # Harmonic roadmap in C Minor / Eb Major so every transition flows like one epic anthem:
    # (bass_root, chord_pitches, arp_pitches)
    chords: list[tuple[str, list[str], list[str]]] = [
        # ------------------------------------------------------------------
        # PART 1 (Bars 0-15, 0:00-0:27.4): SPEAR OF JUSTICE (0:00-0:30 feel)
        # ------------------------------------------------------------------
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # Bars 8-15: Elevated Dual-Trumpet Charge -> Launch into Glamour!
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("F2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "F6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # ------------------------------------------------------------------
        # PART 2A (Bars 16-23, 0:27.4-0:41.1): DEATH BY GLAMOUR (1:00-1:25 feel)
        # Soaring emotional disco-funk chorus!
        # ------------------------------------------------------------------
        ("Ab1", ["Eb4", "G4", "Ab4", "C5"], ["Ab5", "C6", "Eb6", "G6"]),
        ("Bb1", ["F4", "Bb4", "D5", "F5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("G1", ["F4", "G4", "Bb4", "D5"], ["G5", "Bb5", "D6", "F6"]),
        ("C2", ["Eb4", "G4", "Bb4", "C5"], ["C5", "Eb5", "G5", "Bb5"]),
        ("F2", ["Eb4", "F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "Eb6"]),
        ("Bb1", ["F4", "Ab4", "Bb4", "D5"], ["Bb5", "D6", "F6", "Ab6"]),
        ("Eb2", ["Eb4", "G4", "Bb4", "D5"], ["Eb5", "G5", "Bb5", "D6"]),
        ("G1", ["F4", "G4", "B4", "D5"], ["G5", "B5", "D6", "F6"]),
        # ------------------------------------------------------------------
        # PART 2B (Bars 24-31, 0:41.1-0:54.9): DEATH BY GLAMOUR (1:25-1:40 feel)
        # Expressive 16-bit Saxophone Solo over funky Dorian disco vamp!
        # ------------------------------------------------------------------
        ("C2", ["Eb4", "G4", "Bb4", "C5"], ["C5", "Eb5", "G5", "Bb5"]),
        ("F2", ["Eb4", "F4", "A4", "C5"], ["F5", "A5", "C6", "Eb6"]),  # Jazzy Dorian F7!
        ("C2", ["Eb4", "G4", "Bb4", "C5"], ["C5", "Eb5", "G5", "Bb5"]),
        ("F2", ["Eb4", "F4", "A4", "C5"], ["F5", "A5", "C6", "Eb6"]),
        ("Ab1", ["Eb4", "G4", "Ab4", "C5"], ["Ab5", "C6", "Eb6", "G6"]),
        ("Bb1", ["F4", "Bb4", "D5", "F5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("F2", ["Eb4", "F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "Eb6"]),
        ("G1", ["F4", "G4", "B4", "D5"], ["G5", "B5", "D6", "F6"]),
        # ------------------------------------------------------------------
        # PART 3 (Bars 32-35, 0:54.9-1:01.7): SPIDER DANCE (0:19-0:26 feel — 6.9s!)
        # Cheeky skittering chromatic drop with claps, woodblocks & harpsichord!
        # ------------------------------------------------------------------
        ("C2", ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("B1", ["D4", "F4", "G4", "B4"], ["D5", "F5", "G5", "B5"]),
        ("Ab1", ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
        # ------------------------------------------------------------------
        # PART 4 (Bars 36-43, 1:01.7-1:15.4): DEATH BY GLAMOUR (1:40-1:50 Climax)
        # × SPEAR OF JUSTICE Brass Fusion Finale!
        # ------------------------------------------------------------------
        ("Ab1", ["Eb4", "G4", "Ab4", "C5"], ["Ab5", "C6", "Eb6", "G6"]),
        ("Bb1", ["F4", "Bb4", "D5", "F5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("C2", ["Eb4", "G4", "Bb4", "C5"], ["C5", "Eb5", "G5", "C6"]),
        ("Eb2", ["Eb4", "G4", "Bb4", "D5"], ["Eb5", "G5", "Bb5", "Eb6"]),
        ("Ab1", ["Eb4", "G4", "Ab4", "C5"], ["Ab5", "C6", "Eb6", "G6"]),
        ("Bb1", ["F4", "Bb4", "D5", "F5"], ["Bb5", "D6", "F6", "Bb6"]),
        ("F2", ["Eb4", "F4", "Ab4", "C5"], ["F5", "Ab5", "C6", "Eb6"]),
        ("G1", ["D4", "F4", "G4", "B4"], ["D5", "G5", "B5", "D6"]),
    ]

    # 1) Rhythm section, bass, baroque harpsichord & disco stabs per section
    for bar, (root, pad_notes, arp_notes) in enumerate(chords):
        b = bar * 4.0
        if bar in (0, 8, 16, 24, 36):
            m.play_crash(b, vel=0.88)

        if bar <= 15:
            # --- PART 1: SPEAR OF JUSTICE martial drums + warrior bass + baroque harpsichord ---
            if bar == 15:
                _justice_drums(m, bar, style="roll_out")
                m.play_riser(b + 1.5, 2.5, vel=0.76)
            else:
                _justice_drums(m, bar, style="glory" if bar >= 8 else "march")
            _justice_bass_bar(m, bar, root)
            _justice_baroque_bar(m, bar, arp_notes, vel=0.74 if bar >= 8 else 0.66)
            m.play_pad_chord(pad_notes, b, 3.65, vel=0.74 if bar >= 8 else 0.62, style="brass")

        elif 16 <= bar <= 31:
            # --- PART 2: DEATH BY GLAMOUR four-on-the-floor disco + slap bass + brass stabs ---
            _glamour_drums(m, bar, style="disco")
            if bar == 31:
                # Crisp dramatic break-fill into the cheeky Spider Dance interlude!
                m.play_clap(b + 3.0, vel=1.0, pan=0.0)
                m.play_woodblock(b + 3.5, pitch_hz=920.0, vel=0.86, pan=-0.22)
                m.play_woodblock(b + 3.75, pitch_hz=760.0, vel=0.88, pan=0.22)
            next_root = chords[(bar + 1) % len(chords)][0]
            _glamour_slap_bass_bar(m, bar, root, next_root=next_root)
            for off, d in [(0.0, 0.55), (1.5, 0.45), (2.5, 0.50), (3.5, 0.40)]:
                m.play_staccato_brass(
                    pad_notes,
                    b + off,
                    dur_beats=d,
                    vel=0.84 if off in (0.0, 2.5) else 0.72,
                    pan=-0.26 if off in (0.0, 2.5) else 0.26,
                )
            if bar <= 23:
                m.play_pad_chord(pad_notes, b, 3.6, vel=0.62, style="warm")
            _render_arp_bar(m, bar, arp_notes, vel=0.66, duty=0.125)

        elif 32 <= bar <= 35:
            # --- PART 3: SPIDER DANCE (0:19-0:26 feel — 6.9s cheeky trickster drop!) ---
            _web_drums(m, bar, style="skitter")
            if bar == 35:
                # Cheeky clap + snare snap launching into the Grand Finale!
                for step in range(4):
                    m.play_snare(b + 3.0 + step * 0.25, vel=0.72 + 0.09 * step, tight=True)
                m.play_clap(b + 3.5, vel=0.96, pan=0.0)
            walk = ["B1", "Bb1", "G1", "G1"][bar - 32]
            _web_bass_bar(m, bar, root, walk_note=walk)
            _web_harpsichord_skitter(m, bar, arp_notes, vel=0.82)
            for off in (0.5, 1.5, 2.5, 3.5):
                m.play_staccato_brass(pad_notes, b + off, dur_beats=0.30, vel=0.72, pan=-0.24 if off in (0.5, 2.5) else 0.24)

        else:
            # --- PART 4: GRAND GLAMOUR × JUSTICE FINALE (Bars 36-43) ---
            _glamour_drums(m, bar, style="encore")
            if bar == 43:
                # Explosive martial tom cascade slingshotting back into Bar 0's Justice Fanfare!
                m.play_snare(b + 2.5, vel=0.96, tight=True)
                m.play_tom(b + 3.0, pitch_hz=260.0, vel=0.96, pan=-0.24)
                m.play_tom(b + 3.25, pitch_hz=205.0, vel=0.98, pan=-0.06)
                m.play_tom(b + 3.50, pitch_hz=160.0, vel=1.00, pan=0.10)
                m.play_tom(b + 3.75, pitch_hz=122.0, vel=1.04, pan=0.26)
            next_root = chords[(bar + 1) % len(chords)][0]
            _glamour_slap_bass_bar(m, bar, root, next_root=next_root)
            for off, d in [(0.0, 0.55), (1.5, 0.45), (2.5, 0.50), (3.5, 0.40)]:
                m.play_staccato_brass(
                    pad_notes,
                    b + off,
                    dur_beats=d,
                    vel=0.86 if off in (0.0, 2.5) else 0.74,
                    pan=-0.26 if off in (0.0, 2.5) else 0.26,
                )
            m.play_pad_chord(pad_notes, b, 3.6, vel=0.68, style="brass")
            _render_arp_bar(m, bar, arp_notes, vel=0.72, mode="bell")

    # =========================================================================
    # MELODIES & SOLOS
    # =========================================================================

    # 1) PART 1 (Bars 0-15, 0:00-0:27.4): SPEAR OF JUSTICE Opening Fanfare
    p1_lead: list[NoteEvent] = [
        # Bar 0 (Cm) — Urgent noble trumpet call!
        ("C5", 0.5, 1.06), ("G5", 1.0, 1.14, "F5"), ("F5", 0.5, 1.0), ("Eb5", 0.5, 1.0), ("D5", 0.5, 0.98), ("Eb5", 0.5, 1.02), ("G5", 0.5, 1.08),
        # Bar 1 (Ab)
        ("Ab5", 1.0, 1.12), ("G5", 0.5, 1.02), ("Eb5", 0.5, 0.98), ("C5", 1.0, 1.0), ("Eb5", 0.5, 0.98), ("Ab5", 0.5, 1.06),
        # Bar 2 (Bb)
        ("Bb5", 1.0, 1.12, "Ab5"), ("Ab5", 0.5, 1.02), ("G5", 0.5, 1.0), ("F5", 1.0, 1.04), ("D5", 0.5, 0.96), ("F5", 0.5, 1.0),
        # Bar 3 (G7)
        ("G5", 1.5, 1.12), ("F5", 0.5, 1.0), ("D5", 0.5, 0.98), ("G5", 0.5, 1.04), ("B5", 1.0, 1.12),
        # Bar 4 (Cm) — Soaring warrior leap!
        ("C6", 1.0, 1.16, "B5"), ("G5", 0.5, 1.04), ("Eb5", 0.5, 1.0), ("G5", 0.5, 1.04), ("C6", 0.5, 1.10), ("D6", 0.5, 1.12), ("Eb6", 0.5, 1.16),
        # Bar 5 (Ab)
        ("C6", 1.5, 1.14), ("Bb5", 0.5, 1.02), ("Ab5", 1.0, 1.06), ("Eb5", 0.5, 0.98), ("Ab5", 0.5, 1.04),
        # Bar 6 (Fm)
        ("F5", 0.5, 1.02), ("Ab5", 0.5, 1.04), ("C6", 1.0, 1.12), ("Bb5", 0.5, 1.02), ("Ab5", 0.5, 1.0), ("G5", 0.5, 1.0), ("F5", 0.5, 0.98),
        # Bar 7 (G7)
        ("G5", 1.5, 1.12), ("F5", 0.5, 1.0), ("G5", 0.5, 1.04), ("Ab5", 0.5, 1.06), ("B5", 0.5, 1.10), ("G5", 0.5, 1.04),
    ]
    p1_lead_2: list[NoteEvent] = list(p1_lead[:26]) + [
        # Bars 12-15 (Ab -> Bb -> Fm -> G7): Climactic martial lift into Glamour!
        ("Ab5", 0.5, 1.08), ("C6", 0.5, 1.10), ("Eb6", 1.5, 1.18, "D6"), ("D6", 0.5, 1.08), ("C6", 0.5, 1.06), ("Bb5", 0.5, 1.04),
        ("Bb5", 0.5, 1.08), ("D6", 0.5, 1.12), ("F6", 1.5, 1.20, "Eb6"), ("Eb6", 0.5, 1.10), ("D6", 0.5, 1.08), ("C6", 0.5, 1.06),
        ("C6", 1.0, 1.14), ("Ab5", 0.5, 1.06), ("F5", 0.5, 1.02), ("Ab5", 0.5, 1.06), ("C6", 0.5, 1.12), ("Eb6", 1.0, 1.16),
        ("D6", 1.0, 1.16), ("B5", 0.5, 1.06), ("G5", 0.5, 1.04), ("B5", 0.5, 1.08), ("D6", 0.5, 1.12), ("F6", 0.5, 1.16), ("G6", 0.5, 1.18),
    ]
    p1_harm_2: list[NoteEvent] = [
        ("G4", 0.5, 0.84), ("Eb5", 1.0, 0.88), ("D5", 0.5, 0.80), ("C5", 0.5, 0.80), ("B4", 0.5, 0.78), ("C5", 0.5, 0.82), ("Eb5", 0.5, 0.84),
        ("Eb5", 1.0, 0.86), ("Eb5", 0.5, 0.80), ("C5", 0.5, 0.78), ("Ab4", 1.0, 0.78), ("C5", 0.5, 0.78), ("Eb5", 0.5, 0.82),
        ("F5", 1.0, 0.88), ("F5", 0.5, 0.80), ("Eb5", 0.5, 0.80), ("D5", 1.0, 0.82), ("Bb4", 0.5, 0.76), ("D5", 0.5, 0.80),
        ("D5", 1.5, 0.86), ("D5", 0.5, 0.80), ("B4", 0.5, 0.78), ("D5", 0.5, 0.82), ("G5", 1.0, 0.88),
        ("Eb5", 0.5, 0.84), ("Ab5", 0.5, 0.86), ("C6", 1.5, 0.92), ("Bb5", 0.5, 0.84), ("Ab5", 0.5, 0.82), ("G5", 0.5, 0.80),
        ("F5", 0.5, 0.84), ("Bb5", 0.5, 0.88), ("D6", 1.5, 0.94), ("C6", 0.5, 0.86), ("Bb5", 0.5, 0.84), ("Ab5", 0.5, 0.82),
        ("Ab5", 1.0, 0.88), ("F5", 0.5, 0.82), ("C5", 0.5, 0.78), ("F5", 0.5, 0.82), ("Ab5", 0.5, 0.86), ("C6", 1.0, 0.90),
        ("B5", 1.0, 0.90), ("G5", 0.5, 0.84), ("D5", 0.5, 0.80), ("G5", 0.5, 0.84), ("B5", 0.5, 0.88), ("D6", 0.5, 0.90), ("D6", 0.5, 0.92),
    ]
    _render_melody(m, 0.0, p1_lead, wave_mode="brass", vib_cents=18.0, gate=0.90)
    _render_melody(m, 32.0, p1_lead_2, wave_mode="brass", vib_cents=19.0, gate=0.90)
    _render_melody(m, 32.0, p1_harm_2, wave_mode="brass", vib_cents=12.0, pan=0.28, bus="harmony", gain_scale=0.74, gate=0.90)

    # 2) PART 2A (Bars 16-23, 0:27.4-0:41.1): DEATH BY GLAMOUR (1:00-1:25 feel)
    # Soaring, dazzling, heartfelt neon-disco spotlight chorus!
    p2_glam_chorus: list[NoteEvent] = [
        # Bar 16 (Abmaj7) — Explosive dazzling spotlight entrance!
        ("Eb6", 1.0, 1.14, "C6"), ("F6", 0.5, 1.08), ("G6", 0.5, 1.12), ("Ab6", 1.5, 1.18), ("G6", 0.5, 1.08),
        # Bar 17 (Bb)
        ("F6", 1.0, 1.14), ("Eb6", 0.5, 1.06), ("D6", 0.5, 1.06), ("Bb5", 1.0, 1.06), ("D6", 1.0, 1.10),
        # Bar 18 (Gm7)
        ("D6", 1.0, 1.12), ("F6", 0.5, 1.08), ("G6", 0.5, 1.12), ("Bb6", 1.5, 1.18, "G6"), ("G6", 0.5, 1.08),
        # Bar 19 (Cm7)
        ("G6", 1.0, 1.16), ("F6", 0.5, 1.08), ("Eb6", 0.5, 1.08), ("C6", 1.5, 1.10), ("Eb6", 0.5, 1.06),
        # Bar 20 (Fm7)
        ("F6", 0.5, 1.10), ("G6", 0.5, 1.12), ("Ab6", 1.0, 1.18), ("C7", 1.0, 1.20, "Bb6"), ("Bb6", 0.5, 1.10), ("Ab6", 0.5, 1.08),
        # Bar 21 (Bb7)
        ("Ab6", 1.0, 1.16), ("G6", 0.5, 1.08), ("F6", 0.5, 1.08), ("D6", 1.5, 1.10), ("F6", 0.5, 1.08),
        # Bar 22 (Ebmaj7)
        ("G6", 1.5, 1.18), ("F6", 0.5, 1.08), ("Eb6", 1.0, 1.12), ("Bb5", 1.0, 1.06),
        # Bar 23 (G7) — Glamorous runway spotlight cue for the SAX SOLO!
        ("D6", 1.0, 1.14), ("F6", 0.5, 1.10), ("G6", 1.5, 1.18), ("F6", 0.5, 1.08), ("D6", 0.5, 1.06),
    ]
    p2_glam_harm: list[NoteEvent] = [
        ("C6", 1.0, 0.86), ("D6", 0.5, 0.82), ("Eb6", 0.5, 0.84), ("Eb6", 1.5, 0.90), ("Eb6", 0.5, 0.82),
        ("D6", 1.0, 0.86), ("C6", 0.5, 0.80), ("Bb5", 0.5, 0.80), ("F5", 1.0, 0.80), ("Bb5", 1.0, 0.84),
        ("Bb5", 1.0, 0.84), ("D6", 0.5, 0.82), ("D6", 0.5, 0.84), ("F6", 1.5, 0.90), ("D6", 0.5, 0.82),
        ("Eb6", 1.0, 0.88), ("D6", 0.5, 0.82), ("C6", 0.5, 0.82), ("G5", 1.5, 0.84), ("C6", 0.5, 0.82),
        ("C6", 0.5, 0.84), ("Eb6", 0.5, 0.86), ("F6", 1.0, 0.90), ("Ab6", 1.0, 0.92), ("G6", 0.5, 0.84), ("F6", 0.5, 0.84),
        ("F6", 1.0, 0.88), ("Eb6", 0.5, 0.82), ("D6", 0.5, 0.82), ("Bb5", 1.5, 0.84), ("D6", 0.5, 0.82),
        ("Eb6", 1.5, 0.90), ("D6", 0.5, 0.82), ("Bb5", 1.0, 0.84), ("G5", 1.0, 0.80),
        ("B5", 1.0, 0.86), ("D6", 0.5, 0.84), ("D6", 1.5, 0.90), ("D6", 0.5, 0.82), ("B5", 0.5, 0.80),
    ]
    _render_melody(m, 64.0, p2_glam_chorus, duty_start=0.22, duty_end=0.40, vib_cents=18.0, gate=0.88)
    _render_melody(m, 64.0, p2_glam_harm, wave_mode="sax", vib_cents=16.0, pan=0.28, bus="harmony", gain_scale=0.68, gate=0.88)

    # 3) PART 2B (Bars 24-31, 0:41.1-0:54.9): DEATH BY GLAMOUR (1:25-1:40 feel)
    # Showstopping Expressive 16-bit Synth-Saxophone Solo!
    p2_sax_solo: list[NoteEvent] = [
        # Bar 24 (Cm7)
        ("G5", 0.5, 1.08), ("Bb5", 0.5, 1.10), ("C6", 1.0, 1.18, "B5"), ("Eb6", 0.5, 1.14), ("C6", 0.5, 1.08), ("Bb5", 0.5, 1.06), ("G5", 0.5, 1.04),
        # Bar 25 (F7 Dorian!) — Jazzy A-natural sparkle!
        ("A5", 0.75, 1.16, "Ab5"), ("C6", 0.75, 1.16), ("Eb6", 1.0, 1.20, "D6"), ("C6", 0.5, 1.08), ("A5", 0.5, 1.06), ("F5", 0.5, 1.04),
        # Bar 26 (Cm7) — Bluesy Gb grace bend!
        ("G5", 0.25, 1.06), ("Gb5", 0.25, 1.02), ("F5", 0.5, 1.04), ("Eb5", 0.5, 1.02), ("C5", 0.5, 1.04),
        ("Eb5", 0.5, 1.06), ("G5", 0.5, 1.10), ("Bb5", 0.5, 1.14), ("C6", 0.5, 1.16),
        # Bar 27 (F7) — High soulful sax wail!
        ("Eb6", 0.5, 1.16), ("F6", 0.5, 1.18), ("G6", 1.5, 1.24, "Gb6"), ("F6", 0.5, 1.12), ("Eb6", 0.5, 1.10), ("C6", 0.5, 1.08),
        # Bar 28 (Abmaj7)
        ("Eb6", 0.75, 1.16), ("C6", 0.25, 1.06), ("Ab5", 0.5, 1.06), ("C6", 0.5, 1.08),
        ("Eb6", 0.5, 1.14), ("G6", 1.0, 1.20, "F6"), ("Eb6", 0.5, 1.08),
        # Bar 29 (Bb)
        ("F6", 0.75, 1.18), ("D6", 0.25, 1.06), ("Bb5", 0.5, 1.06), ("D6", 0.5, 1.10),
        ("F6", 0.5, 1.16), ("Bb6", 1.0, 1.22, "Ab6"), ("F6", 0.5, 1.10),
        # Bar 30 (Fm7) — Blazing jazz-disco flourish!
        ("Ab6", 0.5, 1.18), ("G6", 0.25, 1.10), ("F6", 0.25, 1.10), ("Eb6", 0.5, 1.12), ("C6", 0.5, 1.08),
        ("Eb6", 0.5, 1.12), ("F6", 0.5, 1.16), ("Ab6", 0.5, 1.18), ("F6", 0.5, 1.10),
        # Bar 31 (G7) — Cheeky stop setting up the Spider Dance break!
        ("G6", 1.25, 1.22, "Gb6"), ("F6", 0.25, 1.08), ("D6", 0.5, 1.08), ("B5", 0.5, 1.06), ("G5", 0.5, 1.06), (None, 1.0),
    ]
    _render_melody(m, 96.0, p2_sax_solo, wave_mode="sax", vib_cents=26.0, gain_scale=1.12, gate=0.92)

    # 4) PART 3 (Bars 32-35, 0:54.9-1:01.7 — 6.86s!): SPIDER DANCE (0:19-0:26 feel!)
    # Instant mischievous skittering staccato clavinet + harpsichord spider-leg hook!
    p3_spider: list[NoteEvent] = [
        # Bar 32 (Cm) — Cheeky staccato tip-toe leaps!
        ("G6", 0.25, 1.08), ("Eb6", 0.25, 1.0), ("C6", 0.5, 1.06), ("G5", 0.25, 0.96), ("C6", 0.25, 1.0), ("Eb6", 0.5, 1.08),
        ("D6", 0.25, 1.0), ("Eb6", 0.25, 1.06), ("G6", 0.5, 1.12), ("Eb6", 0.5, 1.02), ("C6", 0.5, 1.0),
        # Bar 33 (G7/B) — Playful chromatic wink!
        ("B5", 0.5, 1.06), ("D6", 0.25, 1.0), ("F6", 0.25, 1.06), ("G6", 0.5, 1.12), ("F6", 0.25, 1.02), ("D6", 0.25, 0.98),
        ("B5", 0.25, 1.02), ("C6", 0.25, 1.02), ("D6", 0.25, 1.06), ("F6", 0.25, 1.08), ("G6", 0.5, 1.12), ("D6", 0.5, 1.02),
        # Bar 34 (Ab) — Fast skittering spider run!
        ("Ab5", 0.25, 1.04), ("C6", 0.25, 1.06), ("Eb6", 0.25, 1.10), ("G6", 0.25, 1.12),
        ("Ab6", 0.5, 1.16), ("G6", 0.25, 1.06), ("Eb6", 0.25, 1.04),
        ("C6", 0.25, 1.04), ("D6", 0.25, 1.04), ("Eb6", 0.25, 1.08), ("F6", 0.25, 1.10), ("Eb6", 0.5, 1.08), ("C6", 0.5, 1.04),
        # Bar 35 (G7) — Cheeky chromatic giggle launching straight into the Grand Climax!
        ("B5", 0.25, 1.02), ("C6", 0.25, 1.04), ("C#6", 0.25, 1.06), ("D6", 0.25, 1.08),
        ("Eb6", 0.25, 1.10), ("E6", 0.25, 1.12), ("F6", 0.25, 1.14), ("F#6", 0.25, 1.16),
        ("G6", 0.5, 1.20), ("D6", 0.5, 1.08), ("B5", 0.5, 1.06), ("D6", 0.5, 1.12),
    ]
    _render_melody(m, 128.0, p3_spider, duty_start=0.15, duty_end=0.20, vib_cents=10.0, gate=0.64, gain_scale=1.06)
    _render_melody(m, 128.0, p3_spider, wave_mode="harpsichord", pan=0.26, bus="harmony", gain_scale=0.88)

    # 5) PART 4 (Bars 36-43, 1:01.7-1:15.4): GRAND GLAMOUR × JUSTICE FINALE!
    # Euphoric Death by Glamour 1:40-1:50 peak fused with bold Spear of Justice brass hits!
    p4_finale: list[NoteEvent] = [
        # Bar 36 (Abmaj7)
        ("Eb6", 1.0, 1.16, "C6"), ("F6", 0.5, 1.10), ("G6", 0.5, 1.14), ("Ab6", 1.5, 1.20), ("G6", 0.5, 1.10),
        # Bar 37 (Bb)
        ("F6", 1.0, 1.16), ("G6", 0.5, 1.10), ("Ab6", 0.5, 1.14), ("Bb6", 1.5, 1.22, "Ab6"), ("Ab6", 0.5, 1.12),
        # Bar 38 (Cm7) — Heroic Spear-of-Justice motif woven into the Disco beat!
        ("G6", 1.0, 1.18), ("F6", 0.5, 1.10), ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.08), ("Eb6", 0.5, 1.12), ("G6", 1.0, 1.18),
        # Bar 39 (Eb)
        ("Bb6", 1.5, 1.22, "Ab6"), ("Ab6", 0.5, 1.12), ("G6", 1.0, 1.14), ("Eb6", 1.0, 1.10),
        # Bar 40 (Abmaj7)
        ("C6", 0.5, 1.08), ("Eb6", 0.5, 1.12), ("Ab6", 1.0, 1.18), ("C7", 1.5, 1.22, "Bb6"), ("Bb6", 0.5, 1.12),
        # Bar 41 (Bb)
        ("Bb6", 1.0, 1.20), ("Ab6", 0.5, 1.12), ("G6", 0.5, 1.10), ("F6", 1.5, 1.14), ("Eb6", 0.5, 1.08),
        # Bar 42 (Fm7)
        ("F6", 0.5, 1.12), ("G6", 0.5, 1.14), ("Ab6", 1.0, 1.18), ("G6", 0.5, 1.12), ("F6", 0.5, 1.10), ("Eb6", 0.5, 1.08), ("D6", 0.5, 1.08),
        # Bar 43 (G7) — Glorious brass + sax turnaround straight back to Bar 0!
        ("G6", 1.5, 1.22), ("F6", 0.5, 1.12), ("D6", 0.5, 1.10), ("B5", 0.5, 1.08), ("D6", 0.5, 1.12), ("G6", 0.5, 1.16),
    ]
    p4_brass_counter: list[NoteEvent] = [
        ("C6", 1.0, 0.90), ("D6", 0.5, 0.84), ("Eb6", 0.5, 0.86), ("Eb6", 1.5, 0.94), ("Eb6", 0.5, 0.86),
        ("D6", 1.0, 0.90), ("Eb6", 0.5, 0.86), ("F6", 0.5, 0.88), ("F6", 1.5, 0.94), ("F6", 0.5, 0.86),
        ("Eb6", 1.0, 0.92), ("D6", 0.5, 0.84), ("C6", 0.5, 0.84), ("B5", 0.5, 0.82), ("C6", 0.5, 0.86), ("Eb6", 1.0, 0.92),
        ("G6", 1.5, 0.94), ("F6", 0.5, 0.86), ("Eb6", 1.0, 0.88), ("Bb5", 1.0, 0.84),
        ("Ab5", 0.5, 0.84), ("C6", 0.5, 0.88), ("Eb6", 1.0, 0.92), ("Ab6", 1.5, 0.96), ("G6", 0.5, 0.88),
        ("F6", 1.0, 0.92), ("F6", 0.5, 0.86), ("Eb6", 0.5, 0.86), ("D6", 1.5, 0.88), ("C6", 0.5, 0.84),
        ("C6", 0.5, 0.86), ("Eb6", 0.5, 0.88), ("F6", 1.0, 0.92), ("Eb6", 0.5, 0.86), ("D6", 0.5, 0.86), ("C6", 0.5, 0.84), ("B5", 0.5, 0.84),
        ("D6", 1.5, 0.94), ("D6", 0.5, 0.86), ("B5", 0.5, 0.84), ("G5", 0.5, 0.84), ("B5", 0.5, 0.88), ("D6", 0.5, 0.92),
    ]
    _render_melody(m, 144.0, p4_finale, duty_start=0.22, duty_end=0.40, vib_cents=20.0, gain_scale=1.06, gate=0.88)
    _render_melody(m, 144.0, p4_brass_counter, wave_mode="brass", vib_cents=16.0, pan=0.28, bus="harmony", gain_scale=0.80, gate=0.90)

    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.24, wet=0.20, taps=3, lpf_hz=4800.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.18, wet=0.16, taps=2, lpf_hz=5400.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.06,
            "harmony": 0.92,
            "arp": 0.76,
            "pad": 0.88,
            "bass": 1.08,
            "drums": 1.04,
        },
        target_rms_db=-13.0,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 9: "PRISM PARADOX" — Retro RPG Boss Funk (148 BPM, F# Minor / A Major)
# =============================================================================

def _render_nasal_lead(
    m: LoopMixer,
    start_beat: float,
    events: Sequence[tuple],
    *,
    expected_beats: float | None = None,
    duty_start: float = 0.115,
    duty_end: float = 0.195,
    vib_cents: float = 15.0,
    pan: float = -0.05,
    bus: str = "lead",
    gain_scale: float = 1.0,
    gate: float = 0.86,
    default_octave: float = 0.0,
) -> float:
    """Render nasal metallic pulse lead events: (pitch, dur[, vel[, slide_from[, oct_double[, gate_ov]]]])."""
    cursor = start_beat
    for ev in events:
        pitch = ev[0]
        dur = float(ev[1])
        vel = float(ev[2]) if len(ev) > 2 else 1.0
        slide_from = ev[3] if len(ev) > 3 else None
        oct_dbl = float(ev[4]) if len(ev) > 4 else default_octave
        ev_gate = float(ev[5]) if len(ev) > 5 else gate
        if pitch is not None:
            m.play_nasal_pulse_lead(
                pitch,
                cursor,
                dur,
                vel=vel * gain_scale,
                duty_start=duty_start,
                duty_end=duty_end,
                vib_cents=vib_cents,
                slide_from=slide_from,
                pan=pan,
                bus=bus,
                gate=ev_gate,
                octave_double=oct_dbl,
            )
        cursor += dur
    if expected_beats is not None:
        actual = cursor - start_beat
        assert abs(actual - expected_beats) < 1e-6, f"Lead duration mismatch: {actual} != {expected_beats}"
    return cursor


def _render_thin_square_line(
    m: LoopMixer,
    start_beat: float,
    events: Sequence[tuple],
    *,
    expected_beats: float | None = None,
    pan: float = 0.30,
    alt_pan: bool = False,
    duty: float = 0.50,
    gain_scale: float = 1.0,
    gate: float = 0.72,
    bus: str = "arp",
) -> float:
    """Render thin high-pitched square counter-melody / chromatic run / call-and-response."""
    cursor = start_beat
    for i, ev in enumerate(events):
        pitch = ev[0]
        dur = float(ev[1])
        vel = float(ev[2]) if len(ev) > 2 else 0.85
        ev_gate = float(ev[3]) if len(ev) > 3 else gate
        if pitch is not None:
            p = (pan if i % 2 == 0 else -pan) if alt_pan else pan
            m.play_thin_square(
                pitch,
                cursor,
                dur_beats=dur,
                vel=vel * gain_scale,
                pan=p,
                duty=duty,
                gate=ev_gate,
                bus=bus,
            )
        cursor += dur
    if expected_beats is not None:
        actual = cursor - start_beat
        assert abs(actual - expected_beats) < 1e-6, f"Square line duration mismatch: {actual} != {expected_beats}"
    return cursor


def _paradox_drums(m: LoopMixer, bar: int, style: str = "hook") -> None:
    """Driving, danceable crunchy retro RPG funk drums with frequent small fills."""
    b = bar * 4.0

    # --- Base Kick & Dry Snare Pocket per Section ---
    if style == "funk":
        # Syncopated electronic-funk pocket
        for off, acc in [(0.0, True), (0.75, False), (1.5, False), (2.5, True), (3.25, False)]:
            m.play_crunchy_kick(b + off, vel=1.04 if acc else 0.88, accent=acc)
        m.play_dry_snare(b + 1.0, vel=1.02)
        m.play_dry_snare(b + 3.0, vel=1.05)
        # Funky dry ghost snares
        m.play_dry_snare(b + 1.75, vel=0.58, ghost=True, pan=-0.10)
        m.play_dry_snare(b + 2.25, vel=0.54, ghost=True, pan=0.12)
        if bar % 2 == 1:
            m.play_dry_snare(b + 3.75, vel=0.64, ghost=True, pan=-0.08)
        # Crunchy 16th hi-hats with funky open-hat bark on '& of 2' & '& of 4'
        for step in range(16):
            off = step * 0.25
            if step in (6, 14):
                m.play_crunchy_hat(b + off, vel=0.82, open_hat=True, pan=-0.22)
            elif step % 2 == 0:
                m.play_crunchy_hat(b + off, vel=0.70, open_hat=False, pan=-0.24)
            else:
                m.play_crunchy_hat(b + off, vel=0.42, open_hat=False, pan=-0.20)
        # Short NES noise-channel funk rim ticks
        for off, rate in [(0.5, 7600.0), (2.0, 5800.0), (2.75, 8400.0)]:
            m.play_noise_perc(b + off, vel=0.66, rate_hz=rate, dur_s=0.024, metallic=True, pan=0.26)

    elif style == "mischief":
        # Fast-moving bouncy double-time mischievous trickster groove
        for off, acc in [(0.0, True), (0.5, False), (1.5, True), (2.0, False), (2.75, False), (3.5, False)]:
            m.play_crunchy_kick(b + off, vel=0.96 if acc else 0.82, accent=acc)
        m.play_dry_snare(b + 1.0, vel=0.96)
        m.play_dry_snare(b + 3.0, vel=1.00)
        # Skittering metallic NES noise-channel 16th percussion!
        noise_steps = [
            (0.25, 9200.0, 0.56, -0.26),
            (0.75, 6400.0, 0.72, 0.28),
            (1.25, 10800.0, 0.62, -0.22),
            (1.75, 7200.0, 0.76, 0.24),
            (2.25, 9600.0, 0.60, -0.28),
            (2.50, 5400.0, 0.74, 0.20),
            (3.25, 11200.0, 0.68, -0.24),
            (3.75, 6800.0, 0.80, 0.26),
        ]
        for off, rate, vel, pan in noise_steps:
            m.play_noise_perc(b + off, vel=vel, rate_hz=rate, dur_s=0.022, metallic=True, pan=pan)
        for step in range(8):
            m.play_crunchy_hat(b + step * 0.5, vel=0.68 if step % 2 == 1 else 0.52, open_hat=(step == 7), pan=-0.22)

    else:
        # Driving RPG battle funk groove (hook / triumph / reprise / finale)
        intense = style in ("triumph", "reprise", "finale")
        kick_offs = (
            [(0.0, True), (0.75, False), (1.5, True), (2.0, True), (2.75, False), (3.5, False)]
            if intense
            else [(0.0, True), (0.75, False), (1.5, False), (2.0, True), (2.75, False)]
        )
        for off, acc in kick_offs:
            m.play_crunchy_kick(b + off, vel=1.05 if acc else 0.90, accent=acc)
        m.play_dry_snare(b + 1.0, vel=1.00)
        m.play_dry_snare(b + 3.0, vel=1.04)
        # Subtle syncopated ghost snare on odd bars
        if bar % 2 == 1:
            m.play_dry_snare(b + 1.75, vel=0.52, ghost=True, pan=-0.10)
            m.play_dry_snare(b + 2.25, vel=0.48, ghost=True, pan=0.10)
        # Driving double-time 16th crunchy hi-hats
        for step in range(16):
            off = step * 0.25
            is_open = (step == 14) or (intense and step == 6)
            if is_open:
                m.play_crunchy_hat(b + off, vel=0.78, open_hat=True, pan=-0.20)
            elif step % 4 == 0:
                m.play_crunchy_hat(b + off, vel=0.68, open_hat=False, pan=-0.24)
            elif step % 2 == 0:
                m.play_crunchy_hat(b + off, vel=0.58, open_hat=False, pan=-0.22)
            else:
                m.play_crunchy_hat(b + off, vel=0.42 if intense else 0.32, open_hat=False, pan=-0.25)
        # Short NES noise-channel accents on upbeat 16ths
        m.play_noise_perc(b + 0.5, vel=0.52, rate_hz=8200.0, dur_s=0.020, metallic=True, pan=0.25)
        m.play_noise_perc(b + 2.5, vel=0.56, rate_hz=6400.0, dur_s=0.022, metallic=True, pan=0.25)

    # --- Frequent Small Drum Fills (every 2, 4, and 8 bars!) ---
    if bar in (1, 5, 9, 13, 17, 21, 25, 29, 33, 37, 41, 45):
        # Quick, snappy 2-beat micro-fill (snare + metallic noise tick)
        m.play_noise_perc(b + 3.25, vel=0.76, rate_hz=9400.0, dur_s=0.024, metallic=True, pan=-0.18)
        m.play_dry_snare(b + 3.50, vel=0.82, ghost=True, pan=0.08)
        m.play_dry_snare(b + 3.75, vel=0.96, pan=-0.06)
    elif bar in (3, 11, 19, 27, 35, 43):
        # Punchy 1-bar mid-phrase tom & snare turnaround
        m.play_dry_snare(b + 3.00, vel=1.00)
        m.play_tom(b + 3.25, pitch_hz=245.0, vel=0.90, pan=-0.20)
        m.play_dry_snare(b + 3.50, vel=0.88, pan=0.05)
        m.play_tom(b + 3.75, pitch_hz=175.0, vel=0.96, pan=0.22)
    elif bar in (7, 15, 23, 31, 39):
        # Expressive theatrical 2-beat 16th-note section-transition fill!
        m.play_dry_snare(b + 2.00, vel=0.96)
        m.play_crunchy_kick(b + 2.25, vel=0.95, accent=True)
        m.play_dry_snare(b + 2.50, vel=0.92)
        m.play_noise_perc(b + 2.75, vel=0.84, rate_hz=10200.0, dur_s=0.028, metallic=True, pan=-0.22)
        m.play_tom(b + 3.00, pitch_hz=280.0, vel=0.94, pan=-0.26)
        m.play_tom(b + 3.25, pitch_hz=225.0, vel=0.95, pan=-0.08)
        m.play_tom(b + 3.50, pitch_hz=175.0, vel=0.98, pan=0.10)
        m.play_dry_snare(b + 3.75, vel=1.08, pan=0.04)
    elif bar == 47:
        # Tight, electrifying seamless-loop turnaround right back into Bar 0 Beat 1!
        m.play_dry_snare(b + 2.00, vel=1.00)
        m.play_noise_perc(b + 2.25, vel=0.86, rate_hz=8800.0, dur_s=0.025, metallic=True, pan=0.22)
        m.play_dry_snare(b + 2.50, vel=0.96)
        m.play_crunchy_kick(b + 2.75, vel=0.98, accent=True)
        m.play_tom(b + 3.00, pitch_hz=270.0, vel=0.96, pan=-0.24)
        m.play_tom(b + 3.25, pitch_hz=215.0, vel=0.96, pan=-0.06)
        m.play_dry_snare(b + 3.50, vel=1.02, pan=0.06)
        m.play_dry_snare(b + 3.75, vel=1.08, pan=0.02)
        m.play_crunchy_kick(b + 3.75, vel=0.96, accent=True)


def _paradox_bass_bar(
    m: LoopMixer,
    bar: int,
    root: str,
    next_root: str,
    style: str = "hook",
) -> None:
    """Deep, buzzy, hyper-melodic syncopated bassline with octave jumps & chromatic walks."""
    b = bar * 4.0
    r_m = note_to_midi(root)
    n_m = note_to_midi(next_root)
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    def m2n(midi_val: int) -> str:
        return f"{names[midi_val % 12]}{(midi_val // 12) - 1}"

    oct_up = m2n(r_m + 12)
    fifth = m2n(r_m + 7)
    flat7 = m2n(r_m + 10)
    min3 = m2n(r_m + 3)
    maj3 = m2n(r_m + 4)
    # Chromatic approach note into next bar's root (half-step below or above)
    approach = m2n(n_m - 1 if n_m >= r_m else n_m + 1)
    approach2 = m2n(n_m - 2 if n_m >= r_m else n_m + 2)

    if style == "funk":
        # Ultra-funky syncopated slap/buzz bassline (co-lead!)
        third = maj3 if root in ("B1", "D2", "G1", "C#2") else min3
        pat = [
            (root, 0.00, 0.50, 1.06, False, None),
            (oct_up, 0.50, 0.25, 0.96, True, None),
            (root, 0.75, 0.25, 0.88, False, None),
            (flat7, 1.00, 0.25, 0.92, False, None),
            (oct_up, 1.25, 0.25, 0.98, True, flat7),
            (root, 1.50, 0.50, 1.02, False, None),
            (third, 2.00, 0.25, 0.94, False, None),
            (fifth, 2.25, 0.25, 0.96, True, None),
            (oct_up, 2.50, 0.50, 1.00, True, fifth),
            (fifth, 3.00, 0.25, 0.92, False, None),
            (approach2, 3.25, 0.25, 0.90, False, None),
            (approach, 3.50, 0.25, 0.96, True, None),
            (m2n(n_m + 12) if bar % 2 == 1 else approach, 3.75, 0.25, 0.98, True, None),
        ]
    elif style == "mischief":
        # Bouncy staccato octave-jumping trickster bass with cheeky chromatic darts
        pat = [
            (root, 0.00, 0.25, 1.04, False, None),
            (oct_up, 0.25, 0.25, 0.92, True, None),
            (root, 0.50, 0.25, 0.92, False, None),
            (fifth, 0.75, 0.25, 0.96, True, None),
            (root, 1.00, 0.25, 0.96, False, None),
            (oct_up, 1.25, 0.25, 0.94, True, None),
            (flat7, 1.50, 0.25, 0.90, False, None),
            (oct_up, 1.75, 0.25, 0.98, True, flat7),
            (root, 2.00, 0.25, 1.02, False, None),
            (min3, 2.25, 0.25, 0.92, False, None),
            (fifth, 2.50, 0.25, 0.96, True, None),
            (m2n(r_m + 6), 2.75, 0.25, 0.94, False, None),  # Mischievous chromatic #4!
            (fifth, 3.00, 0.25, 0.96, True, None),
            (root, 3.25, 0.25, 0.90, False, None),
            (approach2, 3.50, 0.25, 0.92, False, None),
            (approach, 3.75, 0.25, 1.00, True, None),
        ]
    elif style in ("triumph", "finale"):
        # Driving heroic syncopated bassline with soaring octave leaps & chromatic run-ups
        pat = [
            (root, 0.00, 0.50, 1.08, False, None),
            (oct_up, 0.50, 0.25, 0.96, True, None),
            (root, 0.75, 0.25, 0.92, False, None),
            (fifth, 1.00, 0.50, 0.98, False, None),
            (oct_up, 1.50, 0.50, 1.00, True, flat7),
            (root, 2.00, 0.50, 1.04, False, None),
            (oct_up, 2.50, 0.25, 0.96, True, None),
            (flat7, 2.75, 0.25, 0.92, False, None),
            (fifth, 3.00, 0.25, 0.96, False, None),
            (m2n(r_m + 9), 3.25, 0.25, 0.94, True, None),
            (approach2, 3.50, 0.25, 0.94, False, None),
            (approach, 3.75, 0.25, 1.02, True, None),
        ]
    else:
        # Infectious hook / reprise bassline: memorable syncopated funk-arcade motif!
        pat = [
            (root, 0.00, 0.50, 1.06, False, None),
            (oct_up, 0.50, 0.25, 0.94, True, None),
            (root, 0.75, 0.25, 0.90, False, None),
            (root, 1.00, 0.25, 0.92, False, None),
            (fifth, 1.25, 0.25, 0.94, False, None),
            (oct_up, 1.50, 0.50, 0.98, True, flat7),
            (root, 2.00, 0.50, 1.04, False, None),
            (flat7, 2.50, 0.25, 0.92, False, None),
            (oct_up, 2.75, 0.25, 0.98, True, None),
            (fifth, 3.00, 0.50, 0.96, False, None),
            (approach, 3.50, 0.25, 0.94, False, None),
            (m2n(n_m + 12) if bar % 4 == 3 else oct_up, 3.75, 0.25, 0.98, True, None),
        ]

    for pitch, off, dur, vel, pop, slide in pat:
        m.play_buzzy_funk_bass(
            pitch,
            b + off,
            dur_beats=dur,
            vel=vel,
            pop=pop,
            slide_from=slide,
            gate=0.78 if style == "mischief" else 0.84,
        )


def _paradox_arp_bar(
    m: LoopMixer,
    bar: int,
    chord_notes: Sequence[str],
    *,
    pattern: Sequence[int] = (0, 1, 2, 3, 2, 1, 0, 2, 1, 2, 3, 4, 3, 2, 1, 2),
    vel: float = 0.74,
    pan_width: float = 0.54,
    skip_steps: Sequence[int] = (),
) -> None:
    """Rapid ascending & descending thin high square-wave 16th-note arpeggio."""
    b = bar * 4.0
    n_notes = len(chord_notes)
    skip = set(skip_steps)
    for step, idx in enumerate(pattern):
        if step in skip:
            continue
        p = chord_notes[idx % n_notes]
        pan = pan_width if (step % 4 in (0, 1)) else -pan_width
        accent = 1.06 if step % 4 == 0 else (0.94 if step % 2 == 0 else 0.82)
        m.play_thin_square(
            p,
            b + step * 0.25,
            dur_beats=0.25,
            vel=vel * accent,
            pan=pan,
            duty=0.50,
            gate=0.68,
            bus="arp",
        )


def build_bgm_paradox() -> np.ndarray:
    """Build Track 9: PRISM PARADOX (148 BPM, F# Minor / A Major, 48 bars seamless loop).

    Intensely melodic retro RPG boss battle hybridizing 8-bit synthesis, 16-bit game
    soundfonts, electronic funk, and theatrical boss battle drama:
      - Bars  0- 7: Opening Gambit (Immediate infectious rhythmic hook & memorable motif)
      - Bars  8-15: Triumphant Showdown (Soaring heroic battle melody + octave-doubled peaks)
      - Bars 16-23: Theatrical Funk (Jazzy Dorian funk groove, co-lead bass & bright leads)
      - Bars 24-31: Mischievous Gambit (Fast chromatic runs, bouncing staccato & call-and-response)
      - Bars 32-39: Prism Reprise (Main theme returns with dual-lead harmony & brass punch)
      - Bars 40-47: Grand Paradox Finale (Peak-intensity octave-doubled climax & seamless loop)
    """
    m = LoopMixer(bpm=148.0, total_bars=48)

    # 48-bar dramatic minor + jazzy + cheerful-resolution chord map:
    # (bass_root, sf_brass_chord, high_square_arp_5notes)
    chords: list[tuple[str, list[str], list[str]]] = [
        # --- Section 1 (Bars 0-7): Opening Gambit (F#m9 -> Dmaj7 -> Bm9 -> C#7#9 | F#m9 -> E6/A -> Dmaj7 -> C#7alt)
        ("F#1", ["F#4", "A4", "C#5", "E5"],  ["F#5", "A5", "C#6", "E6", "G#6"]),
        ("D2",  ["F#4", "A4", "C#5", "D5"],  ["D5",  "F#5", "A5", "C#6", "E6"]),
        ("B1",  ["D4",  "F#4", "A4", "C#5"], ["B5",  "D6",  "F#6", "A5", "C#6"]),
        ("C#2", ["E#4", "G#4", "B4", "E5"],  ["C#5", "E#5", "G#5", "B5", "E6"]),
        ("F#1", ["F#4", "A4", "C#5", "G#5"], ["F#5", "A5", "C#6", "E6", "F#6"]),
        ("A1",  ["E4",  "A4", "C#5", "F#5"], ["A5",  "C#6", "E6", "F#6", "A6"]),  # Cheerful A6 lift!
        ("D2",  ["F#4", "A4", "C#5", "E5"],  ["D5",  "F#5", "A5", "C#6", "F#6"]),
        ("C#2", ["E#4", "G#4", "B4", "D5"],  ["C#5", "E#5", "G#5", "B5", "D6"]),

        # --- Section 2 (Bars 8-15): Triumphant Showdown (Dramatic heroic chord climb + radiant A Major!)
        ("D2",  ["F#4", "A4", "C#5", "D5"],  ["D5",  "F#5", "A5", "C#6", "F#6"]),
        ("E2",  ["G#4", "B4", "D5",  "E5"],  ["E5",  "G#5", "B5", "D6",  "E6"]),
        ("C#2", ["E4",  "G#4", "B4", "E#5"], ["C#5", "E5",  "G#5", "B5", "E#6"]),
        ("F#1", ["F#4", "A4", "C#5", "E5"],  ["F#5", "A5", "C#6", "E6", "F#6"]),
        ("B1",  ["D4",  "F#4", "A4", "C#5"], ["B5",  "D6",  "F#6", "A5", "E6"]),
        ("E2",  ["G#4", "B4", "C#5", "E5"],  ["E5",  "G#5", "B5", "C#6", "E6"]),
        ("A1",  ["E4",  "A4", "C#5", "E5"],  ["A5",  "C#6", "E6", "G#6", "A6"]),  # Bright heroic Amaj7!
        ("C#2", ["E#4", "G#4", "B4", "E5"],  ["C#5", "E#5", "G#5", "B5", "E6"]),

        # --- Section 3 (Bars 16-23): Theatrical Electronic Funk (Jazzy F# Dorian + Neapolitan Gmaj7!)
        ("F#1", ["E4",  "G#4", "A4", "C#5"], ["F#5", "A5", "C#6", "E6", "G#6"]),
        ("B1",  ["D#4", "G#4", "A4", "C#5"], ["B5",  "D#6", "F#6", "A5", "G#6"]),  # Funky Dorian B13!
        ("F#1", ["E4",  "G#4", "A4", "C#5"], ["F#5", "A5", "C#6", "E6", "G#6"]),
        ("B1",  ["D#4", "G#4", "A4", "C#5"], ["B5",  "D#6", "F#6", "A5", "E6"]),
        ("D2",  ["F#4", "A4", "C#5", "E5"],  ["D5",  "F#5", "A5", "C#6", "E6"]),
        ("C#2", ["E#4", "G#4", "B4", "E5"],  ["C#5", "E#5", "G#5", "B5", "E6"]),
        ("G1",  ["F#4", "G4",  "B4", "D5"],  ["G5",  "B5",  "D6",  "F#6", "A6"]),  # Theatrical Neapolitan Gmaj7!
        ("C#2", ["E#4", "G#4", "B4", "D5"],  ["C#5", "E#5", "G#5", "B5", "D6"]),

        # --- Section 4 (Bars 24-31): Mischievous Gambit (Descending chromatic trickster bass!)
        ("F#2", ["F#4", "A4",  "C#5"],       ["F#5", "A5",  "C#6", "F#6", "A6"]),
        ("F2",  ["E#4", "G#4", "C#5"],       ["E#5", "G#5", "B5",  "C#6", "E#6"]),
        ("E2",  ["E4",  "A4",  "C#5"],       ["E5",  "A5",  "C#6", "E6",  "F#6"]),
        ("D#2", ["D#4", "F#4", "A4", "C#5"], ["D#5", "F#5", "A5",  "C#6", "D#6"]),
        ("D2",  ["F#4", "A4",  "C#5"],       ["D5",  "F#5", "A5",  "C#6", "F#6"]),
        ("C#2", ["E#4", "G#4", "B4", "C#5"], ["C#5", "E#5", "G#5", "B5",  "E#6"]),
        ("B1",  ["D4",  "F#4", "A4", "E5"],  ["B5",  "D6",  "E6",  "G#6", "A6"]),
        ("C#2", ["E#4", "G#4", "B4", "E5"],  ["C#5", "E#5", "G#5", "B5",  "E6"]),

        # --- Section 5 (Bars 32-39): Prism Reprise (Harmonized main theme + elevated brass!)
        ("F#1", ["F#4", "A4", "C#5", "E5"],  ["F#5", "A5", "C#6", "E6", "G#6"]),
        ("D2",  ["F#4", "A4", "C#5", "D5"],  ["D5",  "F#5", "A5", "C#6", "F#6"]),
        ("B1",  ["D4",  "F#4", "A4", "C#5"], ["B5",  "D6",  "F#6", "A5", "C#6"]),
        ("C#2", ["E#4", "G#4", "B4", "E5"],  ["C#5", "E#5", "G#5", "B5", "E6"]),
        ("F#1", ["F#4", "A4", "C#5", "G#5"], ["F#5", "A5", "C#6", "E6", "F#6"]),
        ("A1",  ["E4",  "A4", "C#5", "F#5"], ["A5",  "C#6", "E6", "F#6", "A6"]),
        ("D2",  ["F#4", "A4", "C#5", "E5"],  ["D5",  "F#5", "A5", "C#6", "F#6"]),
        ("C#2", ["E#4", "G#4", "B4", "D5"],  ["C#5", "E#5", "G#5", "B5", "E6"]),

        # --- Section 6 (Bars 40-47): Grand Paradox Finale (Peak-intensity climax & seamless loop!)
        ("D2",  ["F#4", "A4", "C#5", "D5"],  ["D5",  "F#5", "A5", "C#6", "F#6"]),
        ("E2",  ["G#4", "B4", "D5",  "E5"],  ["E5",  "G#5", "B5", "D6",  "G#6"]),
        ("C#2", ["E4",  "G#4", "B4", "E#5"], ["C#5", "E5",  "G#5", "B5", "E#6"]),
        ("F#1", ["F#4", "A4", "C#5", "E5"],  ["F#5", "A5", "C#6", "E6", "F#6"]),
        ("B1",  ["D4",  "F#4", "A4", "C#5"], ["B5",  "D6",  "F#6", "A5", "E6"]),
        ("E2",  ["G#4", "B4", "C#5", "E5"],  ["E5",  "G#5", "B5", "C#6", "G#6"]),
        ("D2",  ["F#4", "A4", "C#5", "D5"],  ["D5",  "F#5", "A5", "C#6", "F#6"]),
        ("C#2", ["E#4", "G#4", "B4", "E5"],  ["C#5", "E#5", "G#5", "B5", "E#6"]),
    ]

    # -------------------------------------------------------------------------
    # Rhythm, Bass, 16-Bit Soundfont Brass/Clav, & Rapid Square Arpeggios
    # -------------------------------------------------------------------------
    arp_asc_desc = (0, 1, 2, 3, 4, 3, 2, 1, 0, 2, 3, 4, 3, 2, 1, 2)
    arp_bouncy = (0, 2, 1, 3, 2, 4, 3, 1, 0, 2, 4, 3, 2, 1, 3, 2)

    for bar, (root, brass_ch, arp_notes) in enumerate(chords):
        b = bar * 4.0
        next_root = chords[(bar + 1) % len(chords)][0]

        if bar < 8:
            sec = "hook"
        elif bar < 16:
            sec = "triumph"
        elif bar < 24:
            sec = "funk"
        elif bar < 32:
            sec = "mischief"
        elif bar < 40:
            sec = "reprise"
        else:
            sec = "finale"

        # Section downbeat crash (dry retro splash)
        if bar in (0, 8, 16, 24, 32, 40):
            m.play_crash(b, vel=0.72, pan=0.26)

        _paradox_drums(m, bar, style=sec)
        _paradox_bass_bar(m, bar, root, next_root, style=sec)

        # --- Early Digital 16-Bit Brass Stabs & Funk Clavinet Comping (Zero Ambient Pads!) ---
        if sec == "hook":
            # Punchy theatrical brass punctuation on beat 1 and syncopated '& of 2'
            m.play_sf_brass(brass_ch, b + 0.0, dur_beats=0.55, vel=0.78, pan=-0.42, staccato=True)
            m.play_sf_brass(brass_ch, b + 1.5, dur_beats=0.40, vel=0.70, pan=0.42, staccato=True)
            if bar % 2 == 1:
                m.play_sf_brass(brass_ch, b + 2.5, dur_beats=0.45, vel=0.74, pan=-0.38, staccato=True)
            # Crisp 16-bit funk clav offbeats
            for off in (0.5, 2.0, 3.0, 3.5):
                m.play_sf_clav(brass_ch[int(off * 2) % len(brass_ch)], b + off, dur_beats=0.30, vel=0.62, pan=-0.46)

        elif sec == "triumph":
            # Heroic sustained brass fanfare swells on downbeats + syncopated stabs
            m.play_sf_brass(brass_ch, b + 0.0, dur_beats=1.25, vel=0.84, pan=-0.36, staccato=False)
            m.play_sf_brass(brass_ch, b + 2.0, dur_beats=0.55, vel=0.80, pan=0.40, staccato=True)
            m.play_sf_brass(brass_ch, b + 2.75, dur_beats=0.50, vel=0.78, pan=-0.38, staccato=True)

        elif sec == "funk":
            # Sassy jazz-funk brass horn stabs + hyper-funky 16th-note clavinet comping!
            for off, d, v, p in [(0.0, 0.45, 0.86, -0.44), (1.5, 0.35, 0.80, 0.44), (2.75, 0.40, 0.82, -0.42)]:
                m.play_sf_brass(brass_ch, b + off, dur_beats=d, vel=v, pan=p, staccato=True)
            clav_steps = [(0.5, 0), (0.75, 2), (1.25, 1), (2.0, 3), (2.25, 2), (3.25, 1), (3.5, 3)]
            for off, ci in clav_steps:
                m.play_sf_clav(brass_ch[ci % len(brass_ch)], b + off, dur_beats=0.26, vel=0.76, pan=-0.48)

        elif sec == "mischief":
            # Bouncy staccato clavinet skittering on the offbeats + cheeky brass jabs on odd bars
            for step in range(8):
                ci = (step * 3) % len(brass_ch)
                m.play_sf_clav(
                    brass_ch[ci],
                    b + step * 0.5 + 0.25,
                    dur_beats=0.24,
                    vel=0.78 if step % 2 == 0 else 0.66,
                    pan=-0.48 if step % 2 == 0 else 0.44,
                )
            if bar in (24, 26, 28, 30, 31):
                m.play_sf_brass(brass_ch, b + 0.0, dur_beats=0.35, vel=0.80, pan=0.44, staccato=True)
                m.play_sf_brass(brass_ch, b + 2.5, dur_beats=0.35, vel=0.82, pan=-0.44, staccato=True)

        elif sec == "reprise":
            # Elevated dramatic brass stabs + funky clav drive
            for off, d, v, p in [(0.0, 0.85, 0.86, -0.38), (1.5, 0.45, 0.80, 0.40), (2.5, 0.50, 0.84, -0.38), (3.5, 0.38, 0.78, 0.42)]:
                m.play_sf_brass(brass_ch, b + off, dur_beats=d, vel=v, pan=p, staccato=(off > 0))
            for off in (0.5, 1.25, 2.0, 3.0):
                m.play_sf_clav(brass_ch[int(off * 2) % len(brass_ch)], b + off, dur_beats=0.26, vel=0.64, pan=-0.46)

        else:  # finale
            # Full-glory heroic 16-bit brass ensemble hits!
            m.play_sf_brass(brass_ch, b + 0.0, dur_beats=1.35, vel=0.94, pan=-0.38, staccato=False)
            m.play_sf_brass(brass_ch, b + 1.5, dur_beats=0.45, vel=0.88, pan=0.42, staccato=True)
            m.play_sf_brass(brass_ch, b + 2.0, dur_beats=0.85, vel=0.92, pan=-0.40, staccato=False)
            m.play_sf_brass(brass_ch, b + 3.25, dur_beats=0.45, vel=0.90, pan=0.42, staccato=True)

        # --- Rapid Thin High Square-Wave Arpeggios underneath ---
        # (Leave breath windows on specific bars where custom call-and-response square runs take over!)
        if sec == "hook":
            # Leave beats 2.0-4.0 on bars 1, 3, 5, 7 for dedicated playful chromatic square replies
            skip = tuple(range(8, 16)) if bar in (1, 3, 5, 7) else ()
            _paradox_arp_bar(m, bar, arp_notes, pattern=arp_bouncy, vel=0.68, skip_steps=skip)
        elif sec == "triumph":
            _paradox_arp_bar(m, bar, arp_notes, pattern=arp_asc_desc, vel=0.76)
        elif sec == "funk":
            # Funky sparse arp sparkles leaving space for bright call-and-response square riffs!
            skip = (0, 1, 4, 5, 8, 9, 10, 11, 12, 13, 14, 15) if bar % 2 == 1 else (4, 5, 12, 13)
            _paradox_arp_bar(m, bar, arp_notes, pattern=arp_bouncy, vel=0.66, skip_steps=skip)
        elif sec == "mischief":
            # Mischief uses bespoke composed bouncing square counter-melodies & chromatic runs below!
            pass
        elif sec == "reprise":
            _paradox_arp_bar(m, bar, arp_notes, pattern=arp_asc_desc, vel=0.78)
        else:  # finale
            skip = tuple(range(10, 16)) if bar == 47 else ()
            _paradox_arp_bar(m, bar, arp_notes, pattern=arp_asc_desc, vel=0.84, skip_steps=skip)

    # =========================================================================
    # SECTION 1 (Bars 0-7, beats 0-32): OPENING GAMBIT — Infectious Main Hook!
    # =========================================================================
    # Alternates punchy short 16th/8th attacks with triumphant sustained notes + subtle vibrato
    hook_lead: list[tuple] = [
        # Bar 0 (F#m9): Immediate earworm jump-start!
        ("F#5", 0.25, 1.06, None, 0.0, 0.72), ("A5", 0.25, 1.02, None, 0.0, 0.74),
        ("C#6", 0.50, 1.12, None, 0.0, 0.80), ("B5", 0.25, 1.00, None, 0.0, 0.74),
        ("A5",  0.25, 0.98, None, 0.0, 0.74), ("G#5", 0.50, 1.04, None, 0.0, 0.78),
        ("C#6", 1.25, 1.16, "B5", 0.45, 0.94),  # Triumphant sustained peak w/ subtle octave glint!
        ("A5",  0.25, 1.00, None, 0.0, 0.76), ("B5", 0.50, 1.06, None, 0.0, 0.82),
        # Bar 1 (Dmaj7): Playful bounce + warm major lift
        ("C#6", 0.50, 1.08, None, 0.0, 0.80), ("D6", 0.50, 1.10, None, 0.0, 0.80),
        ("F#6", 0.75, 1.16, "E6", 0.55, 0.92), ("E6", 0.25, 1.04, None, 0.0, 0.78),
        ("D6",  0.50, 1.06, None, 0.0, 0.80), ("C#6", 0.25, 1.00, None, 0.0, 0.74),
        ("B5",  0.25, 0.98, None, 0.0, 0.74), ("A5", 1.00, 1.08, None, 0.0, 0.92),
        # Bar 2 (Bm9): Funky syncopated chromatic twist!
        ("B5",  0.25, 1.04, None, 0.0, 0.72), ("C#6", 0.25, 1.04, None, 0.0, 0.74),
        ("D6",  0.50, 1.10, None, 0.0, 0.80), ("C#6", 0.25, 1.02, None, 0.0, 0.72),
        ("B5",  0.25, 1.00, None, 0.0, 0.72), ("A#5", 0.25, 1.02, None, 0.0, 0.72),
        ("B5",  0.25, 1.04, None, 0.0, 0.76), ("E6",  1.00, 1.14, "D6", 0.45, 0.94),
        ("D6",  0.50, 1.06, None, 0.0, 0.82), ("C#6", 0.50, 1.06, None, 0.0, 0.82),
        # Bar 3 (C#7#9): Jazzy theatrical dominant snap!
        ("B5",  0.25, 1.02, None, 0.0, 0.72), ("C#6", 0.25, 1.06, None, 0.0, 0.74),
        ("E#6", 0.50, 1.14, None, 0.50, 0.82), ("E6",  0.25, 1.06, None, 0.0, 0.74),
        ("D#6", 0.25, 1.04, None, 0.0, 0.74), ("C#6", 0.50, 1.08, None, 0.0, 0.80),
        ("G#5", 0.50, 1.02, None, 0.0, 0.78), ("A5",  0.25, 1.00, None, 0.0, 0.74),
        ("B5",  0.25, 1.02, None, 0.0, 0.74), ("C#6", 0.50, 1.08, None, 0.0, 0.80),
        ("E#6", 0.50, 1.14, None, 0.55, 0.86),
        # Bar 4 (F#m9): Hook returns higher & bolder!
        ("F#6", 0.50, 1.16, "E#6", 0.65, 0.84), ("E6",  0.25, 1.06, None, 0.0, 0.74),
        ("C#6", 0.25, 1.04, None, 0.0, 0.74), ("B5",  0.25, 1.02, None, 0.0, 0.74),
        ("A5",  0.25, 1.00, None, 0.0, 0.74), ("G#5", 0.50, 1.04, None, 0.0, 0.78),
        ("A5",  0.25, 1.02, None, 0.0, 0.76), ("B5",  0.25, 1.04, None, 0.0, 0.76),
        ("C#6", 1.00, 1.14, None, 0.45, 0.94), ("B5",  0.25, 1.02, None, 0.0, 0.76),
        ("C#6", 0.25, 1.06, None, 0.0, 0.78),
        # Bar 5 (A6): Unexpectedly cheerful heroic A-Major resolution!
        ("D6",  0.25, 1.06, None, 0.0, 0.74), ("C#6", 0.25, 1.04, None, 0.0, 0.74),
        ("B5",  0.50, 1.06, None, 0.0, 0.80), ("E6",  0.50, 1.14, None, 0.55, 0.84),
        ("C#6", 0.50, 1.08, None, 0.0, 0.80), ("A5",  0.25, 1.04, None, 0.0, 0.74),
        ("C#6", 0.25, 1.06, None, 0.0, 0.74), ("E6",  1.00, 1.16, "D#6", 0.70, 0.94),
        ("D6",  0.50, 1.06, None, 0.0, 0.82),
        # Bar 6 (Dmaj7): Emotional nostalgic suspension
        ("C#6", 0.75, 1.12, None, 0.0, 0.92), ("B5",  0.25, 1.02, None, 0.0, 0.76),
        ("A5",  0.50, 1.06, None, 0.0, 0.84), ("F#5", 0.50, 1.04, None, 0.0, 0.82),
        ("A5",  0.50, 1.06, None, 0.0, 0.82), ("B5",  0.25, 1.04, None, 0.0, 0.76),
        ("C#6", 0.25, 1.08, None, 0.0, 0.76), ("D6",  0.50, 1.12, None, 0.45, 0.84),
        ("B5",  0.50, 1.06, None, 0.0, 0.80),
        # Bar 7 (C#7alt): Heroic chromatic ascent launching into Section 2!
        ("C#6", 0.75, 1.14, None, 0.45, 0.90), ("B5",  0.25, 1.02, None, 0.0, 0.74),
        ("A#5", 0.25, 1.02, None, 0.0, 0.74), ("B5",  0.25, 1.04, None, 0.0, 0.74),
        ("C#6", 0.50, 1.10, None, 0.0, 0.80), ("D#6", 0.25, 1.08, None, 0.0, 0.76),
        ("E#6", 0.25, 1.10, None, 0.45, 0.76), ("F#6", 0.50, 1.16, None, 0.65, 0.84),
        ("E6",  0.25, 1.08, None, 0.0, 0.76), ("D6",  0.25, 1.06, None, 0.0, 0.76),
        ("C#6", 0.50, 1.12, None, 0.50, 0.84),
    ]
    _render_nasal_lead(m, 0.0, hook_lead, expected_beats=32.0, vib_cents=16.0)

    # Playful chromatic call-and-response replies on thin high square wave (bars 1, 3, 5, 7)
    _render_thin_square_line(
        m, 6.0,
        [("A6", 0.25, 0.86), ("G#6", 0.25, 0.82), ("G6", 0.25, 0.82), ("F#6", 0.25, 0.88),
         ("E6", 0.25, 0.84), ("D6", 0.25, 0.82), ("C#6", 0.25, 0.86), ("E6", 0.25, 0.90)],
        expected_beats=2.0, pan=0.34, alt_pan=True,
    )
    _render_thin_square_line(
        m, 14.0,
        [("C#6", 0.25, 0.84), ("D6", 0.25, 0.82), ("D#6", 0.25, 0.84), ("E6", 0.25, 0.88),
         ("E#6", 0.25, 0.90), ("G#6", 0.25, 0.92), ("E#6", 0.25, 0.88), ("C#6", 0.25, 0.86)],
        expected_beats=2.0, pan=-0.34, alt_pan=True,
    )
    _render_thin_square_line(
        m, 22.0,
        [("A5", 0.25, 0.84), ("C#6", 0.25, 0.86), ("E6", 0.25, 0.90), ("F#6", 0.25, 0.90),
         ("G#6", 0.25, 0.92), ("A6", 0.25, 0.96), ("E6", 0.25, 0.88), ("C#6", 0.25, 0.84)],
        expected_beats=2.0, pan=0.34, alt_pan=True,
    )
    _render_thin_square_line(
        m, 30.0,
        [("G#5", 0.25, 0.84), ("A5", 0.25, 0.84), ("A#5", 0.25, 0.86), ("B5", 0.25, 0.88),
         ("C#6", 0.25, 0.90), ("D#6", 0.25, 0.92), ("E#6", 0.25, 0.96), ("G#6", 0.25, 0.98)],
        expected_beats=2.0, pan=-0.34, alt_pan=True,
    )

    # =========================================================================
    # SECTION 2 (Bars 8-15, beats 32-64): TRIUMPHANT SHOWDOWN — Heroic Battle!
    # =========================================================================
    triumph_lead: list[tuple] = [
        # Bar 8 (Dmaj7): Bold, soaring triumphant melody with octave-doubled peak!
        ("F#6", 1.25, 1.18, "E6", 0.78, 0.94), ("E6", 0.25, 1.06, None, 0.0, 0.78),
        ("D6",  0.50, 1.08, None, 0.0, 0.82), ("C#6", 0.50, 1.08, None, 0.0, 0.82),
        ("A5",  0.50, 1.04, None, 0.0, 0.80), ("C#6", 0.50, 1.08, None, 0.0, 0.82),
        ("D6",  0.50, 1.12, None, 0.45, 0.84),
        # Bar 9 (E7): Punchy rhythmic leap into radiant high G#6!
        ("E6",  0.75, 1.14, None, 0.55, 0.88), ("B5",  0.25, 1.02, None, 0.0, 0.74),
        ("E6",  0.50, 1.10, None, 0.0, 0.80), ("F#6", 0.50, 1.14, None, 0.55, 0.84),
        ("G#6", 1.25, 1.20, "F#6", 0.82, 0.95), ("F#6", 0.25, 1.06, None, 0.0, 0.78),
        ("E6",  0.50, 1.08, None, 0.0, 0.82),
        # Bar 10 (C#m7 -> C#7): Dramatic minor tension with heroic chromatic surge
        ("E6",  0.50, 1.10, None, 0.0, 0.80), ("D#6", 0.50, 1.08, None, 0.0, 0.80),
        ("C#6", 0.50, 1.08, None, 0.0, 0.80), ("B5",  0.50, 1.06, None, 0.0, 0.80),
        ("C#6", 0.50, 1.10, None, 0.45, 0.82), ("E#6", 0.75, 1.16, "D#6", 0.65, 0.90),
        ("D#6", 0.25, 1.06, None, 0.0, 0.76), ("C#6", 0.50, 1.08, None, 0.0, 0.82),
        # Bar 11 (F#m9): Emotional heroic landing + ascending 16th-note flourish!
        ("F#6", 1.50, 1.18, "E#6", 0.80, 0.95), ("E6", 0.50, 1.08, None, 0.0, 0.82),
        ("C#6", 0.25, 1.04, None, 0.0, 0.74), ("D6", 0.25, 1.06, None, 0.0, 0.74),
        ("E6",  0.50, 1.10, None, 0.0, 0.82), ("C#6", 0.50, 1.08, None, 0.0, 0.82),
        ("A5",  0.50, 1.04, None, 0.0, 0.80),
        # Bar 12 (Bm9): Heroic ascending sequence!
        ("B5",  0.50, 1.08, None, 0.0, 0.80), ("C#6", 0.50, 1.10, None, 0.0, 0.80),
        ("D6",  0.75, 1.14, None, 0.55, 0.90), ("E6",  0.25, 1.06, None, 0.0, 0.76),
        ("F#6", 1.00, 1.18, "E6", 0.75, 0.94), ("E6",  0.50, 1.08, None, 0.0, 0.82),
        ("D6",  0.50, 1.06, None, 0.0, 0.82),
        # Bar 13 (E13): Sparkling jazzy lift!
        ("C#6", 0.50, 1.10, None, 0.0, 0.80), ("B5",  0.50, 1.06, None, 0.0, 0.80),
        ("E6",  0.75, 1.14, None, 0.55, 0.90), ("F#6", 0.25, 1.08, None, 0.0, 0.76),
        ("G#6", 1.00, 1.20, "F#6", 0.80, 0.94), ("F#6", 0.50, 1.10, None, 0.45, 0.84),
        ("E6",  0.50, 1.10, None, 0.0, 0.82),
        # Bar 14 (Amaj7): Unexpectedly radiant, joyous major climax!
        ("A6",  1.25, 1.20, "G#6", 0.85, 0.95), ("G#6", 0.25, 1.08, None, 0.0, 0.78),
        ("E6",  0.50, 1.10, None, 0.45, 0.82), ("C#6", 0.50, 1.08, None, 0.0, 0.82),
        ("E6",  0.50, 1.12, None, 0.50, 0.84), ("F#6", 0.50, 1.14, None, 0.60, 0.84),
        ("E6",  0.50, 1.10, None, 0.45, 0.84),
        # Bar 15 (C#7#9): Theatrical swagger drop into the Funk Section!
        ("E#6", 0.75, 1.16, None, 0.65, 0.86), ("E6",  0.25, 1.06, None, 0.0, 0.72),
        ("D#6", 0.25, 1.04, None, 0.0, 0.72), ("C#6", 0.25, 1.04, None, 0.0, 0.72),
        ("B5",  0.50, 1.06, None, 0.0, 0.78), ("G#5", 0.50, 1.04, None, 0.0, 0.78),
        ("A5",  0.25, 1.02, None, 0.0, 0.72), ("A#5", 0.25, 1.04, None, 0.0, 0.72),
        ("B5",  0.25, 1.06, None, 0.0, 0.72), ("C#6", 0.25, 1.08, None, 0.0, 0.72),
        ("E#6", 0.50, 1.14, None, 0.50, 0.82),
    ]
    _render_nasal_lead(m, 32.0, triumph_lead, expected_beats=32.0, vib_cents=18.0)

    # Heroic counter-harmony (3rd/6th below) on Section 2 peaks
    triumph_harm: list[tuple] = [
        ("D6",  1.25, 0.84), ("C#6", 0.25, 0.78), ("B5",  0.50, 0.80), ("A5", 0.50, 0.78),
        ("F#5", 0.50, 0.76), ("A5",  0.50, 0.80), ("B5",  0.50, 0.82),
        ("B5",  0.75, 0.82), ("G#5", 0.25, 0.76), ("B5",  0.50, 0.80), ("D6", 0.50, 0.82),
        ("E6",  1.25, 0.88), ("D6",  0.25, 0.80), ("B5",  0.50, 0.80),
        ("C#6", 0.50, 0.80), ("B5",  0.50, 0.78), ("G#5", 0.50, 0.78), ("G#5", 0.50, 0.78),
        ("G#5", 0.50, 0.80), ("C#6", 0.75, 0.86), ("B5",  0.25, 0.78), ("G#5", 0.50, 0.80),
        ("C#6", 1.50, 0.88), ("C#6", 0.50, 0.80), ("A5",  0.25, 0.76), ("B5", 0.25, 0.76),
        ("C#6", 0.50, 0.80), ("A5",  0.50, 0.78), ("F#5", 0.50, 0.76),
        ("F#5", 0.50, 0.78), ("A5",  0.50, 0.80), ("B5",  0.75, 0.84), ("C#6", 0.25, 0.78),
        ("D6",  1.00, 0.88), ("C#6", 0.50, 0.80), ("B5",  0.50, 0.78),
        ("A5",  0.50, 0.80), ("G#5", 0.50, 0.78), ("B5",  0.75, 0.84), ("D6", 0.25, 0.80),
        ("E6",  1.00, 0.88), ("D6",  0.50, 0.82), ("B5",  0.50, 0.80),
        ("E6",  1.25, 0.90), ("E6",  0.25, 0.80), ("C#6", 0.50, 0.82), ("A5", 0.50, 0.80),
        ("C#6", 0.50, 0.82), ("D6",  0.50, 0.84), ("C#6", 0.50, 0.82),
        ("C#6", 0.75, 0.86), ("B5",  0.25, 0.78), ("B5",  0.25, 0.76), ("G#5", 0.25, 0.76),
        ("G#5", 0.50, 0.78), ("E#5", 0.50, 0.76), ("F#5", 0.25, 0.76), ("G5", 0.25, 0.78),
        ("G#5", 0.25, 0.80), ("A#5", 0.25, 0.82), ("C#6", 0.50, 0.86),
    ]
    _render_nasal_lead(
        m, 32.0, triumph_harm, expected_beats=32.0,
        duty_start=0.24, duty_end=0.32, vib_cents=12.0, pan=0.40, bus="harmony", gain_scale=0.76, gate=0.84,
    )

    # =========================================================================
    # SECTION 3 (Bars 16-23, beats 64-96): THEATRICAL ELECTRONIC FUNK!
    # =========================================================================
    # Sassy, theatrical, syncopated staccato-to-sustained Dorian funk lead!
    funk_lead: list[tuple] = [
        # Bar 16 (F#m9): Swaggering boss entrance!
        ("F#5", 0.25, 1.08, None, 0.0, 0.62), (None,  0.25),
        ("A5",  0.25, 1.06, None, 0.0, 0.64), ("C#6", 0.50, 1.14, "B5", 0.0, 0.78),
        ("E6",  0.25, 1.12, None, 0.45, 0.68), (None, 0.25),
        ("C#6", 0.25, 1.06, None, 0.0, 0.68), ("B5",  0.25, 1.04, None, 0.0, 0.68),
        ("C6",  0.25, 1.08, None, 0.0, 0.68), ("B5",  0.25, 1.04, None, 0.0, 0.68),  # Bluesy chromatic b5!
        ("A5",  0.50, 1.08, None, 0.0, 0.78), ("F#5", 0.75, 1.10, None, 0.0, 0.88),
        # Bar 17 (B13): Bright Dorian D#6 funk pop!
        ("A5",  0.25, 1.04, None, 0.0, 0.68), ("B5",  0.25, 1.06, None, 0.0, 0.68),
        ("C#6", 0.25, 1.08, None, 0.0, 0.68), ("D#6", 0.75, 1.16, "C#6", 0.55, 0.90),
        ("C#6", 0.25, 1.04, None, 0.0, 0.68), ("B5",  0.25, 1.02, None, 0.0, 0.68),
        ("A5",  0.50, 1.06, None, 0.0, 0.74), (None,  1.50),  # Space for sassy square-wave response!
        # Bar 18 (F#m9): Even funkier syncopated variation!
        ("C#6", 0.25, 1.10, None, 0.0, 0.64), (None,  0.25),
        ("E6",  0.25, 1.14, None, 0.45, 0.66), ("F#6", 0.50, 1.18, "E6", 0.65, 0.82),
        ("E6",  0.25, 1.08, None, 0.0, 0.68), ("D#6", 0.25, 1.06, None, 0.0, 0.68),
        ("C#6", 0.25, 1.06, None, 0.0, 0.68), ("C6",  0.25, 1.06, None, 0.0, 0.68),
        ("B5",  0.25, 1.04, None, 0.0, 0.68), ("A5",  0.25, 1.04, None, 0.0, 0.68),
        ("G#5", 0.50, 1.06, None, 0.0, 0.78), ("A5",  0.75, 1.10, None, 0.0, 0.86),
        # Bar 19 (B13 -> C#7): Theatrical high flourish!
        ("B5",  0.25, 1.06, None, 0.0, 0.68), ("D#6", 0.25, 1.10, None, 0.0, 0.68),
        ("F#6", 0.50, 1.16, None, 0.55, 0.78), ("G#6", 0.75, 1.18, "F#6", 0.65, 0.90),
        ("F#6", 0.25, 1.08, None, 0.0, 0.70), ("E6",  0.50, 1.08, None, 0.0, 0.76),
        (None,  1.50),  # Square-wave funk reply!
        # Bar 20 (Dmaj7): Dramatic theatrical melody swoop!
        ("F#6", 0.75, 1.16, "E6", 0.60, 0.90), ("E6",  0.25, 1.06, None, 0.0, 0.72),
        ("D6",  0.50, 1.08, None, 0.0, 0.80), ("C#6", 0.50, 1.08, None, 0.0, 0.80),
        ("D6",  0.25, 1.06, None, 0.0, 0.70), ("E6",  0.25, 1.10, None, 0.0, 0.72),
        ("F#6", 0.50, 1.14, None, 0.50, 0.82), ("A5",  0.50, 1.06, None, 0.0, 0.78),
        ("C#6", 0.50, 1.08, None, 0.0, 0.80),
        # Bar 21 (C#7#9): Spicy jazz-funk lick!
        ("E6",  0.50, 1.14, None, 0.45, 0.76), ("E#6", 0.50, 1.16, None, 0.55, 0.80),
        ("C#6", 0.25, 1.06, None, 0.0, 0.68), ("B5",  0.25, 1.04, None, 0.0, 0.68),
        ("G#5", 0.50, 1.06, None, 0.0, 0.76), (None,  0.50),
        ("B5",  0.25, 1.06, None, 0.0, 0.68), ("C#6", 0.25, 1.08, None, 0.0, 0.68),
        ("E6",  0.50, 1.12, None, 0.0, 0.78), ("C#6", 0.50, 1.08, None, 0.0, 0.78),
        # Bar 22 (Gmaj7 — Theatrical Neapolitan bII color!):
        ("D6",  0.75, 1.16, "C#6", 0.60, 0.90), ("B5",  0.25, 1.06, None, 0.0, 0.72),
        ("G5",  0.50, 1.06, None, 0.0, 0.78), ("B5",  0.50, 1.08, None, 0.0, 0.78),
        ("D6",  0.50, 1.12, None, 0.45, 0.82), ("F#6", 1.00, 1.18, "E6", 0.70, 0.94),
        ("D6",  0.50, 1.08, None, 0.0, 0.80),
        # Bar 23 (C#7alt): Cheeky theatrical staccato wind-up into Mischief!
        ("E#6", 0.25, 1.14, None, 0.50, 0.60), (None,  0.25),
        ("D6",  0.25, 1.10, None, 0.0, 0.60),  (None,  0.25),
        ("C#6", 0.25, 1.10, None, 0.0, 0.60),  ("B5",  0.25, 1.04, None, 0.0, 0.64),
        ("G#5", 0.50, 1.08, None, 0.0, 0.74),  (None,  2.00),  # High square launches mischief run!
    ]
    _render_nasal_lead(m, 64.0, funk_lead, expected_beats=32.0, duty_start=0.105, duty_end=0.18, vib_cents=18.0)

    # Sassy call-and-response replies on thin high square wave in Section 3
    _render_thin_square_line(
        m, 70.5,
        [("F#6", 0.25, 0.92), ("G#6", 0.25, 0.94), ("A6", 0.25, 0.96),
         ("G#6", 0.25, 0.92), ("F#6", 0.25, 0.90), ("D#6", 0.25, 0.88)],
        expected_beats=1.5, pan=0.34, alt_pan=True,
    )
    _render_thin_square_line(
        m, 78.5,
        [("C#6", 0.25, 0.90), ("D#6", 0.25, 0.92), ("E6", 0.25, 0.94),
         ("E#6", 0.25, 0.96), ("G#6", 0.25, 0.98), ("E#6", 0.25, 0.92)],
        expected_beats=1.5, pan=-0.34, alt_pan=True,
    )
    _render_thin_square_line(
        m, 94.0,
        [("G#5", 0.25, 0.88), ("A5", 0.25, 0.88), ("A#5", 0.25, 0.90), ("B5", 0.25, 0.92),
         ("C6",  0.25, 0.94), ("C#6", 0.25, 0.96), ("D#6", 0.25, 0.98), ("E#6", 0.25, 1.02)],
        expected_beats=2.0, pan=0.32, alt_pan=True,
    )

    # =========================================================================
    # SECTION 4 (Bars 24-31, beats 96-128): MISCHIEVOUS GAMBIT!
    # Intricate 16th-note arpeggios, bouncing staccato melodies & chromatic runs
    # trading rapid call-and-response between nasal pulse lead & thin square!
    # =========================================================================
    mischief_lead: list[tuple] = [
        # Bar 24 (F#m): Lead plays mischievous bouncing staccato call (2 beats), rests for square reply (2 beats)
        ("F#6", 0.25, 1.12, None, 0.0, 0.56), ("C#6", 0.25, 1.04, None, 0.0, 0.56),
        ("A5",  0.25, 1.02, None, 0.0, 0.56), ("C#6", 0.25, 1.06, None, 0.0, 0.56),
        ("F#6", 0.25, 1.14, None, 0.45, 0.58), ("E6",  0.25, 1.06, None, 0.0, 0.56),
        ("D#6", 0.25, 1.06, None, 0.0, 0.56), ("C#6", 0.25, 1.08, None, 0.0, 0.62),
        (None,  2.00),
        # Bar 25 (C#7/E#): Cheeky chromatic twist!
        ("E#6", 0.25, 1.14, None, 0.45, 0.56), ("C#6", 0.25, 1.04, None, 0.0, 0.56),
        ("G#5", 0.25, 1.02, None, 0.0, 0.56), ("C#6", 0.25, 1.06, None, 0.0, 0.56),
        ("E#6", 0.25, 1.14, None, 0.45, 0.58), ("F#6", 0.25, 1.10, None, 0.0, 0.56),
        ("G#6", 0.25, 1.14, None, 0.50, 0.58), ("E#6", 0.25, 1.08, None, 0.0, 0.62),
        (None,  2.00),
        # Bar 26 (F#m/E): Playful darting leaps!
        ("E6",  0.25, 1.12, None, 0.0, 0.56), ("C#6", 0.25, 1.04, None, 0.0, 0.56),
        ("A5",  0.25, 1.02, None, 0.0, 0.56), ("E6",  0.25, 1.10, None, 0.0, 0.56),
        ("F#6", 0.25, 1.14, None, 0.45, 0.58), ("E6",  0.25, 1.08, None, 0.0, 0.56),
        ("D6",  0.25, 1.06, None, 0.0, 0.56), ("C#6", 0.25, 1.08, None, 0.0, 0.62),
        (None,  2.00),
        # Bar 27 (D#m7b5): Continuous chromatic mischievous cascade!
        ("D#6", 0.25, 1.10, None, 0.0, 0.58), ("C#6", 0.25, 1.06, None, 0.0, 0.58),
        ("C6",  0.25, 1.06, None, 0.0, 0.58), ("B5",  0.25, 1.04, None, 0.0, 0.58),
        ("A#5", 0.25, 1.04, None, 0.0, 0.58), ("A5",  0.25, 1.04, None, 0.0, 0.58),
        ("G#5", 0.25, 1.04, None, 0.0, 0.58), ("A5",  0.25, 1.06, None, 0.0, 0.58),
        ("B5",  0.25, 1.08, None, 0.0, 0.60), ("C#6", 0.25, 1.10, None, 0.0, 0.60),
        ("D#6", 0.50, 1.14, None, 0.45, 0.72), ("F#6", 0.50, 1.16, None, 0.55, 0.72),
        ("D#6", 0.50, 1.10, None, 0.0, 0.70),
        # Bar 28 (Dmaj7): Playful triumphant bounce!
        ("D6",  0.25, 1.10, None, 0.0, 0.58), ("F#6", 0.25, 1.14, None, 0.45, 0.58),
        ("A6",  0.25, 1.16, None, 0.0, 0.58), ("F#6", 0.25, 1.10, None, 0.0, 0.58),
        ("E6",  0.25, 1.08, None, 0.0, 0.58), ("D6",  0.25, 1.06, None, 0.0, 0.58),
        ("C#6", 0.50, 1.10, None, 0.0, 0.74), ("D6",  0.25, 1.06, None, 0.0, 0.58),
        ("E6",  0.25, 1.10, None, 0.0, 0.58), ("F#6", 0.50, 1.14, None, 0.50, 0.78),
        ("E6",  0.50, 1.08, None, 0.0, 0.74), ("D6",  0.50, 1.08, None, 0.0, 0.74),
        # Bar 29 (C#7): Rapid playful chromatic turn!
        ("C#6", 0.25, 1.10, None, 0.0, 0.58), ("E#6", 0.25, 1.14, None, 0.45, 0.58),
        ("G#6", 0.25, 1.16, None, 0.0, 0.58), ("F#6", 0.25, 1.10, None, 0.0, 0.58),
        ("E#6", 0.25, 1.10, None, 0.0, 0.58), ("E6",  0.25, 1.08, None, 0.0, 0.58),
        ("D#6", 0.25, 1.08, None, 0.0, 0.58), ("D6",  0.25, 1.06, None, 0.0, 0.58),
        ("C#6", 0.50, 1.12, None, 0.45, 0.76), ("B5",  0.25, 1.04, None, 0.0, 0.60),
        ("A#5", 0.25, 1.04, None, 0.0, 0.60), ("B5",  0.50, 1.08, None, 0.0, 0.74),
        ("C#6", 0.50, 1.10, None, 0.0, 0.76),
        # Bar 30 (Bm7 -> E7): Unexpected cheerful bouncing lift!
        ("B5",  0.25, 1.06, None, 0.0, 0.58), ("D6",  0.25, 1.10, None, 0.0, 0.58),
        ("F#6", 0.50, 1.16, None, 0.55, 0.76), ("E6",  0.25, 1.08, None, 0.0, 0.58),
        ("D6",  0.25, 1.06, None, 0.0, 0.58), ("C#6", 0.50, 1.10, None, 0.0, 0.76),
        ("E6",  0.25, 1.12, None, 0.0, 0.58), ("F#6", 0.25, 1.14, None, 0.45, 0.58),
        ("G#6", 0.50, 1.18, None, 0.65, 0.80), ("F#6", 0.50, 1.12, None, 0.45, 0.76),
        ("E6",  0.50, 1.10, None, 0.0, 0.76),
        # Bar 31 (C#7#9): Electric chromatic staircase back into Main Theme Reprise!
        ("E#6", 0.50, 1.16, None, 0.60, 0.74), ("D#6", 0.25, 1.08, None, 0.0, 0.58),
        ("C#6", 0.25, 1.08, None, 0.0, 0.58), ("B5",  0.25, 1.06, None, 0.0, 0.58),
        ("A5",  0.25, 1.06, None, 0.0, 0.58), ("G#5", 0.50, 1.10, None, 0.0, 0.74),
        ("A5",  0.25, 1.06, None, 0.0, 0.62), ("A#5", 0.25, 1.08, None, 0.0, 0.62),
        ("B5",  0.25, 1.10, None, 0.0, 0.62), ("C6",  0.25, 1.12, None, 0.0, 0.62),
        ("C#6", 0.25, 1.14, None, 0.45, 0.64), ("D#6", 0.25, 1.16, None, 0.55, 0.64),
        ("E#6", 0.50, 1.20, None, 0.75, 0.82),
    ]
    _render_nasal_lead(m, 96.0, mischief_lead, expected_beats=32.0, duty_start=0.11, duty_end=0.16, vib_cents=12.0)

    # Intricate thin high square-wave call-and-response + cascading arps for Section 4!
    mischief_square: list[tuple] = [
        # Bar 24: Sparkling arp under lead, then cheeky chromatic response on beats 2-4!
        ("F#5", 0.25, 0.72), ("A5",  0.25, 0.70), ("C#6", 0.25, 0.74), ("F#6", 0.25, 0.76),
        ("A5",  0.25, 0.70), ("C#6", 0.25, 0.74), ("F#6", 0.25, 0.78), ("C#6", 0.25, 0.72),
        ("A6",  0.25, 0.96), ("G#6", 0.25, 0.92), ("G6",  0.25, 0.92), ("F#6", 0.25, 0.96),
        ("E6",  0.25, 0.90), ("D#6", 0.25, 0.90), ("D6",  0.25, 0.92), ("C#6", 0.25, 0.96),
        # Bar 25: Harmonic minor arps -> bouncing staccato answer!
        ("E#5", 0.25, 0.72), ("G#5", 0.25, 0.70), ("C#6", 0.25, 0.74), ("E#6", 0.25, 0.78),
        ("G#5", 0.25, 0.70), ("C#6", 0.25, 0.74), ("E#6", 0.25, 0.78), ("G#6", 0.25, 0.80),
        ("G#6", 0.25, 0.96), ("E#6", 0.25, 0.92), ("C#6", 0.25, 0.92), ("B5",  0.25, 0.90),
        ("C#6", 0.25, 0.92), ("D#6", 0.25, 0.94), ("E#6", 0.25, 0.96), ("G#6", 0.25, 0.98),
        # Bar 26: Descending & ascending playful zigzag reply!
        ("E5",  0.25, 0.72), ("A5",  0.25, 0.70), ("C#6", 0.25, 0.74), ("E6",  0.25, 0.76),
        ("A5",  0.25, 0.70), ("C#6", 0.25, 0.74), ("E6",  0.25, 0.78), ("C#6", 0.25, 0.72),
        ("F#6", 0.25, 0.96), ("E6",  0.25, 0.92), ("C#6", 0.25, 0.92), ("A5",  0.25, 0.90),
        ("B5",  0.25, 0.92), ("C6",  0.25, 0.94), ("C#6", 0.25, 0.96), ("E6",  0.25, 0.98),
        # Bar 27: Fast counter-arps weaving around lead's chromatic cascade!
        ("D#5", 0.25, 0.76), ("F#5", 0.25, 0.74), ("A5",  0.25, 0.78), ("C#6", 0.25, 0.80),
        ("F#6", 0.25, 0.82), ("C#6", 0.25, 0.78), ("A5",  0.25, 0.76), ("F#5", 0.25, 0.74),
        ("D#5", 0.25, 0.76), ("A5",  0.25, 0.78), ("C#6", 0.25, 0.80), ("F#6", 0.25, 0.84),
        ("A6",  0.25, 0.86), ("F#6", 0.25, 0.82), ("D#6", 0.25, 0.80), ("A5",  0.25, 0.78),
        # Bar 28 (Dmaj7): Rapid sparkling arps!
        ("D5",  0.25, 0.76), ("F#5", 0.25, 0.74), ("A5",  0.25, 0.78), ("C#6", 0.25, 0.80),
        ("F#6", 0.25, 0.84), ("C#6", 0.25, 0.78), ("A5",  0.25, 0.76), ("F#5", 0.25, 0.74),
        ("D5",  0.25, 0.76), ("A5",  0.25, 0.78), ("D6",  0.25, 0.80), ("F#6", 0.25, 0.84),
        ("A6",  0.25, 0.88), ("F#6", 0.25, 0.82), ("D6",  0.25, 0.80), ("A5",  0.25, 0.78),
        # Bar 29 (C#7): Chromatic counter-sparkle!
        ("C#5", 0.25, 0.76), ("E#5", 0.25, 0.76), ("G#5", 0.25, 0.78), ("B5",  0.25, 0.80),
        ("E#6", 0.25, 0.84), ("B5",  0.25, 0.78), ("G#5", 0.25, 0.76), ("E#5", 0.25, 0.74),
        ("C#6", 0.25, 0.80), ("D6",  0.25, 0.80), ("D#6", 0.25, 0.82), ("E6",  0.25, 0.84),
        ("E#6", 0.25, 0.86), ("G#6", 0.25, 0.88), ("E#6", 0.25, 0.84), ("C#6", 0.25, 0.80),
        # Bar 30 (Bm7 -> E7): Cheerful rapid upward arpeggio!
        ("B5",  0.25, 0.78), ("D6",  0.25, 0.78), ("F#6", 0.25, 0.82), ("A6",  0.25, 0.84),
        ("F#6", 0.25, 0.80), ("D6",  0.25, 0.78), ("B5",  0.25, 0.76), ("F#5", 0.25, 0.74),
        ("E5",  0.25, 0.78), ("G#5", 0.25, 0.78), ("B5",  0.25, 0.82), ("E6",  0.25, 0.84),
        ("G#6", 0.25, 0.88), ("B6",  0.25, 0.88), ("G#6", 0.25, 0.84), ("E6",  0.25, 0.80),
        # Bar 31 (C#7#9): Parallel high chromatic sprint into Section 5!
        ("C#6", 0.25, 0.80), ("E#6", 0.25, 0.82), ("G#6", 0.25, 0.86), ("E#6", 0.25, 0.82),
        ("D6",  0.25, 0.82), ("B5",  0.25, 0.80), ("G#5", 0.25, 0.80), ("E#5", 0.25, 0.78),
        ("E#6", 0.25, 0.84), ("F#6", 0.25, 0.86), ("G6",  0.25, 0.88), ("G#6", 0.25, 0.90),
        ("A6",  0.25, 0.92), ("A#6", 0.25, 0.94), ("B6",  0.25, 0.96), ("C#7", 0.25, 0.94),
    ]
    _render_thin_square_line(m, 96.0, mischief_square, expected_beats=32.0, pan=0.52, alt_pan=True, gate=0.64)

    # =========================================================================
    # SECTION 5 (Bars 32-39, beats 128-160): PRISM REPRISE — Harmonized Main Hook!
    # =========================================================================
    # Main theme returns with heightened octave emphasis + rich 3rd/6th counter-harmony!
    _render_nasal_lead(
        m, 128.0, hook_lead, expected_beats=32.0,
        vib_cents=18.0, gain_scale=1.05, default_octave=0.35,
    )
    reprise_harm: list[tuple] = [
        # Bar 32 (F#m9)
        ("C#5", 0.25, 0.82), ("F#5", 0.25, 0.82), ("A5",  0.50, 0.88), ("G#5", 0.25, 0.80),
        ("F#5", 0.25, 0.78), ("E5",  0.50, 0.82), ("A5",  1.25, 0.92), ("F#5", 0.25, 0.80), ("G#5", 0.50, 0.84),
        # Bar 33 (Dmaj7)
        ("A5",  0.50, 0.86), ("B5",  0.50, 0.88), ("D6",  0.75, 0.92), ("C#6", 0.25, 0.82),
        ("B5",  0.50, 0.84), ("A5",  0.25, 0.80), ("G#5", 0.25, 0.78), ("F#5", 1.00, 0.86),
        # Bar 34 (Bm9)
        ("F#5", 0.25, 0.82), ("A5",  0.25, 0.82), ("B5",  0.50, 0.88), ("A5",  0.25, 0.80),
        ("G#5", 0.25, 0.80), ("F#5", 0.25, 0.80), ("G#5", 0.25, 0.82), ("B5",  1.00, 0.90),
        ("B5",  0.50, 0.84), ("A5",  0.50, 0.84),
        # Bar 35 (C#7#9)
        ("G#5", 0.25, 0.80), ("A#5", 0.25, 0.84), ("C#6", 0.50, 0.90), ("B5",  0.25, 0.84),
        ("B5",  0.25, 0.82), ("G#5", 0.50, 0.86), ("E#5", 0.50, 0.82), ("F#5", 0.25, 0.80),
        ("G#5", 0.25, 0.82), ("A#5", 0.50, 0.86), ("C#6", 0.50, 0.92),
        # Bar 36 (F#m9)
        ("C#6", 0.50, 0.92), ("C#6", 0.25, 0.84), ("A5",  0.25, 0.82), ("G#5", 0.25, 0.80),
        ("F#5", 0.25, 0.80), ("E5",  0.50, 0.82), ("F#5", 0.25, 0.82), ("G#5", 0.25, 0.84),
        ("A5",  1.00, 0.90), ("G#5", 0.25, 0.82), ("A5",  0.25, 0.84),
        # Bar 37 (A6 — Radiant bright harmony!)
        ("B5",  0.25, 0.84), ("A5",  0.25, 0.82), ("G#5", 0.50, 0.84), ("C#6", 0.50, 0.90),
        ("A5",  0.50, 0.86), ("E5",  0.25, 0.82), ("A5",  0.25, 0.84), ("C#6", 1.00, 0.94),
        ("B5",  0.50, 0.86),
        # Bar 38 (Dmaj7)
        ("A5",  0.75, 0.88), ("G#5", 0.25, 0.80), ("F#5", 0.50, 0.84), ("D5",  0.50, 0.82),
        ("F#5", 0.50, 0.84), ("G#5", 0.25, 0.82), ("A5",  0.25, 0.86), ("B5",  0.50, 0.88),
        ("G#5", 0.50, 0.84),
        # Bar 39 (C#7alt)
        ("G#5", 0.75, 0.90), ("G#5", 0.25, 0.82), ("G5",  0.25, 0.82), ("G#5", 0.25, 0.84),
        ("A#5", 0.50, 0.88), ("B5",  0.25, 0.86), ("C#6", 0.25, 0.88), ("D#6", 0.50, 0.92),
        ("C#6", 0.25, 0.86), ("B5",  0.25, 0.86), ("G#5", 0.50, 0.90),
    ]
    _render_nasal_lead(
        m, 128.0, reprise_harm, expected_beats=32.0,
        duty_start=0.22, duty_end=0.32, vib_cents=14.0, pan=0.42, bus="harmony", gain_scale=0.80, gate=0.84,
    )

    # =========================================================================
    # SECTION 6 (Bars 40-47, beats 160-192): GRAND PARADOX FINALE & SEAMLESS LOOP!
    # =========================================================================
    # Peak-intensity triumphant battle melody fused with heroic brass & octave-doubled lead,
    # ending in an unstoppable turnaround right back into Bar 0 Beat 1!
    finale_lead: list[tuple] = [
        # Bar 40 (Dmaj7)
        ("F#6", 1.25, 1.20, "E6", 0.88, 0.94), ("E6",  0.25, 1.08, None, 0.45, 0.78),
        ("D6",  0.50, 1.12, None, 0.45, 0.82), ("C#6", 0.50, 1.10, None, 0.45, 0.82),
        ("A5",  0.50, 1.06, None, 0.0,  0.80), ("C#6", 0.50, 1.10, None, 0.45, 0.82),
        ("D6",  0.50, 1.14, None, 0.55, 0.84),
        # Bar 41 (E7)
        ("E6",  0.75, 1.16, None, 0.65, 0.88), ("B5",  0.25, 1.04, None, 0.0,  0.74),
        ("E6",  0.50, 1.12, None, 0.50, 0.82), ("F#6", 0.50, 1.16, None, 0.65, 0.84),
        ("G#6", 1.25, 1.22, "F#6", 0.90, 0.95), ("F#6", 0.25, 1.08, None, 0.45, 0.78),
        ("E6",  0.50, 1.10, None, 0.45, 0.82),
        # Bar 42 (C#m7 -> C#7)
        ("E6",  0.50, 1.12, None, 0.50, 0.82), ("D#6", 0.50, 1.10, None, 0.45, 0.82),
        ("C#6", 0.50, 1.10, None, 0.45, 0.82), ("B5",  0.50, 1.08, None, 0.0,  0.82),
        ("C#6", 0.50, 1.12, None, 0.50, 0.82), ("E#6", 0.75, 1.18, "D#6", 0.78, 0.90),
        ("D#6", 0.25, 1.08, None, 0.45, 0.76), ("C#6", 0.50, 1.10, None, 0.45, 0.82),
        # Bar 43 (F#m9): Soaring heroic climax!
        ("F#6", 1.50, 1.22, "E#6", 0.90, 0.95), ("E6",  0.50, 1.10, None, 0.45, 0.82),
        ("C#6", 0.25, 1.06, None, 0.0,  0.74), ("D6",  0.25, 1.08, None, 0.0,  0.74),
        ("E6",  0.50, 1.12, None, 0.50, 0.82), ("F#6", 0.50, 1.16, None, 0.65, 0.84),
        ("E6",  0.50, 1.10, None, 0.45, 0.82),
        # Bar 44 (Bm9): Emotional ascending call
        ("D6",  0.75, 1.16, None, 0.65, 0.90), ("C#6", 0.25, 1.06, None, 0.0,  0.76),
        ("B5",  0.50, 1.08, None, 0.0,  0.82), ("D6",  0.50, 1.12, None, 0.50, 0.82),
        ("F#6", 1.00, 1.20, "E6", 0.85, 0.94), ("E6",  0.50, 1.10, None, 0.45, 0.82),
        ("D6",  0.50, 1.08, None, 0.45, 0.82),
        # Bar 45 (E13): Radiant major-colored surge!
        ("E6",  0.50, 1.14, None, 0.55, 0.82), ("F#6", 0.50, 1.16, None, 0.65, 0.82),
        ("G#6", 1.00, 1.22, "F#6", 0.90, 0.94), ("A6",  0.50, 1.22, None, 0.85, 0.84),
        ("G#6", 0.50, 1.16, None, 0.65, 0.84), ("F#6", 0.50, 1.14, None, 0.55, 0.84),
        ("E6",  0.50, 1.12, None, 0.50, 0.82),
        # Bar 46 (Dmaj7): Heroic emotional cadence!
        ("F#6", 1.00, 1.20, "E6", 0.85, 0.94), ("E6",  0.50, 1.12, None, 0.50, 0.82),
        ("D6",  0.50, 1.10, None, 0.45, 0.82), ("C#6", 0.50, 1.10, None, 0.45, 0.82),
        ("D6",  0.50, 1.12, None, 0.50, 0.82), ("E6",  0.50, 1.14, None, 0.55, 0.82),
        ("D6",  0.50, 1.10, None, 0.45, 0.82),
        # Bar 47 (C#7#9): Electrifying chromatic turnaround seamlessly into Bar 0 Beat 1 (F#5)!
        ("C#6", 0.75, 1.16, None, 0.65, 0.88), ("B5",  0.25, 1.06, None, 0.0,  0.74),
        ("G#5", 0.50, 1.08, None, 0.0,  0.78), ("B5",  0.50, 1.10, None, 0.0,  0.80),
        ("C#6", 0.50, 1.14, None, 0.55, 0.82), ("D#6", 0.25, 1.12, None, 0.50, 0.76),
        ("E6",  0.25, 1.14, None, 0.55, 0.76), ("E#6", 0.50, 1.20, None, 0.80, 0.84),
        ("C#6", 0.25, 1.12, None, 0.45, 0.76), ("E#6", 0.25, 1.16, None, 0.65, 0.82),
    ]
    _render_nasal_lead(m, 160.0, finale_lead, expected_beats=32.0, vib_cents=19.0, gain_scale=1.12, pan=-0.10)

    # Bold 16-bit brass counter-melody + harmony in the Finale!
    finale_brass_counter: list[tuple] = [
        ("A5",  1.25, 0.90), ("A5",  0.25, 0.82), ("F#5", 0.50, 0.84), ("A5",  0.50, 0.84),
        ("F#5", 0.50, 0.82), ("A5",  0.50, 0.86), ("B5",  0.50, 0.88),
        ("B5",  0.75, 0.88), ("G#5", 0.25, 0.82), ("B5",  0.50, 0.86), ("D6",  0.50, 0.88),
        ("E6",  1.25, 0.94), ("D6",  0.25, 0.84), ("B5",  0.50, 0.86),
        ("C#6", 0.50, 0.86), ("B5",  0.50, 0.84), ("G#5", 0.50, 0.84), ("G#5", 0.50, 0.84),
        ("G#5", 0.50, 0.86), ("C#6", 0.75, 0.92), ("B5",  0.25, 0.84), ("G#5", 0.50, 0.86),
        ("C#6", 1.50, 0.94), ("C#6", 0.50, 0.86), ("A5",  0.25, 0.82), ("B5",  0.25, 0.82),
        ("C#6", 0.50, 0.86), ("C#6", 0.50, 0.90), ("C#6", 0.50, 0.86),
        ("B5",  0.75, 0.90), ("A5",  0.25, 0.82), ("F#5", 0.50, 0.84), ("B5",  0.50, 0.86),
        ("D6",  1.00, 0.94), ("C#6", 0.50, 0.86), ("B5",  0.50, 0.84),
        ("B5",  0.50, 0.88), ("D6",  0.50, 0.90), ("E6",  1.00, 0.96), ("E6",  0.50, 0.94),
        ("E6",  0.50, 0.90), ("D6",  0.50, 0.88), ("B5",  0.50, 0.86),
        ("D6",  1.00, 0.94), ("C#6", 0.50, 0.86), ("A5",  0.50, 0.84), ("A5",  0.50, 0.84),
        ("B5",  0.50, 0.86), ("C#6", 0.50, 0.88), ("B5",  0.50, 0.86),
        ("G#5", 0.75, 0.90), ("G#5", 0.25, 0.82), ("E#5", 0.50, 0.84), ("G#5", 0.50, 0.86),
        ("G#5", 0.50, 0.88), ("B5",  0.25, 0.88), ("C#6", 0.25, 0.90), ("C#6", 0.50, 0.94),
        ("G#5", 0.25, 0.88), ("C#6", 0.25, 0.92),
    ]
    _render_melody(
        m, 160.0, finale_brass_counter, wave_mode="brass",
        vib_cents=14.0, pan=0.42, bus="harmony", gain_scale=0.88, gate=0.86,
    )

    # Final rapid ascending square-wave chromatic turnaround on Bar 47 beats 2.5-4.0 -> Bar 0 Beat 1!
    _render_thin_square_line(
        m, 190.5,
        [("C#6", 0.25, 0.92), ("D6", 0.25, 0.94), ("D#6", 0.25, 0.96),
         ("E6",  0.25, 0.98), ("E#6", 0.25, 1.02), ("G#6", 0.25, 1.04)],
        expected_beats=1.5, pan=0.48, alt_pan=True, gate=0.66,
    )

    # Tight retro slapback stereo echo (keeps the 8-bit dry punch while adding crisp stereo air!)
    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.22, wet=0.18, taps=2, lpf_hz=5600.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.18, wet=0.16, taps=2, lpf_hz=6400.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.24,
            "harmony": 1.04,
            "arp": 0.98,
            "pad": 0.96,
            "bass": 0.92,
            "drums": 0.94,
        },
        target_rms_db=-12.8,
        peak_ceiling=0.87,
    )


# =============================================================================
# TRACK 10: "TRIAD OF LEGENDS" — Continuous 3-Passage Retro RPG Medley
# (136 -> 146 -> 126 -> 136 BPM, Cm/Dm/Em -> C#m/EMaj -> Cm, 60 bars ~ 104s)
# =============================================================================

TRIAD_TEMPO_POINTS: tuple[tuple[float, float], ...] = (
    (0.0, 136.0),     # Passage 1: Urgent heroic escalating charge (Bars 0-18)
    (76.0, 136.0),    # End of Bar 18 (8-bit chiptune cadence)
    (80.0, 146.0),    # Bar 19: Smooth ramp through funk bass pickup into Passage 2
    (188.0, 146.0),   # End of Bar 46 (Passage 2A + 2B at electric disco-funk tempo)
    (192.0, 126.0),   # Bar 47: Intentional rhythmic pull over syncopated ensemble hits
    (232.0, 126.0),   # End of Bar 57 (Passage 3 staccato trickster dance)
    (240.0, 136.0),   # Bars 58-59: Seamless accelerando right back into Bar 0 (136 BPM)
)


def _triad_midi_name(midi_num: int) -> str:
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    return f"{names[midi_num % 12]}{(midi_num // 12) - 1}"


def _triad_transpose_events(events: Sequence[tuple], semitones: int, max_oct_midi: int = 81) -> list[tuple]:
    out: list[tuple] = []
    for ev in events:
        lst = list(ev)
        if lst[0] is not None:
            lst[0] = _transpose_note(lst[0], semitones)
        if len(lst) > 3 and isinstance(lst[3], str):
            lst[3] = _transpose_note(lst[3], semitones)
        # Prevent octave doubler from pushing above C7 (shrill/fatiguing range)
        if len(lst) > 4 and lst[0] is not None and isinstance(lst[4], (int, float)) and lst[4] > 0.0:
            if note_to_midi(lst[0]) > max_oct_midi:
                lst[4] = 0.0
        out.append(tuple(lst))
    return out


def _triad_p1_drums(m: LoopMixer, bar: int, stage: int) -> None:
    """Passage 1: Urgent martial-electronic 8-bit drums escalating across 3 key stages."""
    b = bar * 4.0
    if bar == 18:
        # Crisp chiptune cadence bar: tight rim/noise ticks & snappy snare punctuation
        for step in range(8):
            m.play_crunchy_hat(b + step * 0.5, vel=0.62 if step % 2 == 0 else 0.48, open_hat=(step == 7), pan=-0.22)
        m.play_crunchy_kick(b + 0.0, vel=0.92, accent=True)
        m.play_crunchy_kick(b + 2.0, vel=0.90)
        m.play_dry_snare(b + 1.0, vel=0.86)
        m.play_dry_snare(b + 3.0, vel=0.96)
        m.play_noise_perc(b + 0.5, vel=0.62, rate_hz=8800.0, dur_s=0.022, metallic=True, pan=0.24)
        m.play_noise_perc(b + 1.5, vel=0.66, rate_hz=7200.0, dur_s=0.022, metallic=True, pan=-0.22)
        m.play_noise_perc(b + 2.5, vel=0.72, rate_hz=9600.0, dur_s=0.024, metallic=True, pan=0.22)
        m.play_dry_snare(b + 3.5, vel=0.88, pan=-0.04)
        return
    if bar == 19:
        # Transition 1->2: Funky bass solo pickup with crisp hi-hats & snap into Passage 2!
        for step in range(8):
            m.play_crunchy_hat(b + step * 0.5, vel=0.66 if step % 2 == 1 else 0.52, open_hat=(step in (3, 7)), pan=-0.20)
        m.play_crunchy_kick(b + 0.0, vel=0.94, accent=True)
        m.play_crunchy_kick(b + 2.0, vel=0.98, accent=True)
        m.play_crunchy_kick(b + 3.0, vel=1.02, accent=True)
        m.play_dry_snare(b + 3.0, vel=0.98)
        m.play_clap(b + 3.0, vel=0.92, pan=0.08)
        m.play_dry_snare(b + 3.5, vel=0.96, pan=-0.06)
        m.play_dry_snare(b + 3.75, vel=1.06, pan=0.04)
        m.play_clap(b + 3.75, vel=0.96, pan=-0.06)
        return

    # Base driving heroic kick/snare gallop
    kicks = [(0.0, True), (0.75, False), (2.0, True), (2.75, False)]
    if stage >= 2:
        kicks.append((1.5, False))
    if stage >= 3:
        kicks.append((3.5, False))
    for off, acc in kicks:
        m.play_crunchy_kick(b + off, vel=1.02 if acc else 0.88, accent=acc)

    m.play_dry_snare(b + 1.0, vel=0.98)
    m.play_dry_snare(b + 3.0, vel=1.02)
    # Urgent martial ghost snare gallop
    m.play_dry_snare(b + 1.75, vel=0.52 + 0.06 * stage, ghost=True, pan=-0.10)
    if stage >= 2:
        m.play_dry_snare(b + 2.25, vel=0.50, ghost=True, pan=0.10)
        m.play_dry_snare(b + 3.75, vel=0.58, ghost=True, pan=-0.08)

    # 16th-note crunchy hi-hats & crisp noise ticks
    hat_steps = 16 if stage >= 2 else 8
    for step in range(hat_steps):
        off = step * (4.0 / hat_steps)
        is_open = (step == hat_steps - 2) or (stage == 3 and step == hat_steps // 2 - 2)
        if is_open:
            m.play_crunchy_hat(b + off, vel=0.74, open_hat=True, pan=-0.22)
        else:
            m.play_crunchy_hat(b + off, vel=0.64 if step % 2 == 0 else 0.42, open_hat=False, pan=-0.24)
    m.play_noise_perc(b + 0.5, vel=0.46 + 0.06 * stage, rate_hz=8400.0, dur_s=0.020, metallic=True, pan=0.26)
    m.play_noise_perc(b + 2.5, vel=0.50 + 0.06 * stage, rate_hz=6800.0, dur_s=0.022, metallic=True, pan=0.24)

    # Modulation launch fills at Bars 5, 11, and climax break fill at Bar 17!
    if bar in (5, 11):
        for i in range(6):
            m.play_dry_snare(b + 2.5 + i * 0.25, vel=0.72 + 0.06 * i, pan=(-0.08 if i % 2 == 0 else 0.08))
        m.play_tom(b + 3.25, pitch_hz=240.0 + 25.0 * stage, vel=0.92, pan=-0.20)
        m.play_tom(b + 3.50, pitch_hz=185.0 + 20.0 * stage, vel=0.96, pan=0.18)
        m.play_crunchy_kick(b + 3.75, vel=0.98, accent=True)
    elif bar == 17:
        m.play_tom(b + 2.50, pitch_hz=280.0, vel=0.94, pan=-0.24)
        m.play_tom(b + 2.75, pitch_hz=230.0, vel=0.94, pan=-0.08)
        m.play_tom(b + 3.00, pitch_hz=185.0, vel=0.96, pan=0.10)
        m.play_tom(b + 3.25, pitch_hz=145.0, vel=0.98, pan=0.24)
        m.play_dry_snare(b + 3.50, vel=1.02)
        m.play_dry_snare(b + 3.75, vel=1.06)
    elif bar % 3 == 2:
        m.play_dry_snare(b + 3.50, vel=0.84, ghost=True, pan=0.08)
        m.play_dry_snare(b + 3.75, vel=0.94, pan=-0.06)


def _triad_p2_drums(m: LoopMixer, bar: int, sub: str = "2A") -> None:
    """Passage 2: Glamorous four-on-the-floor disco-funk (2A) & syncopated funk groove (2B)."""
    b = bar * 4.0
    if bar == 35:
        # Glitchy 8-bit square-wave fill bar between 2A and 2B!
        m.play_crunchy_kick(b + 0.0, vel=1.02, accent=True)
        m.play_dry_snare(b + 1.0, vel=0.96)
        m.play_clap(b + 1.0, vel=0.90, pan=0.08)
        m.play_crunchy_kick(b + 2.0, vel=0.98, accent=True)
        # Rapid glitchy NES noise-channel bursts + crisp snare snap
        for i, rate in enumerate([11500.0, 6200.0, 14200.0, 4800.0, 9800.0, 13000.0]):
            m.play_noise_perc(b + 2.25 + i * 0.25, vel=0.72 + 0.04 * i, rate_hz=rate, dur_s=0.024, metallic=True, pan=(-0.26 if i % 2 == 0 else 0.26))
        m.play_dry_snare(b + 3.50, vel=1.00)
        m.play_dry_snare(b + 3.75, vel=1.08)
        m.play_clap(b + 3.75, vel=1.00, pan=0.0)
        return

    if bar == 47:
        # Transition 2->3: Syncopated full-ensemble hit turnaround (G#7 -> G7)!
        for off, acc in [(0.0, True), (0.75, False), (1.5, True), (2.25, True), (3.0, True)]:
            m.play_crunchy_kick(b + off, vel=1.06 if acc else 0.94, accent=acc)
        m.play_dry_snare(b + 0.0, vel=0.82)
        m.play_dry_snare(b + 1.5, vel=1.04)
        m.play_clap(b + 1.5, vel=0.98, pan=0.08)
        m.play_dry_snare(b + 2.25, vel=0.98)
        m.play_clap(b + 2.25, vel=0.96, pan=-0.08)
        m.play_dry_snare(b + 3.0, vel=1.06)
        m.play_clap(b + 3.0, vel=1.00, pan=0.0)
        # Sneaky woodblock wink leading into Passage 3!
        m.play_woodblock(b + 3.50, pitch_hz=960.0, vel=0.88, pan=-0.22)
        m.play_woodblock(b + 3.75, pitch_hz=780.0, vel=0.92, pan=0.22)
        return

    if sub == "2A":
        # Four-on-the-floor retro disco-funk kick!
        for beat_i in range(4):
            m.play_crunchy_kick(b + beat_i, vel=1.04 if beat_i in (0, 2) else 0.96, accent=(beat_i == 0))
        if bar % 2 == 1:
            m.play_crunchy_kick(b + 3.5, vel=0.84)
        # Crisp dry snare + handclap backbeat on 2 & 4
        m.play_dry_snare(b + 1.0, vel=1.00)
        m.play_clap(b + 1.0, vel=0.92, pan=0.10)
        m.play_dry_snare(b + 3.0, vel=1.04)
        m.play_clap(b + 3.0, vel=0.96, pan=-0.10)
        # Sizzling offbeat open hats + driving 16th closed hats
        for step in range(16):
            off = step * 0.25
            if step in (2, 6, 10, 14):
                m.play_crunchy_hat(b + off, vel=0.84, open_hat=True, pan=-0.20)
            elif step % 2 == 0:
                m.play_crunchy_hat(b + off, vel=0.58, open_hat=False, pan=-0.24)
            else:
                m.play_crunchy_hat(b + off, vel=0.36, open_hat=False, pan=-0.22)
        m.play_noise_perc(b + 0.75, vel=0.52, rate_hz=8200.0, dur_s=0.020, metallic=True, pan=0.24)
        m.play_noise_perc(b + 2.75, vel=0.58, rate_hz=6600.0, dur_s=0.022, metallic=True, pan=0.26)
        if bar in (23, 27, 31):
            m.play_tom(b + 3.25, pitch_hz=255.0, vel=0.92, pan=-0.22)
            m.play_dry_snare(b + 3.50, vel=0.92, pan=0.06)
            m.play_tom(b + 3.75, pitch_hz=175.0, vel=0.98, pan=0.22)
    else:
        # Passage 2B: Tight, infectious syncopated retro funk groove!
        for off, acc in [(0.0, True), (0.75, False), (1.5, False), (2.5, True), (3.25, False)]:
            m.play_crunchy_kick(b + off, vel=1.04 if acc else 0.88, accent=acc)
        m.play_dry_snare(b + 1.0, vel=1.02)
        m.play_clap(b + 1.0, vel=0.84, pan=0.10)
        m.play_dry_snare(b + 3.0, vel=1.05)
        m.play_clap(b + 3.0, vel=0.88, pan=-0.10)
        m.play_dry_snare(b + 1.75, vel=0.58, ghost=True, pan=-0.10)
        m.play_dry_snare(b + 2.25, vel=0.54, ghost=True, pan=0.12)
        if bar % 2 == 1:
            m.play_dry_snare(b + 3.75, vel=0.66, ghost=True, pan=-0.06)
        for step in range(16):
            off = step * 0.25
            if step in (6, 14):
                m.play_crunchy_hat(b + off, vel=0.82, open_hat=True, pan=-0.22)
            elif step % 2 == 0:
                m.play_crunchy_hat(b + off, vel=0.68, open_hat=False, pan=-0.24)
            else:
                m.play_crunchy_hat(b + off, vel=0.40, open_hat=False, pan=-0.20)
        for off, rate in [(0.5, 7800.0), (2.0, 5600.0), (2.75, 9000.0)]:
            m.play_noise_perc(b + off, vel=0.66, rate_hz=rate, dur_s=0.022, metallic=True, pan=0.26)
        if bar in (39, 43):
            m.play_tom(b + 3.00, pitch_hz=265.0, vel=0.92, pan=-0.22)
            m.play_tom(b + 3.25, pitch_hz=210.0, vel=0.94, pan=-0.06)
            m.play_dry_snare(b + 3.50, vel=0.94)
            m.play_tom(b + 3.75, pitch_hz=155.0, vel=0.98, pan=0.22)


def _triad_p3_drums(m: LoopMixer, bar: int) -> None:
    """Passage 3: Crisp, bouncy, mischievous staccato 8-bit trickster drums & loop turnaround."""
    b = bar * 4.0
    if bar == 58:
        # Accelerating bridge bar 1: Trickster skitter meets returning Passage 1 martial drive!
        for off, acc in [(0.0, True), (0.75, False), (1.5, False), (2.0, True), (2.75, False), (3.5, False)]:
            m.play_crunchy_kick(b + off, vel=0.98 if acc else 0.86, accent=acc)
        m.play_dry_snare(b + 1.0, vel=0.98)
        m.play_clap(b + 1.0, vel=0.82, pan=0.10)
        m.play_dry_snare(b + 3.0, vel=1.02)
        m.play_dry_snare(b + 1.75, vel=0.58, ghost=True, pan=-0.08)
        m.play_dry_snare(b + 3.75, vel=0.68, ghost=True, pan=0.08)
        for step in range(16):
            m.play_crunchy_hat(b + step * 0.25, vel=0.68 if step % 2 == 0 else 0.44, open_hat=(step in (6, 14)), pan=-0.22)
        for off, rate in [(0.5, 8600.0), (2.5, 7200.0)]:
            m.play_noise_perc(b + off, vel=0.64, rate_hz=rate, dur_s=0.022, metallic=True, pan=0.24)
        return

    if bar == 59:
        # Final turnaround bar: Accelerates into 136 BPM & slingshots seamlessly into Bar 0 Beat 1!
        for off, acc in [(0.0, True), (0.75, False), (1.5, True), (2.0, True), (3.75, True)]:
            m.play_crunchy_kick(b + off, vel=1.04 if acc else 0.90, accent=acc)
        m.play_dry_snare(b + 1.0, vel=1.00)
        m.play_dry_snare(b + 2.0, vel=0.96)
        m.play_dry_snare(b + 2.5, vel=0.98)
        m.play_tom(b + 2.75, pitch_hz=285.0, vel=0.94, pan=-0.26)
        m.play_tom(b + 3.00, pitch_hz=230.0, vel=0.96, pan=-0.08)
        m.play_tom(b + 3.25, pitch_hz=180.0, vel=0.98, pan=0.10)
        m.play_dry_snare(b + 3.50, vel=1.04, pan=0.04)
        m.play_dry_snare(b + 3.75, vel=1.08, pan=-0.02)
        for step in range(10):
            m.play_crunchy_hat(b + step * 0.25, vel=0.66 if step % 2 == 0 else 0.44, open_hat=(step == 6), pan=-0.22)
        return

    # Crisp mischievous staccato trickster groove (Bars 48-57)
    # Bar 51 has a cheeky half-beat rhythmic micro-stop on beat 3.0!
    has_stop = bar in (48, 51)
    kicks = [(0.0, True), (1.5, False), (2.0, True)]
    if not has_stop:
        kicks.extend([(0.75, False), (3.5, False)])
    elif bar == 48:
        kicks.append((3.5, False))
    for off, acc in kicks:
        m.play_crunchy_kick(b + off, vel=0.94 if acc else 0.80, accent=acc)

    m.play_dry_snare(b + 1.0, vel=0.92)
    m.play_clap(b + 1.0, vel=0.86, pan=0.14)
    if bar != 51:
        m.play_dry_snare(b + 3.0, vel=0.96)
        m.play_clap(b + 3.0, vel=0.90, pan=-0.14)
    else:
        # Dramatic cheeky stop on beat 3.0 -> woodblock wink!
        m.play_clap(b + 2.5, vel=0.98, pan=0.0)
        m.play_woodblock(b + 3.25, pitch_hz=980.0, vel=0.88, pan=-0.24)
        m.play_woodblock(b + 3.50, pitch_hz=820.0, vel=0.90, pan=0.24)
        m.play_dry_snare(b + 3.75, vel=0.96)

    # Quirky hollow woodblock taps & skittering metallic LFSR noise blips
    wb_hits = [(0.5, 920.0, -0.26), (2.5, 760.0, 0.26)]
    if bar >= 52:
        wb_hits.extend([(1.75, 1060.0, -0.22), (3.75, 860.0, 0.22)])
    for off, hz, pan in wb_hits:
        if bar == 51 and off >= 2.5:
            continue
        m.play_woodblock(b + off, pitch_hz=hz, vel=0.76, pan=pan)

    noise_steps = [
        (0.25, 9400.0, 0.56, -0.26),
        (0.75, 6800.0, 0.68, 0.26),
        (1.25, 10800.0, 0.58, -0.22),
        (2.25, 9800.0, 0.60, -0.26),
    ]
    if bar != 51:
        noise_steps.extend([
            (2.75, 6200.0, 0.72, 0.26),
            (3.25, 11400.0, 0.62, -0.22),
            (3.75, 7400.0, 0.74, 0.24),
        ])
    for off, rate, vel, pan in noise_steps:
        m.play_noise_perc(b + off, vel=vel, rate_hz=rate, dur_s=0.020, metallic=True, pan=pan)

    for step in range(8):
        off = step * 0.5
        if bar == 51 and off >= 3.0:
            continue
        m.play_crunchy_hat(b + off, vel=0.62 if step % 2 == 1 else 0.46, open_hat=(step == 7 and bar % 2 == 1), pan=-0.20)

    if bar == 55:
        m.play_dry_snare(b + 3.25, vel=0.82, ghost=True, pan=-0.08)
        m.play_dry_snare(b + 3.50, vel=0.92, pan=0.06)
        m.play_dry_snare(b + 3.75, vel=1.00, pan=-0.04)


def _triad_p1_bass(m: LoopMixer, bar: int, root: str, next_root: str, split_root: str | None = None) -> None:
    """Passage 1: Urgent driving 8th-note digital bassline with octave leaps & heroic pickups."""
    b = bar * 4.0
    r1 = note_to_midi(root)
    r2 = note_to_midi(split_root) if split_root else r1
    n_m = note_to_midi(next_root)
    lead_in = n_m - 1 if n_m > r2 else n_m + 1

    if bar == 18:
        # Crisp chiptune cadence bass (Em -> D -> C -> B)
        for off, pitch, d in [(0.0, "E2", 0.5), (0.5, "E3", 0.5), (1.0, "D2", 0.5), (1.5, "D3", 0.5), (2.0, "C2", 0.5), (2.5, "C3", 0.5), (3.0, "B1", 0.75)]:
            m.play_buzzy_funk_bass(pitch, b + off, dur_beats=d, vel=0.94, pop=(off in (0.5, 1.5, 2.5)), gate=0.78)
        return

    if bar == 19:
        # Iconic strutting SOLO FUNK BASS PICKUP launching into Passage 2 (Amaj7 in C#m/EMaj)!
        pickup_line = [
            (0.00, "B1", 0.50, 1.06, False, None),
            (0.50, "B2", 0.25, 1.00, True, None),
            (0.75, "E2", 0.50, 1.02, False, None),
            (1.25, "F#2", 0.25, 0.96, False, None),
            (1.50, "G#2", 0.50, 1.04, False, "F#2"),
            (2.00, "A2", 0.50, 1.08, True, None),
            (2.50, "G#2", 0.25, 1.00, False, None),
            (2.75, "F#2", 0.25, 0.98, False, None),
            (3.00, "E2", 0.50, 1.06, False, None),
            (3.50, "G#2", 0.25, 1.04, True, None),
            (3.75, "G#1", 0.25, 1.08, False, None),
        ]
        for off, p, d, v, pop, sl in pickup_line:
            m.play_buzzy_funk_bass(p, b + off, dur_beats=d, vel=v, pop=pop, slide_from=sl, gate=0.82)
        return

    # Driving urgent 8th/syncopated heroic bassline
    pat = [
        (0.00, r1, 0.50, 1.04, False),
        (0.50, r1 + 12, 0.25, 0.88, True),
        (0.75, r1, 0.50, 0.96, False),
        (1.25, r1 + 7, 0.25, 0.88, False),
        (1.50, r1, 0.50, 0.96, False),
        (2.00, r2, 0.50, 1.02, False),
        (2.50, r2 + 12, 0.25, 0.90, True),
        (2.75, r2 + 7, 0.50, 0.94, False),
        (3.25, r2 + 12, 0.25, 0.88, True),
        (3.50, lead_in, 0.50, 0.98, False),
    ]
    for off, midi_n, d, v, pop in pat:
        m.play_buzzy_funk_bass(_triad_midi_name(midi_n), b + off, dur_beats=d, vel=v, pop=pop, gate=0.80)


def _triad_p2_bass(m: LoopMixer, bar: int, root: str, next_root: str, sub: str = "2A", dorian_iv: bool = False) -> None:
    """Passage 2: Hyper-melodic, bouncy, octave-popping digital funk bassline."""
    b = bar * 4.0
    r = note_to_midi(root)
    n_m = note_to_midi(next_root)
    approach = n_m - 1 if n_m > r else n_m + 1

    if bar == 35:
        # Tight funk-bass stutter underneath the glitchy 8-bit square-wave fill!
        for off, midi_n, d, pop in [
            (0.00, r, 0.50, False),
            (0.50, r + 12, 0.25, True),
            (1.00, r + 7, 0.50, False),
            (1.50, r + 10, 0.50, True),
            (2.00, r, 0.50, False),
            (2.50, r + 7, 0.25, False),
            (2.75, r + 10, 0.25, True),
            (3.00, r + 12, 0.50, True),
            (3.50, n_m - 1, 0.50, False),
        ]:
            m.play_buzzy_funk_bass(_triad_midi_name(midi_n), b + off, dur_beats=d, vel=1.00, pop=pop, gate=0.78)
        return

    if bar == 47:
        # Syncopated ensemble hit bassline (G#7 -> G7 chromatic pivot into C Minor!)
        hits = [
            (0.00, "G#1", 0.55, 1.08, False),
            (0.75, "G#2", 0.45, 1.00, True),
            (1.50, "G#1", 0.55, 1.08, False),
            (2.25, "G1", 0.55, 1.08, False),
            (3.00, "G2", 0.45, 1.06, True),
        ]
        for off, p, d, v, pop in hits:
            m.play_buzzy_funk_bass(p, b + off, dur_beats=d, vel=v, pop=pop, gate=0.74)
        return

    if sub == "2A":
        # Glamorous disco-funk octave-bouncing melodic bassline
        pat = [
            (0.00, r, 0.50, 1.06, False, None),
            (0.50, r + 12, 0.25, 0.94, True, None),
            (0.75, r, 0.50, 0.96, False, None),
            (1.25, r + 7, 0.25, 0.90, False, None),
            (1.50, r + 12, 0.50, 0.98, True, r + 10),
            (2.00, r, 0.50, 1.04, False, None),
            (2.50, r + 12, 0.25, 0.94, True, None),
            (2.75, r + 7, 0.25, 0.92, False, None),
            (3.00, r + 10 if bar % 2 == 0 else r + 9, 0.50, 0.96, False, None),
            (3.50, approach, 0.50, 1.00, False, None),
        ]
    else:
        # Passage 2B: Hyper-melodic Dorian funk co-lead bassline!
        third = r + 4 if dorian_iv else r + 3
        sixth = r + 9 if not dorian_iv else r + 10
        pat = [
            (0.00, r, 0.50, 1.08, False, None),
            (0.50, r + 12, 0.25, 0.96, True, None),
            (0.75, r + 10, 0.25, 0.94, False, None),
            (1.00, r + 7, 0.50, 0.98, False, None),
            (1.50, third, 0.25, 0.92, False, None),
            (1.75, r + 5, 0.25, 0.94, False, None),
            (2.00, r, 0.50, 1.06, False, None),
            (2.50, r + 12, 0.25, 0.98, True, r + 10),
            (2.75, sixth, 0.25, 0.94, False, None),
            (3.00, r + 7, 0.50, 0.98, False, None),
            (3.50, r + 10, 0.25, 0.96, True, None),
            (3.75, approach, 0.25, 1.02, False, None),
        ]
    for off, midi_n, d, v, pop, sl in pat:
        m.play_buzzy_funk_bass(
            _triad_midi_name(midi_n),
            b + off,
            dur_beats=d,
            vel=v,
            pop=pop,
            slide_from=_triad_midi_name(sl) if sl is not None else None,
            gate=0.80,
        )


def _triad_p3_bass(m: LoopMixer, bar: int, root: str, walk_notes: Sequence[str], stop_at_3: bool = False) -> None:
    """Passage 3: Crisp, bouncy, staccato-gated digital pizzicato walking bassline."""
    b = bar * 4.0
    if bar == 58:
        # Bridge bar 1 (Ab -> Bb): transitioning back into driving heroic 8ths!
        for off, p, pop in [
            (0.0, "Ab1", False), (0.5, "Ab2", True), (1.0, "Ab1", False), (1.5, "Eb2", False),
            (2.0, "Bb1", False), (2.5, "Bb2", True), (3.0, "Bb1", False), (3.5, "A1", False),
        ]:
            m.play_buzzy_funk_bass(p, b + off, dur_beats=0.5, vel=0.98, pop=pop, gate=0.76)
        return
    if bar == 59:
        # Bridge bar 2 (G7): driving chromatic/heroic climb launching straight into Bar 0 (C2)!
        for off, p, d, pop in [
            (0.0, "G1", 0.5, False), (0.5, "G2", 0.5, True),
            (1.0, "G1", 0.5, False), (1.5, "B1", 0.5, False),
            (2.0, "D2", 0.5, False), (2.5, "F2", 0.5, True),
            (3.0, "G2", 0.5, True), (3.5, "B1", 0.5, False),
        ]:
            m.play_buzzy_funk_bass(p, b + off, dur_beats=d, vel=1.02, pop=pop, gate=0.80)
        return

    # Crisp staccato bounce with chromatic walks
    steps = [
        (0.00, walk_notes[0], 0.50, 1.00, False),
        (0.50, _transpose_note(walk_notes[0], 12), 0.35, 0.86, True),
        (1.00, walk_notes[1], 0.50, 0.94, False),
        (1.50, _transpose_note(walk_notes[1], 12), 0.35, 0.84, True),
        (2.00, walk_notes[2], 0.50, 0.98, False),
        (2.50, _transpose_note(walk_notes[2], 12), 0.35, 0.86, True),
    ]
    if not stop_at_3:
        steps.extend([
            (3.00, walk_notes[3], 0.45, 0.96, False),
            (3.50, _transpose_note(walk_notes[3], 12), 0.35, 0.90, True),
        ])
    for off, p, d, v, pop in steps:
        m.play_buzzy_funk_bass(p, b + off, dur_beats=d, vel=v, pop=pop, gate=0.58)


def _triad_square_arp(m: LoopMixer, bar: int, pitches: Sequence[str], vel: float = 0.72, pattern: str = "baroque") -> None:
    """Crisp 8-bit thin/crunchy square-wave arpeggios tailored per passage."""
    b = bar * 4.0
    n = len(pitches)
    if pattern == "baroque":
        # Relentless heroic 16th-note baroque/chiptune drive
        order = [0, 1, 2, 3, 2, 1, 3, 2, 0, 1, 2, 3, 2, 1, 2, 3]
        for i, idx in enumerate(order):
            p = pitches[idx % n]
            m.play_thin_square(
                p,
                b + i * 0.25,
                dur_beats=0.25,
                vel=vel * (1.06 if i % 4 == 0 else 0.82),
                pan=0.30 if i % 2 == 0 else -0.26,
                duty=0.25 if i % 4 == 0 else 0.50,
                gate=0.72,
            )
    elif pattern == "glam":
        # Sparkling syncopated upper-register disco-funk glints
        hits = [(0.5, 0), (0.75, 1), (1.0, 2), (1.25, 3), (2.25, 1), (2.5, 2), (2.75, 3), (3.25, 2), (3.5, 3)]
        for k, (off, idx) in enumerate(hits):
            m.play_thin_square(
                pitches[idx % n],
                b + off,
                dur_beats=0.25,
                vel=vel * (1.04 if k % 3 == 0 else 0.84),
                pan=0.32 if k % 2 == 0 else -0.28,
                duty=0.50,
                gate=0.68,
            )
    elif pattern == "skitter":
        # Playful staccato 8-bit trickster hops with short gates
        order = [0, 2, 1, 3, 2, 0, 3, 1, 0, 2, 3, 1, 2, 3, 1, 0]
        for i, idx in enumerate(order):
            if i in (6, 14):
                continue
            m.play_thin_square(
                pitches[idx % n],
                b + i * 0.25,
                dur_beats=0.22,
                vel=vel * (1.04 if i % 4 == 0 else 0.80),
                pan=0.28 if i % 2 == 0 else -0.28,
                duty=0.25,
                gate=0.52,
            )


def build_bgm_triad() -> np.ndarray:
    """Build Track 10: TRIAD OF LEGENDS — Continuous 3-Passage Retro RPG Medley (60 bars, ~104s).

    Preserves the exact order, emotional arc, and distinct personalities of all three reference
    excerpts inside one cohesive, slightly-more-8-bit hybrid retro RPG arrangement with seamless
    harmonic, melodic, rhythmic, and tempo bridges and a sample-exact seamless loop:
      - Passage 1 (Bars 0-19, 136 -> 146 BPM): Urgent heroic charge climbing across 3 key steps
        (C Minor -> D Minor -> E Minor) + crisp 8-bit cadence & solo funk bass pickup bridge.
      - Passage 2 (Bars 20-47, 146 -> 126 BPM): Glamorous retro disco-funk anthem in C#m / E Maj
        (2A) -> glitchy 8-bit square-wave fill (Bar 35) -> high-octane Dorian syncopated funk
        groove (2B) -> punchy syncopated ensemble hit bridge (G#7 -> G7, Bar 47).
      - Passage 3 (Bars 48-59, 126 -> 136 BPM): Mischievous razor-sharp staccato 8-bit trickster
        dance in C Minor with crisp rhythmic stops, 3-voice counterpoint, thematic foreshadowing,
        and an accelerating ascending turnaround looping seamlessly back to Bar 0 Beat 1.
    """
    m = LoopMixer(bpm=136.0, total_bars=60, tempo_points=TRIAD_TEMPO_POINTS)

    # =========================================================================
    # HARMONIC ROADMAP (60 BARS)
    # (root, split_root_or_None, chord_pitches, arp_pitches)
    # =========================================================================
    chords: list[tuple[str, str | None, list[str], list[str]]] = [
        # --- PASSAGE 1, STAGE I: C Minor (Bars 0-5) ---
        ("C2", None, ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Ab1", None, ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("Bb1", None, ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("G1", None, ["B3", "D4", "F4", "G4"], ["D5", "G5", "B5", "D6"]),
        ("C2", "F2", ["C4", "F4", "Ab4"], ["C5", "F5", "Ab5", "C6"]),
        ("A1", None, ["C#4", "E4", "G4", "A4"], ["E5", "G5", "A5", "C#6"]),  # Pivot V7/Dm!
        # --- PASSAGE 1, STAGE II: D Minor — MODULATION UP +2 (Bars 6-11) ---
        ("D2", None, ["D4", "F4", "A4"], ["D5", "F5", "A5", "D6"]),
        ("Bb1", None, ["D4", "F4", "Bb4"], ["F5", "Bb5", "D6", "F6"]),
        ("C2", None, ["E4", "G4", "C5"], ["E5", "G5", "C6", "E6"]),
        ("A1", None, ["C#4", "E4", "G4", "A4"], ["E5", "A5", "C#6", "E6"]),
        ("Bb1", "G1", ["D4", "G4", "Bb4"], ["D5", "G5", "Bb5", "D6"]),
        ("B1", None, ["D#4", "F#4", "A4", "B4"], ["F#5", "A5", "B5", "D#6"]),  # Pivot V7/Em!
        # --- PASSAGE 1, STAGE III: E Minor — MODULATION UP +2 CLIMAX (Bars 12-17) ---
        ("E2", None, ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("C2", None, ["E4", "G4", "C5"], ["G5", "C6", "E6", "G6"]),
        ("D2", None, ["F#4", "A4", "D5"], ["F#5", "A5", "D6", "F#6"]),
        ("B1", "E2", ["D4", "F#4", "B4"], ["F#5", "B5", "D6", "F#6"]),
        ("C2", "D2", ["E4", "G4", "C5"], ["G5", "C6", "D6", "G6"]),
        ("A1", "B1", ["D#4", "F#4", "B4"], ["F#5", "A5", "B5", "D#6"]),
        # --- TRANSITION 1 -> 2 (Bars 18-19): 8-Bit Cadence + Funk Bass Pickup ---
        ("E2", "B1", ["E4", "G4", "B4"], ["E5", "G5", "B5", "E6"]),
        ("B1", None, ["D#4", "F#4", "B4"], ["B5", "D#6", "F#6", "G#6"]),
        # --- PASSAGE 2A: C# Minor / E Major — Glamorous Disco-Funk Anthem (Bars 20-35) ---
        ("A1", None, ["E4", "G#4", "A4", "C#5"], ["A5", "C#6", "E6", "G#6"]),
        ("B1", None, ["F#4", "B4", "D#5", "F#5"], ["B5", "D#6", "F#6", "B6"]),
        ("G#1", None, ["F#4", "G#4", "B4", "D#5"], ["G#5", "B5", "D#6", "F#6"]),
        ("C#2", None, ["E4", "G#4", "B4", "C#5"], ["C#5", "E5", "G#5", "B5"]),
        ("F#2", None, ["E4", "F#4", "A4", "C#5"], ["F#5", "A5", "C#6", "E6"]),
        ("B1", None, ["F#4", "A4", "B4", "D#5"], ["B5", "D#6", "F#6", "A6"]),
        ("E2", None, ["E4", "G#4", "B4", "D#5"], ["E5", "G#5", "B5", "D#6"]),
        ("G#1", None, ["F#4", "G#4", "C5", "D#5"], ["G#5", "C6", "D#6", "F#6"]),
        # Bars 28-35: Elevated Chorus Repeat + Glitchy 8-Bit Fill (Bar 35)
        ("A1", None, ["E4", "G#4", "A4", "C#5"], ["A5", "C#6", "E6", "G#6"]),
        ("B1", None, ["F#4", "B4", "D#5", "F#5"], ["B5", "D#6", "F#6", "B6"]),
        ("G#1", None, ["F#4", "G#4", "B4", "D#5"], ["G#5", "B5", "D#6", "F#6"]),
        ("C#2", None, ["E4", "G#4", "B4", "C#5"], ["C#5", "E5", "G#5", "B5"]),
        ("F#2", None, ["E4", "F#4", "A4", "C#5"], ["F#5", "A5", "C#6", "E6"]),
        ("B1", None, ["F#4", "A4", "B4", "D#5"], ["B5", "D#6", "F#6", "A6"]),
        ("E2", None, ["E4", "G#4", "B4", "D#5"], ["E5", "G#5", "B5", "D#6"]),
        ("G#1", None, ["F#4", "G#4", "C5", "D#5"], ["G#5", "B5", "D#6", "F#6"]),  # Bar 35 glitch fill!
        # --- PASSAGE 2B: High-Octane Dorian Funk Groove (Bars 36-47) ---
        ("C#2", None, ["E4", "G#4", "B4", "C#5"], ["C#5", "E5", "G#5", "B5"]),
        ("F#2", None, ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),  # Dorian F#7!
        ("C#2", None, ["E4", "G#4", "B4", "C#5"], ["C#5", "E5", "G#5", "B5"]),
        ("F#2", None, ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        ("A1", None, ["E4", "G#4", "A4", "C#5"], ["A5", "C#6", "E6", "G#6"]),
        ("B1", None, ["F#4", "B4", "D#5", "F#5"], ["B5", "D#6", "F#6", "B6"]),
        ("C#2", None, ["E4", "G#4", "B4", "C#5"], ["C#5", "E5", "G#5", "B5"]),
        ("F#2", None, ["E4", "F#4", "A#4", "C#5"], ["F#5", "A#5", "C#6", "E6"]),
        ("A1", None, ["E4", "G#4", "A4", "C#5"], ["A5", "C#6", "E6", "G#6"]),
        ("B1", None, ["F#4", "B4", "D#5", "F#5"], ["B5", "D#6", "F#6", "B6"]),
        ("F#2", None, ["E4", "F#4", "A4", "C#5"], ["F#5", "A5", "C#6", "E6"]),
        ("G#1", "G1", ["F4", "G4", "B4", "D5"], ["G5", "B5", "D6", "F6"]),  # Bar 47: G#7 -> G7 pivot!
        # --- PASSAGE 3: C Minor — Mischievous Staccato 8-Bit Trickster Dance (Bars 48-59) ---
        ("C2", None, ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("B1", None, ["B3", "D4", "F4", "G4"], ["D5", "F5", "G5", "B5"]),
        ("Ab1", None, ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("G1", None, ["B3", "D4", "F4", "G4"], ["D5", "G5", "B5", "D6"]),
        ("C2", None, ["C4", "Eb4", "G4"], ["C5", "Eb5", "G5", "C6"]),
        ("Bb1", None, ["D4", "F4", "Bb4"], ["D5", "F5", "Bb5", "D6"]),
        ("Ab1", None, ["C4", "Eb4", "Ab4"], ["Eb5", "Ab5", "C6", "Eb6"]),
        ("G1", None, ["B3", "D4", "F4", "G4"], ["D5", "G5", "B5", "D6"]),
        # Bars 56-57: Thematic Foreshadowing Peak
        ("F2", "Eb2", ["C4", "F4", "Ab4"], ["F5", "Ab5", "C6", "Eb6"]),
        ("Ab1", "G1", ["D4", "F4", "Ab4", "B4"], ["D5", "F5", "Ab5", "B5"]),
        # Bars 58-59: Accelerating Seamless Loop Bridge -> Bar 0 (C Minor, 136 BPM)
        ("Ab1", "Bb1", ["D4", "F4", "Bb4"], ["Eb5", "Ab5", "Bb5", "D6"]),
        ("G1", None, ["B3", "D4", "F4", "G4"], ["D5", "G5", "B5", "D6"]),
    ]
    assert len(chords) == 60

    # =========================================================================
    # 1) RHYTHM SECTION, DIGITAL BASS, CRUNCHY SQUARE CHORDS & ARPS
    # =========================================================================
    p3_walks = [
        ["C2", "G1", "C2", "B1"],      # Bar 48
        ["B1", "G1", "B1", "Bb1"],     # Bar 49
        ["Ab1", "Eb2", "Ab1", "G1"],   # Bar 50
        ["G1", "D2", "G1", "G1"],      # Bar 51 (stop at 3.0)
        ["C2", "B1", "Bb1", "A1"],     # Bar 52 chromatic walk!
        ["Bb1", "F2", "Bb1", "A1"],    # Bar 53
        ["Ab1", "Eb2", "G1", "F#1"],   # Bar 54
        ["G1", "B1", "D2", "G1"],      # Bar 55
        ["F2", "C2", "Eb2", "C2"],     # Bar 56
        ["Ab1", "Eb2", "G1", "B1"],    # Bar 57
    ]

    for bar, (root, split_root, pad_notes, arp_notes) in enumerate(chords):
        b = bar * 4.0
        next_root = chords[(bar + 1) % len(chords)][0]

        if bar in (0, 6, 12, 20, 28, 36, 44):
            m.play_crash(b, vel=0.84)

        if bar <= 19:
            # --- PASSAGE 1: Urgent Heroic Charge (3 ascending stages) + Cadence/Pickup Bridge ---
            stage = 1 if bar <= 5 else (2 if bar <= 11 else 3)
            _triad_p1_drums(m, bar, stage=stage)
            _triad_p1_bass(m, bar, root, next_root, split_root=split_root)
            if bar <= 17:
                # Crunchy 8-bit square-wave rhythm chords + baroque square arps
                _triad_square_arp(m, bar, arp_notes, vel=0.68 + 0.06 * stage, pattern="baroque")
                m.play_crunchy_square_chord(pad_notes, b + 0.0, dur_beats=1.8, vel=0.72 + 0.05 * stage, duty=0.25)
                m.play_crunchy_square_chord(pad_notes, b + 2.0, dur_beats=1.8, vel=0.68 + 0.05 * stage, duty=0.25)
                if stage >= 2:
                    # Punchy retro brass reinforcement on syncopated heroic accents
                    m.play_sf_brass(pad_notes, b + 0.0, dur_beats=0.65, vel=0.72 + 0.06 * stage, pan=-0.22, staccato=True)
                    m.play_sf_brass(pad_notes, b + 2.5, dur_beats=0.55, vel=0.68 + 0.06 * stage, pan=0.22, staccato=True)
            elif bar == 18:
                # Sparkling 8-bit chiptune cadence chords (Em -> D -> C -> B7)
                cad_chords = [
                    (0.0, ["E4", "G4", "B4"]),
                    (1.0, ["D4", "F#4", "A4"]),
                    (2.0, ["C4", "E4", "G4"]),
                    (3.0, ["B3", "D#4", "F#4", "A4"]),
                ]
                for off, ch in cad_chords:
                    m.play_crunchy_square_chord(ch, b + off, dur_beats=0.75, vel=0.82, staccato=True, duty=0.25)
            else:
                # Bar 19: Overlapping rising 8-bit transitional square arpeggio over solo funk bass!
                bridge_arp = [
                    "B4", "D#5", "F#5", "B4", "E5", "G#5", "B5", "G#5",
                    "A4", "C#5", "E5", "G#5", "B4", "D#5", "F#5", "G#5",
                ]
                for i, p in enumerate(bridge_arp):
                    m.play_thin_square(
                        p,
                        b + i * 0.25,
                        dur_beats=0.25,
                        vel=0.58 + 0.025 * i,
                        pan=0.28 if i % 2 == 0 else -0.28,
                        duty=0.25 if i >= 8 else 0.50,
                        gate=0.74,
                    )

        elif bar <= 35:
            # --- PASSAGE 2A: Glamorous Disco-Funk Anthem + Bar 35 Glitch Fill ---
            _triad_p2_drums(m, bar, sub="2A")
            _triad_p2_bass(m, bar, root, next_root, sub="2A")
            if bar < 35:
                # Syncopated retro brass + crunchy square disco stabs!
                for off, d, pan in [(0.0, 0.50, -0.26), (1.5, 0.42, 0.26), (2.5, 0.48, -0.24), (3.5, 0.38, 0.24)]:
                    m.play_sf_brass(pad_notes, b + off, dur_beats=d, vel=0.80 if off in (0.0, 2.5) else 0.70, pan=pan, staccato=True)
                    m.play_crunchy_square_chord(pad_notes, b + off, dur_beats=d, vel=0.66, pan=-pan, staccato=True, duty=0.25)
                _triad_square_arp(m, bar, arp_notes, vel=0.72 if bar >= 28 else 0.64, pattern="glam")
                # Subtle clavinet shimmer on offbeats
                for off, idx in [(0.5, 2), (2.0, 1), (3.25, 3)]:
                    m.play_sf_clav(pad_notes[idx % len(pad_notes)], b + off, dur_beats=0.30, vel=0.64, pan=-0.26 if off < 2.0 else 0.26)
            else:
                # Bar 35: Glitchy stepped 8-bit square-wave arpeggio fill launching into 2B!
                m.play_crunchy_square_chord(pad_notes, b + 0.0, dur_beats=0.45, vel=0.86, staccato=True, duty=0.125)
                m.play_sf_brass(pad_notes, b + 0.0, dur_beats=0.45, vel=0.84, staccato=True)
                glitch_seq = [
                    "G#4", "B4", "D#5", "F#5", "G#5", "D#5", "C#5", "B4",
                    "D#5", "E5", "F5", "F#5", "G5", "G#5", "B5", "C#6",
                ]
                for i, p in enumerate(glitch_seq):
                    m.play_thin_square(
                        p,
                        b + i * 0.25,
                        dur_beats=0.24,
                        vel=0.84 + 0.015 * i,
                        pan=-0.34 if i % 2 == 0 else 0.34,
                        duty=0.125 if i % 3 == 0 else 0.50,
                        gate=0.62,
                        bus="lead",
                    )

        elif bar <= 47:
            # --- PASSAGE 2B: High-Octane Syncopated Dorian Funk Groove + Bar 47 Hit Bridge ---
            _triad_p2_drums(m, bar, sub="2B")
            dorian_iv = bar in (37, 39, 43)
            _triad_p2_bass(m, bar, root, next_root, sub="2B", dorian_iv=dorian_iv)
            if bar < 47:
                # Punchy 16-bit clavinet + crunchy square funk rhythmic comping
                clav_hits = [(0.50, 1), (0.75, 2), (1.50, 3), (2.25, 0), (2.75, 2), (3.50, 3)]
                for k, (off, idx) in enumerate(clav_hits):
                    p = pad_notes[idx % len(pad_notes)]
                    m.play_sf_clav(p, b + off, dur_beats=0.28, vel=0.80 if k in (0, 2, 5) else 0.66, pan=-0.28 if k % 2 == 0 else 0.28)
                # Crisp syncopated brass + crunchy square funk stabs
                for off, d, pan in [(0.0, 0.40, -0.26), (1.5, 0.35, 0.26), (2.75, 0.42, -0.22)]:
                    m.play_sf_brass(pad_notes, b + off, dur_beats=d, vel=0.82, pan=pan, staccato=True)
                    m.play_crunchy_square_chord(pad_notes, b + off, dur_beats=d, vel=0.68, pan=-pan, staccato=True, duty=0.18)
                _triad_square_arp(m, bar, arp_notes, vel=0.68 if bar >= 40 else 0.60, pattern="glam")
            else:
                # Bar 47: Iconic syncopated full-ensemble hit turnaround (G#7 -> G7)!
                gs7 = ["F#4", "G#4", "C5", "D#5"]
                g7 = ["F4", "G4", "B4", "D5"]
                for off, ch in [(0.0, gs7), (0.75, gs7), (1.5, gs7), (2.25, g7), (3.0, g7)]:
                    m.play_sf_brass(ch, b + off, dur_beats=0.45, vel=0.96, staccato=True)
                    m.play_crunchy_square_chord(ch, b + off, dur_beats=0.45, vel=0.88, staccato=True, duty=0.25)
                # Cheeky chromatic 8-bit square-wave pickup launching right into Passage 3!
                for k, p in enumerate(["G5", "Ab5", "B5", "D6"]):
                    m.play_thin_square(p, b + 3.25 + k * 0.1875, dur_beats=0.18, vel=0.92, pan=(-0.22 if k % 2 == 0 else 0.22), duty=0.25, gate=0.65, bus="lead")

        else:
            # --- PASSAGE 3: Mischievous Razor-Sharp Staccato 8-Bit Trickster Dance (Bars 48-59) ---
            _triad_p3_drums(m, bar)
            if bar <= 57:
                _triad_p3_bass(m, bar, root, p3_walks[bar - 48], stop_at_3=(bar == 51))
                # Razor-sharp offbeat crunchy square stabs + harpsichord-crunch skitter
                for off in (0.5, 1.5, 2.5, 3.5):
                    if bar == 51 and off >= 2.5:
                        continue
                    m.play_crunchy_square_chord(pad_notes, b + off, dur_beats=0.28, vel=0.72, pan=-0.24 if off in (0.5, 2.5) else 0.24, staccato=True, duty=0.18)
                if bar != 51:
                    _triad_square_arp(m, bar, arp_notes, vel=0.76 if bar >= 52 else 0.66, pattern="skitter")
                else:
                    # Crisp staccato harp/square punctuation before the cheeky stop!
                    for i, idx in enumerate([0, 2, 1, 3, 2, 0, 3, 2]):
                        m.play_thin_square(arp_notes[idx], b + i * 0.25, dur_beats=0.22, vel=0.74, pan=0.26 if i % 2 == 0 else -0.26, duty=0.25, gate=0.50)
            else:
                # Bars 58-59: Seamless accelerating loop bridge back into Passage 1 (C Minor, 136 BPM)!
                _triad_p3_bass(m, bar, root, [], stop_at_3=False)
                if bar == 58:
                    # Overlapping Ab -> Bb baroque-chiptune square arpeggio + heroic chords!
                    m.play_crunchy_square_chord(["C4", "Eb4", "Ab4"], b + 0.0, dur_beats=1.8, vel=0.78, duty=0.25)
                    m.play_crunchy_square_chord(["D4", "F4", "Bb4"], b + 2.0, dur_beats=1.8, vel=0.82, duty=0.25)
                    m.play_sf_brass(["C4", "Eb4", "Ab4"], b + 0.0, dur_beats=0.65, vel=0.76, staccato=True)
                    m.play_sf_brass(["D4", "F4", "Bb4"], b + 2.0, dur_beats=0.65, vel=0.80, staccato=True)
                    _triad_square_arp(m, bar, ["Eb5", "Ab5", "C6", "D6"], vel=0.80, pattern="baroque")
                else:
                    # Bar 59 (G7): Full ascending heroic arpeggio slingshotting straight into Bar 0!
                    m.play_crunchy_square_chord(pad_notes, b + 0.0, dur_beats=1.8, vel=0.84, duty=0.25)
                    m.play_sf_brass(pad_notes, b + 0.0, dur_beats=0.70, vel=0.84, staccato=True)
                    m.play_sf_brass(pad_notes, b + 2.0, dur_beats=0.70, vel=0.88, staccato=True)
                    turn_arp = [
                        "G4", "B4", "D5", "F5", "G4", "B4", "D5", "G5",
                        "D5", "F5", "G5", "B5", "G5", "F5", "D5", "B4",
                    ]
                    for i, p in enumerate(turn_arp):
                        m.play_thin_square(
                            p,
                            b + i * 0.25,
                            dur_beats=0.25,
                            vel=0.74 + 0.02 * i,
                            pan=0.28 if i % 2 == 0 else -0.28,
                            duty=0.25,
                            gate=0.76,
                        )

    # =========================================================================
    # 2) MELODIES, COUNTER-MELODIES & INTERLOCKING VOICES
    # =========================================================================

    # -------------------------------------------------------------------------
    # PASSAGE 1 — STAGE I (Bars 0-5, Beats 0-24): C Minor Urgent Heroic Theme
    # -------------------------------------------------------------------------
    p1_stage1_lead: list[tuple] = [
        # Bar 0 (Cm) — Instant urgent heroic strike on beat 1!
        ("C5", 0.5, 1.08, None, 0.0, 0.78), ("G5", 0.75, 1.16, "F5", 0.0, 0.88), ("F5", 0.25, 1.02, None, 0.0, 0.75),
        ("Eb5", 0.5, 1.04, None, 0.0, 0.76), ("D5", 0.5, 1.00, None, 0.0, 0.76), ("Eb5", 0.5, 1.04, None, 0.0, 0.80),
        ("F5", 0.5, 1.08, None, 0.0, 0.82), ("G5", 0.5, 1.12, None, 0.0, 0.86),
        # Bar 1 (Ab)
        ("Ab5", 1.0, 1.14, "G5", 0.0, 0.90), ("G5", 0.5, 1.04, None, 0.0, 0.80), ("Eb5", 0.5, 1.00, None, 0.0, 0.78),
        ("C5", 0.5, 1.02, None, 0.0, 0.78), ("Eb5", 0.5, 1.04, None, 0.0, 0.80), ("Ab5", 0.5, 1.10, None, 0.0, 0.84), ("G5", 0.5, 1.06, None, 0.0, 0.82),
        # Bar 2 (Bb) — Climbing syncopated heroic push!
        ("Bb5", 0.75, 1.16, "Ab5", 0.0, 0.90), ("Ab5", 0.25, 1.04, None, 0.0, 0.76), ("G5", 0.5, 1.04, None, 0.0, 0.80),
        ("F5", 0.5, 1.02, None, 0.0, 0.78), ("D5", 0.5, 1.00, None, 0.0, 0.78), ("F5", 0.5, 1.04, None, 0.0, 0.82),
        ("Bb5", 0.5, 1.12, None, 0.0, 0.86), ("Ab5", 0.5, 1.06, None, 0.0, 0.82),
        # Bar 3 (G7) — Crisp rhythmic turnaround
        ("G5", 1.0, 1.14, None, 0.0, 0.90), ("F5", 0.5, 1.02, None, 0.0, 0.78), ("D5", 0.5, 1.00, None, 0.0, 0.78),
        ("G5", 0.5, 1.06, None, 0.0, 0.82), ("Ab5", 0.5, 1.08, None, 0.0, 0.82), ("B5", 1.0, 1.16, None, 0.0, 0.90),
        # Bar 4 (Cm -> Fm) — Urgent leap into modulation ramp!
        ("C6", 0.75, 1.18, "B5", 0.22, 0.90), ("Bb5", 0.25, 1.06, None, 0.0, 0.78), ("G5", 0.5, 1.04, None, 0.0, 0.80),
        ("Eb5", 0.5, 1.02, None, 0.0, 0.78), ("F5", 0.5, 1.06, None, 0.0, 0.82), ("Ab5", 0.5, 1.10, None, 0.0, 0.84),
        ("C6", 0.5, 1.14, None, 0.22, 0.86), ("Bb5", 0.5, 1.08, None, 0.0, 0.82),
        # Bar 5 (A7) — Pivot modulation launch up to D Minor!
        ("A5", 1.0, 1.16, None, 0.25, 0.90), ("G5", 0.5, 1.06, None, 0.0, 0.80), ("E5", 0.5, 1.04, None, 0.0, 0.78),
        ("G5", 0.5, 1.08, None, 0.0, 0.82), ("A5", 0.5, 1.12, None, 0.0, 0.84), ("C#6", 1.0, 1.20, None, 0.35, 0.92),
    ]
    _render_nasal_lead(m, 0.0, p1_stage1_lead, expected_beats=24.0, duty_start=0.14, duty_end=0.24, vib_cents=16.0)

    # -------------------------------------------------------------------------
    # PASSAGE 1 — STAGE II (Bars 6-11, Beats 24-48): D Minor (+2 Semitones!)
    # -------------------------------------------------------------------------
    p1_stage2_lead: list[tuple] = [
        # Bar 6 (Dm) — Bold upward key shift with sharper syncopated edge!
        ("D5", 0.5, 1.10, None, 0.20, 0.78), ("A5", 0.75, 1.18, "G5", 0.30, 0.88), ("G5", 0.25, 1.04, None, 0.0, 0.76),
        ("F5", 0.5, 1.06, None, 0.0, 0.78), ("E5", 0.5, 1.02, None, 0.0, 0.76), ("F5", 0.5, 1.06, None, 0.0, 0.80),
        ("G5", 0.5, 1.10, None, 0.0, 0.84), ("A5", 0.5, 1.14, None, 0.25, 0.86),
        # Bar 7 (Bb)
        ("Bb5", 1.0, 1.16, "A5", 0.30, 0.90), ("A5", 0.5, 1.06, None, 0.0, 0.80), ("F5", 0.5, 1.02, None, 0.0, 0.78),
        ("D5", 0.5, 1.04, None, 0.0, 0.78), ("F5", 0.5, 1.06, None, 0.0, 0.80), ("Bb5", 0.5, 1.12, None, 0.25, 0.86), ("A5", 0.5, 1.08, None, 0.0, 0.82),
        # Bar 8 (C)
        ("C6", 0.75, 1.18, "Bb5", 0.35, 0.90), ("Bb5", 0.25, 1.06, None, 0.0, 0.76), ("A5", 0.5, 1.06, None, 0.0, 0.80),
        ("G5", 0.5, 1.04, None, 0.0, 0.78), ("E5", 0.5, 1.02, None, 0.0, 0.78), ("G5", 0.5, 1.06, None, 0.0, 0.82),
        ("C6", 0.5, 1.16, None, 0.35, 0.86), ("Bb5", 0.5, 1.08, None, 0.0, 0.82),
        # Bar 9 (A7)
        ("A5", 1.0, 1.16, None, 0.30, 0.90), ("G5", 0.5, 1.04, None, 0.0, 0.78), ("E5", 0.5, 1.02, None, 0.0, 0.78),
        ("A5", 0.5, 1.08, None, 0.0, 0.82), ("Bb5", 0.5, 1.10, None, 0.0, 0.82), ("C#6", 1.0, 1.18, None, 0.35, 0.90),
        # Bar 10 (Bb -> Gm) — Driving ascent toward Stage III!
        ("D6", 0.75, 1.20, "C#6", 0.42, 0.90), ("C6", 0.25, 1.08, None, 0.0, 0.78), ("Bb5", 0.5, 1.06, None, 0.0, 0.80),
        ("F5", 0.5, 1.04, None, 0.0, 0.78), ("G5", 0.5, 1.08, None, 0.0, 0.82), ("Bb5", 0.5, 1.12, None, 0.25, 0.84),
        ("D6", 0.5, 1.18, None, 0.38, 0.88), ("C6", 0.5, 1.10, None, 0.0, 0.82),
        # Bar 11 (B7) — Fierce dominant pivot launching UP to E Minor!
        ("B5", 1.0, 1.18, None, 0.35, 0.90), ("A5", 0.5, 1.08, None, 0.0, 0.80), ("F#5", 0.5, 1.06, None, 0.0, 0.78),
        ("A5", 0.5, 1.10, None, 0.0, 0.82), ("B5", 0.5, 1.14, None, 0.30, 0.86), ("D#6", 1.0, 1.22, None, 0.48, 0.92),
    ]
    p1_stage2_harm: list[tuple] = [
        ("A4", 0.5, 0.84), ("F5", 0.75, 0.88), ("E5", 0.25, 0.78), ("D5", 0.5, 0.80), ("C#5", 0.5, 0.78), ("D5", 0.5, 0.80), ("E5", 0.5, 0.82), ("F5", 0.5, 0.86),
        ("F5", 1.0, 0.88), ("F5", 0.5, 0.80), ("D5", 0.5, 0.78), ("Bb4", 0.5, 0.78), ("D5", 0.5, 0.80), ("F5", 0.5, 0.84), ("F5", 0.5, 0.80),
        ("G5", 0.75, 0.88), ("G5", 0.25, 0.80), ("E5", 0.5, 0.80), ("C5", 0.5, 0.78), ("C5", 0.5, 0.78), ("E5", 0.5, 0.80), ("G5", 0.5, 0.86), ("G5", 0.5, 0.82),
        ("E5", 1.0, 0.86), ("E5", 0.5, 0.80), ("C#5", 0.5, 0.78), ("E5", 0.5, 0.82), ("G5", 0.5, 0.84), ("A5", 1.0, 0.90),
        ("Bb5", 0.75, 0.90), ("A5", 0.25, 0.82), ("F5", 0.5, 0.80), ("D5", 0.5, 0.78), ("D5", 0.5, 0.82), ("G5", 0.5, 0.86), ("Bb5", 0.5, 0.88), ("A5", 0.5, 0.84),
        ("F#5", 1.0, 0.88), ("F#5", 0.5, 0.82), ("D#5", 0.5, 0.80), ("F#5", 0.5, 0.84), ("A5", 0.5, 0.86), ("B5", 1.0, 0.94),
    ]
    _render_nasal_lead(m, 24.0, p1_stage2_lead, expected_beats=24.0, duty_start=0.13, duty_end=0.22, vib_cents=17.0)
    _render_nasal_lead(m, 24.0, p1_stage2_harm, expected_beats=24.0, duty_start=0.25, duty_end=0.32, vib_cents=12.0, pan=0.26, bus="harmony", gain_scale=0.72)

    # -------------------------------------------------------------------------
    # PASSAGE 1 — STAGE III (Bars 12-17, Beats 48-72): E Minor Climax (+2!)
    # -------------------------------------------------------------------------
    p1_stage3_lead: list[tuple] = [
        # Bar 12 (Em) — Full-glory octave-doubled heroic surge!
        ("E5", 0.5, 1.12, None, 0.40, 0.80), ("B5", 0.75, 1.20, "A5", 0.55, 0.90), ("A5", 0.25, 1.06, None, 0.30, 0.76),
        ("G5", 0.5, 1.08, None, 0.30, 0.80), ("F#5", 0.5, 1.04, None, 0.25, 0.78), ("G5", 0.5, 1.08, None, 0.30, 0.82),
        ("A5", 0.5, 1.12, None, 0.35, 0.84), ("B5", 0.5, 1.16, None, 0.45, 0.88),
        # Bar 13 (C)
        ("C6", 1.0, 1.20, "B5", 0.55, 0.90), ("B5", 0.5, 1.08, None, 0.30, 0.82), ("G5", 0.5, 1.06, None, 0.25, 0.80),
        ("E5", 0.5, 1.06, None, 0.25, 0.80), ("G5", 0.5, 1.08, None, 0.30, 0.82), ("C6", 0.5, 1.16, None, 0.45, 0.86), ("B5", 0.5, 1.10, None, 0.30, 0.84),
        # Bar 14 (D) — Soaring melodic summit!
        ("D6", 0.75, 1.22, "C6", 0.60, 0.92), ("C6", 0.25, 1.08, None, 0.30, 0.78), ("B5", 0.5, 1.08, None, 0.35, 0.82),
        ("A5", 0.5, 1.06, None, 0.30, 0.80), ("F#5", 0.5, 1.04, None, 0.25, 0.78), ("A5", 0.5, 1.08, None, 0.30, 0.82),
        ("D6", 0.5, 1.18, None, 0.55, 0.88), ("E6", 0.5, 1.22, None, 0.62, 0.90),
        # Bar 15 (Bm7 -> Em)
        ("F#6", 1.0, 1.24, "E6", 0.64, 0.92), ("E6", 0.5, 1.14, None, 0.45, 0.84), ("D6", 0.5, 1.10, None, 0.35, 0.82),
        ("B5", 0.5, 1.10, None, 0.35, 0.82), ("D6", 0.5, 1.12, None, 0.40, 0.84), ("E6", 1.0, 1.22, None, 0.60, 0.92),
        # Bar 16 (C -> D) — Climactic heroic cry!
        ("G6", 1.0, 1.24, "F#6", 0.64, 0.92), ("E6", 0.5, 1.14, None, 0.45, 0.84), ("C6", 0.5, 1.10, None, 0.35, 0.82),
        ("D6", 0.5, 1.12, None, 0.40, 0.84), ("F#6", 0.5, 1.18, None, 0.52, 0.86), ("A6", 1.0, 1.24, "G6", 0.55, 0.92),
        # Bar 17 (Am7 -> B7) — Descending heroic flourish into the 8-bit cadence!
        ("G6", 0.5, 1.16, None, 0.45, 0.84), ("F#6", 0.5, 1.14, None, 0.40, 0.82), ("E6", 0.5, 1.12, None, 0.35, 0.82), ("C6", 0.5, 1.10, None, 0.30, 0.80),
        ("B5", 0.5, 1.12, None, 0.35, 0.82), ("D#6", 0.5, 1.16, None, 0.45, 0.84), ("F#6", 0.5, 1.20, None, 0.52, 0.86), ("D#6", 0.5, 1.14, None, 0.40, 0.82),
    ]
    p1_stage3_harm: list[tuple] = [
        ("B4", 0.5, 0.86), ("G5", 0.75, 0.90), ("F#5", 0.25, 0.80), ("E5", 0.5, 0.82), ("D#5", 0.5, 0.80), ("E5", 0.5, 0.82), ("F#5", 0.5, 0.84), ("G5", 0.5, 0.88),
        ("G5", 1.0, 0.90), ("G5", 0.5, 0.82), ("E5", 0.5, 0.80), ("C5", 0.5, 0.80), ("E5", 0.5, 0.82), ("G5", 0.5, 0.88), ("G5", 0.5, 0.84),
        ("A5", 0.75, 0.92), ("A5", 0.25, 0.82), ("G5", 0.5, 0.82), ("F#5", 0.5, 0.80), ("D5", 0.5, 0.80), ("F#5", 0.5, 0.82), ("A5", 0.5, 0.88), ("B5", 0.5, 0.92),
        ("D6", 1.0, 0.94), ("B5", 0.5, 0.86), ("A5", 0.5, 0.84), ("G5", 0.5, 0.84), ("B5", 0.5, 0.86), ("B5", 1.0, 0.92),
        ("E6", 1.0, 0.94), ("C6", 0.5, 0.86), ("G5", 0.5, 0.82), ("A5", 0.5, 0.84), ("D6", 0.5, 0.90), ("F#6", 1.0, 0.94),
        ("E6", 0.5, 0.88), ("D6", 0.5, 0.86), ("C6", 0.5, 0.84), ("A5", 0.5, 0.82), ("F#5", 0.5, 0.84), ("B5", 0.5, 0.88), ("D#6", 0.5, 0.92), ("B5", 0.5, 0.88),
    ]
    _render_nasal_lead(m, 48.0, _triad_transpose_events(p1_stage3_lead, 0, max_oct_midi=79), expected_beats=24.0, duty_start=0.14, duty_end=0.24, vib_cents=17.0)
    _render_nasal_lead(m, 48.0, _triad_transpose_events(p1_stage3_harm, 0, max_oct_midi=76), expected_beats=24.0, duty_start=0.25, duty_end=0.35, vib_cents=13.0, pan=0.28, bus="harmony", gain_scale=0.78)

    # -------------------------------------------------------------------------
    # TRANSITION 1 -> 2 (Bar 18, Beats 72-76): Crisp 8-Bit Chiptune Cadence!
    # -------------------------------------------------------------------------
    p1_cadence_hi: list[tuple] = [
        ("E5", 0.25, 1.10, 0.65), ("G5", 0.25, 1.08, 0.65), ("B5", 0.25, 1.14, 0.65), ("G5", 0.25, 1.04, 0.65),
        ("F#5", 0.25, 1.10, 0.65), ("A5", 0.25, 1.14, 0.65), ("D5", 0.25, 1.04, 0.65), ("F#5", 0.25, 1.06, 0.65),
        ("E5", 0.25, 1.10, 0.65), ("G5", 0.25, 1.12, 0.65), ("C5", 0.25, 1.04, 0.65), ("E5", 0.25, 1.06, 0.65),
        ("D#5", 0.25, 1.12, 0.65), ("F#5", 0.25, 1.14, 0.65), ("B4", 0.50, 1.16, 0.82),
    ]
    p1_cadence_lo: list[tuple] = [
        ("B4", 0.25, 0.90, 0.65), ("E5", 0.25, 0.88, 0.65), ("G5", 0.25, 0.92, 0.65), ("E5", 0.25, 0.86, 0.65),
        ("D5", 0.25, 0.90, 0.65), ("F#5", 0.25, 0.92, 0.65), ("A4", 0.25, 0.86, 0.65), ("D5", 0.25, 0.88, 0.65),
        ("C5", 0.25, 0.90, 0.65), ("E5", 0.25, 0.92, 0.65), ("G4", 0.25, 0.86, 0.65), ("C5", 0.25, 0.88, 0.65),
        ("B4", 0.25, 0.92, 0.65), ("D#5", 0.25, 0.94, 0.65), ("F#4", 0.50, 0.96, 0.82),
    ]
    _render_thin_square_line(m, 72.0, p1_cadence_hi, expected_beats=4.0, pan=-0.16, duty=0.25, gain_scale=1.18, bus="lead")
    _render_thin_square_line(m, 72.0, p1_cadence_lo, expected_beats=4.0, pan=0.22, duty=0.50, gain_scale=0.95, bus="harmony")
    # Bar 19 (Beats 76-80): Solo funk bass takes spotlight while crisp pulse pickup cues Passage 2!
    _render_nasal_lead(
        m,
        78.5,
        [("B4", 0.25, 1.02, None, 0.0, 0.72), ("C#5", 0.25, 1.06, None, 0.0, 0.72), ("D#5", 0.50, 1.12, None, 0.0, 0.80), ("E5", 0.50, 1.18, "D#5", 0.25, 0.88)],
        expected_beats=1.5,
        duty_start=0.16,
        duty_end=0.26,
        vib_cents=16.0,
    )

    # -------------------------------------------------------------------------
    # PASSAGE 2A (Bars 20-34, Beats 80-140): Glamorous Disco-Funk Anthem (C#m / EMaj)
    # -------------------------------------------------------------------------
    p2a_lead_1: list[tuple] = [
        # Bar 20 (Amaj7) — Dazzling spotlight burst!
        ("E6", 0.75, 1.16, "D#6", 0.25, 0.88), ("F#6", 0.25, 1.06, None, 0.0, 0.78), ("G#6", 0.50, 1.14, None, 0.25, 0.84),
        ("A6", 1.25, 1.22, "G#6", 0.45, 0.92), ("G#6", 0.25, 1.08, None, 0.0, 0.78), ("F#6", 0.50, 1.08, None, 0.0, 0.82), ("E6", 0.50, 1.06, None, 0.0, 0.82),
        # Bar 21 (B)
        ("F#6", 1.00, 1.16, "E6", 0.30, 0.90), ("D#6", 0.50, 1.06, None, 0.0, 0.82), ("B5", 0.50, 1.04, None, 0.0, 0.80),
        ("C#6", 0.50, 1.06, None, 0.0, 0.82), ("D#6", 0.50, 1.10, None, 0.0, 0.84), ("F#6", 1.00, 1.16, None, 0.30, 0.90),
        # Bar 22 (G#m7) — Syncopated glamorous strut!
        ("D#6", 0.50, 1.10, None, 0.0, 0.80), ("F#6", 0.50, 1.12, None, 0.0, 0.82), ("G#6", 0.75, 1.18, "F#6", 0.35, 0.88),
        ("B6", 0.75, 1.22, "A#6", 0.48, 0.90), ("G#6", 0.50, 1.10, None, 0.0, 0.82), ("F#6", 0.50, 1.08, None, 0.0, 0.82), ("D#6", 0.50, 1.06, None, 0.0, 0.80),
        # Bar 23 (C#m7)
        ("E6", 0.50, 1.12, None, 0.0, 0.82), ("G#6", 0.50, 1.16, None, 0.25, 0.84), ("F#6", 0.50, 1.10, None, 0.0, 0.82),
        ("E6", 0.50, 1.08, None, 0.0, 0.80), ("C#6", 1.00, 1.12, "B5", 0.0, 0.88), ("E6", 0.50, 1.08, None, 0.0, 0.82), ("F#6", 0.50, 1.10, None, 0.0, 0.84),
        # Bar 24 (F#m7) — Emotional soaring climb!
        ("A6", 0.75, 1.20, "G#6", 0.42, 0.90), ("G#6", 0.25, 1.08, None, 0.0, 0.78), ("F#6", 0.50, 1.10, None, 0.0, 0.82),
        ("C#6", 0.50, 1.06, None, 0.0, 0.80), ("E6", 0.50, 1.08, None, 0.0, 0.82), ("F#6", 0.50, 1.12, None, 0.0, 0.84),
        ("A6", 0.50, 1.18, None, 0.38, 0.86), ("G#6", 0.50, 1.12, None, 0.0, 0.82),
        # Bar 25 (B7)
        ("F#6", 1.00, 1.16, None, 0.30, 0.90), ("E6", 0.50, 1.08, None, 0.0, 0.82), ("D#6", 0.50, 1.06, None, 0.0, 0.80),
        ("B5", 0.50, 1.04, None, 0.0, 0.80), ("D#6", 0.50, 1.08, None, 0.0, 0.82), ("F#6", 0.50, 1.12, None, 0.0, 0.84), ("A6", 0.50, 1.18, None, 0.35, 0.88),
        # Bar 26 (Emaj7) — Radiant emotional arrival!
        ("G#6", 1.50, 1.22, "F#6", 0.45, 0.92), ("F#6", 0.50, 1.10, None, 0.0, 0.82), ("E6", 1.00, 1.14, None, 0.25, 0.88), ("B5", 1.00, 1.08, None, 0.0, 0.86),
        # Bar 27 (G#7) — Glamorous pickup into elevated chorus!
        ("D#6", 0.50, 1.10, None, 0.0, 0.82), ("F#6", 0.50, 1.14, None, 0.0, 0.84), ("G#6", 1.25, 1.20, "G6", 0.40, 0.90),
        ("F#6", 0.25, 1.08, None, 0.0, 0.78), ("D#6", 0.50, 1.08, None, 0.0, 0.82), ("C6", 0.50, 1.06, None, 0.0, 0.80), ("D#6", 0.50, 1.12, None, 0.0, 0.84),
    ]
    # Render Passage 2A in the rich, punchy, soulful midrange/upper-midrange (E5-C#6)!
    p2a_lead_1_mid = _triad_transpose_events(p2a_lead_1, -12, max_oct_midi=81)
    p2a_sax_shadow: list[NoteEvent] = [
        (ev[0], ev[1], ev[2] * 0.84, ev[3]) if ev[3] is not None else (ev[0], ev[1], ev[2] * 0.84)
        for ev in p2a_lead_1_mid
    ]
    _render_nasal_lead(m, 80.0, p2a_lead_1_mid, expected_beats=32.0, duty_start=0.16, duty_end=0.28, vib_cents=19.0)
    _render_melody(m, 80.0, p2a_sax_shadow, wave_mode="sax", vib_cents=22.0, pan=0.14, bus="harmony", gain_scale=0.62, gate=0.90)

    # Bars 28-34 (28 beats): Elevated second chorus phrase with full dual harmony!
    p2a_lead_2: list[tuple] = [
        # Bar 28 (Amaj7)
        ("E6", 0.50, 1.16, None, 0.35, 0.84), ("G#6", 0.50, 1.18, None, 0.40, 0.86), ("A6", 1.00, 1.22, "G#6", 0.55, 0.92),
        ("C#7", 0.75, 1.24, "B6", 0.45, 0.90), ("B6", 0.25, 1.10, None, 0.0, 0.78), ("A6", 0.50, 1.14, None, 0.35, 0.84), ("G#6", 0.50, 1.12, None, 0.0, 0.82),
        # Bar 29 (B)
        ("F#6", 0.75, 1.18, None, 0.40, 0.88), ("G#6", 0.25, 1.10, None, 0.0, 0.78), ("F#6", 0.50, 1.12, None, 0.0, 0.82),
        ("D#6", 0.50, 1.08, None, 0.0, 0.80), ("F#6", 0.50, 1.12, None, 0.0, 0.82), ("B6", 1.00, 1.22, "A6", 0.50, 0.90), ("A6", 0.50, 1.12, None, 0.0, 0.84),
        # Bar 30 (G#m7)
        ("G#6", 0.75, 1.20, "F#6", 0.48, 0.90), ("F#6", 0.25, 1.08, None, 0.0, 0.78), ("D#6", 0.50, 1.08, None, 0.0, 0.82),
        ("B5", 0.50, 1.06, None, 0.0, 0.80), ("D#6", 0.50, 1.10, None, 0.0, 0.82), ("F#6", 0.50, 1.14, None, 0.30, 0.84),
        ("G#6", 0.50, 1.18, None, 0.42, 0.86), ("B6", 0.50, 1.22, None, 0.50, 0.88),
        # Bar 31 (C#m7)
        ("G#6", 1.00, 1.20, None, 0.48, 0.90), ("F#6", 0.50, 1.10, None, 0.0, 0.82), ("E6", 0.50, 1.10, None, 0.0, 0.82),
        ("C#6", 0.50, 1.08, None, 0.0, 0.80), ("E6", 0.50, 1.10, None, 0.0, 0.82), ("G#6", 1.00, 1.18, None, 0.42, 0.90),
        # Bar 32 (F#m7)
        ("A6", 0.50, 1.18, None, 0.45, 0.84), ("B6", 0.50, 1.20, None, 0.48, 0.86), ("C#7", 1.00, 1.24, "B6", 0.50, 0.92),
        ("B6", 0.50, 1.14, None, 0.35, 0.84), ("A6", 0.50, 1.14, None, 0.35, 0.84), ("G#6", 0.50, 1.12, None, 0.0, 0.82), ("F#6", 0.50, 1.10, None, 0.0, 0.82),
        # Bar 33 (B7)
        ("A6", 1.00, 1.20, None, 0.48, 0.90), ("G#6", 0.50, 1.12, None, 0.0, 0.82), ("F#6", 0.50, 1.12, None, 0.0, 0.82),
        ("D#6", 0.50, 1.08, None, 0.0, 0.80), ("F#6", 0.50, 1.12, None, 0.0, 0.84), ("A6", 0.50, 1.16, None, 0.40, 0.86), ("B6", 0.50, 1.22, None, 0.48, 0.88),
        # Bar 34 (Emaj7) — Grand runway landing into Bar 35's glitchy 8-bit square fill!
        ("G#6", 1.25, 1.22, "F#6", 0.52, 0.92), ("F#6", 0.25, 1.10, None, 0.0, 0.78), ("E6", 0.50, 1.12, None, 0.30, 0.84),
        ("D#6", 0.50, 1.10, None, 0.0, 0.82), ("E6", 0.50, 1.14, None, 0.30, 0.84), ("G#6", 1.00, 1.20, None, 0.48, 0.88),
    ]
    p2a_harm_2: list[tuple] = [
        ("C#6", 0.50, 0.86), ("E6", 0.50, 0.88), ("E6", 1.00, 0.92), ("A6", 0.75, 0.94), ("G#6", 0.25, 0.84), ("E6", 0.50, 0.86), ("E6", 0.50, 0.84),
        ("D#6", 0.75, 0.88), ("E6", 0.25, 0.84), ("D#6", 0.50, 0.84), ("B5", 0.50, 0.82), ("D#6", 0.50, 0.84), ("F#6", 1.00, 0.92), ("F#6", 0.50, 0.86),
        ("D#6", 0.75, 0.90), ("D#6", 0.25, 0.82), ("B5", 0.50, 0.82), ("G#5", 0.50, 0.80), ("B5", 0.50, 0.82), ("D#6", 0.50, 0.86), ("D#6", 0.50, 0.88), ("F#6", 0.50, 0.92),
        ("E6", 1.00, 0.90), ("D#6", 0.50, 0.84), ("C#6", 0.50, 0.84), ("G#5", 0.50, 0.82), ("C#6", 0.50, 0.84), ("E6", 1.00, 0.90),
        ("F#6", 0.50, 0.88), ("G#6", 0.50, 0.90), ("A6", 1.00, 0.94), ("G#6", 0.50, 0.86), ("F#6", 0.50, 0.86), ("E6", 0.50, 0.84), ("C#6", 0.50, 0.84),
        ("F#6", 1.00, 0.90), ("E6", 0.50, 0.84), ("D#6", 0.50, 0.84), ("B5", 0.50, 0.82), ("D#6", 0.50, 0.84), ("F#6", 0.50, 0.88), ("F#6", 0.50, 0.90),
        ("E6", 1.25, 0.92), ("D#6", 0.25, 0.84), ("B5", 0.50, 0.84), ("B5", 0.50, 0.82), ("B5", 0.50, 0.84), ("E6", 1.00, 0.90),
    ]
    _render_nasal_lead(m, 112.0, _triad_transpose_events(p2a_lead_2, -12, max_oct_midi=81), expected_beats=28.0, duty_start=0.15, duty_end=0.26, vib_cents=20.0)
    _render_melody(m, 112.0, _triad_transpose_events(p2a_harm_2, -12), wave_mode="sax", vib_cents=20.0, pan=0.26, bus="harmony", gain_scale=0.72, gate=0.88)

    # -------------------------------------------------------------------------
    # PASSAGE 2B (Bars 36-46, Beats 144-188): High-Octane Syncopated Funk Groove
    # Cutting 12.5% 8-bit pulse-guitar riff + Dorian sparkle + call-and-response!
    # -------------------------------------------------------------------------
    p2b_lead: list[tuple] = [
        # Bar 36 (C#m7) — Tight, snappy syncopated funk-guitar riff!
        ("C#6", 0.25, 1.12, None, 0.0, 0.68), ("E6", 0.25, 1.08, None, 0.0, 0.68), ("G#6", 0.50, 1.18, "F#6", 0.25, 0.82),
        ("F#6", 0.25, 1.06, None, 0.0, 0.66), ("E6", 0.25, 1.06, None, 0.0, 0.68), ("C#6", 0.50, 1.10, None, 0.0, 0.74),
        ("B5", 0.25, 1.04, None, 0.0, 0.66), ("C#6", 0.25, 1.08, None, 0.0, 0.68), ("E6", 0.50, 1.14, None, 0.0, 0.80),
        (None, 0.50), ("G#5", 0.25, 1.04, None, 0.0, 0.68), ("B5", 0.25, 1.08, None, 0.0, 0.72),
        # Bar 37 (F#7 Dorian!) — Jazzy A#-natural funk bend!
        ("A#5", 0.50, 1.16, "A5", 0.25, 0.84), ("C#6", 0.25, 1.08, None, 0.0, 0.68), ("E6", 0.25, 1.12, None, 0.0, 0.70),
        ("F#6", 0.75, 1.20, "E6", 0.35, 0.88), ("E6", 0.25, 1.08, None, 0.0, 0.68), ("C#6", 0.50, 1.10, None, 0.0, 0.76),
        ("A#5", 0.50, 1.10, None, 0.0, 0.76), ("F#5", 0.50, 1.06, None, 0.0, 0.74), (None, 0.50),
        # Bar 38 (C#m7) — Bluesy G-natural passing lick!
        ("G#5", 0.25, 1.08, None, 0.0, 0.68), ("G5", 0.25, 1.04, None, 0.0, 0.66), ("F#5", 0.25, 1.06, None, 0.0, 0.68), ("E5", 0.25, 1.06, None, 0.0, 0.68),
        ("C#5", 0.50, 1.10, None, 0.0, 0.76), ("E5", 0.25, 1.06, None, 0.0, 0.68), ("G#5", 0.25, 1.10, None, 0.0, 0.70),
        ("B5", 0.50, 1.14, None, 0.0, 0.80), ("C#6", 0.50, 1.18, "B5", 0.30, 0.84), ("E6", 0.50, 1.16, None, 0.25, 0.80), ("G#6", 0.50, 1.20, None, 0.35, 0.84),
        # Bar 39 (F#7) — High soulful funk climax!
        ("A#6", 0.75, 1.22, "A6", 0.45, 0.90), ("G#6", 0.25, 1.10, None, 0.0, 0.72), ("F#6", 0.50, 1.12, None, 0.0, 0.80),
        ("E6", 0.50, 1.10, None, 0.0, 0.78), ("C#6", 0.25, 1.08, None, 0.0, 0.68), ("E6", 0.25, 1.10, None, 0.0, 0.70),
        ("F#6", 0.50, 1.16, None, 0.25, 0.82), ("E6", 0.50, 1.10, None, 0.0, 0.78), ("C#6", 0.50, 1.08, None, 0.0, 0.78),
        # Bar 40 (Amaj7) — Escalating strutting groove!
        ("E6", 0.50, 1.16, None, 0.30, 0.80), ("G#6", 0.25, 1.12, None, 0.0, 0.68), ("A6", 0.75, 1.22, "G#6", 0.45, 0.88),
        ("G#6", 0.50, 1.12, None, 0.0, 0.80), ("E6", 0.50, 1.10, None, 0.0, 0.78),
        ("C#6", 0.25, 1.08, None, 0.0, 0.68), ("E6", 0.25, 1.10, None, 0.0, 0.70), ("G#6", 0.50, 1.16, None, 0.30, 0.82), ("A6", 0.50, 1.18, None, 0.35, 0.84),
        # Bar 41 (B)
        ("B6", 0.75, 1.24, "A#6", 0.50, 0.90), ("A6", 0.25, 1.10, None, 0.0, 0.72), ("F#6", 0.50, 1.12, None, 0.0, 0.80),
        ("D#6", 0.50, 1.08, None, 0.0, 0.78), ("F#6", 0.50, 1.12, None, 0.0, 0.80), ("B6", 0.50, 1.20, None, 0.45, 0.84),
        ("A6", 0.50, 1.12, None, 0.0, 0.80), ("F#6", 0.50, 1.10, None, 0.0, 0.80),
        # Bar 42 (C#m7) — Rapid 16th-note funky turnaround riff!
        ("G#6", 0.25, 1.16, None, 0.30, 0.68), ("F#6", 0.25, 1.10, None, 0.0, 0.68), ("E6", 0.25, 1.10, None, 0.0, 0.68), ("C#6", 0.25, 1.08, None, 0.0, 0.68),
        ("E6", 0.50, 1.14, None, 0.0, 0.80), ("G#6", 0.50, 1.18, None, 0.35, 0.84),
        ("B6", 0.50, 1.22, "A#6", 0.45, 0.86), ("G#6", 0.50, 1.14, None, 0.0, 0.80), ("F#6", 0.50, 1.12, None, 0.0, 0.78), ("E6", 0.50, 1.10, None, 0.0, 0.78),
        # Bar 43 (F#7)
        ("F#6", 0.50, 1.16, None, 0.30, 0.82), ("A#6", 0.50, 1.20, None, 0.45, 0.84), ("C#7", 0.75, 1.24, "B6", 0.50, 0.90),
        ("A#6", 0.25, 1.12, None, 0.0, 0.72), ("F#6", 0.50, 1.12, None, 0.0, 0.80), ("E6", 0.50, 1.10, None, 0.0, 0.78),
        ("C#6", 0.50, 1.10, None, 0.0, 0.78), ("E6", 0.50, 1.14, None, 0.0, 0.82),
        # Bar 44 (Amaj7) — Peak funk showstopper surge!
        ("A6", 0.50, 1.20, None, 0.48, 0.84), ("G#6", 0.25, 1.12, None, 0.0, 0.70), ("E6", 0.25, 1.10, None, 0.0, 0.70),
        ("A6", 0.50, 1.20, None, 0.48, 0.84), ("C#7", 1.00, 1.24, "B6", 0.55, 0.92),
        ("B6", 0.50, 1.16, None, 0.35, 0.84), ("A6", 0.50, 1.16, None, 0.35, 0.84), ("G#6", 0.50, 1.14, None, 0.0, 0.82),
        # Bar 45 (B)
        ("F#6", 0.50, 1.18, None, 0.40, 0.84), ("G#6", 0.50, 1.18, None, 0.40, 0.84), ("B6", 1.00, 1.24, "A6", 0.55, 0.92),
        ("A6", 0.50, 1.14, None, 0.30, 0.82), ("G#6", 0.50, 1.14, None, 0.30, 0.82), ("F#6", 0.50, 1.12, None, 0.0, 0.82), ("D#6", 0.50, 1.10, None, 0.0, 0.80),
        # Bar 46 (F#m7) — Blazing ascent straight into Bar 47's syncopated full-ensemble hits!
        ("F#6", 0.50, 1.18, None, 0.40, 0.84), ("G#6", 0.25, 1.12, None, 0.0, 0.72), ("A6", 0.25, 1.16, None, 0.0, 0.72),
        ("B6", 0.50, 1.20, None, 0.45, 0.84), ("C#7", 0.50, 1.24, None, 0.52, 0.86),
        ("A6", 0.50, 1.18, None, 0.40, 0.84), ("F#6", 0.50, 1.14, None, 0.30, 0.82), ("A6", 0.50, 1.18, None, 0.40, 0.84), ("C#7", 0.50, 1.24, None, 0.55, 0.88),
    ]
    _render_nasal_lead(m, 144.0, _triad_transpose_events(p2b_lead, -12, max_oct_midi=81), expected_beats=44.0, duty_start=0.14, duty_end=0.22, vib_cents=18.0)

    # Crisp thin-square call-and-response answers inside Passage 2B's pockets!
    p2b_calls = [
        (147.0, [("C#5", 0.125, 0.96), ("E5", 0.125, 1.00), ("G#5", 0.25, 1.06)]),
        (151.5, [("F#5", 0.125, 0.96), ("A#5", 0.125, 1.02), ("C#6", 0.25, 1.08)]),
        (163.0, [("G#5", 0.25, 1.00), ("F#5", 0.25, 0.96), ("E5", 0.25, 1.00), ("G#5", 0.25, 1.06)]),
        (179.0, [("A5", 0.25, 1.04), ("G#5", 0.25, 1.00), ("F#5", 0.25, 1.02), ("E5", 0.25, 1.04)]),
    ]
    for start_b, seq in p2b_calls:
        _render_thin_square_line(m, start_b, seq, pan=0.30, alt_pan=True, duty=0.25, gain_scale=1.08, bus="harmony")

    # Bar 47 (Beats 188-192): Lead punches the 5 syncopated ensemble hits (G#7 -> G7)!
    p2b_hits_lead: list[tuple] = [
        ("G#5", 0.50, 1.24, None, 0.45, 0.72), (None, 0.25),
        ("F#5", 0.50, 1.18, None, 0.35, 0.70), (None, 0.25),
        ("D#5", 0.50, 1.22, None, 0.40, 0.72), (None, 0.25),
        ("D5", 0.50, 1.22, None, 0.40, 0.72), (None, 0.25),
        ("G5", 0.25, 1.24, None, 0.45, 0.68), (None, 0.75),
    ]
    _render_nasal_lead(m, 188.0, p2b_hits_lead, expected_beats=4.0, duty_start=0.14, duty_end=0.22, vib_cents=0.0)

    # -------------------------------------------------------------------------
    # PASSAGE 3 (Bars 48-59, Beats 192-240): Mischievous Staccato 8-Bit Dance
    # Razor-sharp staccato pulse lead + interlocking square counterpoint + loop!
    # -------------------------------------------------------------------------
    p3_lead_1: list[tuple] = [
        # Bar 48 (Cm) — Instant cheeky staccato 8-bit tip-toe motif + micro-rest!
        ("G6", 0.25, 1.10, None, 0.0, 0.56), ("Eb6", 0.25, 1.02, None, 0.0, 0.54), ("C6", 0.50, 1.08, None, 0.0, 0.60),
        ("G5", 0.25, 0.98, None, 0.0, 0.54), ("C6", 0.25, 1.04, None, 0.0, 0.56), ("Eb6", 0.50, 1.12, None, 0.0, 0.62),
        ("F#6", 0.25, 1.10, None, 0.0, 0.56), ("G6", 0.25, 1.14, None, 0.0, 0.58), (None, 0.50),
        ("Eb6", 0.25, 1.06, None, 0.0, 0.54), ("D6", 0.25, 1.04, None, 0.0, 0.54), ("C6", 0.50, 1.08, None, 0.0, 0.60),
        # Bar 49 (G7/B) — Playful chromatic bounce & wink!
        ("B5", 0.25, 1.06, None, 0.0, 0.56), ("D6", 0.25, 1.08, None, 0.0, 0.56), ("F6", 0.50, 1.14, None, 0.0, 0.62),
        ("E6", 0.25, 1.04, None, 0.0, 0.54), ("F6", 0.25, 1.08, None, 0.0, 0.56), ("G6", 0.50, 1.16, None, 0.0, 0.62),
        ("F6", 0.25, 1.06, None, 0.0, 0.54), ("D6", 0.25, 1.04, None, 0.0, 0.54), ("B5", 0.25, 1.02, None, 0.0, 0.54), ("C6", 0.25, 1.04, None, 0.0, 0.54),
        ("D6", 0.50, 1.10, None, 0.0, 0.60), ("G5", 0.50, 1.04, None, 0.0, 0.58),
        # Bar 50 (Ab) — Agile 16th-note staccato leaps!
        ("Ab5", 0.25, 1.06, None, 0.0, 0.56), ("C6", 0.25, 1.08, None, 0.0, 0.56), ("Eb6", 0.25, 1.12, None, 0.0, 0.56), ("G6", 0.25, 1.14, None, 0.0, 0.58),
        ("Ab6", 0.50, 1.18, None, 0.25, 0.62), ("G6", 0.25, 1.08, None, 0.0, 0.54), ("Eb6", 0.25, 1.06, None, 0.0, 0.54),
        ("C6", 0.25, 1.04, None, 0.0, 0.54), ("D6", 0.25, 1.06, None, 0.0, 0.54), ("Eb6", 0.25, 1.10, None, 0.0, 0.56), ("F6", 0.25, 1.12, None, 0.0, 0.56),
        ("Eb6", 0.50, 1.10, None, 0.0, 0.60), ("C6", 0.50, 1.06, None, 0.0, 0.58),
        # Bar 51 (G7) — Crisp rhythmic stop on beat 3.0 + cheeky chromatic giggle!
        ("B5", 0.25, 1.06, None, 0.0, 0.56), ("D6", 0.25, 1.08, None, 0.0, 0.56), ("F6", 0.25, 1.12, None, 0.0, 0.56), ("Ab6", 0.25, 1.16, None, 0.0, 0.58),
        ("G6", 0.50, 1.18, None, 0.25, 0.62), ("F6", 0.25, 1.08, None, 0.0, 0.54), ("D6", 0.25, 1.06, None, 0.0, 0.54),
        ("G6", 0.50, 1.20, None, 0.30, 0.58), (None, 0.50),
        ("B5", 0.25, 1.04, None, 0.0, 0.54), ("C6", 0.25, 1.06, None, 0.0, 0.54), ("C#6", 0.25, 1.10, None, 0.0, 0.54), ("D6", 0.25, 1.14, None, 0.0, 0.58),
    ]
    _render_nasal_lead(m, 192.0, _triad_transpose_events(p3_lead_1, -12, max_oct_midi=79), expected_beats=16.0, duty_start=0.15, duty_end=0.22, vib_cents=8.0)

    # Crisp square chirp answering Bar 48's micro-rest & Bar 51's stop!
    _render_thin_square_line(m, 194.5, [("C6", 0.125, 1.02), ("B5", 0.125, 0.96), ("G5", 0.25, 1.04)], pan=0.28, duty=0.25, gain_scale=1.10, bus="harmony")
    _render_thin_square_line(m, 206.5, [("D5", 0.125, 1.00), ("F5", 0.125, 1.04), ("B5", 0.25, 1.10)], pan=-0.28, duty=0.25, gain_scale=1.12, bus="harmony")

    # Bars 52-55 (Beats 208-224): Interlocking 3-Voice Chiptune Counterpoint!
    p3_lead_2: list[tuple] = [
        # Bar 52 (Cm) — Higher octave mischievous sparkle!
        ("Eb6", 0.25, 1.10, None, 0.0, 0.56), ("G6", 0.25, 1.14, None, 0.0, 0.56), ("C7", 0.50, 1.20, None, 0.25, 0.62),
        ("B6", 0.25, 1.08, None, 0.0, 0.54), ("C7", 0.25, 1.12, None, 0.0, 0.56), ("G6", 0.50, 1.14, None, 0.0, 0.60),
        ("F#6", 0.25, 1.08, None, 0.0, 0.54), ("G6", 0.25, 1.12, None, 0.0, 0.56), ("Eb6", 0.50, 1.10, None, 0.0, 0.60),
        ("C6", 0.25, 1.06, None, 0.0, 0.54), ("D6", 0.25, 1.08, None, 0.0, 0.54), ("Eb6", 0.50, 1.12, None, 0.0, 0.60),
        # Bar 53 (Bb)
        ("F6", 0.25, 1.12, None, 0.0, 0.56), ("D6", 0.25, 1.06, None, 0.0, 0.54), ("Bb5", 0.50, 1.10, None, 0.0, 0.60),
        ("D6", 0.25, 1.06, None, 0.0, 0.54), ("F6", 0.25, 1.10, None, 0.0, 0.56), ("Bb6", 0.50, 1.18, None, 0.25, 0.62),
        ("A6", 0.25, 1.10, None, 0.0, 0.54), ("Bb6", 0.25, 1.14, None, 0.0, 0.56), ("F6", 0.50, 1.12, None, 0.0, 0.60),
        ("D6", 0.25, 1.06, None, 0.0, 0.54), ("Eb6", 0.25, 1.08, None, 0.0, 0.56), ("F6", 0.50, 1.12, None, 0.0, 0.60),
        # Bar 54 (Ab)
        ("Ab6", 0.25, 1.16, None, 0.25, 0.56), ("G6", 0.25, 1.10, None, 0.0, 0.54), ("Eb6", 0.25, 1.08, None, 0.0, 0.54), ("C6", 0.25, 1.06, None, 0.0, 0.54),
        ("Eb6", 0.50, 1.12, None, 0.0, 0.60), ("Ab6", 0.50, 1.18, None, 0.25, 0.62),
        ("G6", 0.25, 1.12, None, 0.0, 0.54), ("F6", 0.25, 1.10, None, 0.0, 0.54), ("Eb6", 0.25, 1.08, None, 0.0, 0.54), ("D6", 0.25, 1.06, None, 0.0, 0.54),
        ("C6", 0.50, 1.10, None, 0.0, 0.60), ("Eb6", 0.50, 1.12, None, 0.0, 0.60),
        # Bar 55 (G7) — Rapid cheeky chromatic ascent!
        ("D6", 0.25, 1.08, None, 0.0, 0.54), ("Eb6", 0.25, 1.10, None, 0.0, 0.54), ("E6", 0.25, 1.12, None, 0.0, 0.54), ("F6", 0.25, 1.14, None, 0.0, 0.54),
        ("F#6", 0.25, 1.16, None, 0.0, 0.54), ("G6", 0.25, 1.18, None, 0.0, 0.56), ("Ab6", 0.25, 1.20, None, 0.0, 0.56), ("G6", 0.25, 1.14, None, 0.0, 0.54),
        ("F6", 0.25, 1.10, None, 0.0, 0.54), ("D6", 0.25, 1.08, None, 0.0, 0.54), ("B5", 0.25, 1.06, None, 0.0, 0.54), ("D6", 0.25, 1.08, None, 0.0, 0.54),
        ("G6", 0.50, 1.20, None, 0.25, 0.62), ("D6", 0.50, 1.10, None, 0.0, 0.60),
    ]
    p3_counter_2: list[tuple] = [
        # Contrary-motion staccato square counterpoint!
        ("C6", 0.25, 0.88, 0.54), ("Eb6", 0.25, 0.90, 0.54), ("G6", 0.50, 0.94, 0.60),
        ("F6", 0.25, 0.86, 0.54), ("G6", 0.25, 0.88, 0.54), ("Eb6", 0.50, 0.92, 0.60),
        ("D6", 0.25, 0.86, 0.54), ("Eb6", 0.25, 0.88, 0.54), ("C6", 0.50, 0.90, 0.60),
        ("G5", 0.25, 0.84, 0.54), ("B5", 0.25, 0.86, 0.54), ("C6", 0.50, 0.90, 0.60),
        ("D6", 0.25, 0.88, 0.54), ("Bb5", 0.25, 0.86, 0.54), ("F5", 0.50, 0.88, 0.60),
        ("Bb5", 0.25, 0.86, 0.54), ("D6", 0.25, 0.88, 0.54), ("F6", 0.50, 0.94, 0.60),
        ("Eb6", 0.25, 0.86, 0.54), ("F6", 0.25, 0.90, 0.54), ("D6", 0.50, 0.90, 0.60),
        ("Bb5", 0.25, 0.84, 0.54), ("C6", 0.25, 0.86, 0.54), ("D6", 0.50, 0.90, 0.60),
        ("Eb6", 0.25, 0.92, 0.54), ("Eb6", 0.25, 0.88, 0.54), ("C6", 0.25, 0.86, 0.54), ("Ab5", 0.25, 0.84, 0.54),
        ("C6", 0.50, 0.90, 0.60), ("Eb6", 0.50, 0.94, 0.60),
        ("Eb6", 0.25, 0.88, 0.54), ("D6", 0.25, 0.86, 0.54), ("C6", 0.25, 0.86, 0.54), ("B5", 0.25, 0.84, 0.54),
        ("Ab5", 0.50, 0.88, 0.60), ("C6", 0.50, 0.90, 0.60),
        ("B5", 0.25, 0.86, 0.54), ("C6", 0.25, 0.88, 0.54), ("C#6", 0.25, 0.90, 0.54), ("D6", 0.25, 0.92, 0.54),
        ("Eb6", 0.25, 0.92, 0.54), ("D6", 0.25, 0.92, 0.54), ("F6", 0.25, 0.94, 0.54), ("D6", 0.25, 0.90, 0.54),
        ("D6", 0.25, 0.88, 0.54), ("B5", 0.25, 0.86, 0.54), ("G5", 0.25, 0.84, 0.54), ("B5", 0.25, 0.86, 0.54),
        ("D6", 0.50, 0.94, 0.60), ("B5", 0.50, 0.88, 0.60),
    ]
    _render_nasal_lead(m, 208.0, _triad_transpose_events(p3_lead_2, -12, max_oct_midi=79), expected_beats=16.0, duty_start=0.15, duty_end=0.22, vib_cents=10.0)
    _render_thin_square_line(m, 208.0, _triad_transpose_events(p3_counter_2, -12), expected_beats=16.0, pan=0.26, duty=0.50, gain_scale=1.02, bus="harmony")

    # Bars 56-59 (Beats 224-240): Thematic Foreshadowing -> Seamless Accelerando Loop Bridge!
    p3_bridge_lead: list[tuple] = [
        # Bar 56 (Fm -> Cm/Eb) — Sneakily weaves Passage 1's C->G->F->Eb motif in staccato!
        ("F6", 0.25, 1.12, None, 0.0, 0.58), ("Ab6", 0.25, 1.16, None, 0.0, 0.58), ("C7", 0.50, 1.22, None, 0.30, 0.64),
        ("Ab6", 0.25, 1.10, None, 0.0, 0.56), ("F6", 0.25, 1.08, None, 0.0, 0.56), ("C6", 0.50, 1.10, None, 0.0, 0.62),
        ("C6", 0.25, 1.10, None, 0.0, 0.58), ("G6", 0.50, 1.18, "F6", 0.30, 0.70), ("F6", 0.25, 1.08, None, 0.0, 0.58),
        ("Eb6", 0.50, 1.12, None, 0.0, 0.66), ("D6", 0.50, 1.10, None, 0.0, 0.66),
        # Bar 57 (Ab -> Ddim7/G)
        ("Eb6", 0.25, 1.12, None, 0.0, 0.58), ("Ab6", 0.50, 1.18, None, 0.30, 0.68), ("G6", 0.25, 1.10, None, 0.0, 0.58),
        ("Eb6", 0.50, 1.12, None, 0.0, 0.64), ("C6", 0.50, 1.08, None, 0.0, 0.62),
        ("D6", 0.25, 1.10, None, 0.0, 0.58), ("F6", 0.25, 1.12, None, 0.0, 0.58), ("Ab6", 0.50, 1.18, None, 0.30, 0.68),
        ("G6", 0.50, 1.16, None, 0.25, 0.72), ("F6", 0.50, 1.12, None, 0.0, 0.72),
        # Bar 58 (Ab -> Bb, 126->131 BPM) — Staccato morphs into Passage 1's heroic sustain!
        ("Ab5", 0.50, 1.12, None, 0.25, 0.80), ("C6", 0.50, 1.14, None, 0.30, 0.82), ("Eb6", 1.00, 1.20, "D6", 0.42, 0.88),
        ("Bb5", 0.50, 1.14, None, 0.30, 0.82), ("D6", 0.50, 1.16, None, 0.35, 0.84), ("F6", 1.00, 1.22, "Eb6", 0.48, 0.90),
        # Bar 59 (G7, 131->136 BPM) — Electrifying heroic turnaround directly into Bar 0 (C5->G5)!
        ("G6", 1.00, 1.24, "F6", 0.52, 0.90), ("F6", 0.50, 1.14, None, 0.30, 0.82), ("D6", 0.50, 1.12, None, 0.25, 0.82),
        ("B5", 0.50, 1.12, None, 0.25, 0.82), ("D6", 0.50, 1.14, None, 0.30, 0.84), ("F6", 0.50, 1.18, None, 0.40, 0.86), ("G6", 0.50, 1.22, None, 0.48, 0.88),
    ]
    # Keep Bars 56-59 in the rich midrange so Bar 59 lands seamlessly on Bar 0's C5!
    p3_bridge_shaped = _triad_transpose_events(p3_bridge_lead, -12, max_oct_midi=79)
    _render_nasal_lead(m, 224.0, p3_bridge_shaped, expected_beats=16.0, duty_start=0.14, duty_end=0.24, vib_cents=16.0)

    # Crisp circular retro echo (tight & dry so staccato passages stay razor-sharp!)
    m.apply_ping_pong_echo("lead", delay_beats=0.50, feedback=0.16, wet=0.14, taps=2, lpf_hz=5600.0)
    m.apply_ping_pong_echo("arp", delay_beats=0.50, feedback=0.14, wet=0.12, taps=2, lpf_hz=5800.0)

    return m.master_stereo(
        bus_gains={
            "lead": 1.08,
            "harmony": 0.96,
            "arp": 0.74,
            "pad": 1.02,
            "bass": 1.18,
            "drums": 1.12,
        },
        target_rms_db=-12.8,
        peak_ceiling=0.87,
    )


ALL_BGM: tuple[BgmTrackDef, ...] = (
    BgmTrackDef(
        id="bgm_battle",
        file_stem="BgmBattle",
        title="Heroes on Patrol",
        subtitle="Main Battle & City Patrol Theme",
        bpm=136.0,
        bars=40,
        key="D Major / B Minor",
        where_used="Infinite Waves, Story Stages (Act 1 Street Legends), and Menu Overlays",
        description=(
            "Upbeat comic-book superhero chiptune with a bold brassy pulse fanfare, "
            "bouncing NES octave triangle bass, shimmering 16th-note arps, a rooftop-chase "
            "B-section, and a shimmering bell breather before the triumphant finale."
        ),
        sections=(
            BgmSection("Assemble the Squad", 0, 8, "Heroic Main Theme"),
            BgmSection("Full Team Combo", 8, 16, "Dual-Lead Harmony"),
            BgmSection("Rooftop Chase", 16, 24, "Comic-Book Stakes"),
            BgmSection("Ultimate Charge!", 24, 32, "Bell Breather & Lift"),
            BgmSection("Pixel Legends Finale", 32, 40, "Full Ensemble Reprise"),
        ),
        build=build_bgm_battle,
    ),
    BgmTrackDef(
        id="bgm_dash",
        file_stem="BgmDash",
        title="Pixel Dash!",
        subtitle="High-Speed Arcade Sprint Theme (Gourmet Race Inspired)",
        bpm=176.0,
        bars=48,
        key="G Minor / Bb Major",
        where_used="Fast-Paced Wave Farming, 2x/3x Speed Battles, and Playful Action Stages",
        description=(
            "Breathless, joyful 176 BPM arcade dash inspired by Kirby's Gourmet Race — "
            "bouncy oom-pah offbeat brass stabs, sparkling woody marimba sparkles, cheeky "
            "chromatic pickups, and a radiant Bb-Major superstar chorus!"
        ),
        sections=(
            BgmSection("Turbo Dash!", 0, 8, "Bouncy G-Minor Sprint"),
            BgmSection("Sidekick Sprint", 8, 16, "Harmonized Bounce & Lift"),
            BgmSection("Superstar Chorus!", 16, 24, "Radiant Bb-Major Joy"),
            BgmSection("Speedster Scramble!", 24, 32, "Comic Chromatic Chase"),
            BgmSection("Hyper Lap!", 32, 40, "Chime-Doubled Sprint"),
            BgmSection("Photo Finish!", 40, 48, "Full-Throttle Reprise"),
        ),
        build=build_bgm_dash,
    ),
    BgmTrackDef(
        id="bgm_boss",
        file_stem="BgmBoss",
        title="Cosmic Showdown",
        subtitle="Boss Waves & Celestial Boss Rush Theme",
        bpm=154.0,
        bars=48,
        key="E Minor / C Minor",
        where_used="Every 10th Wave Boss, Story Chapter Bosses, and Celestial Boss Rush",
        description=(
            "High-stakes cosmic superhero boss battle with relentless galloping bass, "
            "Phrygian villain power chords, a soaring defiant superhero chorus, a cosmic "
            "C-minor Celestial breakdown, and a blistering Overdrive duel solo."
        ),
        sections=(
            BgmSection("Villain Arrival", 0, 8, "Intro · Driving Boss Riff"),
            BgmSection("Clash of Titans", 8, 16, "Intro · Saw Counter-Harmony"),
            BgmSection("Heroic Stand", 16, 24, "Loop Start · Defiant Chorus"),
            BgmSection("Celestial Judgment", 24, 32, "Cosmic C-Minor Breakdown"),
            BgmSection("Overdrive Phase", 32, 40, "16th-Note Boss Solo"),
            BgmSection("Final Strike", 40, 48, "Maximum-Intensity Reprise"),
        ),
        build=build_bgm_boss,
        loop_start_bar=16,
    ),
    BgmTrackDef(
        id="bgm_overdrive",
        file_stem="BgmOverdrive",
        title="Omega Overdrive",
        subtitle="Ultra-Intense Final Boss & Apocalypse Theme",
        bpm=172.0,
        bars=48,
        key="D Minor / Eb Minor",
        where_used="Final Chapter Bosses, High Celestial Rush Bosses, and World Boss Climax",
        description=(
            "Maximum-adrenaline 172 BPM arcade-metal chiptune — roaring overdriven power chords, "
            "relentless 16th-note double-kick drums, ferocious Phrygian riffs, a brutal Eb-minor "
            "breakdown, and a blistering neo-classical 16th-note shred solo."
        ),
        sections=(
            BgmSection("Omega Threat", 0, 8, "Thrash Chug & Phrygian Riff"),
            BgmSection("Limit Break", 8, 16, "Dual-Lead Power Metal"),
            BgmSection("No Surrender!", 16, 24, "Soaring Desperation Chorus"),
            BgmSection("Reality Shatter", 24, 32, "Brutal Eb-Minor Breakdown"),
            BgmSection("Infinity Overdrive", 32, 40, "16th-Note Shred Solo"),
            BgmSection("Final Reckoning", 40, 48, "Maximum-Overload Reprise"),
        ),
        build=build_bgm_overdrive,
    ),
    BgmTrackDef(
        id="bgm_web",
        file_stem="BgmWeb",
        title="Web-Slinger Waltz",
        subtitle="Quirky Trickster Theme (Spider Dance Inspired)",
        bpm=120.0,
        bars=36,
        key="F Minor / Ab Major",
        where_used="Street Trickster Stages, Spider/Symbiote Chapters, and Playful Villain Ambushes",
        description=(
            "Mischievous, theatrical 120 BPM chiptune groove inspired by Undertale's Spider Dance — "
            "skittering 16th-note harpsichord legs, quirky staccato clavinet leads, offbeat handclaps, "
            "hollow woodblocks, sneaky chromatic bass walks, and a cheeky harpsichord solo."
        ),
        sections=(
            BgmSection("Sneaky Skitter", 0, 8, "Chromatic Trickster Groove"),
            BgmSection("Silk Trap Groove", 8, 16, "Harmonized Call & Response"),
            BgmSection("Web-Swing Showtime!", 16, 24, "Theatrical Dance Chorus"),
            BgmSection("Eight-Legged Solo", 24, 28, "Virtuoso Harpsichord Break"),
            BgmSection("Tangled Finale!", 28, 36, "Full Mischievous Reprise"),
        ),
        build=build_bgm_web,
    ),
    BgmTrackDef(
        id="bgm_justice",
        file_stem="BgmJustice",
        title="Spear of Valor",
        subtitle="Heroic Warrior Anthem (Spear of Justice Inspired)",
        bpm=136.0,
        bars=40,
        key="C Minor / Ab Major",
        where_used="Heroic Boss Standoffs, Act 1 Street Justice Finale, and Champion Duels",
        description=(
            "Bold, noble 136 BPM warrior anthem inspired by Undertale's Spear of Justice — "
            "commanding SNES trumpet fanfares, relentless military snare gallops, rapid 16th-note "
            "baroque harpsichord cascades, and a soaring defiant heroic chorus."
        ),
        sections=(
            BgmSection("Stand Your Ground!", 0, 8, "Bold Trumpet Fanfare"),
            BgmSection("Unbreakable Shield", 8, 16, "Dual-Trumpet Harmony"),
            BgmSection("Rally the Legends!", 16, 24, "Soaring Warrior Chorus"),
            BgmSection("Baroque Duel", 24, 32, "Descending Cascade & Roll"),
            BgmSection("Justice Prevails!", 32, 40, "Full-Glory Fanfare Reprise"),
        ),
        build=build_bgm_justice,
    ),
    BgmTrackDef(
        id="bgm_glamour",
        file_stem="BgmGlamour",
        title="Starlight Showtime",
        subtitle="Neon Disco-Funk Showstopper (Death by Glamour Inspired)",
        bpm=148.0,
        bars=48,
        key="B Minor / D Major",
        where_used="Cosmic Gala Battles, Stylish Boss Showdowns, and Star-Hero Spotlight Fights",
        description=(
            "Fabulous 148 BPM neon-disco-funk showstopper inspired by Undertale's Death by Glamour — "
            "four-on-the-floor disco kick, crisp handclaps, sparkling open hats, juicy slap-funk octave "
            "bass, dazzling brass stabs, and a showstopping expressive 16-bit saxophone solo."
        ),
        sections=(
            BgmSection("Lights, Camera, Action!", 0, 8, "Four-on-the-Floor Disco Hook"),
            BgmSection("Center Stage", 8, 16, "Neon-Glam Dual Lead"),
            BgmSection("Neon Spotlight!", 16, 24, "Dazzling Disco Chorus"),
            BgmSection("Fabulous Sax Solo!", 24, 32, "Expressive 16-Bit Saxophone"),
            BgmSection("Disco Hyperdrive!", 32, 40, "Glittering Synth Build"),
            BgmSection("Grand Encore!", 40, 48, "Showstopper Reprise"),
        ),
        build=build_bgm_glamour,
    ),
    BgmTrackDef(
        id="bgm_medley",
        file_stem="BgmMedley",
        title="Justice by Glamour",
        subtitle="3-Part Undertale-Inspired Superhero Fusion Medley",
        bpm=140.0,
        bars=44,
        key="C Minor / Eb Major",
        where_used="Signature Main Boss / Story Climax / All-Star Superhero Showdowns",
        description=(
            "One cohesive 140 BPM superhero fusion anthem blending all three requested moments: "
            "a bold Spear of Justice–style martial trumpet & harpsichord opening (0:00–0:27), "
            "a soaring Death by Glamour 1:00–1:50 style disco-funk chorus & expressive sax solo (0:27–0:55), "
            "a cheeky 7-second Spider Dance 0:19–0:26 style skittering harpsichord break (0:55–1:02), "
            "and a euphoric Glamour × Justice brass finale (1:02–1:15)."
        ),
        sections=(
            BgmSection("Justice Fanfare", 0, 8, "Spear of Justice · Martial Opening"),
            BgmSection("Unbreakable Charge", 8, 16, "Dual-Trumpet Escalation"),
            BgmSection("Glamour Spotlight!", 16, 24, "Death by Glamour · Soaring Chorus"),
            BgmSection("Fabulous Sax Solo!", 24, 32, "Death by Glamour · 16-Bit Sax"),
            BgmSection("Spider Trickster Break", 32, 36, "Spider Dance · 7s Skitter Drop"),
            BgmSection("Starlight Justice Finale", 36, 44, "Glamour × Justice Climax"),
        ),
        build=build_bgm_medley,
    ),
    BgmTrackDef(
        id="bgm_paradox",
        file_stem="BgmParadox",
        title="Prism Paradox",
        subtitle="Eccentric Retro RPG Boss Funk (8-Bit × 16-Bit Hybrid)",
        bpm=148.0,
        bars=48,
        key="F# Minor / A Major",
        where_used="Signature Eccentric Boss Battles, Rival Showdowns, and High-Energy RPG Encounters",
        description=(
            "Intensely melodic 148 BPM retro RPG boss battle blending strong 8-bit synthesis, "
            "early 16-bit game soundfonts, electronic funk, and theatrical boss drama — "
            "bright nasal metallic pulse lead with octave-doubled peaks, rapid thin square-wave "
            "arpeggios and chromatic call-and-response, hyper-melodic buzzy triangle-funk bass, "
            "retro brass & clav stabs, and dry crunchy drums with short noise-channel percussion."
        ),
        sections=(
            BgmSection("Opening Gambit", 0, 8, "Infectious Hook & Funk Groove"),
            BgmSection("Triumphant Showdown", 8, 16, "Heroic Melody & Octave Peaks"),
            BgmSection("Theatrical Funk", 16, 24, "Dorian Funk & Co-Lead Bass"),
            BgmSection("Mischievous Gambit", 24, 32, "Chromatic Runs & Call-Response"),
            BgmSection("Prism Reprise", 32, 40, "Harmonized Main Theme"),
            BgmSection("Grand Paradox Finale", 40, 48, "Peak Climax & Seamless Loop"),
        ),
        build=build_bgm_paradox,
    ),
    BgmTrackDef(
        id="bgm_triad",
        file_stem="BgmTriad",
        title="Triad of Legends",
        subtitle="Continuous 3-Passage Retro RPG Medley (8-Bit Forward Hybrid)",
        bpm=136.0,
        bars=60,
        key="Cm → Dm → Em → C#m / E Maj → Cm",
        where_used="Signature Continuous Retro RPG Boss Medley & Story Climax",
        description=(
            "Continuous 60-bar (~104s) retro RPG medley uniting three distinct musical passages "
            "with seamless harmonic, rhythmic, and tempo bridges (136 → 146 → 126 → 136 BPM) "
            "and a consistent 8-bit-forward palette of bright pulse-wave leads, crunchy square-wave "
            "synthesizers, expressive digital basslines, and dry crunchy electronic percussion."
        ),
        sections=(
            BgmSection("Passage I · Stage I (Cm)", 0, 6, "Urgent Heroic Charge · 136 BPM"),
            BgmSection("Passage I · Stage II (Dm)", 6, 12, "Upward Modulation & Dual Lead"),
            BgmSection("Passage I · Stage III (Em)", 12, 18, "Octave Climax & Peak Drive"),
            BgmSection("Bridge I → II", 18, 20, "8-Bit Cadence & Funk Bass Pickup"),
            BgmSection("Passage II-A · Anthem", 20, 35, "Glamorous Disco-Funk · 146 BPM"),
            BgmSection("Bridge II-A → II-B", 35, 36, "Glitchy 8-Bit Square Arp Fill"),
            BgmSection("Passage II-B · Groove", 36, 47, "High-Octane Dorian Funk Riff"),
            BgmSection("Bridge II → III", 47, 48, "Syncopated Ensemble Hits · G#7→G7"),
            BgmSection("Passage III · Trickster", 48, 56, "Staccato 8-Bit Dance · 126 BPM"),
            BgmSection("Loop Bridge III → I", 56, 60, "Foreshadowing & Seamless Accelerando"),
        ),
        build=build_bgm_triad,
        tempo_points=TRIAD_TEMPO_POINTS,
    ),
)
