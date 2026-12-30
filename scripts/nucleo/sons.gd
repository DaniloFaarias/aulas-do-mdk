class_name Sons
extends Node
## Sons feitos por código: vento, passos, coração, motor e chiado.
## Para usar gravação de verdade, ponha assets/sons/<nome>.ogg.

const HZ := 22050
var _tocadores := {}

func _ready() -> void:
	for nome in ["vento", "coracao", "motor", "chiado", "passo", "luz", "golpe", "batida", "buzina", "ponto"]:
		var t := AudioStreamPlayer.new()
		var arq := "res://assets/sons/%s.ogg" % nome
		t.stream = load(arq) if ResourceLoader.exists(arq) else _fazer(nome)
		t.volume_db = -80.0
		add_child(t)
		_tocadores[nome] = t
		if nome in ["vento", "coracao", "motor", "chiado"]:
			t.play()

func volume(nome: String, v: float) -> void:
	_tocadores[nome].volume_db = linear_to_db(clampf(v, 0.0001, 1.0))

func tom(nome: String, p: float) -> void:
	_tocadores[nome].pitch_scale = maxf(0.05, p)

func tocar(nome: String, v := 0.5, p := 1.0) -> void:
	volume(nome, v)
	tom(nome, p)
	_tocadores[nome].play()

func _fazer(nome: String) -> AudioStreamWAV:
	var dur: float = {"vento": 4.0, "coracao": 1.0, "motor": 0.5, "chiado": 1.5, "passo": 0.14, "luz": 0.9, "golpe": 0.5, "batida": 0.4, "buzina": 0.5, "ponto": 0.25}[nome]
	var n := int(HZ * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var g := 0.0
	var g2 := 0.0
	for i in n:
		var t := float(i) / HZ
		var k := t / dur
		var r := randf_range(-1.0, 1.0)
		g += (r - g) * 0.04
		g2 += (g - g2) * 0.04
		var s := 0.0
		match nome:
			"vento": s = g2 * 6.0 * (0.6 + 0.4 * sin(TAU * k)) * minf(1.0, minf(k, 1.0 - k) * 12.0)
			"coracao": s = sin(TAU * 52.0 * t) * (exp(-t * 16.0) + 0.7 * exp(-maxf(0.0, t - 0.28) * 16.0) * float(t > 0.28))
			"motor": s = 0.5 * (fposmod(t * 44.0, 1.0) - 0.5) + 0.3 * sin(TAU * 88.0 * t) + g * 0.8
			"chiado": s = r * 0.25 * (0.4 + 0.6 * float(fposmod(t * 7.0, 1.0) > 0.3)) + 0.08 * sin(TAU * 1900.0 * t)
			"passo": s = g * 3.0 * exp(-t * 34.0)
			"luz": s = (0.4 * sin(TAU * 120.0 * t) + 0.2 * r) * exp(-t * 4.0)
			"batida": s = (r * 0.8 + g * 3.0) * exp(-t * 12.0)
			"buzina": s = 0.25 * (signf(sin(TAU * 392.0 * t)) + signf(sin(TAU * 494.0 * t))) * minf(1.0, (dur - t) * 20.0)
			"ponto": s = 0.5 * sin(TAU * (660.0 if t < 0.1 else 990.0) * t) * exp(-t * 9.0)
			"golpe": s = (g * 4.0 + 0.6 * sin(TAU * 60.0 * t)) * exp(-t * 9.0)
		dados.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = dados
	if nome in ["vento", "coracao", "motor", "chiado"]:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w
