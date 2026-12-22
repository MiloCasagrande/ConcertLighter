#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Milo Casagrande
# SPDX-License-Identifier: MPL-2.0
"""
Acoustic Foley Sound Generator for Concert Lighter
Generates authentic, realistic sound effects for lighter & candle interactions:
- classic_ignite.mp3: Authentic Classic ignition (gritty spark wheel friction + pressurized butane hiss + soft flame combustion puff)
- flip_top_ignite.mp3: Authentic Flip-Top ignition (crisp heavy knurled strike + immediate naphtha wick combustion whuff)
- piezo_click.mp3: Utility Wand piezo electric spark snap + subtle gas rush
- candle_ignite.mp3: Wax Candle ignition (soft wooden match strike + gentle warm wick catch puff)
- flip_top_open.mp3: Flip-Top lid open with high metallic cam chime
- flip_top_close.mp3: Flip-Top lid snap shut with solid hollow metallic clack
- flame_extinguish.mp3: Soft breath/wind puff dissipation without pops

Encodes to high-quality MP3 via ffmpeg, ensuring assets remain lightweight (<25KB each).
"""

import math
import os
import random
import struct
import subprocess
import wave
import zlib

SAMPLE_RATE = 44100

class Biquad:
    """Second-order IIR filter for acoustic Foley DSP shaping."""
    def __init__(self, b0, b1, b2, a0, a1, a2):
        self.b0 = b0 / a0
        self.b1 = b1 / a0
        self.b2 = b2 / a0
        self.a1 = a1 / a0
        self.a2 = a2 / a0
        self.x1 = 0.0
        self.x2 = 0.0
        self.y1 = 0.0
        self.y2 = 0.0

    def process(self, x):
        y = (self.b0 * x + self.b1 * self.x1 + self.b2 * self.x2
             - self.a1 * self.y1 - self.a2 * self.y2)
        self.x2 = self.x1
        self.x1 = x
        self.y2 = self.y1
        self.y1 = y
        return y

    def filter_buffer(self, samples):
        return [self.process(s) for s in samples]


def create_lowpass(f0, q=0.707, sr=SAMPLE_RATE):
    w0 = 2.0 * math.pi * f0 / sr
    cos_w0 = math.cos(w0)
    alpha = math.sin(w0) / (2.0 * q)
    b0 = (1.0 - cos_w0) / 2.0
    b1 = 1.0 - cos_w0
    b2 = (1.0 - cos_w0) / 2.0
    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha
    return Biquad(b0, b1, b2, a0, a1, a2)


def create_highpass(f0, q=0.707, sr=SAMPLE_RATE):
    w0 = 2.0 * math.pi * f0 / sr
    cos_w0 = math.cos(w0)
    alpha = math.sin(w0) / (2.0 * q)
    b0 = (1.0 + cos_w0) / 2.0
    b1 = -(1.0 + cos_w0)
    b2 = (1.0 + cos_w0) / 2.0
    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha
    return Biquad(b0, b1, b2, a0, a1, a2)


def create_bandpass(f0, q=2.0, sr=SAMPLE_RATE):
    w0 = 2.0 * math.pi * f0 / sr
    cos_w0 = math.cos(w0)
    alpha = math.sin(w0) / (2.0 * q)
    b0 = alpha
    b1 = 0.0
    b2 = -alpha
    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha
    return Biquad(b0, b1, b2, a0, a1, a2)


class PinkNoise:
    """Paul Kellet's refined pink noise filter for turbulent air acoustics."""
    def __init__(self):
        self.b0 = 0.0
        self.b1 = 0.0
        self.b2 = 0.0
        self.b3 = 0.0
        self.b4 = 0.0
        self.b5 = 0.0
        self.b6 = 0.0

    def next_sample(self):
        white = random.uniform(-1.0, 1.0)
        self.b0 = 0.99886 * self.b0 + white * 0.0555179
        self.b1 = 0.99332 * self.b1 + white * 0.0750759
        self.b2 = 0.96900 * self.b2 + white * 0.1538520
        self.b3 = 0.86650 * self.b3 + white * 0.3104856
        self.b4 = 0.55000 * self.b4 + white * 0.5329522
        self.b5 = -0.7616 * self.b5 - white * 0.0168980
        pink = self.b0 + self.b1 + self.b2 + self.b3 + self.b4 + self.b5 + self.b6 + white * 0.5362
        self.b6 = white * 0.115926
        return pink * 0.11


def generate_white_noise(num_samples):
    return [random.uniform(-1.0, 1.0) for _ in range(num_samples)]


def generate_pink_noise(num_samples):
    pn = PinkNoise()
    return [pn.next_sample() for _ in range(num_samples)]


def smooth_envelope(samples, attack_samples, release_samples):
    """Applies a smooth cosine-tapered attack and release envelope to prevent clicks."""
    n = len(samples)
    out = list(samples)
    for i in range(min(attack_samples, n)):
        factor = 0.5 * (1.0 - math.cos(math.pi * i / attack_samples))
        out[i] *= factor
    for i in range(min(release_samples, n)):
        idx = n - 1 - i
        factor = 0.5 * (1.0 - math.cos(math.pi * i / release_samples))
        out[idx] *= factor
    return out


def normalize_and_clamp(samples, target_peak=0.92):
    peak = max(abs(s) for s in samples) if samples else 0.0
    if peak > 1e-6:
        factor = target_peak / peak
        return [max(-1.0, min(1.0, s * factor)) for s in samples]
    return samples


def save_wav(samples, filename, sr=SAMPLE_RATE):
    norm = normalize_and_clamp(samples)
    with wave.open(filename, 'wb') as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        raw_data = struct.pack(f'<{len(norm)}h', *[int(s * 32767.0) for s in norm])
        wf.writeframes(raw_data)


def wav_to_mp3(wav_path, mp3_path, bitrate='96k'):
    cmd = [
        'ffmpeg', '-y',
        '-i', wav_path,
        '-codec:a', 'libmp3lame',
        '-b:a', bitrate,
        '-ar', str(SAMPLE_RATE),
        '-ac', '1',
        mp3_path
    ]
    try:
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)


# ----------------------------------------------------------------------
# Foley Component Generators
# ----------------------------------------------------------------------

def generate_flint_scrape_layer(duration=0.12, center_freq=4200.0, rasp_intensity=1.0):
    """
    Models the gritty, raspy micro-friction of serrated steel wheel against flint.
    Combines high-mid bandpassed noise with irregular micro-impulse bursts (serration teeth).
    """
    num_samples = int(duration * SAMPLE_RATE)
    # Bandpass noise layer
    noise = generate_white_noise(num_samples)
    bp1 = create_bandpass(center_freq, q=2.8)
    bp2 = create_bandpass(center_freq * 1.25, q=3.5)
    filtered = [bp1.process(n) + 0.5 * bp2.process(n) for n in noise]

    # Tooth scrape micro-bursts (simulating teeth hitting flint at ~180-260 Hz)
    out = [0.0] * num_samples
    tooth_period = int(SAMPLE_RATE / 220)
    for i in range(num_samples):
        # Progress along scrape (pressure peaks mid-scrape)
        p = i / num_samples
        env = math.sin(math.pi * p) ** 1.3
        # Tooth transient jitter
        tooth_pulse = 1.0 if (i % tooth_period) < 8 else 0.2
        # Micro crackle / spark spikes
        crackle = 2.2 * random.uniform(0.5, 1.0) if random.random() < 0.08 else 0.0
        out[i] = (filtered[i] * env * tooth_pulse + crackle * env) * rasp_intensity

    return out


def generate_gas_hiss_layer(duration=0.25, start_time=0.04):
    """
    Models pressurized butane gas escaping through the valve nozzle (~4.5kHz - 8.5kHz airy hiss).
    """
    total_samples = int((start_time + duration) * SAMPLE_RATE)
    start_sample = int(start_time * SAMPLE_RATE)
    dur_samples = int(duration * SAMPLE_RATE)

    white = generate_white_noise(dur_samples)
    hp = create_highpass(4200.0, q=0.707)
    bp = create_bandpass(6200.0, q=1.5)
    lp = create_lowpass(9000.0, q=0.707)

    hiss_body = [lp.process(hp.process(w)) + 0.4 * bp.process(w) for w in white]

    out = [0.0] * total_samples
    for i in range(dur_samples):
        p = i / dur_samples
        # Quick ramp up when valve presses, steady hiss, then gentle drop
        if p < 0.15:
            env = p / 0.15
        elif p < 0.65:
            env = 1.0
        else:
            env = 1.0 - (p - 0.65) / 0.35
        out[start_sample + i] = hiss_body[i] * env * 0.45

    return out


def generate_combustion_whoosh(duration=0.22, low_cutoff=280.0, mid_center=850.0, weight_low=0.7, weight_mid=0.5):
    """
    Models realistic flame combustion: aerodynamic turbulent air expansion.
    NO sine sweeps! Pure colored noise shaped by acoustic low-end displacement and mid-range rush.
    """
    num_samples = int(duration * SAMPLE_RATE)
    pink = generate_pink_noise(num_samples)
    white = generate_white_noise(num_samples)

    # Low-end air displacement puff (100Hz - 320Hz)
    lp1 = create_lowpass(low_cutoff, q=1.2)
    lp2 = create_lowpass(low_cutoff * 1.3, q=0.8)
    low_puff = [lp2.process(lp1.process(p)) for p in pink]

    # Mid turbulent combustion air (600Hz - 1400Hz)
    bp1 = create_bandpass(mid_center, q=1.6)
    mid_rush = [bp1.process(w) for w in white]

    out = [0.0] * num_samples
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Attack ~15ms, smooth decay over duration
        if t < 0.018:
            env = (t / 0.018) ** 1.8
        else:
            decay_t = (t - 0.018) / (duration - 0.018)
            env = math.exp(-3.8 * decay_t)

        sample = (low_puff[i] * weight_low + mid_rush[i] * weight_mid) * env
        out[i] = sample

    return smooth_envelope(out, 64, 256)


# ----------------------------------------------------------------------
# Master Sound Builders
# ----------------------------------------------------------------------

def build_bic_ignite():
    """
    Classic Lighter Ignition:
    1. Serrated spark wheel friction rasp (t=0.00 to 0.11s)
    2. Pressurized butane gas valve hiss (t=0.04 to 0.28s)
    3. Soft butane flame combustion puff (t=0.09 to 0.33s)
    Total duration: ~0.35s
    """
    total_dur = 0.35
    total_samples = int(total_dur * SAMPLE_RATE)
    buffer = [0.0] * total_samples

    # 1. Flint scrape layer
    flint = generate_flint_scrape_layer(duration=0.11, center_freq=4400.0, rasp_intensity=0.85)
    for i, s in enumerate(flint):
        if i < total_samples:
            buffer[i] += s * 0.9

    # 2. Butane gas hiss layer
    hiss = generate_gas_hiss_layer(duration=0.24, start_time=0.035)
    for i, s in enumerate(hiss):
        if i < total_samples:
            buffer[i] += s * 0.75

    # 3. Soft butane combustion puff (starts ~0.088s when spark meets gas)
    combustion = generate_combustion_whoosh(
        duration=0.24,
        low_cutoff=320.0,
        mid_center=920.0,
        weight_low=0.75,
        weight_mid=0.55
    )
    comb_offset = int(0.088 * SAMPLE_RATE)
    for i, s in enumerate(combustion):
        idx = comb_offset + i
        if idx < total_samples:
            buffer[idx] += s * 1.05

    return smooth_envelope(buffer, 64, 400)


def build_flip_top_ignite():
    """
    Flip-Top Lighter Ignition:
    1. Sharp heavy knurled flint wheel strike (mechanical rasp + firm metallic click)
    2. Immediate naphtha wick combustion 'whuff' (heavier, deeper resonant hollow combustion)
    Total duration: ~0.32s
    """
    total_dur = 0.32
    total_samples = int(total_dur * SAMPLE_RATE)
    buffer = [0.0] * total_samples

    # 1. Knurled wheel flick (shorter, crisper, more metallic than Classic)
    strike_dur = 0.055
    strike_samples = int(strike_dur * SAMPLE_RATE)
    noise = generate_white_noise(strike_samples)
    bp_knurl = create_bandpass(3400.0, q=3.2)
    bp_metal = create_bandpass(2100.0, q=4.5)

    for i in range(strike_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-55.0 * t)
        rasp = bp_knurl.process(noise[i]) * 1.1 + bp_metal.process(noise[i]) * 0.8
        # Metal click transient at start of flick
        click = math.sin(2.0 * math.pi * 3200.0 * t) * math.exp(-220.0 * t) * 0.6
        buffer[i] += (rasp + click) * env * 1.2

    # 2. Naphtha wick combustion whuff (ignites fast at ~0.042s)
    # Naphtha combustion has a lower resonant acoustic body coloration from the chimney casing
    comb_dur = 0.26
    combustion = generate_combustion_whoosh(
        duration=comb_dur,
        low_cutoff=240.0,       # Deeper low-end air displacement
        mid_center=720.0,       # Hollow cavity resonance
        weight_low=0.95,        # Heavy hollow whuff
        weight_mid=0.45
    )
    # Chimney cavity resonance overtone (damped ~820 Hz acoustic chamber coloration)
    chimney_bp = create_bandpass(820.0, q=2.4)
    comb_offset = int(0.042 * SAMPLE_RATE)
    for i, s in enumerate(combustion):
        idx = comb_offset + i
        if idx < total_samples:
            body_res = chimney_bp.process(s) * 0.4
            buffer[idx] += (s + body_res) * 1.15

    return smooth_envelope(buffer, 48, 350)


def build_flint_strike():
    """Standalone flint wheel scrape (~0.13s)."""
    flint = generate_flint_scrape_layer(duration=0.13, center_freq=4100.0, rasp_intensity=1.0)
    return smooth_envelope(flint, 48, 256)


def build_flame_ignite():
    """
    Standalone combustion whoosh (~0.26s).
    Pure turbulent aerodynamic combustion noise without any sine bubbles.
    """
    whoosh = generate_combustion_whoosh(
        duration=0.26,
        low_cutoff=310.0,
        mid_center=880.0,
        weight_low=0.85,
        weight_mid=0.60
    )
    return smooth_envelope(whoosh, 64, 300)


def build_flip_top_open():
    """
    Flip-Top Lid Open:
    Iconic Flip-Top cam chime: spring cam release click + resonant lid chime (~4.2kHz and ~6.8kHz).
    Duration: ~0.26s
    """
    dur = 0.26
    num_samples = int(dur * SAMPLE_RATE)
    out = [0.0] * num_samples

    # Cam flick click at t=0
    click_dur = int(0.008 * SAMPLE_RATE)
    white = generate_white_noise(click_dur)
    bp_click = create_bandpass(2800.0, q=3.0)
    for i in range(click_dur):
        t = i / SAMPLE_RATE
        click_env = math.exp(-350.0 * t)
        out[i] += bp_click.process(white[i]) * click_env * 1.4

    # High resonant lid chime (physical modal synthesis of stamped metal lid)
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Mode 1: ~4250 Hz (tau ~ 0.065s)
        mode1 = math.sin(2.0 * math.pi * 4250.0 * t) * math.exp(-t / 0.065) * 0.70
        # Mode 2: ~6820 Hz (tau ~ 0.045s)
        mode2 = math.sin(2.0 * math.pi * 6820.0 * t + 0.4) * math.exp(-t / 0.045) * 0.45
        # Mode 3: ~1850 Hz body clink (tau ~ 0.025s)
        mode3 = math.sin(2.0 * math.pi * 1850.0 * t + 1.1) * math.exp(-t / 0.025) * 0.35

        out[i] += (mode1 + mode2 + mode3) * 0.85

    return smooth_envelope(out, 32, 256)


def build_flip_top_close():
    """
    Flip-Top Lid Close:
    Hollow metal snap shut. Immediate damped mechanical clack without ringing chime.
    Duration: ~0.16s
    """
    dur = 0.16
    num_samples = int(dur * SAMPLE_RATE)
    white = generate_white_noise(num_samples)
    out = [0.0] * num_samples

    # Rim strike metal transient (~3300 Hz)
    bp_rim = create_bandpass(3300.0, q=4.0)
    # Hollow casing body resonance (~920 Hz)
    bp_body = create_bandpass(920.0, q=2.2)

    for i in range(num_samples):
        t = i / SAMPLE_RATE
        env_rim = math.exp(-120.0 * t)
        env_body = math.exp(-55.0 * t)
        rim = bp_rim.process(white[i]) * env_rim * 1.1
        body = bp_body.process(white[i]) * env_body * 1.3
        # Fast initial metal impact tick
        tick = math.sin(2.0 * math.pi * 2400.0 * t) * math.exp(-400.0 * t) * 0.7
        out[i] = (rim + body + tick) * 0.9

    return smooth_envelope(out, 24, 256)


def build_flame_extinguish():
    """
    Flame Extinguish:
    Soft breath / wind puff dissipation.
    Airy turbulence fading out smoothly, completely zero pops or clicks.
    Duration: ~0.22s
    """
    dur = 0.22
    num_samples = int(dur * SAMPLE_RATE)
    pink = generate_pink_noise(num_samples)
    bp = create_bandpass(680.0, q=1.4)
    lp = create_lowpass(1200.0, q=0.707)

    out = [0.0] * num_samples
    for i in range(num_samples):
        t = i / SAMPLE_RATE
        # Gentle breath swell then soft decay
        if t < 0.035:
            env = math.sin(math.pi * 0.5 * (t / 0.035))
        else:
            decay_t = (t - 0.035) / (dur - 0.035)
            env = math.exp(-3.2 * decay_t)
        filtered = lp.process(bp.process(pink[i]))
        out[i] = filtered * env * 1.1

    return smooth_envelope(out, 128, 400)


def build_piezo_click():
    """
    Piezo Utility Wand Ignition:
    1. Sharp spring-loaded piezo hammer strike and electric spark crack (~0.00 to 0.03s)
    2. Soft pressurized gas rush & subtle flame catch (~0.02 to 0.14s)
    Duration: ~0.14s
    """
    dur = 0.14
    num_samples = int(dur * SAMPLE_RATE)
    out = [0.0] * num_samples
    white = generate_white_noise(num_samples)

    bp_snap = create_bandpass(4200.0, q=4.5)
    bp_body = create_bandpass(1600.0, q=2.5)

    for i in range(num_samples):
        t = i / SAMPLE_RATE
        click_env = math.exp(-320.0 * t)
        snap = bp_snap.process(white[i]) * click_env * 1.5
        body = bp_body.process(white[i]) * click_env * 0.8
        spark = math.sin(2.0 * math.pi * 5400.0 * t) * math.exp(-600.0 * t) * 0.6
        out[i] += snap + body + spark

    gas_offset = int(0.018 * SAMPLE_RATE)
    gas_dur = dur - 0.018
    gas_whoosh = generate_combustion_whoosh(
        duration=gas_dur,
        low_cutoff=300.0,
        mid_center=950.0,
        weight_low=0.4,
        weight_mid=0.5,
    )
    for i, s in enumerate(gas_whoosh):
        idx = gas_offset + i
        if idx < num_samples:
            out[idx] += s * 0.7

    return smooth_envelope(out, 24, 256)


def build_candle_ignite():
    """
    Wax Candle Ignition:
    1. Soft wooden match strike rasp (t=0.00 to 0.07s)
    2. Gentle warm wick catch combustion puff (t=0.045 to 0.27s)
    Total duration: ~0.29s
    """
    total_dur = 0.29
    total_samples = int(total_dur * SAMPLE_RATE)
    buffer = [0.0] * total_samples

    # 1. Soft dry wooden match strike rasp (warmer and softer than metallic flint)
    strike_dur = 0.07
    strike_samples = int(strike_dur * SAMPLE_RATE)
    noise = generate_white_noise(strike_samples)
    bp_wood = create_bandpass(3100.0, q=2.2)
    bp_grit = create_bandpass(4300.0, q=3.0)

    for i in range(strike_samples):
        p = i / strike_samples
        env = (math.sin(math.pi * p) ** 1.2) * math.exp(-1.2 * p)
        rasp = bp_wood.process(noise[i]) * 0.75 + bp_grit.process(noise[i]) * 0.45
        crackle = 1.1 * random.uniform(0.4, 0.9) if random.random() < 0.04 else 0.0
        buffer[i] += (rasp + crackle * 0.35) * env * 0.75

    # 2. Gentle warm wick catch puff
    comb_offset = int(0.045 * SAMPLE_RATE)
    combustion = generate_combustion_whoosh(
        duration=0.22,
        low_cutoff=260.0,
        mid_center=760.0,
        weight_low=0.55,
        weight_mid=0.45,
    )
    for i, s in enumerate(combustion):
        idx = comb_offset + i
        if idx < total_samples:
            buffer[idx] += s * 0.9

    return smooth_envelope(buffer, 64, 320)


# ----------------------------------------------------------------------
# Generation Driver
# ----------------------------------------------------------------------

SOUNDS = {
    'classic_ignite': build_bic_ignite,
    'flip_top_ignite': build_flip_top_ignite,
    'piezo_click': build_piezo_click,
    'candle_ignite': build_candle_ignite,
    'flip_top_open': build_flip_top_open,
    'flip_top_close': build_flip_top_close,
    'flame_extinguish': build_flame_extinguish,
}

def main():
    target_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio'))
    os.makedirs(target_dir, exist_ok=True)

    print(f"Generating realistic Foley audio assets into {target_dir}...")
    total_size = 0

    for name, generator in SOUNDS.items():
        # candle_ignite has its own seed; the others keep the one they shipped with.
        offset = zlib.crc32(name.encode('utf-8')) if name == 'candle_ignite' else len(name)
        random.seed(42 + offset)
        samples = generator()
        wav_path = os.path.join(target_dir, f"{name}.wav")
        mp3_path = os.path.join(target_dir, f"{name}.mp3")

        save_wav(samples, wav_path)
        wav_to_mp3(wav_path, mp3_path)

        size_kb = os.path.getsize(mp3_path) / 1024.0
        total_size += size_kb
        print(f"  ✓ {name}.mp3: {size_kb:.2f} KB ({len(samples)/SAMPLE_RATE:.2f}s)")

    print(f"Total audio assets size: {total_size:.2f} KB (Requirement: <150 KB)")


if __name__ == '__main__':
    main()
