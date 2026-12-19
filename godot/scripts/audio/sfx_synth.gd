class_name SfxSynth
extends RefCounted
## Sintese de audio procedural (sem arquivos externos).
## Gera AudioStreamWAV 16-bit mono 22.05 kHz por demanda; AudioManager faz cache.

const RATE := 22050


static func create(id: String) -> AudioStreamWAV:
	match id:
		"gun_pistol": return _gunshot(0.30, 185.0, 1.0, 0.55)
		"gun_shotgun": return _gunshot(0.55, 92.0, 1.35, 0.35)
		"gun_smg": return _gunshot(0.18, 240.0, 0.75, 0.7)
		"gun_empty": return _click(0.05, 2400.0, 0.55)
		"reload": return _reload_sound()
		"melee_swing": return _whoosh(0.28, 0.9)
		"flesh_hit": return _flesh_hit(0.22, 1.0)
		"gore_splat": return _flesh_hit(0.35, 1.3)
		"footstep": return _footstep()
		"door_creak": return _door_creak()
		"door_slam": return _thud(0.30, 75.0, 1.0)
		"switch": return _switch()
		"pickup": return _pickup()
		"hit_wall": return _thud(0.14, 320.0, 0.6)
		"glass": return _glass()
		"heartbeat": return _heartbeat()
		"shell": return _shell()
		"ambient": return _ambient()
		"music_menu": return _music_menu()
		"ui_hover": return _click(0.035, 2600.0, 0.22)
		"ui_click": return _click(0.07, 1250.0, 0.5)
		"ui_back": return _click(0.08, 700.0, 0.45)
		"ragdoll_on": return _thud(0.18, 150.0, 0.8)
		"ragdoll_off": return _pickup()
		"whistle": return _whistle()
		"explosion": return _explosion()
	return _click(0.05, 1200.0, 0.3)


# ------------------------------------------------------------------ helpers

static func _rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


static func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


static func _add(dst: PackedFloat32Array, src: PackedFloat32Array, offset: int, gain: float) -> void:
	var n := dst.size()
	for i in src.size():
		var j := offset + i
		if j >= 0 and j < n:
			dst[j] += src[i] * gain


static func _loopify(samples: PackedFloat32Array, fade: int) -> PackedFloat32Array:
	var n := samples.size()
	if fade * 2 >= n:
		return samples
	var out := PackedFloat32Array()
	out.resize(n - fade)
	for i in n - fade:
		out[i] = samples[i]
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = samples[i] * w + samples[n - fade + i] * (1.0 - w)
	return out


static func _normalize(samples: PackedFloat32Array, peak: float = 0.92) -> PackedFloat32Array:
	var max_v := 0.0001
	for s in samples:
		max_v = maxf(max_v, absf(s))
	var k := peak / max_v
	for i in samples.size():
		samples[i] *= k
	return samples


# ------------------------------------------------------------------ geradores

static func _gunshot(dur: float, thump_hz: float, gain: float, brightness: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(int(thump_hz * 13.0) + 7)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.32)
		lp2 = lerpf(lp2, lp, 0.15)
		var crack := noise * exp(-t * 70.0) * brightness
		var body := lp * exp(-t * 11.0)
		var thump := sin(TAU * thump_hz * t) * exp(-t * 12.0)
		var tail := lp2 * exp(-t * 5.0) * 0.35
		var s := (crack * 0.6 + body * 0.85 + thump * 0.9 + tail) * gain
		out[i] = tanh(s * 1.6) * 0.85
	return _wav(_normalize(out, 0.9))


static func _click_pcm(dur: float, hz: float, gain: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(int(hz))
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 55.0)
		var s := sin(TAU * hz * t) * env * 0.5 + rng.randf_range(-1.0, 1.0) * exp(-t * 160.0) * 0.5
		out[i] = s * gain
	return out


static func _click(dur: float, hz: float, gain: float) -> AudioStreamWAV:
	return _wav(_click_pcm(dur, hz, gain))


static func _whoosh(dur: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(91)
	var lp := 0.0
	var hp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / dur
		var env := sin(PI * clampf(k, 0.0, 1.0))
		env = pow(env, 1.4)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.06 + 0.25 * env)
		hp = lp - hp * 0.15
		out[i] = hp * env * gain
	return _wav(_normalize(out, 0.55))


static func _flesh_hit(dur: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(44)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.12)
		var thump := sin(TAU * 85.0 * t) * exp(-t * 16.0)
		var squish := lp * exp(-t * 22.0)
		var s := (thump * 0.9 + squish * 0.8) * gain
		out[i] = tanh(s * 1.3) * 0.8
	return _wav(_normalize(out, 0.75))


static func _footstep() -> AudioStreamWAV:
	var dur := 0.12
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(randi() % 1000)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.2)
		var env := exp(-t * 38.0)
		var thump := sin(TAU * 95.0 * t) * exp(-t * 30.0)
		out[i] = (lp * 0.3 + thump * 0.55) * env
	return _wav(_normalize(out, 0.5))


static func _door_creak() -> AudioStreamWAV:
	var dur := 0.75
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var rng := _rng(371)
	for i in n:
		var t := float(i) / RATE
		var k := t / dur
		var f := lerpf(190.0, 92.0, k) * (1.0 + 0.04 * sin(t * 38.0))
		phase += TAU * f / RATE
		var env := sin(PI * clampf(k, 0.0, 1.0))
		var s := sin(phase) * 0.24 + sin(phase * 2.01) * 0.09 + sin(phase * 3.03) * 0.04
		s *= (0.55 + 0.45 * sin(t * 71.0))
		s += rng.randf_range(-1.0, 1.0) * 0.025
		out[i] = s * env
	return _wav(_normalize(out, 0.6))


static func _thud_pcm(dur: float, hz: float, gain: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(int(hz) + 3)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.1)
		var s := sin(TAU * hz * t) * exp(-t * 14.0) + lp * exp(-t * 30.0) * 0.4
		out[i] = s * gain
	return _normalize(out, 0.8)


static func _thud(dur: float, hz: float, gain: float) -> AudioStreamWAV:
	return _wav(_thud_pcm(dur, hz, gain))


static func _switch() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(0.18 * RATE))
	var a := _click_pcm(0.035, 2100.0, 0.8)
	var b := _click_pcm(0.05, 900.0, 0.5)
	_add(out, a, 0, 1.0)
	_add(out, b, int(0.045 * RATE), 1.0)
	return _wav(out)


static func _pickup() -> AudioStreamWAV:
	var dur := 0.3
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(620.0, 980.0, clampf(t / 0.12, 0.0, 1.0))
		var env := exp(-t * 12.0)
		var s := sin(TAU * f * t) * 0.4 + sin(TAU * f * 2.0 * t) * 0.12
		out[i] = s * env
	return _wav(_normalize(out, 0.5))


static func _reload_sound() -> AudioStreamWAV:
	var dur := 0.5
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(818)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * 1900.0 * t) * exp(-t * 42.0) * 0.28
		s += sin(TAU * 820.0 * t) * exp(-t * 26.0) * 0.2
		var t2 := maxf(t - 0.2, 0.0)
		if t2 > 0.0:
			s += sin(TAU * 1400.0 * t2) * exp(-t2 * 50.0) * 0.22
		s += rng.randf_range(-1.0, 1.0) * exp(-t * 80.0) * 0.16
		out[i] = s
	return _wav(_normalize(out, 0.45))


static func _shell() -> AudioStreamWAV:
	var dur := 0.22
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(77)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * 3400.0 * t) * exp(-t * 30.0) * 0.3
		s += sin(TAU * 5100.0 * t) * exp(-t * 45.0) * 0.2
		s += rng.randf_range(-1.0, 1.0) * exp(-t * 120.0) * 0.2
		out[i] = s
	return _wav(_normalize(out, 0.35))


static func _glass() -> AudioStreamWAV:
	var dur := 0.7
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(512)
	for i in n:
		var t := float(i) / RATE
		var s := rng.randf_range(-1.0, 1.0) * exp(-t * 16.0) * 0.5
		s += sin(TAU * 2800.0 * t) * exp(-t * 9.0) * 0.2
		s += sin(TAU * 4100.0 * t) * exp(-t * 14.0) * 0.15
		s += sin(TAU * 1500.0 * t) * exp(-t * 7.0) * 0.1
		out[i] = s
	return _wav(_normalize(out, 0.7))


static func _heartbeat() -> AudioStreamWAV:
	var dur := 0.9
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	var a := _thud_pcm(0.18, 62.0, 1.0)
	var b := _thud_pcm(0.14, 55.0, 0.7)
	_add(out, a, 0, 1.0)
	_add(out, b, int(0.2 * RATE), 1.0)
	return _wav(out)


static func _whistle() -> AudioStreamWAV:
	var dur := 0.5
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(700.0, 1200.0, t / dur)
		var env := sin(PI * t / dur)
		out[i] = sin(TAU * f * t) * env * 0.25
	return _wav(_normalize(out, 0.4))


static func _explosion() -> AudioStreamWAV:
	var dur := 1.2
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(901)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.08)
		var s := lp * exp(-t * 4.0) + sin(TAU * 45.0 * t) * exp(-t * 6.0)
		out[i] = tanh(s * 1.5)
	return _wav(_normalize(out, 0.9))


static func _ambient() -> AudioStreamWAV:
	var dur := 8.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var lfo := 0.5 + 0.5 * sin(TAU * 0.125 * t)
		var s := sin(TAU * 55.0 * t) * 0.05
		s += sin(TAU * 82.5 * t) * 0.03 * lfo
		s += sin(TAU * 110.0 * t) * 0.02
		s += sin(TAU * 27.5 * t) * 0.04
		s += sin(TAU * 220.0 * t) * 0.006 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
		out[i] = s
	var looped := _loopify(out, int(0.4 * RATE))
	return _wav(looped, true)


static func _music_menu() -> AudioStreamWAV:
	var dur := 12.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var freqs := [110.0, 130.81, 164.81, 220.0]
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * 55.0 * t) * 0.045
		for k in freqs.size():
			var f: float = freqs[k]
			var ph := TAU * f * t
			s += sin(ph) * 0.035
			s += sin(ph * 2.0) * 0.01
			s += sin(ph) * 0.012 * (0.5 + 0.5 * sin(TAU * 0.25 * t + float(k) * 1.3))
		var arp := fmod(t, 3.0)
		if arp < 0.7:
			var idx := int(t / 3.0) % freqs.size()
			var f2: float = freqs[idx] * 2.0
			s += sin(TAU * f2 * t) * 0.03 * (1.0 - arp / 0.7)
		out[i] = s
	var looped := _loopify(out, int(0.5 * RATE))
	return _wav(looped, true)
