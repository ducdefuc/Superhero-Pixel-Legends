"""Complete 8-bit / Retro Chiptune SFX catalog for Superhero Pixel Legends.

Every sound is designed in the crisp NES / Game Boy / SFXR arcade aesthetic and
packed into 5 padded OGG Audio Atlases so the entire game's ~145 SFX take only
5 Roblox audio uploads while keeping individual WAV files available to preview.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Callable

import numpy as np

from synth import (
    SR,
    arp,
    bitcrush,
    chord,
    env_ad,
    env_adsr,
    env_exp,
    fft_filter,
    freq_piecewise,
    freq_sweep,
    lfsr_noise,
    master,
    mix,
    note,
    pulse,
    retro_echo,
    retro_punch,
    saw,
    sine,
    triangle,
)


@dataclass(frozen=True)
class SfxDef:
    id: str
    atlas: str
    volume: float
    cooldown: float
    jitter: float
    description: str
    build: Callable[[], np.ndarray]


# =============================================================================
# ATLAS 1: SfxUi — UI, Menus, Navigation, Drag & Drop, Admin (15 cues)
# =============================================================================


def _ui_click() -> np.ndarray:
    a = pulse(0.032, freq_sweep(0.032, note("C6"), note("G6"), "exp", frame_hz=120), duty=0.25, amp=0.8) * env_exp(0.032, 0.001, 0.011)
    b = lfsr_noise(0.014, 16000, short_mode=False, amp=0.22) * env_exp(0.014, 0.001, 0.004)
    return master(mix(a, b), target_peak=0.72)


def _ui_hover() -> np.ndarray:
    a = pulse(0.022, freq_sweep(0.022, note("G6"), note("B6"), "exp"), duty=0.125, amp=0.7) * env_exp(0.022, 0.001, 0.007)
    return master(a, target_peak=0.58)


def _ui_tab() -> np.ndarray:
    a = arp(["E5", "B5"], 0.028, duty=0.25, amp=0.8, note_decay=1.6)
    return master(a, target_peak=0.72)


def _ui_modal_open() -> np.ndarray:
    sweep = pulse(0.09, freq_sweep(0.09, note("C5"), note("C6"), "exp", frame_hz=90), duty=0.25, amp=0.65) * env_ad(0.09, 0.003, 1.4)
    chime = arp(["E5", "G5", "C6"], 0.032, duty=0.125, amp=0.65, note_decay=1.5)
    return master(mix(sweep, (chime, 0.02)), target_peak=0.74)


def _ui_modal_close() -> np.ndarray:
    sweep = pulse(0.085, freq_sweep(0.085, note("G5"), note("C5"), "exp", frame_hz=90), duty=0.5, amp=0.7) * env_ad(0.085, 0.002, 1.6)
    sub = triangle(0.07, freq_sweep(0.07, note("G4"), note("C4"), "exp"), amp=0.4) * env_exp(0.07, 0.002, 0.025)
    return master(mix(sweep, sub), target_peak=0.7)


def _ui_toggle_on() -> np.ndarray:
    return master(arp(["C5", "G5", "C6"], 0.03, duty=0.25, amp=0.8, note_decay=1.4), target_peak=0.75)


def _ui_toggle_off() -> np.ndarray:
    return master(arp(["G5", "C5"], 0.035, duty=0.5, amp=0.75, note_decay=1.5), target_peak=0.72)


def _ui_speed() -> np.ndarray:
    a = pulse(0.075, freq_sweep(0.075, note("D5"), note("D6"), "quad_in", frame_hz=100), duty=0.25, amp=0.85) * env_ad(0.075, 0.002, 1.3)
    tick = lfsr_noise(0.025, 14000, short_mode=True, amp=0.28) * env_exp(0.025, 0.001, 0.008)
    return master(mix(a, tick), target_peak=0.78)


def _ui_pause() -> np.ndarray:
    # Classic retro pause double-chime (E6-C6-E6-C6)
    return master(arp(["E6", "C6", "E6", "C6"], 0.055, duty=0.25, amp=0.8, note_decay=1.3), target_peak=0.76)


def _ui_resume() -> np.ndarray:
    return master(arp(["C5", "E5", "G5", "C6"], 0.038, duty=0.25, amp=0.82, note_decay=1.3), target_peak=0.78)


def _ui_error() -> np.ndarray:
    a = pulse(0.075, note("B2"), duty=0.5, amp=0.85) * env_ad(0.075, 0.002, 1.2)
    b = pulse(0.11, note("A2"), duty=0.5, amp=0.85) * env_ad(0.11, 0.002, 1.4)
    grit = lfsr_noise(0.14, 2400, short_mode=True, amp=0.24) * env_ad(0.14, 0.002, 1.5)
    return master(mix(a, (b, 0.075), grit), target_peak=0.78)


def _ui_filter() -> np.ndarray:
    a = pulse(0.036, freq_sweep(0.036, note("A5"), note("E6"), "exp", frame_hz=120), duty=0.125, amp=0.75) * env_exp(0.036, 0.001, 0.012)
    return master(a, target_peak=0.68)


def _ui_drag_lift() -> np.ndarray:
    a = pulse(0.06, freq_sweep(0.06, note("G4"), note("G5"), "quad_out"), duty=0.25, amp=0.75) * env_ad(0.06, 0.002, 1.5)
    b = triangle(0.05, freq_sweep(0.05, note("G3"), note("G4"), "exp"), amp=0.5) * env_exp(0.05, 0.002, 0.018)
    return master(mix(a, b), target_peak=0.74)


def _ui_drag_drop() -> np.ndarray:
    thump = retro_punch(0.06, 260, 70, noise_amt=0.32, noise_rate=9000)
    ping = arp(["G5", "C6"], 0.035, duty=0.25, amp=0.75, note_decay=1.5)
    return master(mix(thump, (ping, 0.015)), target_peak=0.8)


def _ui_arm_sell() -> np.ndarray:
    # Cautionary double-chirp ("SURE?")
    return master(arp(["F5", "D5", "F5"], 0.042, duty=0.25, amp=0.8, note_decay=1.4), target_peak=0.76)


# =============================================================================
# ATLAS 2: SfxProgress — Scrolls, Level-Up, Bond, Gear Forge, Emblems (22 cues)
# =============================================================================


def _prog_scroll_use() -> np.ndarray:
    spark = arp(["C5", "E5", "G5", "B5", "E6"], 0.032, duty=0.125, amp=0.75, note_decay=1.4)
    rise = triangle(0.18, freq_sweep(0.18, note("C4"), note("C5"), "exp"), amp=0.5) * env_ad(0.18, 0.005, 1.4)
    return master(retro_echo(mix(spark, rise), 50, 0.25, 2), target_peak=0.8)


def _prog_level_up() -> np.ndarray:
    lead = arp(["C5", "E5", "G5", "C6", "E6", "G6"], 0.055, duty=0.25, amp=0.85, note_decay=1.0, vibrato_hz=7.0, vibrato_depth=0.012, last_hold=0.28)
    bass = arp(["C3", "G3", "C4", "E4", "G4", "C5"], 0.055, wave_type="triangle", amp=0.65, note_decay=0.9, last_hold=0.28)
    shimmer = chord(["C6", "E6", "G6"], 0.26, duty=0.125, amp=0.4, arp_hz=32.0, mode="arp") * env_ad(0.26, 0.005, 1.5)
    return master(retro_echo(mix(lead, bass, (shimmer, 0.275)), 65, 0.3, 2), target_peak=0.86)


def _prog_bond_select() -> np.ndarray:
    lead = arp(["F5", "A5", "C6", "F6"], 0.045, duty=0.5, amp=0.78, note_decay=1.2, last_hold=0.16)
    warm = triangle(0.26, freq_sweep(0.26, note("F4"), note("C5"), "exp"), amp=0.45) * env_ad(0.26, 0.01, 1.5)
    return master(retro_echo(mix(lead, warm), 55, 0.28, 2), target_peak=0.8)


def _prog_bond_level_up() -> np.ndarray:
    lead = arp(["F5", "A5", "C6", "E6", "F6", "A6"], 0.06, duty=0.5, amp=0.82, note_decay=1.0, vibrato_hz=6.5, vibrato_depth=0.014, last_hold=0.30)
    harm = arp(["C5", "F5", "A5", "C6", "C6", "F6"], 0.06, duty=0.25, amp=0.52, note_decay=1.1, last_hold=0.30)
    bass = triangle(0.62, freq_piecewise(0.62, [(0.0, note("F3")), (0.5, note("C4")), (1.0, note("F4"))]), amp=0.55) * env_adsr(0.62, 0.01, 0.1, 0.65, 0.22)
    return master(retro_echo(mix(lead, harm, bass), 70, 0.32, 2), target_peak=0.85)


def _prog_equip() -> np.ndarray:
    clink = lfsr_noise(0.045, 7200, short_mode=True, amp=0.52) * env_exp(0.045, 0.001, 0.015)
    body = retro_punch(0.055, 320, 120, noise_amt=0.25, noise_rate=11000)
    confirm = arp(["E5", "B5"], 0.04, duty=0.25, amp=0.75, note_decay=1.4)
    return master(mix(clink, body, (confirm, 0.025)), target_peak=0.8)


def _prog_unequip() -> np.ndarray:
    click = lfsr_noise(0.03, 5200, short_mode=True, amp=0.35) * env_exp(0.03, 0.001, 0.01)
    down = arp(["G5", "D5"], 0.04, duty=0.5, amp=0.72, note_decay=1.5)
    return master(mix(click, (down, 0.012)), target_peak=0.74)


def _prog_gems_clink() -> np.ndarray:
    # Classic bright 8-bit coin/gem pickup ("B5 -> E6")
    a = pulse(0.055, note("B5"), duty=0.25, amp=0.85) * env_ad(0.055, 0.001, 0.9)
    b = pulse(0.20, note("E6"), duty=0.25, amp=0.88) * env_exp(0.20, 0.001, 0.068)
    spark = pulse(0.14, note("E7"), duty=0.125, amp=0.25) * env_exp(0.14, 0.001, 0.045)
    return master(mix(a, (b, 0.052), (spark, 0.052)), target_peak=0.82)


def _prog_power_up() -> np.ndarray:
    anvil = lfsr_noise(0.11, freq_sweep(0.11, 9500, 4200, "exp"), short_mode=True, amp=0.65) * env_exp(0.11, 0.001, 0.035)
    ring = pulse(0.16, note("A5"), duty=0.125, amp=0.55) * env_exp(0.16, 0.001, 0.05)
    thump = retro_punch(0.08, 280, 70, noise_amt=0.4, noise_rate=9000)
    up = arp(["C5", "G5", "C6", "E6"], 0.042, duty=0.25, amp=0.8, note_decay=1.2, last_hold=0.16)
    return master(mix(anvil, ring, thump, (up, 0.06)), target_peak=0.86)


def _prog_limit_break() -> np.ndarray:
    hit1 = mix(
        lfsr_noise(0.08, 8800, short_mode=True, amp=0.6) * env_exp(0.08, 0.001, 0.025),
        retro_punch(0.08, 300, 65, noise_amt=0.45),
    )
    hit2 = mix(
        lfsr_noise(0.16, freq_sweep(0.16, 11000, 3200, "exp"), short_mode=True, amp=0.72) * env_exp(0.16, 0.001, 0.055),
        retro_punch(0.14, 380, 52, noise_amt=0.65, noise_rate=7000),
    )
    surge = arp(["D5", "F#5", "A5", "D6", "F#6", "A6"], 0.048, duty=0.25, amp=0.85, note_decay=1.0, last_hold=0.26)
    shimmer = chord(["D6", "A6", "D7"], 0.26, duty=0.125, amp=0.42, arp_hz=36.0, mode="arp") * env_ad(0.26, 0.004, 1.4)
    return master(retro_echo(mix(hit1, (hit2, 0.10), (surge, 0.12), (shimmer, 0.34)), 60, 0.3, 2), target_peak=0.88)


def _prog_craft() -> np.ndarray:
    clank1 = lfsr_noise(0.055, 8400, short_mode=True, amp=0.58) * env_exp(0.055, 0.001, 0.018)
    clank2 = lfsr_noise(0.075, 10200, short_mode=True, amp=0.68) * env_exp(0.075, 0.001, 0.025)
    t1 = pulse(0.05, note("E5"), duty=0.125, amp=0.45) * env_exp(0.05, 0.001, 0.018)
    t2 = pulse(0.07, note("A5"), duty=0.125, amp=0.5) * env_exp(0.07, 0.001, 0.022)
    fanfare = arp(["G5", "B5", "D6", "G6"], 0.048, duty=0.25, amp=0.85, note_decay=1.1, last_hold=0.2)
    return master(retro_echo(mix(clank1, t1, (clank2, 0.085), (t2, 0.085), (fanfare, 0.16)), 55, 0.25, 2), target_peak=0.86)


def _prog_reforge_tick() -> np.ndarray:
    a = pulse(0.028, freq_sweep(0.028, note("C6"), note("F6"), "exp", frame_hz=120), duty=0.25, amp=0.8) * env_exp(0.028, 0.001, 0.01)
    m = lfsr_noise(0.018, 12000, short_mode=True, amp=0.35) * env_exp(0.018, 0.001, 0.006)
    return master(mix(a, m), target_peak=0.72)


def _prog_reforge_land() -> np.ndarray:
    ch = chord(["C5", "E5", "G5", "C6"], 0.24, duty=0.25, amp=0.82, mode="layered") * env_exp(0.24, 0.002, 0.08)
    spark = arp(["G5", "C6", "E6", "G6"], 0.032, duty=0.125, amp=0.65, note_decay=1.4)
    anvil = lfsr_noise(0.06, 9800, short_mode=True, amp=0.42) * env_exp(0.06, 0.001, 0.02)
    return master(mix(ch, spark, anvil), target_peak=0.84)


def _prog_reforge_keep() -> np.ndarray:
    return master(arp(["E5", "G5", "C6"], 0.04, duty=0.25, amp=0.8, note_decay=1.3, last_hold=0.12), target_peak=0.78)


def _prog_auto_best() -> np.ndarray:
    return master(arp(["C5", "E5", "G5", "C6"], 0.036, duty=0.25, amp=0.84, note_decay=1.3, last_hold=0.14), target_peak=0.8)


def _emblem_roll_tick() -> np.ndarray:
    a = pulse(0.032, freq_sweep(0.032, note("D6"), note("A6"), "exp"), duty=0.125, amp=0.75) * env_exp(0.032, 0.001, 0.011)
    return master(a, target_peak=0.68)


def _emblem_hit_common() -> np.ndarray:
    stamp = retro_punch(0.06, 260, 80, noise_amt=0.35)
    ping = arp(["E5", "B5"], 0.042, duty=0.25, amp=0.8, note_decay=1.3, last_hold=0.12)
    return master(mix(stamp, (ping, 0.015)), target_peak=0.8)


def _emblem_hit_legendary() -> np.ndarray:
    boom = retro_punch(0.16, 300, 48, noise_amt=0.6, noise_rate=7500)
    fanfare = arp(["G5", "B5", "D6", "G6", "B6"], 0.048, duty=0.25, amp=0.88, note_decay=1.0, last_hold=0.28)
    shimmer = chord(["G5", "B5", "D6", "G6"], 0.34, duty=0.125, amp=0.45, arp_hz=32.0, mode="arp") * env_ad(0.34, 0.005, 1.5)
    return master(retro_echo(mix(boom, fanfare, (shimmer, 0.14)), 62, 0.34, 3), target_peak=0.88)


def _emblem_hit_mythic() -> np.ndarray:
    sting = saw(0.12, freq_sweep(0.12, note("A4"), note("A5"), "quad_in", frame_hz=90), amp=0.65) * env_ad(0.12, 0.003, 1.2)
    blast = mix(
        retro_punch(0.24, 360, 42, noise_amt=0.85, noise_rate=6500),
        lfsr_noise(0.28, freq_sweep(0.28, 13000, 2200, "exp"), short_mode=True, amp=0.55) * env_exp(0.28, 0.002, 0.09),
    )
    lead = arp(["A5", "C#6", "E6", "A6", "C#7"], 0.048, duty=0.25, amp=0.9, note_decay=0.9, vibrato_hz=8.0, vibrato_depth=0.015, last_hold=0.34)
    bass = triangle(0.55, freq_piecewise(0.55, [(0.0, note("A2")), (0.4, note("E3")), (1.0, note("A3"))]), amp=0.65) * env_ad(0.55, 0.004, 1.4)
    return master(retro_echo(mix(sting, (blast, 0.06), (lead, 0.08), (bass, 0.08)), 65, 0.36, 3), target_peak=0.9)


def _emblem_secret_implode() -> np.ndarray:
    # 0.34s void suction vortex + glitch crackle
    dur = 0.34
    suck = pulse(dur, freq_sweep(dur, note("E6"), note("E3"), "quad_in", frame_hz=75, vibrato_hz=22, vibrato_depth=0.05), duty=0.125, amp=0.72) * np.linspace(0.25, 1.0, int(dur * SR))
    sub = triangle(dur, freq_sweep(dur, 180, 45, "exp"), amp=0.65) * np.linspace(0.2, 1.0, int(dur * SR))
    glitch = lfsr_noise(dur, freq_sweep(dur, 2500, 14000, "quad_in"), short_mode=True, amp=0.5) * np.linspace(0.15, 0.9, int(dur * SR))
    return master(bitcrush(mix(suck, sub, glitch), bits=6, rate_div=2), target_peak=0.86)


def _emblem_secret_detonate() -> np.ndarray:
    # Massive void rift detonation + dark cosmic chord
    boom = mix(
        retro_punch(0.36, 260, 32, noise_amt=0.95, noise_rate=4800),
        lfsr_noise(0.50, freq_sweep(0.50, 9000, 900, "exp"), short_mode=False, amp=0.75) * env_exp(0.50, 0.002, 0.16),
        lfsr_noise(0.32, freq_sweep(0.32, 14000, 1800, "exp"), short_mode=True, amp=0.5) * env_exp(0.32, 0.002, 0.10),
    )
    # Dark majestic minor-9th cosmic chord (D-F-A-E-A)
    ch = chord(["D4", "F4", "A4", "E5", "A5"], 0.65, duty=0.25, amp=0.78, arp_hz=28.0, mode="arp") * env_adsr(0.65, 0.01, 0.12, 0.6, 0.30)
    high = arp(["D6", "A6", "F6", "E7", "D7"], 0.055, duty=0.125, amp=0.68, note_decay=1.1, vibrato_hz=7.5, vibrato_depth=0.02, last_hold=0.35)
    return master(retro_echo(mix(boom, (ch, 0.05), (high, 0.12)), 75, 0.38, 3), target_peak=0.92)


def _emblem_skip() -> np.ndarray:
    a = pulse(0.065, freq_sweep(0.065, note("D5"), note("G4"), "exp"), duty=0.5, amp=0.65) * env_ad(0.065, 0.002, 1.6)
    return master(a, target_peak=0.66)


def _prog_banner_slam() -> np.ndarray:
    whoosh = lfsr_noise(0.11, freq_sweep(0.11, 14000, 2600, "exp"), short_mode=False, amp=0.55) * env_ad(0.11, 0.005, 1.5)
    slam = retro_punch(0.10, 260, 58, noise_amt=0.45, noise_rate=6500)
    return master(mix(whoosh, (slam, 0.035)), target_peak=0.82)


# =============================================================================
# ATLAS 3: SfxReveal — Summon Portal & Pet Bio-Hatchery Reveals (26 cues)
# =============================================================================


def _summon_open() -> np.ndarray:
    swirl = pulse(0.24, freq_sweep(0.24, note("C4"), note("C6"), "exp", vibrato_hz=14, vibrato_depth=0.03), duty=0.125, amp=0.68) * env_adsr(0.24, 0.02, 0.06, 0.65, 0.1)
    chime = arp(["C5", "G5", "B5", "E6"], 0.04, duty=0.25, amp=0.72, note_decay=1.3, last_hold=0.16)
    air = lfsr_noise(0.18, freq_sweep(0.18, 4000, 14000, "exp"), short_mode=False, amp=0.28) * env_ad(0.18, 0.02, 1.5)
    return master(retro_echo(mix(swirl, (chime, 0.04), air), 58, 0.32, 2), target_peak=0.82)


def _summon_charge_rare() -> np.ndarray:
    dur = 0.32
    f = freq_sweep(dur, note("C4"), note("C5"), "quad_in", frame_hz=70, vibrato_hz=16, vibrato_depth=0.025)
    body = pulse(dur, f, duty=0.25, amp=0.7) * env_adsr(dur, 0.04, 0.02, 0.85, 0.04)
    suck = lfsr_noise(dur, freq_sweep(dur, 2500, 10000, "quad_in"), short_mode=False, amp=0.32) * np.linspace(0.2, 0.9, int(dur * SR))
    return master(mix(body, suck), target_peak=0.78)


def _summon_charge_epic() -> np.ndarray:
    dur = 0.30
    f = freq_sweep(dur, note("G4"), note("G5"), "quad_in", frame_hz=80, vibrato_hz=20, vibrato_depth=0.03)
    body = pulse(dur, f, duty=0.25, amp=0.78) * np.linspace(0.4, 1.0, int(dur * SR))
    harm = saw(dur, f * 1.5, amp=0.38) * np.linspace(0.3, 1.0, int(dur * SR))
    zap = lfsr_noise(dur, freq_sweep(dur, 4000, 14000, "quad_in"), short_mode=True, amp=0.4) * np.linspace(0.2, 0.95, int(dur * SR))
    return master(mix(body, harm, zap), target_peak=0.84)


def _summon_charge_big() -> np.ndarray:
    dur = 0.44
    f = freq_sweep(dur, note("C5"), note("G6"), "quad_in", frame_hz=90, vibrato_hz=24, vibrato_depth=0.04)
    lead = pulse(dur, f, duty=0.125, amp=0.82) * np.linspace(0.4, 1.0, int(dur * SR))
    sub = triangle(dur, freq_sweep(dur, 90, 260, "quad_in"), amp=0.65) * np.linspace(0.4, 1.0, int(dur * SR))
    crackle = lfsr_noise(dur, freq_sweep(dur, 5000, 18000, "quad_in"), short_mode=True, amp=0.5) * np.linspace(0.25, 1.0, int(dur * SR))
    return master(mix(lead, sub, crackle), target_peak=0.88)


def _summon_incoming_alert() -> np.ndarray:
    # Dramatic retro comic warning siren-sting when silhouette & INCOMING!! pop
    siren = arp(["A5", "E6", "A5", "E6"], 0.06, duty=0.25, amp=0.85, note_decay=0.8)
    slam = retro_punch(0.14, 320, 48, noise_amt=0.65, noise_rate=8000)
    return master(retro_echo(mix(slam, siren), 55, 0.28, 2), target_peak=0.88)


def _summon_burst_normal() -> np.ndarray:
    pop = retro_punch(0.12, 340, 62, noise_amt=0.55, noise_rate=9500)
    ch = arp(["C5", "E5", "G5", "C6"], 0.042, duty=0.25, amp=0.84, note_decay=1.1, last_hold=0.22)
    return master(retro_echo(mix(pop, (ch, 0.02)), 55, 0.28, 2), target_peak=0.84)


def _summon_burst_legendary() -> np.ndarray:
    boom = mix(
        retro_punch(0.22, 360, 45, noise_amt=0.8, noise_rate=7500),
        lfsr_noise(0.26, freq_sweep(0.26, 12000, 2500, "exp"), short_mode=False, amp=0.55) * env_exp(0.26, 0.002, 0.09),
    )
    fanfare = arp(["G4", "B4", "D5", "G5", "B5", "D6", "G6"], 0.048, duty=0.25, amp=0.9, note_decay=0.95, vibrato_hz=7, vibrato_depth=0.015, last_hold=0.35)
    bass = triangle(0.65, freq_piecewise(0.65, [(0.0, note("G2")), (0.45, note("D3")), (1.0, note("G3"))]), amp=0.65) * env_ad(0.65, 0.005, 1.3)
    return master(retro_echo(mix(boom, (fanfare, 0.03), (bass, 0.03)), 65, 0.34, 3), target_peak=0.9)


def _summon_burst_mythic() -> np.ndarray:
    boom = mix(
        retro_punch(0.28, 400, 40, noise_amt=0.9, noise_rate=7000),
        lfsr_noise(0.32, freq_sweep(0.32, 15000, 2000, "exp"), short_mode=True, amp=0.6) * env_exp(0.32, 0.002, 0.10),
    )
    lead = arp(["C5", "E5", "G5", "B5", "C6", "E6", "G6", "C7"], 0.045, duty=0.25, amp=0.9, note_decay=0.9, vibrato_hz=8, vibrato_depth=0.016, last_hold=0.38)
    shimmer = chord(["C6", "E6", "G6", "B6"], 0.40, duty=0.125, amp=0.5, arp_hz=36.0, mode="arp") * env_ad(0.40, 0.01, 1.3)
    bass = triangle(0.72, freq_piecewise(0.72, [(0.0, note("C3")), (0.5, note("G3")), (1.0, note("C4"))]), amp=0.7) * env_ad(0.72, 0.005, 1.3)
    return master(retro_echo(mix(boom, (lead, 0.04), (bass, 0.04), (shimmer, 0.28)), 68, 0.36, 3), target_peak=0.92)


def _summon_burst_secret() -> np.ndarray:
    # Glitch shatter + dark-majestic cosmic chord
    boom = mix(
        retro_punch(0.34, 300, 34, noise_amt=0.95, noise_rate=5200),
        bitcrush(lfsr_noise(0.36, freq_sweep(0.36, 14000, 1400, "exp"), short_mode=True, amp=0.65) * env_exp(0.36, 0.001, 0.12), bits=5, rate_div=3),
    )
    lead = arp(["E5", "G5", "B5", "D#6", "E6", "B6", "E7"], 0.052, duty=0.125, amp=0.88, note_decay=0.9, vibrato_hz=8.5, vibrato_depth=0.022, last_hold=0.40)
    pad = chord(["E4", "G4", "B4", "F#5"], 0.72, duty=0.25, amp=0.6, arp_hz=26.0, mode="arp") * env_adsr(0.72, 0.02, 0.15, 0.6, 0.32)
    return master(retro_echo(mix(boom, (lead, 0.05), (pad, 0.06)), 74, 0.38, 3), target_peak=0.92)


def _summon_burst_divine() -> np.ndarray:
    # Radiant galaxy shimmer cascade + heavenly 8-bit major-9th chord
    nova = mix(
        retro_punch(0.32, 420, 36, noise_amt=0.85, noise_rate=8500),
        lfsr_noise(0.45, freq_sweep(0.45, 16000, 3500, "exp"), short_mode=False, amp=0.48) * env_exp(0.45, 0.003, 0.15),
    )
    cascade = arp(["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6", "G6", "C7"], 0.042, duty=0.125, amp=0.85, note_decay=0.95, vibrato_hz=7.0, vibrato_depth=0.015, last_hold=0.45)
    choir = chord(["C5", "G5", "D6", "E6", "C7"], 0.85, duty=0.5, amp=0.62, mode="layered") * env_adsr(0.85, 0.04, 0.15, 0.7, 0.40)
    shimmer = chord(["G6", "C7", "D7", "E7"], 0.55, duty=0.125, amp=0.42, arp_hz=40.0, mode="arp") * env_ad(0.55, 0.02, 1.3)
    return master(retro_echo(mix(nova, (cascade, 0.03), (choir, 0.06), (shimmer, 0.32)), 78, 0.40, 3), target_peak=0.93)


def _reveal_star_pop() -> np.ndarray:
    a = pulse(0.085, freq_sweep(0.085, note("G6"), note("C7"), "exp", frame_hz=120), duty=0.125, amp=0.85) * env_exp(0.085, 0.001, 0.03)
    b = sine(0.09, note("C7"), amp=0.35) * env_exp(0.09, 0.001, 0.035)
    return master(mix(a, b), target_peak=0.8)


def _reveal_outcome_new() -> np.ndarray:
    return master(retro_echo(arp(["C5", "E5", "G5", "C6", "E6"], 0.044, duty=0.25, amp=0.85, note_decay=1.1, last_hold=0.18), 55, 0.26, 2), target_peak=0.84)


def _reveal_outcome_grade() -> np.ndarray:
    return master(arp(["D5", "F#5", "A5", "D6"], 0.045, duty=0.25, amp=0.84, note_decay=1.1, last_hold=0.16), target_peak=0.82)


def _reveal_pity_stamp() -> np.ndarray:
    slam = retro_punch(0.12, 280, 52, noise_amt=0.6, noise_rate=8500)
    shine = arp(["A5", "C#6", "E6", "A6"], 0.04, duty=0.125, amp=0.82, note_decay=1.1, last_hold=0.18)
    return master(mix(slam, (shine, 0.03)), target_peak=0.86)


def _reveal_summary_pop() -> np.ndarray:
    a = pulse(0.045, freq_sweep(0.045, note("E5"), note("E6"), "quad_out"), duty=0.25, amp=0.82) * env_exp(0.045, 0.001, 0.016)
    return master(a, target_peak=0.76)


def _reveal_collect() -> np.ndarray:
    return master(retro_echo(arp(["G5", "B5", "D6", "G6"], 0.045, duty=0.25, amp=0.84, note_decay=1.1, last_hold=0.20), 58, 0.28, 2), target_peak=0.84)


def _hatch_incubator_unlock() -> np.ndarray:
    latch = mix(
        lfsr_noise(0.04, 10000, short_mode=True, amp=0.6) * env_exp(0.04, 0.001, 0.012),
        pulse(0.045, freq_sweep(0.045, note("C5"), note("G5"), "exp"), duty=0.25, amp=0.7) * env_exp(0.045, 0.001, 0.015),
    )
    hiss = fft_filter(lfsr_noise(0.24, freq_sweep(0.24, 16000, 7500, "exp"), short_mode=False, amp=0.62) * env_ad(0.24, 0.015, 1.5), low_hz=1600)
    lift = pulse(0.16, freq_sweep(0.16, note("E4"), note("E5"), "quad_out"), duty=0.5, amp=0.45) * env_ad(0.16, 0.01, 1.4)
    return master(mix(latch, (hiss, 0.035), (lift, 0.05)), target_peak=0.84)


def _hatch_egg_hop() -> np.ndarray:
    boing = pulse(0.11, freq_piecewise(0.11, [(0.0, note("C4")), (0.45, note("E5")), (1.0, note("G5"))]), duty=0.5, amp=0.78) * env_ad(0.11, 0.003, 1.5)
    thump = triangle(0.065, freq_sweep(0.065, 220, 75, "exp"), amp=0.7) * env_exp(0.065, 0.001, 0.022)
    return master(mix(thump, (boing, 0.012)), target_peak=0.8)


def _hatch_coil_zap() -> np.ndarray:
    # Jagged electric bio-coil mutation arc
    dur = 0.18
    f = freq_sweep(dur, 1800, 420, "exp", frame_hz=90, vibrato_hz=45, vibrato_depth=0.22)
    arc = pulse(dur, f, duty=0.125, amp=0.72) * env_exp(dur, 0.001, 0.065)
    crackle = lfsr_noise(dur, freq_sweep(dur, 15000, 3800, "exp"), short_mode=True, amp=0.78) * env_exp(dur, 0.001, 0.06)
    return master(mix(arc, crackle), target_peak=0.86)


def _hatch_crack_rumble() -> np.ndarray:
    dur = 0.28
    rumble = lfsr_noise(dur, freq_sweep(dur, 1800, 4200, "quad_in"), short_mode=False, amp=0.65) * np.linspace(0.35, 1.0, int(dur * SR))
    sub = triangle(dur, freq_sweep(dur, 75, 150, "quad_in", vibrato_hz=28, vibrato_depth=0.06), amp=0.72) * np.linspace(0.4, 1.0, int(dur * SR))
    c1 = lfsr_noise(0.025, 12000, short_mode=True, amp=0.7) * env_exp(0.025, 0.001, 0.008)
    c2 = lfsr_noise(0.03, 14000, short_mode=True, amp=0.82) * env_exp(0.03, 0.001, 0.01)
    return master(mix(rumble, sub, (c1, 0.07), (c2, 0.17)), target_peak=0.86)


def _hatch_pop_normal() -> np.ndarray:
    pop = mix(
        pulse(0.07, freq_sweep(0.07, 180, 1100, "quad_out"), duty=0.5, amp=0.85) * env_exp(0.07, 0.001, 0.022),
        lfsr_noise(0.08, 11000, short_mode=False, amp=0.55) * env_exp(0.08, 0.001, 0.024),
    )
    jingle = arp(["C5", "E5", "G5", "C6", "E6"], 0.042, duty=0.25, amp=0.84, note_decay=1.1, last_hold=0.22)
    return master(retro_echo(mix(pop, (jingle, 0.04)), 55, 0.26, 2), target_peak=0.86)


def _hatch_pop_big() -> np.ndarray:
    pop = mix(
        retro_punch(0.18, 380, 50, noise_amt=0.85, noise_rate=8500),
        pulse(0.10, freq_sweep(0.10, 220, 1500, "quad_out"), duty=0.25, amp=0.75) * env_exp(0.10, 0.001, 0.035),
    )
    fanfare = arp(["F5", "A5", "C6", "F6", "A6", "C7"], 0.045, duty=0.25, amp=0.9, note_decay=0.95, vibrato_hz=7.5, vibrato_depth=0.015, last_hold=0.32)
    bass = triangle(0.58, freq_piecewise(0.58, [(0.0, note("F3")), (0.5, note("C4")), (1.0, note("F4"))]), amp=0.65) * env_ad(0.58, 0.005, 1.3)
    return master(retro_echo(mix(pop, (fanfare, 0.04), (bass, 0.04)), 65, 0.34, 3), target_peak=0.9)


def _hatch_pop_divine() -> np.ndarray:
    pop = retro_punch(0.22, 420, 46, noise_amt=0.8, noise_rate=9500)
    wings = fft_filter(lfsr_noise(0.42, freq_sweep(0.42, 4500, 16000, "exp"), short_mode=False, amp=0.5) * env_ad(0.42, 0.03, 1.5), low_hz=1200)
    harp = arp(["G5", "A5", "B5", "D6", "E6", "G6", "B6", "D7", "G7"], 0.042, duty=0.125, amp=0.84, note_decay=0.95, last_hold=0.40)
    pad = chord(["G4", "D5", "B5", "F#6"], 0.80, duty=0.5, amp=0.6, mode="layered") * env_adsr(0.80, 0.04, 0.15, 0.68, 0.36)
    return master(retro_echo(mix(pop, wings, (harp, 0.03), (pad, 0.05)), 75, 0.38, 3), target_peak=0.92)


def _hatch_grade_slam() -> np.ndarray:
    slam = retro_punch(0.11, 260, 56, noise_amt=0.62, noise_rate=7200)
    ping = pulse(0.09, note("G5"), duty=0.25, amp=0.65) * env_exp(0.09, 0.001, 0.03)
    return master(mix(slam, (ping, 0.015)), target_peak=0.85)


def _hatch_s_grade() -> np.ndarray:
    # Golden jackpot starburst fanfare!
    lead = arp(["C6", "E6", "G6", "C7", "E7", "G7"], 0.04, duty=0.125, amp=0.9, note_decay=0.9, last_hold=0.26)
    spark = chord(["C6", "E6", "G6", "C7"], 0.38, duty=0.25, amp=0.58, arp_hz=38.0, mode="arp") * env_ad(0.38, 0.005, 1.3)
    return master(retro_echo(mix(lead, (spark, 0.08)), 58, 0.35, 3), target_peak=0.88)


def _hatch_egg_poke() -> np.ndarray:
    boing = pulse(0.10, freq_piecewise(0.10, [(0.0, note("E5")), (0.35, note("C6")), (0.7, note("G5")), (1.0, note("E6"))]), duty=0.5, amp=0.82) * env_ad(0.10, 0.002, 1.5)
    return master(boing, target_peak=0.78)


# =============================================================================
# ATLAS 4: SfxCombat — Battle Flow, Drops, 16 Basic Attacks, Impacts & Status (46 cues)
# =============================================================================


def _battle_wave_start() -> np.ndarray:
    horn = arp(["G4", "C5", "E5", "G5"], 0.046, duty=0.25, amp=0.84, note_decay=1.1, last_hold=0.18)
    drum = retro_punch(0.09, 220, 55, noise_amt=0.5, noise_rate=6500)
    return master(mix(drum, horn), target_peak=0.84)


def _battle_wave_clear() -> np.ndarray:
    # Crisp joyful 8-bit wave clear chime (direct match to user's video 0:18 / 0:48!)
    lead = arp(["C5", "E5", "G5", "C6"], 0.052, duty=0.25, amp=0.86, note_decay=1.0, last_hold=0.22)
    harm = arp(["G4", "C5", "E5", "G5"], 0.052, duty=0.5, amp=0.45, note_decay=1.1, last_hold=0.22)
    return master(retro_echo(mix(lead, harm), 58, 0.28, 2), target_peak=0.84)


def _battle_boss_cutin() -> np.ndarray:
    # Menacing retro boss klaxon alarm + heavy slash slam
    klaxon1 = saw(0.16, freq_sweep(0.16, note("D4"), note("Eb4"), "linear", vibrato_hz=18, vibrato_depth=0.03), amp=0.72) * env_adsr(0.16, 0.005, 0.02, 0.85, 0.02)
    klaxon2 = saw(0.22, freq_sweep(0.22, note("Eb4"), note("D4"), "linear", vibrato_hz=18, vibrato_depth=0.03), amp=0.78) * env_adsr(0.22, 0.005, 0.03, 0.85, 0.05)
    sub = triangle(0.45, freq_piecewise(0.45, [(0.0, note("D2")), (0.5, note("C2")), (1.0, note("D2"))]), amp=0.72) * env_ad(0.45, 0.005, 1.3)
    slam = mix(
        retro_punch(0.22, 260, 38, noise_amt=0.85, noise_rate=6000),
        lfsr_noise(0.18, freq_sweep(0.18, 13000, 2000, "exp"), short_mode=True, amp=0.55) * env_exp(0.18, 0.001, 0.06),
    )
    return master(retro_echo(mix(klaxon1, (klaxon2, 0.18), sub, (slam, 0.14)), 70, 0.32, 2), target_peak=0.9)


def _battle_boss_defeat() -> np.ndarray:
    # Triumphant classic 8-bit BOSS DEFEATED fanfare!
    lead = arp(["C5", "C5", "C5", "G4", "A4", "B4", "C6"], 0.065, duty=0.25, amp=0.9, note_decay=1.0, vibrato_hz=7.0, vibrato_depth=0.015, last_hold=0.36)
    harm = arp(["E4", "E4", "E4", "D4", "F4", "G4", "G5"], 0.065, duty=0.5, amp=0.52, note_decay=1.0, last_hold=0.36)
    bass = arp(["C3", "G3", "C3", "G2", "F2", "G2", "C3"], 0.065, wave_type="triangle", amp=0.7, note_decay=0.9, last_hold=0.36)
    shimmer = chord(["C6", "E6", "G6"], 0.34, duty=0.125, amp=0.38, arp_hz=34.0, mode="arp") * env_ad(0.34, 0.01, 1.4)
    return master(retro_echo(mix(lead, harm, bass, (shimmer, 0.39)), 68, 0.32, 2), target_peak=0.9)


def _battle_stage_clear() -> np.ndarray:
    # Heroic arcade STAGE CLEAR fanfare
    lead = arp(["G4", "C5", "E5", "G5", "E5", "G5", "C6"], 0.068, duty=0.25, amp=0.9, note_decay=0.95, vibrato_hz=6.8, vibrato_depth=0.015, last_hold=0.38)
    harm = arp(["E4", "G4", "C5", "E5", "C5", "D5", "G5"], 0.068, duty=0.5, amp=0.52, note_decay=1.0, last_hold=0.38)
    bass = arp(["C3", "C3", "C3", "G2", "A2", "G2", "C3"], 0.068, wave_type="triangle", amp=0.68, note_decay=0.9, last_hold=0.38)
    return master(retro_echo(mix(lead, harm, bass), 65, 0.30, 2), target_peak=0.9)


def _battle_defeat() -> np.ndarray:
    # Iconic downward sliding 8-bit defeat / KO warble (like 0:34 in user's clip!)
    dur = 0.68
    f = freq_piecewise(
        dur,
        [
            (0.0, note("G5")),
            (0.18, note("F#5")),
            (0.36, note("F5")),
            (0.54, note("E5")),
            (1.0, note("C4")),
        ],
    )
    t = np.arange(len(f), dtype=np.float64) / SR
    f = f * (1.0 + 0.032 * np.sin(2.0 * np.pi * 11.0 * t))
    lead = pulse(dur, f, duty=0.25, amp=0.82) * env_adsr(dur, 0.005, 0.1, 0.72, 0.22)
    bass = triangle(dur, f * 0.5, amp=0.62) * env_adsr(dur, 0.005, 0.1, 0.7, 0.24)
    return master(mix(lead, bass), target_peak=0.84)


def _battle_ult_ready() -> np.ndarray:
    # Crisp bright 2-note charge-complete ping
    a = arp(["G5", "C6", "G6"], 0.036, duty=0.125, amp=0.85, note_decay=1.2, last_hold=0.14)
    return master(a, target_peak=0.8)


def _battle_ult_tap() -> np.ndarray:
    zap = pulse(0.08, freq_sweep(0.08, note("E5"), note("E6"), "exp", frame_hz=120), duty=0.25, amp=0.88) * env_exp(0.08, 0.001, 0.028)
    punch = retro_punch(0.06, 300, 90, noise_amt=0.38, noise_rate=10000)
    return master(mix(zap, punch), target_peak=0.85)


def _battle_ult_cutin() -> np.ndarray:
    # Comic cut-in freeze-whoosh + heroic power slam
    whoosh = lfsr_noise(0.16, freq_sweep(0.16, 15000, 2600, "exp"), short_mode=False, amp=0.62) * env_ad(0.16, 0.006, 1.4)
    slash = pulse(0.14, freq_sweep(0.14, note("G4"), note("G6"), "quad_in", frame_hz=100), duty=0.125, amp=0.8) * env_ad(0.14, 0.003, 1.3)
    slam = retro_punch(0.16, 340, 48, noise_amt=0.72, noise_rate=7000)
    sting = chord(["G5", "C6", "G6"], 0.20, duty=0.25, amp=0.58, mode="layered") * env_exp(0.20, 0.002, 0.07)
    return master(retro_echo(mix(whoosh, slash, (slam, 0.06), (sting, 0.065)), 52, 0.25, 2), target_peak=0.88)


def _battle_story_star() -> np.ndarray:
    lead = arp(["C6", "G6"], 0.04, duty=0.25, amp=0.88, note_decay=1.1, last_hold=0.18)
    spark = pulse(0.16, note("C7"), duty=0.125, amp=0.35) * env_exp(0.16, 0.001, 0.05)
    return master(mix(lead, (spark, 0.035)), target_peak=0.84)


def _battle_loot_pop() -> np.ndarray:
    pop = pulse(0.07, freq_sweep(0.07, note("E5"), note("B6"), "quad_out"), duty=0.25, amp=0.82) * env_exp(0.07, 0.001, 0.025)
    return master(pop, target_peak=0.78)


def _battle_bag_bump() -> np.ndarray:
    thump = triangle(0.065, freq_sweep(0.065, 240, 95, "exp"), amp=0.8) * env_exp(0.065, 0.001, 0.022)
    zip_s = pulse(0.04, freq_sweep(0.04, note("G5"), note("C6"), "exp"), duty=0.125, amp=0.55) * env_exp(0.04, 0.001, 0.015)
    return master(mix(thump, (zip_s, 0.015)), target_peak=0.76)


def _battle_drop_special() -> np.ndarray:
    return master(retro_echo(arp(["E5", "G#5", "B5", "E6", "G#6"], 0.042, duty=0.125, amp=0.86, note_decay=1.1, last_hold=0.2), 55, 0.30, 2), target_peak=0.85)


# --- Basic Attack Archetypes (16 snappy <180ms retro cues) ---


def _atk_heavy_punch() -> np.ndarray:
    return master(retro_punch(0.11, 290, 44, noise_amt=0.72, noise_rate=6400), target_peak=0.84)


def _atk_shield_clang() -> np.ndarray:
    punch = retro_punch(0.07, 320, 88, noise_amt=0.35, noise_rate=9000)
    clang = lfsr_noise(0.14, freq_sweep(0.14, 9800, 6200, "exp"), short_mode=True, amp=0.72) * env_exp(0.14, 0.001, 0.048)
    ring = pulse(0.15, note("C6"), duty=0.125, amp=0.45) * env_exp(0.15, 0.001, 0.05)
    ring2 = pulse(0.13, note("F#6"), duty=0.125, amp=0.3) * env_exp(0.13, 0.001, 0.04)
    return master(mix(punch, clang, ring, ring2), target_peak=0.84)


def _atk_club_whack() -> np.ndarray:
    hollow = triangle(0.085, freq_sweep(0.085, 340, 85, "exp"), amp=0.9) * env_exp(0.085, 0.001, 0.026)
    crack = lfsr_noise(0.065, freq_sweep(0.065, 8500, 2200, "exp"), short_mode=False, amp=0.68) * env_exp(0.065, 0.001, 0.018)
    wood = pulse(0.05, freq_sweep(0.05, 520, 160, "exp"), duty=0.5, amp=0.48) * env_exp(0.05, 0.001, 0.014)
    return master(mix(hollow, crack, wood), target_peak=0.84)


def _atk_blade_slash() -> np.ndarray:
    shing = fft_filter(lfsr_noise(0.11, freq_sweep(0.11, 18000, 5500, "exp"), short_mode=False, amp=0.72) * env_exp(0.11, 0.001, 0.032), low_hz=1800)
    steel = lfsr_noise(0.09, freq_sweep(0.09, 13000, 8000, "exp"), short_mode=True, amp=0.5) * env_exp(0.09, 0.001, 0.028)
    edge = pulse(0.065, freq_sweep(0.065, 2200, 620, "exp"), duty=0.125, amp=0.42) * env_exp(0.065, 0.001, 0.02)
    return master(mix(shing, steel, edge), target_peak=0.82)


def _atk_claw_rake() -> np.ndarray:
    # Fast triple-rip scratching claw swipe
    def rip(f_hi: float) -> np.ndarray:
        return mix(
            lfsr_noise(0.045, freq_sweep(0.045, f_hi, f_hi * 0.3, "exp"), short_mode=True, amp=0.65) * env_exp(0.045, 0.001, 0.014),
            pulse(0.04, freq_sweep(0.04, 1500, 380, "exp"), duty=0.125, amp=0.4) * env_exp(0.04, 0.001, 0.012),
        )

    return master(mix(rip(15000), (rip(17000), 0.024), (rip(13500), 0.048)), target_peak=0.82)


def _atk_electric_baton() -> np.ndarray:
    zap = pulse(0.085, freq_sweep(0.085, 1400, 260, "exp", vibrato_hz=55, vibrato_depth=0.22), duty=0.125, amp=0.7) * env_exp(0.085, 0.001, 0.03)
    crackle = lfsr_noise(0.09, freq_sweep(0.09, 14000, 4000, "exp"), short_mode=True, amp=0.68) * env_exp(0.09, 0.001, 0.028)
    whack = retro_punch(0.055, 260, 75, noise_amt=0.35)
    return master(mix(zap, crackle, whack), target_peak=0.82)


def _atk_agile_strike() -> np.ndarray:
    whoosh = lfsr_noise(0.06, freq_sweep(0.06, 15000, 4000, "exp"), short_mode=False, amp=0.45) * env_exp(0.06, 0.001, 0.018)
    snap = pulse(0.055, freq_sweep(0.055, 980, 170, "exp"), duty=0.25, amp=0.82) * env_exp(0.055, 0.001, 0.018)
    thump = triangle(0.05, freq_sweep(0.05, 320, 85, "exp"), amp=0.65) * env_exp(0.05, 0.001, 0.016)
    return master(mix(whoosh, snap, thump), target_peak=0.82)


def _atk_elastic_whip() -> np.ndarray:
    stretch = pulse(0.09, freq_piecewise(0.09, [(0.0, 220), (0.5, 760), (1.0, 320)]), duty=0.5, amp=0.78) * env_ad(0.09, 0.002, 1.4)
    crack = lfsr_noise(0.04, 14000, short_mode=False, amp=0.62) * env_exp(0.04, 0.001, 0.012)
    return master(mix(stretch, (crack, 0.035)), target_peak=0.82)


def _atk_arrow_shot() -> np.ndarray:
    twang = pulse(0.075, freq_sweep(0.075, 420, 220, "exp", vibrato_hz=32, vibrato_depth=0.08), duty=0.25, amp=0.68) * env_exp(0.075, 0.001, 0.024)
    zip_s = fft_filter(lfsr_noise(0.07, freq_sweep(0.07, 15000, 6500, "exp"), short_mode=False, amp=0.55) * env_exp(0.07, 0.001, 0.022), low_hz=2200)
    return master(mix(twang, (zip_s, 0.01)), target_peak=0.8)


def _atk_gun_shot() -> np.ndarray:
    crack = lfsr_noise(0.09, freq_sweep(0.09, 13000, 1800, "exp"), short_mode=False, amp=0.92) * env_exp(0.09, 0.001, 0.024)
    punch = triangle(0.06, freq_sweep(0.06, 360, 58, "exp"), amp=0.8) * env_exp(0.06, 0.001, 0.016)
    return master(mix(crack, punch), target_peak=0.84)


def _atk_blaster_pew() -> np.ndarray:
    # Classic retro sci-fi pew!
    pew = pulse(0.11, freq_sweep(0.11, 1650, 210, "exp", frame_hz=120), duty=0.25, amp=0.88) * env_exp(0.11, 0.001, 0.036)
    z = lfsr_noise(0.035, 11000, short_mode=True, amp=0.3) * env_exp(0.035, 0.001, 0.012)
    return master(mix(pew, z), target_peak=0.82)


def _atk_laser_zip() -> np.ndarray:
    # High-energy ruby optic / crimson plasma laser zip
    beam = saw(0.13, freq_sweep(0.13, 2400, 480, "exp", vibrato_hz=40, vibrato_depth=0.06), amp=0.72) * env_exp(0.13, 0.001, 0.045)
    core = pulse(0.12, freq_sweep(0.12, 1800, 360, "exp"), duty=0.125, amp=0.65) * env_exp(0.12, 0.001, 0.04)
    sizzle = lfsr_noise(0.09, 15000, short_mode=True, amp=0.4) * env_exp(0.09, 0.001, 0.028)
    return master(mix(beam, core, sizzle), target_peak=0.84)


def _atk_sonic_pulse() -> np.ndarray:
    hum = pulse(0.12, freq_sweep(0.12, 520, 1280, "quad_out", vibrato_hz=28, vibrato_depth=0.07), duty=0.5, amp=0.76) * env_ad(0.12, 0.004, 1.5)
    sub = sine(0.10, freq_sweep(0.10, 260, 640, "quad_out"), amp=0.45) * env_ad(0.10, 0.003, 1.5)
    return master(mix(hum, sub), target_peak=0.8)


def _atk_elemental_cast() -> np.ndarray:
    whoosh = lfsr_noise(0.12, freq_sweep(0.12, 4200, 13000, "exp"), short_mode=False, amp=0.72) * env_ad(0.12, 0.006, 1.4)
    flame = pulse(0.10, freq_sweep(0.10, 380, 920, "exp", vibrato_hz=24, vibrato_depth=0.09), duty=0.25, amp=0.55) * env_ad(0.10, 0.004, 1.5)
    return master(mix(whoosh, flame), target_peak=0.82)


def _atk_mystic_cast() -> np.ndarray:
    shimmer = arp(["G5", "B5", "E6", "B6"], 0.024, duty=0.125, amp=0.75, note_decay=1.4)
    wisp = pulse(0.10, freq_sweep(0.10, note("E5"), note("E6"), "exp", vibrato_hz=18, vibrato_depth=0.04), duty=0.5, amp=0.5) * env_ad(0.10, 0.004, 1.5)
    return master(mix(shimmer, wisp), target_peak=0.78)


def _atk_throw_heavy() -> np.ndarray:
    # Spinning hurled blade / steel plate / bomb lob whoosh
    spin = pulse(0.12, freq_sweep(0.12, 620, 260, "exp", vibrato_hz=24, vibrato_depth=0.18), duty=0.25, amp=0.72) * env_ad(0.12, 0.004, 1.4)
    air = lfsr_noise(0.11, freq_sweep(0.11, 9500, 3500, "exp"), short_mode=True, amp=0.48) * env_ad(0.11, 0.004, 1.5)
    return master(mix(spin, air), target_peak=0.82)


# --- Combat Impacts, Defense, Heals, Deaths & Statuses (17 cues) ---


def _hit_normal() -> np.ndarray:
    return master(retro_punch(0.085, 250, 52, noise_amt=0.68, noise_rate=7800), target_peak=0.8)


def _hit_crit() -> np.ndarray:
    # Explosive bright metallic crunch + high harmonic ping!
    boom = retro_punch(0.13, 380, 48, noise_amt=0.82, noise_rate=9500)
    ping = arp(["E6", "B6"], 0.032, duty=0.125, amp=0.75, note_decay=1.2, last_hold=0.10)
    steel = lfsr_noise(0.09, 13000, short_mode=True, amp=0.52) * env_exp(0.09, 0.001, 0.03)
    return master(mix(boom, steel, (ping, 0.01)), target_peak=0.88)


def _hit_strong() -> np.ndarray:
    # Super-effective origin bonus chime
    return master(arp(["G5", "D6", "G6"], 0.03, duty=0.125, amp=0.82, note_decay=1.3), target_peak=0.8)


def _hit_weak() -> np.ndarray:
    # Muffled dull low-pass thud
    thud = triangle(0.075, freq_sweep(0.075, 160, 58, "exp"), amp=0.88) * env_exp(0.075, 0.002, 0.025)
    n = fft_filter(lfsr_noise(0.06, 3200, short_mode=False, amp=0.42) * env_exp(0.06, 0.002, 0.018), high_hz=1400)
    return master(mix(thud, n), target_peak=0.74)


def _hit_miss() -> np.ndarray:
    # Light airy retro dodge/whiff whoosh
    air = fft_filter(lfsr_noise(0.09, freq_sweep(0.09, 11000, 3200, "exp"), short_mode=False, amp=0.62) * env_ad(0.09, 0.006, 1.5), low_hz=900)
    sw = pulse(0.07, freq_sweep(0.07, 680, 260, "exp"), duty=0.5, amp=0.35) * env_ad(0.07, 0.004, 1.5)
    return master(mix(air, sw), target_peak=0.72)


def _hit_mirage_dodge() -> np.ndarray:
    # Playful shimmering illusion wink/poof
    wink = arp(["B5", "E6", "G#6"], 0.028, duty=0.125, amp=0.78, note_decay=1.3)
    poof = fft_filter(lfsr_noise(0.07, 13000, short_mode=False, amp=0.38) * env_exp(0.07, 0.002, 0.024), low_hz=1800)
    return master(mix(poof, wink), target_peak=0.78)


def _hit_blocked() -> np.ndarray:
    # Metallic shield / barrier deflect clank
    clank = lfsr_noise(0.085, 8600, short_mode=True, amp=0.68) * env_exp(0.085, 0.001, 0.028)
    tone = pulse(0.095, freq_sweep(0.095, note("G5"), note("D5"), "exp"), duty=0.25, amp=0.65) * env_exp(0.095, 0.001, 0.032)
    return master(mix(clank, tone), target_peak=0.8)


def _hit_undying() -> np.ndarray:
    # Resonant immortal golden bell pulse
    bell = mix(
        pulse(0.24, note("A5"), duty=0.25, amp=0.72) * env_exp(0.24, 0.001, 0.085),
        pulse(0.20, note("E6"), duty=0.125, amp=0.52) * env_exp(0.20, 0.001, 0.07),
        triangle(0.22, note("A4"), amp=0.55) * env_exp(0.22, 0.001, 0.08),
    )
    return master(retro_echo(bell, 55, 0.28, 2), target_peak=0.84)


def _bubble_pop() -> np.ndarray:
    # Crisp glassy 8-bit bubble pop/shatter
    pop = pulse(0.065, freq_sweep(0.065, 320, 1800, "quad_in"), duty=0.5, amp=0.85) * env_exp(0.065, 0.001, 0.02)
    glass = lfsr_noise(0.08, freq_sweep(0.08, 16000, 6000, "exp"), short_mode=True, amp=0.5) * env_exp(0.08, 0.001, 0.024)
    return master(mix(pop, (glass, 0.015)), target_peak=0.82)


def _combat_heal() -> np.ndarray:
    return master(arp(["E5", "G5", "B5", "E6"], 0.036, duty=0.5, amp=0.78, note_decay=1.3, last_hold=0.11), target_peak=0.76)


def _combat_revive() -> np.ndarray:
    lead = arp(["C5", "E5", "G5", "B5", "C6", "E6", "G6"], 0.048, duty=0.25, amp=0.85, note_decay=1.0, vibrato_hz=7.0, vibrato_depth=0.014, last_hold=0.28)
    pad = chord(["C5", "G5", "C6"], 0.48, duty=0.5, amp=0.48, mode="layered") * env_adsr(0.48, 0.02, 0.1, 0.6, 0.24)
    return master(retro_echo(mix(lead, (pad, 0.06)), 62, 0.34, 3), target_peak=0.86)


def _death_enemy() -> np.ndarray:
    # Punchy retro crunch-poof villain defeat
    crunch = lfsr_noise(0.16, freq_sweep(0.16, 7500, 1100, "exp"), short_mode=False, amp=0.8) * env_exp(0.16, 0.001, 0.055)
    drop = pulse(0.14, freq_sweep(0.14, 420, 68, "exp", frame_hz=80), duty=0.25, amp=0.68) * env_exp(0.14, 0.001, 0.045)
    sub = triangle(0.12, freq_sweep(0.12, 190, 42, "exp"), amp=0.65) * env_exp(0.12, 0.001, 0.04)
    return master(mix(crunch, drop, sub), target_peak=0.84)


def _death_boss() -> np.ndarray:
    # Extended cascading 8-bit multi-explosion boss KO!
    def burst(f0: float, dur: float, rate: float) -> np.ndarray:
        return mix(
            retro_punch(dur, f0, 32, noise_amt=0.95, noise_rate=rate),
            lfsr_noise(dur * 1.2, freq_sweep(dur * 1.2, rate * 1.4, 700, "exp"), short_mode=False, amp=0.75) * env_exp(dur * 1.2, 0.001, dur * 0.4),
        )

    seq = mix(
        burst(260, 0.16, 5200),
        (burst(300, 0.18, 6000), 0.13),
        (burst(240, 0.20, 4800), 0.26),
        (burst(360, 0.38, 7200), 0.40),
    )
    return master(bitcrush(seq, bits=7, rate_div=1), target_peak=0.92)


def _death_hero() -> np.ndarray:
    # Quick solemn descending power-down when a hero falls
    a = arp(["E5", "C5", "A4", "E4"], 0.06, duty=0.5, amp=0.8, note_decay=1.1, last_hold=0.14)
    sub = triangle(0.32, freq_sweep(0.32, note("E4"), note("E3"), "exp"), amp=0.55) * env_ad(0.32, 0.004, 1.4)
    return master(mix(a, sub), target_peak=0.8)


def _status_dot_tick() -> np.ndarray:
    # Subtle short sizzling/acid/wither/reflect DoT tick
    sizz = fft_filter(lfsr_noise(0.055, freq_sweep(0.055, 13000, 5000, "exp"), short_mode=True, amp=0.55) * env_exp(0.055, 0.001, 0.018), low_hz=1200)
    blip = pulse(0.045, freq_sweep(0.045, 760, 320, "exp"), duty=0.125, amp=0.52) * env_exp(0.045, 0.001, 0.014)
    return master(mix(sizz, blip), target_peak=0.68)


def _status_freeze_stun() -> np.ndarray:
    # Crisp icy / daze hold cue (Freeze / Stun / TimeStop)
    ice = arp(["E6", "B5", "G#6"], 0.028, duty=0.125, amp=0.8, note_decay=1.3)
    shatter = lfsr_noise(0.09, freq_sweep(0.09, 16000, 7000, "exp"), short_mode=True, amp=0.55) * env_exp(0.09, 0.001, 0.03)
    return master(mix(ice, shatter), target_peak=0.78)


def _status_debuff() -> np.ndarray:
    # Short descending retro debuff inflict cue
    down = pulse(0.11, freq_sweep(0.11, note("F5"), note("B4"), "exp", frame_hz=75), duty=0.25, amp=0.76) * env_ad(0.11, 0.002, 1.5)
    return master(down, target_peak=0.74)


def _status_buff() -> np.ndarray:
    # Short uplifting retro buff activation chime
    return master(arp(["C5", "G5", "C6"], 0.035, duty=0.25, amp=0.78, note_decay=1.3), target_peak=0.76)


# =============================================================================
# ATLAS 5: SfxUltimates — All 54 Hero Ultimates, Enemy Specials & 25 Pets (36 cues)
# =============================================================================


def _ult_seismic_slam() -> np.ndarray:
    # Massive earth-shattering 8-bit crater boom + falling rocks
    boom = retro_punch(0.32, 240, 28, noise_amt=0.95, noise_rate=4200)
    rumble = lfsr_noise(0.45, freq_sweep(0.45, 4800, 650, "exp"), short_mode=False, amp=0.82) * env_exp(0.45, 0.002, 0.16)
    rock1 = retro_punch(0.08, 190, 50, noise_amt=0.65, noise_rate=5500)
    rock2 = retro_punch(0.09, 160, 42, noise_amt=0.6, noise_rate=4800)
    return master(mix(boom, rumble, (rock1, 0.14), (rock2, 0.24)), target_peak=0.92)


def _ult_metal_charge() -> np.ndarray:
    # Armored rush + colossal vibranium/steel impact clang
    rush = lfsr_noise(0.12, freq_sweep(0.12, 3500, 12000, "quad_in"), short_mode=False, amp=0.55) * env_ad(0.12, 0.01, 1.2)
    boom = retro_punch(0.24, 340, 44, noise_amt=0.85, noise_rate=7800)
    clang = lfsr_noise(0.30, freq_sweep(0.30, 11000, 4800, "exp"), short_mode=True, amp=0.78) * env_exp(0.30, 0.001, 0.10)
    bell = mix(
        pulse(0.28, note("D6"), duty=0.125, amp=0.52) * env_exp(0.28, 0.001, 0.09),
        pulse(0.24, note("G#6"), duty=0.125, amp=0.35) * env_exp(0.24, 0.001, 0.08),
    )
    return master(mix(rush, (boom, 0.08), (clang, 0.08), (bell, 0.08)), target_peak=0.9)


def _ult_arm_lock() -> np.ndarray:
    # Crisp mechanical cyber-arm / grenade-chamber lock clack
    c1 = lfsr_noise(0.032, 11000, short_mode=True, amp=0.75) * env_exp(0.032, 0.001, 0.01)
    c2 = pulse(0.04, freq_sweep(0.04, note("E5"), note("B5"), "exp"), duty=0.25, amp=0.7) * env_exp(0.04, 0.001, 0.013)
    return master(mix(c1, (c2, 0.012)), target_peak=0.82)


def _ult_feral_slash() -> np.ndarray:
    # Vicious sweeping metallic/feral claw rip + bass roar
    s1 = lfsr_noise(0.13, freq_sweep(0.13, 17000, 3200, "exp"), short_mode=True, amp=0.8) * env_exp(0.13, 0.001, 0.042)
    s2 = lfsr_noise(0.18, freq_sweep(0.18, 19000, 2400, "exp"), short_mode=True, amp=0.88) * env_exp(0.18, 0.001, 0.06)
    roar = saw(0.22, freq_sweep(0.22, 260, 88, "exp", vibrato_hz=26, vibrato_depth=0.12), amp=0.68) * env_ad(0.22, 0.006, 1.4)
    hit = retro_punch(0.16, 360, 48, noise_amt=0.75, noise_rate=8500)
    return master(mix(s1, (s2, 0.065), roar, (hit, 0.065)), target_peak=0.9)


def _ult_blade_flurry() -> np.ndarray:
    # Blistering razor katana / spear / Necrosword strike
    shing = fft_filter(lfsr_noise(0.16, freq_sweep(0.16, 20000, 4800, "exp"), short_mode=False, amp=0.78) * env_exp(0.16, 0.001, 0.05), low_hz=1500)
    steel = lfsr_noise(0.14, freq_sweep(0.14, 15000, 6200, "exp"), short_mode=True, amp=0.68) * env_exp(0.14, 0.001, 0.045)
    sweep = pulse(0.10, freq_sweep(0.10, 2600, 440, "exp"), duty=0.125, amp=0.62) * env_exp(0.10, 0.001, 0.032)
    punch = retro_punch(0.09, 320, 72, noise_amt=0.45, noise_rate=9500)
    return master(mix(shing, steel, sweep, punch), target_peak=0.88)


def _ult_web_thwip() -> np.ndarray:
    # Iconic retro web-shooter THWIP! + towline zip
    thwip = pulse(0.085, freq_piecewise(0.085, [(0.0, 240), (0.35, 1650), (1.0, 820)]), duty=0.125, amp=0.82) * env_exp(0.085, 0.001, 0.028)
    zip_n = fft_filter(lfsr_noise(0.13, freq_sweep(0.13, 17000, 4500, "exp"), short_mode=False, amp=0.68) * env_exp(0.13, 0.001, 0.042), low_hz=1800)
    return master(mix(thwip, zip_n), target_peak=0.84)


def _ult_organic_erupt() -> np.ndarray:
    # Squelchy symbiote / creaking vine / root eruption crunch
    creak = pulse(0.18, freq_sweep(0.18, 120, 480, "quad_in", frame_hz=65, vibrato_hz=28, vibrato_depth=0.15), duty=0.25, amp=0.72) * env_ad(0.18, 0.005, 1.3)
    burst = retro_punch(0.20, 280, 44, noise_amt=0.85, noise_rate=5800)
    snap = lfsr_noise(0.15, freq_sweep(0.15, 11000, 2200, "exp"), short_mode=True, amp=0.62) * env_exp(0.15, 0.001, 0.05)
    return master(mix(creak, (burst, 0.05), (snap, 0.06)), target_peak=0.88)


def _ult_thunder_bolt() -> np.ndarray:
    # Sky-splitting lightning strike + rolling 8-bit thunder
    crack = lfsr_noise(0.14, freq_sweep(0.14, 18000, 5000, "exp"), short_mode=True, amp=0.88) * env_exp(0.14, 0.001, 0.045)
    zap = pulse(0.16, freq_sweep(0.16, 2200, 180, "exp", vibrato_hz=50, vibrato_depth=0.25), duty=0.125, amp=0.75) * env_exp(0.16, 0.001, 0.05)
    thunder = lfsr_noise(0.48, freq_sweep(0.48, 5500, 750, "exp"), short_mode=False, amp=0.82) * env_exp(0.48, 0.008, 0.18)
    sub = triangle(0.32, freq_sweep(0.32, 160, 36, "exp"), amp=0.72) * env_exp(0.32, 0.002, 0.12)
    return master(mix(crack, zap, (thunder, 0.025), (sub, 0.02)), target_peak=0.92)


def _ult_electric_chain() -> np.ndarray:
    # High-voltage crackling two-wire chain arc
    dur = 0.22
    arc = pulse(dur, freq_sweep(dur, 1600, 520, "exp", vibrato_hz=60, vibrato_depth=0.28), duty=0.125, amp=0.76) * env_ad(dur, 0.002, 1.3)
    crackle = lfsr_noise(dur, freq_sweep(dur, 16000, 4200, "exp"), short_mode=True, amp=0.78) * env_ad(dur, 0.002, 1.4)
    return master(mix(arc, crackle), target_peak=0.86)


def _ult_energy_beam() -> np.ndarray:
    # Colossal sustained retro optic / annihilation / binary laser roar
    dur = 0.56
    f = freq_piecewise(dur, [(0.0, 260), (0.12, 1380), (0.75, 1180), (1.0, 280)])
    t = np.arange(len(f), dtype=np.float64) / SR
    f = f * (1.0 + 0.045 * np.sin(2.0 * np.pi * 34.0 * t))
    beam_saw = saw(dur, f, amp=0.72) * env_adsr(dur, 0.02, 0.04, 0.88, 0.14)
    beam_sq = pulse(dur, f * 0.5, duty=0.25, amp=0.68) * env_adsr(dur, 0.02, 0.04, 0.85, 0.14)
    roar = lfsr_noise(dur, freq_sweep(dur, 11000, 4500, "exp"), short_mode=True, amp=0.58) * env_adsr(dur, 0.02, 0.04, 0.78, 0.16)
    blast = retro_punch(0.18, 360, 46, noise_amt=0.75, noise_rate=8000)
    return master(mix(beam_saw, beam_sq, roar, (blast, 0.04)), target_peak=0.92)


def _ult_fire_tornado() -> np.ndarray:
    # Roaring sweeping flame vortex / wind-storm surge
    dur = 0.44
    rate = freq_piecewise(dur, [(0.0, 2600), (0.35, 12000), (0.7, 7000), (1.0, 1800)])
    fire = lfsr_noise(dur, rate, short_mode=False, amp=0.85) * env_adsr(dur, 0.03, 0.08, 0.8, 0.16)
    swirl = saw(dur, freq_piecewise(dur, [(0.0, 180), (0.4, 580), (1.0, 220)]), amp=0.52) * env_adsr(dur, 0.03, 0.06, 0.7, 0.16)
    crackle = lfsr_noise(dur, freq_sweep(dur, 14000, 5000, "exp"), short_mode=True, amp=0.35) * env_ad(dur, 0.02, 1.4)
    return master(mix(fire, swirl, crackle), target_peak=0.9)


def _ult_explosion_big() -> np.ndarray:
    # Chunky classic arcade mega-explosion boom
    boom = retro_punch(0.32, 320, 30, noise_amt=0.95, noise_rate=5500)
    tail = lfsr_noise(0.46, freq_sweep(0.46, 7000, 680, "exp"), short_mode=False, amp=0.86) * env_exp(0.46, 0.002, 0.15)
    sub = triangle(0.30, freq_sweep(0.30, 150, 32, "exp"), amp=0.78) * env_exp(0.30, 0.002, 0.11)
    return master(bitcrush(mix(boom, tail, sub), bits=7, rate_div=1), target_peak=0.92)


def _ult_bomb_beep() -> np.ndarray:
    # Urgent retro 2-beep pumpkin/ordnance fuse blink
    return master(arp(["C7", 0, "E7"], 0.048, duty=0.25, amp=0.85, note_decay=1.3), target_peak=0.82)


def _ult_cosmic_snap() -> np.ndarray:
    # Sharp iconic finger-SNAP transient + reality-warping cosmic nova shimmer!
    snap_crack = mix(
        fft_filter(lfsr_noise(0.032, 18000, short_mode=False, amp=0.95) * env_exp(0.032, 0.0005, 0.008), low_hz=1400),
        pulse(0.025, freq_sweep(0.025, 2800, 620, "exp"), duty=0.125, amp=0.9) * env_exp(0.025, 0.0005, 0.007),
    )
    nova = mix(
        retro_punch(0.34, 380, 32, noise_amt=0.85, noise_rate=6500),
        chord(["C5", "G5", "D6", "E6", "B6"], 0.62, duty=0.125, amp=0.72, arp_hz=36.0, mode="arp") * env_adsr(0.62, 0.01, 0.12, 0.65, 0.30),
        triangle(0.55, freq_sweep(0.55, 160, 42, "exp"), amp=0.7) * env_exp(0.55, 0.005, 0.2),
    )
    return master(retro_echo(mix(snap_crack, (nova, 0.065)), 72, 0.36, 3), target_peak=0.92)


def _ult_glitch_erase() -> np.ndarray:
    # Digital bitcrushed chromatic-slice glitch disintegration
    dur = 0.28
    f = freq_piecewise(dur, [(0.0, 1800), (0.15, 220), (0.3, 2400), (0.5, 140), (0.7, 1600), (1.0, 90)])
    sq = pulse(dur, f, duty=0.125, amp=0.75) * env_ad(dur, 0.002, 1.3)
    nz = lfsr_noise(dur, freq_sweep(dur, 14000, 1200, "exp"), short_mode=True, amp=0.72) * env_ad(dur, 0.002, 1.4)
    return master(bitcrush(mix(sq, nz), bits=4, rate_div=4), target_peak=0.86)


def _ult_portal_rip() -> np.ndarray:
    # Ominous dimensional tear/rip + dark chaos bass pulse
    dur = 0.42
    rip = lfsr_noise(dur, freq_piecewise(dur, [(0.0, 14000), (0.35, 3200), (0.65, 11000), (1.0, 1400)]), short_mode=True, amp=0.78) * env_ad(dur, 0.005, 1.3)
    warp = saw(dur, freq_sweep(dur, note("D5"), note("D3"), "exp", vibrato_hz=19, vibrato_depth=0.09), amp=0.72) * env_adsr(dur, 0.01, 0.08, 0.72, 0.16)
    sub = triangle(dur, freq_sweep(dur, 120, 42, "exp"), amp=0.75) * env_ad(dur, 0.005, 1.4)
    return master(retro_echo(mix(rip, warp, sub), 65, 0.34, 2), target_peak=0.9)


def _ult_time_tick() -> np.ndarray:
    # Echoing clockwork time-rift tick-freeze
    t1 = mix(
        pulse(0.03, note("E6"), duty=0.125, amp=0.85) * env_exp(0.03, 0.001, 0.009),
        lfsr_noise(0.02, 12000, short_mode=True, amp=0.55) * env_exp(0.02, 0.001, 0.006),
    )
    t2 = mix(
        pulse(0.03, note("B5"), duty=0.125, amp=0.8) * env_exp(0.03, 0.001, 0.009),
        lfsr_noise(0.02, 10000, short_mode=True, amp=0.48) * env_exp(0.02, 0.001, 0.006),
    )
    freeze = pulse(0.22, freq_sweep(0.22, note("E6"), note("E4"), "exp"), duty=0.5, amp=0.6) * env_exp(0.22, 0.005, 0.08)
    return master(retro_echo(mix(t1, (t2, 0.09), (freeze, 0.16)), 70, 0.36, 3), target_peak=0.86)


def _ult_psychic_wave() -> np.ndarray:
    # Hypnotic oscillating retro vibrato telepathic wave
    dur = 0.38
    f = freq_sweep(dur, note("G5"), note("C6"), "exp", vibrato_hz=16, vibrato_depth=0.12)
    wave1 = pulse(dur, f, duty=0.5, amp=0.74) * env_adsr(dur, 0.02, 0.08, 0.72, 0.14)
    wave2 = sine(dur, f * 1.5, amp=0.45) * env_adsr(dur, 0.02, 0.08, 0.65, 0.14)
    return master(retro_echo(mix(wave1, wave2), 62, 0.34, 3), target_peak=0.84)


def _ult_ricochet_bounce() -> np.ndarray:
    # Snappy resonant ricochet whap-boing (DareDemon / RingHero)
    whap = pulse(0.11, freq_piecewise(0.11, [(0.0, 380), (0.3, 1450), (1.0, 720)]), duty=0.25, amp=0.85) * env_exp(0.11, 0.001, 0.038)
    ping = lfsr_noise(0.045, 11500, short_mode=True, amp=0.55) * env_exp(0.045, 0.001, 0.014)
    return master(mix(whap, ping), target_peak=0.84)


def _ult_mach_blitz() -> np.ndarray:
    # Supersonic Doppler speedster ZWOOSH! pass
    dur = 0.22
    zip_s = pulse(dur, freq_piecewise(dur, [(0.0, 320), (0.45, 2200), (1.0, 240)]), duty=0.125, amp=0.75) * env_ad(dur, 0.015, 1.4)
    wind = lfsr_noise(dur, freq_piecewise(dur, [(0.0, 3500), (0.45, 18000), (1.0, 2500)]), short_mode=False, amp=0.75) * env_ad(dur, 0.015, 1.5)
    return master(mix(zip_s, wind), target_peak=0.86)


def _ult_magnet_clang() -> np.ndarray:
    # Heavy magnetic hum + slamming steel sphere / boot weights
    hum = saw(0.24, freq_sweep(0.24, 95, 210, "quad_in", vibrato_hz=22, vibrato_depth=0.06), amp=0.65) * env_ad(0.24, 0.01, 1.3)
    clang = mix(
        retro_punch(0.18, 300, 46, noise_amt=0.8, noise_rate=7200),
        lfsr_noise(0.24, freq_sweep(0.24, 10500, 3800, "exp"), short_mode=True, amp=0.78) * env_exp(0.24, 0.001, 0.08),
    )
    return master(mix(hum, (clang, 0.12)), target_peak=0.9)


def _ult_ape_roar() -> np.ndarray:
    # Primal deep roaring 8-bit spectral ape bellow!
    dur = 0.46
    f = freq_piecewise(dur, [(0.0, 140), (0.25, 240), (0.65, 180), (1.0, 72)])
    t = np.arange(len(f), dtype=np.float64) / SR
    f = f * (1.0 + 0.14 * np.sin(2.0 * np.pi * 24.0 * t))
    voice = saw(dur, f, amp=0.82) * env_adsr(dur, 0.03, 0.08, 0.85, 0.16)
    growl = lfsr_noise(dur, freq_sweep(dur, 3800, 1200, "exp"), short_mode=False, amp=0.68) * env_adsr(dur, 0.03, 0.08, 0.78, 0.16)
    sub = triangle(dur, f * 0.5, amp=0.72) * env_adsr(dur, 0.02, 0.08, 0.8, 0.16)
    return master(mix(voice, growl, sub), target_peak=0.9)


# --- Support Hero Ultimates & Enemy Specials (8 cues) ---


def _ult_radiant_heal() -> np.ndarray:
    lead = arp(["C5", "E5", "G5", "B5", "D6", "G6", "C7"], 0.05, duty=0.125, amp=0.82, note_decay=1.0, vibrato_hz=6.5, vibrato_depth=0.015, last_hold=0.32)
    halo = chord(["C5", "E5", "G5", "B5"], 0.62, duty=0.5, amp=0.58, mode="layered") * env_adsr(0.62, 0.04, 0.12, 0.68, 0.28)
    return master(retro_echo(mix(lead, halo), 68, 0.34, 3), target_peak=0.86)


def _ult_time_rewind() -> np.ndarray:
    # Magical reverse-arpeggio clockwork rewind shimmer (TimeLoop)
    rev = arp(["C6", "A5", "F5", "D5", "F5", "A5", "C6", "F6", "A6"], 0.045, duty=0.125, amp=0.84, note_decay=1.1, last_hold=0.26)
    sw = pulse(0.36, freq_sweep(0.36, note("C6"), note("C5"), "exp", vibrato_hz=14, vibrato_depth=0.04), duty=0.5, amp=0.45) * env_ad(0.36, 0.01, 1.4)
    return master(retro_echo(mix(rev, sw), 65, 0.35, 3), target_peak=0.86)


def _ult_reactor_dome() -> np.ndarray:
    # Chest reactor VWOOM! charge + energy dome lock
    vwoom = saw(0.28, freq_sweep(0.28, 120, 680, "quad_in", vibrato_hz=20, vibrato_depth=0.04), amp=0.72) * env_ad(0.28, 0.02, 1.1)
    lock = chord(["C5", "G5", "C6"], 0.30, duty=0.25, amp=0.75, mode="layered") * env_exp(0.30, 0.003, 0.11)
    hum = triangle(0.32, freq_sweep(0.32, 160, 260, "exp"), amp=0.65) * env_ad(0.32, 0.01, 1.4)
    return master(retro_echo(mix(vwoom, (lock, 0.16), (hum, 0.14)), 55, 0.26, 2), target_peak=0.88)


def _ult_bubble_bloop() -> np.ndarray:
    # Crystalline retro BLOOP! force-bubble inflate
    bloop = pulse(0.16, freq_piecewise(0.16, [(0.0, 260), (0.55, 1180), (1.0, 880)]), duty=0.5, amp=0.82) * env_ad(0.16, 0.004, 1.4)
    spark = arp(["G6", "C7"], 0.032, duty=0.125, amp=0.55, note_decay=1.4)
    return master(mix(bloop, (spark, 0.06)), target_peak=0.82)


def _ult_elastic_boing() -> np.ndarray:
    # Classic cartoon-arcade stretchy spring BOING!
    dur = 0.28
    f = freq_sweep(dur, 180, 620, "quad_out", vibrato_hz=22, vibrato_depth=0.22)
    boing = pulse(dur, f, duty=0.5, amp=0.85) * env_ad(dur, 0.004, 1.4)
    sub = triangle(dur, f * 0.5, amp=0.55) * env_ad(dur, 0.004, 1.5)
    return master(mix(boing, sub), target_peak=0.84)


def _ult_radio_orders() -> np.ndarray:
    # Tactical retro radio squelch + energetic squad boost chime
    squelch = fft_filter(lfsr_noise(0.065, 12000, short_mode=True, amp=0.62) * env_ad(0.065, 0.002, 1.3), low_hz=1200)
    beep = arp(["A5", "E6", "A6"], 0.042, duty=0.25, amp=0.86, note_decay=1.1, last_hold=0.16)
    return master(mix(squelch, (beep, 0.055)), target_peak=0.84)


def _ult_mirage_veil() -> np.ndarray:
    # Silky shimmering trickster illusion chime
    shimmer = arp(["E5", "G#5", "B5", "D#6", "G#6", "B6"], 0.042, duty=0.125, amp=0.8, note_decay=1.1, vibrato_hz=10, vibrato_depth=0.025, last_hold=0.22)
    veil = fft_filter(lfsr_noise(0.24, freq_sweep(0.24, 5000, 15000, "exp"), short_mode=False, amp=0.35) * env_ad(0.24, 0.02, 1.5), low_hz=1500)
    return master(retro_echo(mix(shimmer, veil), 62, 0.34, 3), target_peak=0.84)


def _enemy_special_cast() -> np.ndarray:
    # Ominous villain special flare / dark horn
    horn = arp(["D4", "F4", "Ab4", "D5"], 0.05, duty=0.25, amp=0.82, note_decay=1.0, last_hold=0.18)
    sub = saw(0.30, freq_sweep(0.30, note("D3"), note("Ab2"), "exp"), amp=0.55) * env_ad(0.30, 0.008, 1.4)
    return master(mix(horn, sub), target_peak=0.86)


# --- Battle Pet Skills (6 cues) ---


def _pet_bark_cheer() -> np.ndarray:
    # Playful upbeat 8-bit puppy bark + slice flip (PizzaDog)
    bark = pulse(0.08, freq_piecewise(0.08, [(0.0, 320), (0.35, 680), (1.0, 260)]), duty=0.25, amp=0.85) * env_ad(0.08, 0.002, 1.4)
    flip = arp(["G5", "C6", "E6"], 0.035, duty=0.125, amp=0.72, note_decay=1.3)
    return master(mix(bark, (flip, 0.065)), target_peak=0.82)


def _pet_swarm_buzz() -> np.ndarray:
    # Zippy insect swarm buzz-sting (AntTony)
    dur = 0.22
    buzz = saw(dur, freq_sweep(dur, 420, 680, "linear", vibrato_hz=42, vibrato_depth=0.16), amp=0.72) * env_adsr(dur, 0.01, 0.04, 0.8, 0.06)
    sting = pulse(0.06, freq_sweep(0.06, 1800, 520, "exp"), duty=0.125, amp=0.75) * env_exp(0.06, 0.001, 0.02)
    return master(mix(buzz, (sting, 0.09)), target_peak=0.82)


def _pet_heart_sync() -> np.ndarray:
    # Cute sci-fi double BEEP-BEAT heart monitor + warm heal chime (Lila)
    b1 = pulse(0.055, note("A5"), duty=0.5, amp=0.82) * env_exp(0.055, 0.001, 0.022)
    b2 = pulse(0.075, note("E6"), duty=0.5, amp=0.86) * env_exp(0.075, 0.001, 0.03)
    chime = arp(["A5", "C#6", "E6"], 0.036, duty=0.125, amp=0.65, note_decay=1.3)
    return master(mix(b1, (b2, 0.12), (chime, 0.18)), target_peak=0.82)


def _pet_hub_lock() -> np.ndarray:
    # Mechanical rolling wheel whirr + metallic HUB-LOCK clamp (Toofs)
    roll = lfsr_noise(0.14, freq_sweep(0.14, 3200, 7500, "exp"), short_mode=True, amp=0.55) * env_ad(0.14, 0.01, 1.4)
    lock = mix(
        lfsr_noise(0.07, 10500, short_mode=True, amp=0.75) * env_exp(0.07, 0.001, 0.025),
        retro_punch(0.08, 300, 80, noise_amt=0.45),
        arp(["C5", "G5"], 0.035, duty=0.25, amp=0.72, note_decay=1.3),
    )
    return master(mix(roll, (lock, 0.10)), target_peak=0.84)


def _pet_sonic_bark() -> np.ndarray:
    # Sonar whine + reverberating cyan sonic bark blast (Ground)
    whine = pulse(0.14, freq_sweep(0.14, 520, 1480, "quad_in", vibrato_hz=28, vibrato_depth=0.06), duty=0.125, amp=0.68) * env_ad(0.14, 0.01, 1.1)
    blast = mix(
        pulse(0.22, freq_sweep(0.22, 920, 180, "exp", vibrato_hz=22, vibrato_depth=0.14), duty=0.25, amp=0.84) * env_exp(0.22, 0.002, 0.08),
        lfsr_noise(0.18, freq_sweep(0.18, 13000, 3000, "exp"), short_mode=True, amp=0.62) * env_exp(0.18, 0.001, 0.06),
    )
    return master(retro_echo(mix(whine, (blast, 0.11)), 58, 0.30, 2), target_peak=0.86)


def _pet_skill_generic() -> np.ndarray:
    # Bright heroic sidekick skill cue (fallback for remaining 20 defined pets)
    return master(retro_echo(arp(["G5", "B5", "D6", "G6"], 0.038, duty=0.25, amp=0.84, note_decay=1.2, last_hold=0.15), 52, 0.25, 2), target_peak=0.82)


# =============================================================================
# MASTER REGISTRY (145 SFX across 5 Atlases)
# =============================================================================

ALL_SFX: list[SfxDef] = [
    # --- Atlas 1: SfxUi (15) ---
    SfxDef("ui_click", "SfxUi", 0.45, 0.04, 0.03, "Arcade button press blip", _ui_click),
    SfxDef("ui_hover", "SfxUi", 0.20, 0.045, 0.04, "Subtle cursor hover tick", _ui_hover),
    SfxDef("ui_tab", "SfxUi", 0.46, 0.05, 0.02, "Menu tab switch blip", _ui_tab),
    SfxDef("ui_modal_open", "SfxUi", 0.48, 0.08, 0.0, "Modal/menu open pop-chime", _ui_modal_open),
    SfxDef("ui_modal_close", "SfxUi", 0.44, 0.08, 0.0, "Modal/menu close or back blip", _ui_modal_close),
    SfxDef("ui_toggle_on", "SfxUi", 0.48, 0.05, 0.0, "Toggle switch ON chime", _ui_toggle_on),
    SfxDef("ui_toggle_off", "SfxUi", 0.44, 0.05, 0.0, "Toggle switch OFF blip", _ui_toggle_off),
    SfxDef("ui_speed", "SfxUi", 0.50, 0.05, 0.0, "Battle speed 1x/2x/3x gear-up blip", _ui_speed),
    SfxDef("ui_pause", "SfxUi", 0.52, 0.10, 0.0, "Retro game pause double-chime", _ui_pause),
    SfxDef("ui_resume", "SfxUi", 0.52, 0.10, 0.0, "Retro game resume upward chirp", _ui_resume),
    SfxDef("ui_error", "SfxUi", 0.55, 0.10, 0.0, "Locked / unaffordable / coming-soon error buzz", _ui_error),
    SfxDef("ui_filter", "SfxUi", 0.38, 0.04, 0.03, "Filter cycle / origin ring node tick", _ui_filter),
    SfxDef("ui_drag_lift", "SfxUi", 0.45, 0.06, 0.02, "Hero card drag lift pop", _ui_drag_lift),
    SfxDef("ui_drag_drop", "SfxUi", 0.56, 0.06, 0.02, "Hero team drop / swap snap-in", _ui_drag_drop),
    SfxDef("ui_arm_sell", "SfxUi", 0.50, 0.06, 0.0, "Sell confirmation arm ('SURE?')", _ui_arm_sell),

    # --- Atlas 2: SfxProgress (22) ---
    SfxDef("prog_scroll_use", "SfxProgress", 0.58, 0.06, 0.04, "XP scroll consumed sparkle", _prog_scroll_use),
    SfxDef("prog_level_up", "SfxProgress", 0.78, 0.20, 0.0, "Hero / Player Level-Up fanfare", _prog_level_up),
    SfxDef("prog_bond_select", "SfxProgress", 0.56, 0.08, 0.0, "Active Bond hero / cosmetic toggle chime", _prog_bond_select),
    SfxDef("prog_bond_level_up", "SfxProgress", 0.78, 0.25, 0.0, "Bond Level-Up warm fanfare", _prog_bond_level_up),
    SfxDef("prog_equip", "SfxProgress", 0.58, 0.06, 0.02, "Gear / Pet equip metallic snap", _prog_equip),
    SfxDef("prog_unequip", "SfxProgress", 0.48, 0.06, 0.02, "Gear / Hero unequip unlatch", _prog_unequip),
    SfxDef("prog_gems_clink", "SfxProgress", 0.58, 0.06, 0.03, "Gems reward / sell coin clink", _prog_gems_clink),
    SfxDef("prog_power_up", "SfxProgress", 0.72, 0.10, 0.02, "Gear Forge Power Up anvil clang + chime", _prog_power_up),
    SfxDef("prog_limit_break", "SfxProgress", 0.82, 0.15, 0.0, "Gear Limit Break (+6..+10) surge fanfare", _prog_limit_break),
    SfxDef("prog_craft", "SfxProgress", 0.76, 0.12, 0.0, "Gear Forge Craft hammer + completion chime", _prog_craft),
    SfxDef("prog_reforge_tick", "SfxProgress", 0.42, 0.045, 0.05, "Gear Reforge grade-flicker tick", _prog_reforge_tick),
    SfxDef("prog_reforge_land", "SfxProgress", 0.74, 0.10, 0.0, "Gear Reforge new grade landed chord", _prog_reforge_land),
    SfxDef("prog_reforge_keep", "SfxProgress", 0.56, 0.08, 0.0, "Gear Reforge Keep/Take confirm", _prog_reforge_keep),
    SfxDef("prog_auto_best", "SfxProgress", 0.62, 0.10, 0.0, "Auto Best team equip fanfare", _prog_auto_best),
    SfxDef("emblem_roll_tick", "SfxProgress", 0.36, 0.048, 0.06, "Emblem roulette flicker tick", _emblem_roll_tick),
    SfxDef("emblem_hit_common", "SfxProgress", 0.56, 0.08, 0.03, "Rare / Epic Emblem stamp", _emblem_hit_common),
    SfxDef("emblem_hit_legendary", "SfxProgress", 0.78, 0.15, 0.0, "Legendary Emblem golden burst fanfare", _emblem_hit_legendary),
    SfxDef("emblem_hit_mythic", "SfxProgress", 0.86, 0.20, 0.0, "Mythic Emblem crimson-gold alarm fanfare", _emblem_hit_mythic),
    SfxDef("emblem_secret_implode", "SfxProgress", 0.84, 0.25, 0.0, "Secret Emblem Phase 1 void suction", _emblem_secret_implode),
    SfxDef("emblem_secret_detonate", "SfxProgress", 0.92, 0.25, 0.0, "Secret Emblem Phase 2 void detonation", _emblem_secret_detonate),
    SfxDef("emblem_skip", "SfxProgress", 0.42, 0.08, 0.02, "Emblem rolled & skipped soft blip", _emblem_skip),
    SfxDef("prog_banner_slam", "SfxProgress", 0.62, 0.08, 0.0, "Hero Detail Base/Ascended banner slam", _prog_banner_slam),

    # --- Atlas 3: SfxReveal (26) ---
    SfxDef("summon_open", "SfxReveal", 0.66, 0.12, 0.0, "Cosmic Summon portal open chime", _summon_open),
    SfxDef("summon_charge_rare", "SfxReveal", 0.62, 0.12, 0.0, "Summon Phase 1 Rare portal charge", _summon_charge_rare),
    SfxDef("summon_charge_epic", "SfxReveal", 0.70, 0.12, 0.0, "Summon Phase 2 Epic voltage escalation", _summon_charge_epic),
    SfxDef("summon_charge_big", "SfxReveal", 0.78, 0.15, 0.0, "Summon Phase 3 Legendary+ rift overload", _summon_charge_big),
    SfxDef("summon_incoming_alert", "SfxReveal", 0.80, 0.15, 0.0, "Summon Big-rarity silhouette INCOMING alert", _summon_incoming_alert),
    SfxDef("summon_burst_normal", "SfxReveal", 0.72, 0.12, 0.0, "Rare / Epic Summon portal burst", _summon_burst_normal),
    SfxDef("summon_burst_legendary", "SfxReveal", 0.84, 0.15, 0.0, "Legendary Summon gold explosion fanfare", _summon_burst_legendary),
    SfxDef("summon_burst_mythic", "SfxReveal", 0.88, 0.18, 0.0, "Mythic Summon dimensional blast fanfare", _summon_burst_mythic),
    SfxDef("summon_burst_secret", "SfxReveal", 0.90, 0.18, 0.0, "Secret Summon glitch shatter cosmic chord", _summon_burst_secret),
    SfxDef("summon_burst_divine", "SfxReveal", 0.92, 0.20, 0.0, "Divine Summon celestial galaxy fanfare", _summon_burst_divine),
    SfxDef("reveal_star_pop", "SfxReveal", 0.56, 0.035, 0.0, "Star cascade ding (pitch-escalated)", _reveal_star_pop),
    SfxDef("reveal_outcome_new", "SfxReveal", 0.70, 0.10, 0.0, "NEW HERO! outcome badge chime", _reveal_outcome_new),
    SfxDef("reveal_outcome_grade", "SfxReveal", 0.68, 0.10, 0.0, "GRADE +N! duplicate upgrade chime", _reveal_outcome_grade),
    SfxDef("reveal_pity_stamp", "SfxReveal", 0.76, 0.12, 0.0, "GUARANTEED! pity badge slam", _reveal_pity_stamp),
    SfxDef("reveal_summary_pop", "SfxReveal", 0.46, 0.035, 0.04, "x10 summary grid card/nursery pop", _reveal_summary_pop),
    SfxDef("reveal_collect", "SfxReveal", 0.68, 0.12, 0.0, "COLLECT! / KEEP ALL PETS! chime", _reveal_collect),
    SfxDef("hatch_incubator_unlock", "SfxReveal", 0.68, 0.12, 0.0, "Bio-Incubator glass pod unlock + steam hiss", _hatch_incubator_unlock),
    SfxDef("hatch_egg_hop", "SfxReveal", 0.62, 0.08, 0.0, "Living egg hop bounce (pitch-escalated)", _hatch_egg_hop),
    SfxDef("hatch_coil_zap", "SfxReveal", 0.74, 0.08, 0.03, "Bio-coil lightning mutation arc", _hatch_coil_zap),
    SfxDef("hatch_crack_rumble", "SfxReveal", 0.74, 0.12, 0.0, "Pre-hatch crack light & pressure rumble", _hatch_crack_rumble),
    SfxDef("hatch_pop_normal", "SfxReveal", 0.76, 0.12, 0.0, "Rare / Epic eggshell crack-POP + jingle", _hatch_pop_normal),
    SfxDef("hatch_pop_big", "SfxReveal", 0.86, 0.15, 0.0, "Legendary / Mythic / Secret big hatch fanfare", _hatch_pop_big),
    SfxDef("hatch_pop_divine", "SfxReveal", 0.92, 0.18, 0.0, "Divine hatch angel-wings celestial fanfare", _hatch_pop_divine),
    SfxDef("hatch_grade_slam", "SfxReveal", 0.72, 0.10, 0.0, "Paw-Seal Grade (D/C/B/A/S) stamp slam", _hatch_grade_slam),
    SfxDef("hatch_s_grade", "SfxReveal", 0.84, 0.15, 0.0, "PERFECT S-GRADE! golden jackpot fanfare", _hatch_s_grade),
    SfxDef("hatch_egg_poke", "SfxReveal", 0.54, 0.06, 0.05, "Hatchery egg poke / tier preview boing", _hatch_egg_poke),

    # --- Atlas 4: SfxCombat (46) ---
    SfxDef("battle_wave_start", "SfxCombat", 0.64, 0.15, 0.0, "Wave / Story Round start action sting", _battle_wave_start),
    SfxDef("battle_wave_clear", "SfxCombat", 0.68, 0.15, 0.0, "Wave / Round cleared arpeggio chime", _battle_wave_clear),
    SfxDef("battle_boss_cutin", "SfxCombat", 0.86, 0.30, 0.0, "Boss Cut-In alarm klaxon + slam", _battle_boss_cutin),
    SfxDef("battle_boss_defeat", "SfxCombat", 0.84, 0.30, 0.0, "BOSS DEFEATED! victory fanfare", _battle_boss_defeat),
    SfxDef("battle_stage_clear", "SfxCombat", 0.86, 0.30, 0.0, "Story STAGE CLEAR! victory fanfare", _battle_stage_clear),
    SfxDef("battle_defeat", "SfxCombat", 0.78, 0.30, 0.0, "DEFEATED downward retro pitch-slide", _battle_defeat),
    SfxDef("battle_ult_ready", "SfxCombat", 0.56, 0.12, 0.02, "Hero Ultimate card charged READY ping", _battle_ult_ready),
    SfxDef("battle_ult_tap", "SfxCombat", 0.68, 0.08, 0.0, "Manual Ultimate card tap confirm zap", _battle_ult_tap),
    SfxDef("battle_ult_cutin", "SfxCombat", 0.78, 0.20, 0.0, "Hero Ultimate comic cut-in whoosh-slam", _battle_ult_cutin),
    SfxDef("battle_story_star", "SfxCombat", 0.72, 0.08, 0.0, "Story Result star award ding (1-3 pitch-up)", _battle_story_star),
    SfxDef("battle_loot_pop", "SfxCombat", 0.56, 0.05, 0.04, "Story enemy gear loot pop-out", _battle_loot_pop),
    SfxDef("battle_bag_bump", "SfxCombat", 0.50, 0.06, 0.03, "Flying gear / egg arrival bump on rail", _battle_bag_bump),
    SfxDef("battle_drop_special", "SfxCombat", 0.70, 0.12, 0.0, "Egg / Milestone / Emblem token drop chime", _battle_drop_special),
    # 16 basic attack archetypes
    SfxDef("atk_heavy_punch", "SfxCombat", 0.44, 0.055, 0.06, "Basic melee heavy smash / punch", _atk_heavy_punch),
    SfxDef("atk_shield_clang", "SfxCombat", 0.46, 0.06, 0.05, "Basic melee metal shield / hammer clang", _atk_shield_clang),
    SfxDef("atk_club_whack", "SfxCombat", 0.44, 0.055, 0.06, "Basic melee club / baton whack", _atk_club_whack),
    SfxDef("atk_blade_slash", "SfxCombat", 0.44, 0.055, 0.06, "Basic melee sword / katana / spear slash", _atk_blade_slash),
    SfxDef("atk_claw_rake", "SfxCombat", 0.44, 0.055, 0.06, "Basic melee feral / metallic claw rake", _atk_claw_rake),
    SfxDef("atk_electric_baton", "SfxCombat", 0.44, 0.06, 0.06, "Basic melee electric stun-baton zap", _atk_electric_baton),
    SfxDef("atk_agile_strike", "SfxCombat", 0.42, 0.055, 0.06, "Basic melee agile kick / speed punch", _atk_agile_strike),
    SfxDef("atk_elastic_whip", "SfxCombat", 0.44, 0.06, 0.06, "Basic melee elastic / vine whip snap", _atk_elastic_whip),
    SfxDef("atk_arrow_shot", "SfxCombat", 0.42, 0.055, 0.05, "Basic ranged bowstring arrow twang", _atk_arrow_shot),
    SfxDef("atk_gun_shot", "SfxCombat", 0.44, 0.055, 0.06, "Basic ranged pistol / autocannon crack", _atk_gun_shot),
    SfxDef("atk_blaster_pew", "SfxCombat", 0.42, 0.055, 0.06, "Basic ranged sci-fi plasma / repulsor pew", _atk_blaster_pew),
    SfxDef("atk_laser_zip", "SfxCombat", 0.44, 0.055, 0.05, "Basic ranged optic / plasma laser zip", _atk_laser_zip),
    SfxDef("atk_sonic_pulse", "SfxCombat", 0.42, 0.06, 0.05, "Basic ranged vibranium sonic pulse", _atk_sonic_pulse),
    SfxDef("atk_elemental_cast", "SfxCombat", 0.44, 0.06, 0.06, "Basic ranged fireball / lightning bolt cast", _atk_elemental_cast),
    SfxDef("atk_mystic_cast", "SfxCombat", 0.40, 0.06, 0.05, "Basic ranged mystic / psychic / orb cast", _atk_mystic_cast),
    SfxDef("atk_throw_heavy", "SfxCombat", 0.42, 0.06, 0.05, "Basic ranged thrown blade / metal / bomb lob", _atk_throw_heavy),
    # 17 combat impacts, defense, heals, deaths, statuses
    SfxDef("hit_normal", "SfxCombat", 0.40, 0.05, 0.07, "Standard combat hit impact", _hit_normal),
    SfxDef("hit_crit", "SfxCombat", 0.62, 0.07, 0.05, "Critical hit explosive metallic ping", _hit_crit),
    SfxDef("hit_strong", "SfxCombat", 0.46, 0.08, 0.04, "Origin-advantage STRONG! bonus chime", _hit_strong),
    SfxDef("hit_weak", "SfxCombat", 0.36, 0.08, 0.04, "Origin-disadvantage WEAK dull thud", _hit_weak),
    SfxDef("hit_miss", "SfxCombat", 0.40, 0.06, 0.06, "Blind / standard MISS whiff", _hit_miss),
    SfxDef("hit_mirage_dodge", "SfxCombat", 0.50, 0.07, 0.04, "Mirage decoy dodge poof-wink", _hit_mirage_dodge),
    SfxDef("hit_blocked", "SfxCombat", 0.50, 0.06, 0.05, "Shield / Barrier / Brace BLOCKED clank", _hit_blocked),
    SfxDef("hit_undying", "SfxCombat", 0.64, 0.12, 0.0, "Undying 1-HP save immortal bell", _hit_undying),
    SfxDef("bubble_pop", "SfxCombat", 0.58, 0.08, 0.04, "Force bubble / pet shield shatter pop", _bubble_pop),
    SfxDef("combat_heal", "SfxCombat", 0.44, 0.10, 0.04, "Combat Heal / Regen sparkle", _combat_heal),
    SfxDef("combat_revive", "SfxCombat", 0.76, 0.20, 0.0, "Fallen hero revived radiant fanfare", _combat_revive),
    SfxDef("death_enemy", "SfxCombat", 0.52, 0.06, 0.06, "Villain enemy KO crunch-poof", _death_enemy),
    SfxDef("death_boss", "SfxCombat", 0.86, 0.30, 0.0, "Boss cascading multi-explosion KO", _death_boss),
    SfxDef("death_hero", "SfxCombat", 0.68, 0.15, 0.0, "Hero K.O. descending power-down", _death_hero),
    SfxDef("status_dot_tick", "SfxCombat", 0.28, 0.09, 0.06, "Burn / Poison / Wither / Reflect DoT tick", _status_dot_tick),
    SfxDef("status_freeze_stun", "SfxCombat", 0.52, 0.10, 0.04, "Freeze / Stun / TimeStop hold inflicted", _status_freeze_stun),
    SfxDef("status_debuff", "SfxCombat", 0.40, 0.10, 0.04, "Debuff status applied downward cue", _status_debuff),
    SfxDef("status_buff", "SfxCombat", 0.42, 0.10, 0.04, "Buff status applied upward chime", _status_buff),

    # --- Atlas 5: SfxUltimates (36) ---
    SfxDef("ult_seismic_slam", "SfxUltimates", 0.84, 0.12, 0.03, "Seismic ground smash / boulder / quake", _ult_seismic_slam),
    SfxDef("ult_metal_charge", "SfxUltimates", 0.84, 0.12, 0.03, "Armored charge / shield / titanium haymaker", _ult_metal_charge),
    SfxDef("ult_arm_lock", "SfxUltimates", 0.58, 0.04, 0.04, "Mechanical arm-lock / chamber click", _ult_arm_lock),
    SfxDef("ult_feral_slash", "SfxUltimates", 0.80, 0.10, 0.04, "Feral claw lunge / bounding fury / kinetic slash", _ult_feral_slash),
    SfxDef("ult_blade_flurry", "SfxUltimates", 0.72, 0.06, 0.05, "Katana / spear / dagger / necrosword flurry", _ult_blade_flurry),
    SfxDef("ult_web_thwip", "SfxUltimates", 0.72, 0.07, 0.04, "Web-shooter THWIP! + swing zip", _ult_web_thwip),
    SfxDef("ult_organic_erupt", "SfxUltimates", 0.78, 0.10, 0.04, "Symbiote tendril / thorn lash / root snare", _ult_organic_erupt),
    SfxDef("ult_thunder_bolt", "SfxUltimates", 0.84, 0.10, 0.04, "Lightning bolt crash + thunder rumble", _ult_thunder_bolt),
    SfxDef("ult_electric_chain", "SfxUltimates", 0.74, 0.07, 0.04, "High-voltage shock chain arc", _ult_electric_chain),
    SfxDef("ult_energy_beam", "SfxUltimates", 0.86, 0.15, 0.02, "Sustained optic / binary / annihilation beam", _ult_energy_beam),
    SfxDef("ult_fire_tornado", "SfxUltimates", 0.82, 0.12, 0.03, "Roaring fire tornado / aerial wing storm", _ult_fire_tornado),
    SfxDef("ult_explosion_big", "SfxUltimates", 0.84, 0.10, 0.04, "Heavy explosive arrow / missile / bomb blast", _ult_explosion_big),
    SfxDef("ult_bomb_beep", "SfxUltimates", 0.60, 0.06, 0.03, "Pumpkin / ordnance urgent 2-beep fuse", _ult_bomb_beep),
    SfxDef("ult_cosmic_snap", "SfxUltimates", 0.90, 0.20, 0.0, "Gauntlet Titan iconic SNAP! + nova", _ult_cosmic_snap),
    SfxDef("ult_glitch_erase", "SfxUltimates", 0.76, 0.10, 0.04, "Digital chromatic glitch erasure", _ult_glitch_erase),
    SfxDef("ult_portal_rip", "SfxUltimates", 0.84, 0.12, 0.03, "Chaos portal dimensional tear / cube crush", _ult_portal_rip),
    SfxDef("ult_time_tick", "SfxUltimates", 0.76, 0.10, 0.03, "Clockwork time-rift tick-freeze", _ult_time_tick),
    SfxDef("ult_psychic_wave", "SfxUltimates", 0.76, 0.12, 0.03, "Telepathic mind-lock resonant wave", _ult_psychic_wave),
    SfxDef("ult_ricochet_bounce", "SfxUltimates", 0.68, 0.06, 0.05, "Billy club ricochet / ten rings bounce", _ult_ricochet_bounce),
    SfxDef("ult_mach_blitz", "SfxUltimates", 0.76, 0.08, 0.04, "Supersonic Mach Blitz Doppler pass", _ult_mach_blitz),
    SfxDef("ult_magnet_clang", "SfxUltimates", 0.82, 0.12, 0.03, "Magnetic hum + slamming iron sphere", _ult_magnet_clang),
    SfxDef("ult_ape_roar", "SfxUltimates", 0.84, 0.15, 0.02, "Great Ape Spirit primal spectral roar", _ult_ape_roar),
    SfxDef("ult_radiant_heal", "SfxUltimates", 0.76, 0.15, 0.0, "Empathic Bloom / Radiant Aegis celestial chord", _ult_radiant_heal),
    SfxDef("ult_time_rewind", "SfxUltimates", 0.78, 0.15, 0.0, "Time Loop reverse-clockwork shimmer", _ult_time_rewind),
    SfxDef("ult_reactor_dome", "SfxUltimates", 0.80, 0.15, 0.0, "Reactor Barrier VWOOM! + shield dome", _ult_reactor_dome),
    SfxDef("ult_bubble_bloop", "SfxUltimates", 0.70, 0.08, 0.04, "Force Bubbles crystalline BLOOP!", _ult_bubble_bloop),
    SfxDef("ult_elastic_boing", "SfxUltimates", 0.76, 0.12, 0.03, "Elastic Wall stretchy spring BOING!", _ult_elastic_boing),
    SfxDef("ult_radio_orders", "SfxUltimates", 0.74, 0.12, 0.0, "Field Orders / Pulse Overdrive tactical boost", _ult_radio_orders),
    SfxDef("ult_mirage_veil", "SfxUltimates", 0.74, 0.12, 0.0, "Trickster's Mirage shimmering illusion veil", _ult_mirage_veil),
    SfxDef("enemy_special_cast", "SfxUltimates", 0.74, 0.15, 0.03, "Enemy / Boss special flare & buff horn", _enemy_special_cast),
    SfxDef("pet_bark_cheer", "SfxUltimates", 0.68, 0.12, 0.03, "PizzaDog Slice Service happy bark + flip", _pet_bark_cheer),
    SfxDef("pet_swarm_buzz", "SfxUltimates", 0.68, 0.10, 0.04, "AntTony Buzz Brigade swarm buzz-sting", _pet_swarm_buzz),
    SfxDef("pet_heart_sync", "SfxUltimates", 0.68, 0.12, 0.0, "Lila Heart Sync double beep-beat + chime", _pet_heart_sync),
    SfxDef("pet_hub_lock", "SfxUltimates", 0.70, 0.12, 0.02, "Toofs Spare Wheels roll + HUB-LOCK clamp", _pet_hub_lock),
    SfxDef("pet_sonic_bark", "SfxUltimates", 0.74, 0.12, 0.02, "Ground Feedback Bark sonar whine + sonic blast", _pet_sonic_bark),
    SfxDef("pet_skill_generic", "SfxUltimates", 0.66, 0.12, 0.03, "Sidekick pet skill trigger chime", _pet_skill_generic),
]

ATLAS_ORDER = ["SfxUi", "SfxProgress", "SfxReveal", "SfxCombat", "SfxUltimates"]
