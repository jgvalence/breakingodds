import math
import os
import random
import struct
import wave


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUTPUT_DIR = os.path.join(ROOT, "data", "audio", "generated")
SAMPLE_RATE = 22050
random.seed(42)


def ensure_dir(path):
    os.makedirs(path, exist_ok=True)


def clamp(value, low=-1.0, high=1.0):
    return max(low, min(high, value))


def note_freq(note):
    return 440.0 * (2.0 ** ((note - 69) / 12.0))


def write_wav(path, samples):
    ensure_dir(os.path.dirname(path))
    pcm = bytearray()
    for sample in samples:
        value = int(clamp(sample) * 32767.0)
        pcm += struct.pack("<h", value)
    with wave.open(path, "wb") as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(SAMPLE_RATE)
        wav_file.writeframes(bytes(pcm))


def new_buffer(duration):
    return [0.0 for _ in range(int(duration * SAMPLE_RATE))]


def envelope(progress, duration, attack=0.01, decay=0.05, sustain=0.82, release=0.08):
    if duration <= 0.0:
        return 0.0
    release_start = max(0.0, duration - release)
    if progress < attack:
        return progress / max(attack, 1e-6)
    if progress < attack + decay:
        decay_pos = (progress - attack) / max(decay, 1e-6)
        return 1.0 + (sustain - 1.0) * decay_pos
    if progress < release_start:
        return sustain
    release_pos = (progress - release_start) / max(release, 1e-6)
    return sustain * max(0.0, 1.0 - release_pos)


def waveform(shape, phase):
    if shape == "triangle":
        return (2.0 / math.pi) * math.asin(math.sin(phase))
    if shape == "square":
        return 1.0 if math.sin(phase) >= 0.0 else -1.0
    if shape == "soft_square":
        return math.tanh(math.sin(phase) * 2.8)
    return math.sin(phase)


def add_tone(buffer, start, duration, frequency, amplitude=0.25, shape="sine", attack=0.01, decay=0.05, sustain=0.82, release=0.08, vibrato=0.0):
    start_index = max(0, int(start * SAMPLE_RATE))
    end_index = min(len(buffer), start_index + int(duration * SAMPLE_RATE))
    if end_index <= start_index:
        return
    for index in range(start_index, end_index):
        progress = (index - start_index) / SAMPLE_RATE
        env = envelope(progress, duration, attack, decay, sustain, release)
        freq = frequency * (1.0 + vibrato * math.sin(progress * 7.0 * 2.0 * math.pi))
        phase = progress * freq * 2.0 * math.pi
        buffer[index] += waveform(shape, phase) * amplitude * env


def add_noise_hit(buffer, start, duration, amplitude=0.3, lowpass=0.12, attack=0.002, release=0.12):
    start_index = max(0, int(start * SAMPLE_RATE))
    end_index = min(len(buffer), start_index + int(duration * SAMPLE_RATE))
    if end_index <= start_index:
        return
    filtered = 0.0
    for index in range(start_index, end_index):
        progress = (index - start_index) / SAMPLE_RATE
        env = envelope(progress, duration, attack, 0.02, 0.45, release)
        sample = random.uniform(-1.0, 1.0)
        filtered += (sample - filtered) * lowpass
        buffer[index] += filtered * amplitude * env


def add_click(buffer, start, amplitude=0.35):
    add_noise_hit(buffer, start, 0.035, amplitude=amplitude, lowpass=0.6, attack=0.001, release=0.02)


def add_kick(buffer, start, amplitude=0.42):
    duration = 0.18
    start_index = max(0, int(start * SAMPLE_RATE))
    end_index = min(len(buffer), start_index + int(duration * SAMPLE_RATE))
    for index in range(start_index, end_index):
        progress = (index - start_index) / SAMPLE_RATE
        env = envelope(progress, duration, 0.001, 0.02, 0.5, 0.12)
        freq = 72.0 - progress * 42.0
        phase = progress * freq * 2.0 * math.pi
        buffer[index] += math.sin(phase) * amplitude * env


def add_chord_pad(buffer, start, duration, notes, amplitude=0.08):
    for note in notes:
        add_tone(buffer, start, duration, note_freq(note), amplitude=amplitude, shape="triangle", attack=0.05, decay=0.2, sustain=0.72, release=0.2, vibrato=0.003)
        add_tone(buffer, start, duration, note_freq(note + 12), amplitude=amplitude * 0.3, shape="sine", attack=0.05, decay=0.2, sustain=0.7, release=0.22)


def normalize(samples, peak=0.88):
    highest = max(max(samples), abs(min(samples)), 1e-6)
    scale = peak / highest
    return [sample * scale for sample in samples]


def render_exploration():
    duration = 8.0
    beat = 0.5
    buffer = new_buffer(duration)
    chords = [
        [57, 60, 64, 67],
        [50, 53, 57, 60],
        [55, 59, 62, 65],
        [48, 52, 55, 59],
    ]
    bass = [45, 38, 43, 36]
    for bar in range(4):
        start = bar * 2.0
        add_chord_pad(buffer, start, 2.0, chords[bar], amplitude=0.06)
        for step in range(4):
            beat_start = start + step * beat
            add_tone(buffer, beat_start, 0.38, note_freq(bass[bar] + (12 if step == 2 else 0)), amplitude=0.12, shape="soft_square", attack=0.005, decay=0.04, sustain=0.65, release=0.08)
            add_noise_hit(buffer, beat_start + 0.25, 0.09, amplitude=0.04, lowpass=0.22)
    melody = [
        (0.5, 72), (1.0, 74), (1.5, 76), (2.5, 72),
        (3.0, 69), (3.5, 67), (4.5, 71), (5.0, 72),
        (5.5, 74), (6.5, 76), (7.0, 74), (7.5, 72),
    ]
    for start, note in melody:
        add_tone(buffer, start, 0.32, note_freq(note), amplitude=0.09, shape="sine", attack=0.01, decay=0.04, sustain=0.7, release=0.08, vibrato=0.005)
    return normalize(buffer)


def render_combat():
    duration = 8.0
    beat = 0.5
    buffer = new_buffer(duration)
    riff = [45, 45, 48, 43, 45, 45, 50, 43]
    for step, note in enumerate(riff * 2):
        start = step * beat
        add_tone(buffer, start, 0.22, note_freq(note), amplitude=0.17, shape="soft_square", attack=0.002, decay=0.03, sustain=0.55, release=0.06)
        add_tone(buffer, start, 0.22, note_freq(note + 12), amplitude=0.06, shape="triangle", attack=0.002, decay=0.03, sustain=0.45, release=0.06)
        add_click(buffer, start, amplitude=0.06)
        if step % 2 == 0:
            add_kick(buffer, start, amplitude=0.18)
    stabs = [(0.0, [57, 60, 64]), (2.0, [58, 62, 65]), (4.0, [55, 59, 62]), (6.0, [53, 57, 60])]
    for start, notes in stabs:
        add_chord_pad(buffer, start, 0.8, notes, amplitude=0.05)
    return normalize(buffer)


def render_boss():
    duration = 8.0
    beat = 0.5
    buffer = new_buffer(duration)
    drone_notes = [33, 36]
    for note in drone_notes:
        add_tone(buffer, 0.0, duration, note_freq(note), amplitude=0.08, shape="soft_square", attack=0.03, decay=0.2, sustain=0.8, release=0.25)
    for step in range(16):
        start = step * beat
        bass_note = 33 if step % 4 in [0, 1] else 36
        add_tone(buffer, start, 0.24, note_freq(bass_note), amplitude=0.2, shape="soft_square", attack=0.001, decay=0.02, sustain=0.52, release=0.05)
        if step % 2 == 0:
            add_kick(buffer, start, amplitude=0.22)
        add_noise_hit(buffer, start + 0.24, 0.08, amplitude=0.05, lowpass=0.28)
    stabs = [(1.0, [52, 55, 58]), (3.0, [50, 53, 57]), (5.0, [48, 52, 55]), (7.0, [47, 50, 53])]
    for start, notes in stabs:
        add_chord_pad(buffer, start, 0.42, notes, amplitude=0.07)
    return normalize(buffer)


def render_victory():
    duration = 3.0
    buffer = new_buffer(duration)
    notes = [72, 76, 79, 84]
    start = 0.0
    for note in notes:
        add_tone(buffer, start, 0.45, note_freq(note), amplitude=0.18, shape="triangle", attack=0.005, decay=0.04, sustain=0.72, release=0.12)
        start += 0.24
    add_chord_pad(buffer, 1.0, 1.6, [60, 64, 67, 71], amplitude=0.07)
    return normalize(buffer)


def render_defeat():
    duration = 3.0
    buffer = new_buffer(duration)
    notes = [57, 53, 50, 45]
    start = 0.0
    for note in notes:
        add_tone(buffer, start, 0.65, note_freq(note), amplitude=0.16, shape="soft_square", attack=0.004, decay=0.08, sustain=0.62, release=0.18)
        start += 0.35
    add_noise_hit(buffer, 1.2, 0.3, amplitude=0.05, lowpass=0.08)
    return normalize(buffer)


def render_ui_click():
    duration = 0.12
    buffer = new_buffer(duration)
    add_tone(buffer, 0.0, duration, 880.0, amplitude=0.12, shape="triangle", attack=0.001, decay=0.02, sustain=0.35, release=0.05)
    return normalize(buffer)


def render_room_enter():
    duration = 0.35
    buffer = new_buffer(duration)
    add_noise_hit(buffer, 0.0, duration, amplitude=0.08, lowpass=0.05)
    add_tone(buffer, 0.02, 0.24, 330.0, amplitude=0.11, shape="triangle", attack=0.003, decay=0.04, sustain=0.55, release=0.08)
    add_tone(buffer, 0.08, 0.18, 495.0, amplitude=0.09, shape="sine", attack=0.004, decay=0.04, sustain=0.5, release=0.08)
    return normalize(buffer)


def render_roll():
    duration = 0.38
    buffer = new_buffer(duration)
    for offset in [0.0, 0.06, 0.11, 0.18, 0.24]:
        add_click(buffer, offset, amplitude=0.12)
        add_noise_hit(buffer, offset, 0.06, amplitude=0.08, lowpass=0.4)
    add_tone(buffer, 0.22, 0.1, 180.0, amplitude=0.05, shape="triangle", attack=0.002, decay=0.02, sustain=0.45, release=0.03)
    return normalize(buffer)


def render_score_lock():
    duration = 0.38
    buffer = new_buffer(duration)
    add_click(buffer, 0.0, amplitude=0.1)
    add_tone(buffer, 0.0, 0.18, note_freq(76), amplitude=0.13, shape="triangle", attack=0.003, decay=0.03, sustain=0.7, release=0.05)
    add_tone(buffer, 0.1, 0.22, note_freq(83), amplitude=0.12, shape="sine", attack=0.004, decay=0.03, sustain=0.7, release=0.06)
    add_tone(buffer, 0.06, 0.2, note_freq(88), amplitude=0.07, shape="triangle", attack=0.003, decay=0.03, sustain=0.62, release=0.05)
    return normalize(buffer)


def render_score_bonus():
    duration = 0.42
    buffer = new_buffer(duration)
    add_click(buffer, 0.0, amplitude=0.08)
    for start, note in [(0.0, 79), (0.06, 83), (0.12, 86)]:
        add_tone(buffer, start, 0.16, note_freq(note), amplitude=0.1, shape="triangle", attack=0.002, decay=0.03, sustain=0.5, release=0.05)
    add_tone(buffer, 0.18, 0.18, note_freq(91), amplitude=0.09, shape="sine", attack=0.003, decay=0.03, sustain=0.55, release=0.05)
    return normalize(buffer)


def render_score_multiplier():
    duration = 0.48
    buffer = new_buffer(duration)
    add_noise_hit(buffer, 0.0, 0.08, amplitude=0.04, lowpass=0.35)
    for start, note in [(0.0, 71), (0.06, 76), (0.12, 83), (0.18, 88)]:
        add_tone(buffer, start, 0.2, note_freq(note), amplitude=0.1, shape="soft_square", attack=0.002, decay=0.03, sustain=0.58, release=0.05)
    add_tone(buffer, 0.18, 0.24, note_freq(95), amplitude=0.08, shape="sine", attack=0.004, decay=0.04, sustain=0.62, release=0.06)
    return normalize(buffer)


def render_score_jackpot():
    duration = 0.8
    buffer = new_buffer(duration)
    add_kick(buffer, 0.0, amplitude=0.24)
    add_noise_hit(buffer, 0.0, 0.18, amplitude=0.06, lowpass=0.18)
    add_chord_pad(buffer, 0.02, 0.52, [72, 76, 79, 84], amplitude=0.08)
    for start, note in [(0.0, 84), (0.08, 88), (0.16, 91), (0.24, 96)]:
        add_tone(buffer, start, 0.26, note_freq(note), amplitude=0.13, shape="triangle", attack=0.002, decay=0.04, sustain=0.72, release=0.08)
    return normalize(buffer)


def render_score_burn():
    duration = 0.28
    buffer = new_buffer(duration)
    add_tone(buffer, 0.0, 0.16, note_freq(62), amplitude=0.12, shape="soft_square", attack=0.002, decay=0.03, sustain=0.45, release=0.05)
    add_tone(buffer, 0.08, 0.18, note_freq(57), amplitude=0.1, shape="triangle", attack=0.002, decay=0.03, sustain=0.4, release=0.06)
    return normalize(buffer)


def render_target_break():
    duration = 0.78
    buffer = new_buffer(duration)
    add_kick(buffer, 0.0, amplitude=0.24)
    for start, note in [(0.0, 72), (0.08, 76), (0.16, 79), (0.22, 84)]:
        add_tone(buffer, start, 0.32, note_freq(note), amplitude=0.15, shape="triangle", attack=0.002, decay=0.04, sustain=0.75, release=0.08)
    add_tone(buffer, 0.28, 0.34, note_freq(91), amplitude=0.08, shape="sine", attack=0.003, decay=0.04, sustain=0.65, release=0.08)
    add_noise_hit(buffer, 0.0, 0.22, amplitude=0.06, lowpass=0.18)
    return normalize(buffer)


def render_round_clear():
    duration = 0.9
    buffer = new_buffer(duration)
    add_kick(buffer, 0.0, amplitude=0.18)
    add_chord_pad(buffer, 0.0, 0.7, [60, 64, 67, 72], amplitude=0.08)
    add_tone(buffer, 0.1, 0.56, note_freq(79), amplitude=0.12, shape="sine", attack=0.004, decay=0.05, sustain=0.75, release=0.08)
    add_tone(buffer, 0.22, 0.42, note_freq(84), amplitude=0.08, shape="triangle", attack=0.004, decay=0.05, sustain=0.7, release=0.07)
    return normalize(buffer)


def render_bank():
    duration = 0.38
    buffer = new_buffer(duration)
    add_tone(buffer, 0.0, 0.12, 1046.5, amplitude=0.1, shape="triangle", attack=0.001, decay=0.02, sustain=0.35, release=0.03)
    add_tone(buffer, 0.06, 0.18, 1318.5, amplitude=0.1, shape="triangle", attack=0.001, decay=0.02, sustain=0.35, release=0.04)
    add_click(buffer, 0.02, amplitude=0.08)
    add_tone(buffer, 0.14, 0.16, 1568.0, amplitude=0.07, shape="sine", attack=0.001, decay=0.02, sustain=0.32, release=0.04)
    return normalize(buffer)


def render_shop_buy():
    duration = 0.42
    buffer = new_buffer(duration)
    add_tone(buffer, 0.0, 0.14, note_freq(76), amplitude=0.1, shape="triangle", attack=0.001, decay=0.02, sustain=0.4, release=0.04)
    add_tone(buffer, 0.1, 0.14, note_freq(79), amplitude=0.1, shape="triangle", attack=0.001, decay=0.02, sustain=0.4, release=0.04)
    add_tone(buffer, 0.2, 0.18, note_freq(83), amplitude=0.12, shape="sine", attack=0.002, decay=0.03, sustain=0.5, release=0.05)
    return normalize(buffer)


def render_purge():
    duration = 0.42
    buffer = new_buffer(duration)
    add_noise_hit(buffer, 0.0, 0.2, amplitude=0.09, lowpass=0.08)
    add_tone(buffer, 0.04, 0.28, note_freq(55), amplitude=0.14, shape="soft_square", attack=0.002, decay=0.03, sustain=0.45, release=0.08)
    add_tone(buffer, 0.12, 0.22, note_freq(48), amplitude=0.1, shape="triangle", attack=0.003, decay=0.03, sustain=0.45, release=0.08)
    return normalize(buffer)


def render_event_pick():
    duration = 0.34
    buffer = new_buffer(duration)
    add_tone(buffer, 0.0, 0.2, note_freq(71), amplitude=0.1, shape="triangle", attack=0.002, decay=0.03, sustain=0.65, release=0.05)
    add_tone(buffer, 0.08, 0.18, note_freq(78), amplitude=0.09, shape="sine", attack=0.002, decay=0.03, sustain=0.65, release=0.05)
    return normalize(buffer)


def render_event_resolve():
    duration = 0.55
    buffer = new_buffer(duration)
    add_chord_pad(buffer, 0.0, 0.42, [64, 67, 71], amplitude=0.07)
    add_tone(buffer, 0.16, 0.24, note_freq(76), amplitude=0.1, shape="sine", attack=0.002, decay=0.04, sustain=0.7, release=0.06)
    return normalize(buffer)


def render_curse_gain():
    duration = 0.6
    buffer = new_buffer(duration)
    add_noise_hit(buffer, 0.0, 0.16, amplitude=0.07, lowpass=0.05)
    add_tone(buffer, 0.0, 0.4, note_freq(45), amplitude=0.16, shape="soft_square", attack=0.003, decay=0.05, sustain=0.52, release=0.1)
    add_tone(buffer, 0.1, 0.3, note_freq(52), amplitude=0.1, shape="triangle", attack=0.004, decay=0.04, sustain=0.48, release=0.09)
    return normalize(buffer)


def render_run_lost():
    duration = 0.8
    buffer = new_buffer(duration)
    for start, note in [(0.0, 57), (0.16, 53), (0.32, 50)]:
        add_tone(buffer, start, 0.34, note_freq(note), amplitude=0.14, shape="soft_square", attack=0.003, decay=0.05, sustain=0.42, release=0.08)
    add_noise_hit(buffer, 0.0, 0.2, amplitude=0.05, lowpass=0.09)
    return normalize(buffer)


FILES = {
    "music_exploration.wav": render_exploration,
    "music_combat.wav": render_combat,
    "music_boss.wav": render_boss,
    "music_victory.wav": render_victory,
    "music_defeat.wav": render_defeat,
    "sfx_ui_click.wav": render_ui_click,
    "sfx_room_enter.wav": render_room_enter,
    "sfx_roll.wav": render_roll,
    "sfx_score_lock.wav": render_score_lock,
    "sfx_score_bonus.wav": render_score_bonus,
    "sfx_score_multiplier.wav": render_score_multiplier,
    "sfx_score_jackpot.wav": render_score_jackpot,
    "sfx_score_burn.wav": render_score_burn,
    "sfx_target_break.wav": render_target_break,
    "sfx_round_clear.wav": render_round_clear,
    "sfx_bank.wav": render_bank,
    "sfx_shop_buy.wav": render_shop_buy,
    "sfx_purge.wav": render_purge,
    "sfx_event_pick.wav": render_event_pick,
    "sfx_event_resolve.wav": render_event_resolve,
    "sfx_curse_gain.wav": render_curse_gain,
    "sfx_run_lost.wav": render_run_lost,
}


def main():
    ensure_dir(OUTPUT_DIR)
    for file_name, renderer in FILES.items():
        write_wav(os.path.join(OUTPUT_DIR, file_name), renderer())
    print("Generated %d placeholder audio files in %s" % (len(FILES), OUTPUT_DIR))


if __name__ == "__main__":
    main()
