class_name Sons
extends Node
## Sons do jogo. Se existe assets/sons/<nome>.ogg, toca o arquivo; senão, faz por código.
## A origem de cada arquivo está em assets/CREDITOS.md.

const HZ := 22050
const LACOS := ["vento", "coracao", "motor", "motor_moto", "pneu", "sirene", "chiado", "mar", "trem"]  ## tocam sem parar; só o volume muda
const ARMAS := ["tiro", "escopeta", "matraca", "fuzil", "vazio", "recarrega", "bomba_escopeta", "estouro", "pavio", "ploft", "vidro", "gude", "elastico", "arremesso", "tacada", "jato", "compra", "ricochete", "sininho"]
const MOTORES := 3        ## quantos carros da rua se ouvem ao mesmo tempo
var _tocadores := {}
var _rua: Array[AudioStreamPlayer3D] = []   ## os últimos são da sirene

func _ready() -> void:
	for nome in LACOS + ["passo", "luz", "golpe", "batida", "buzina", "ponto", "poder", "sumir", "gelo", "trovao", "asas", "batidao", "vento_giro", "respingo", "bracada", "bolhas", "apito", "sino", "nitro"] + ARMAS:
		var t := AudioStreamPlayer.new()
		var arq := "res://assets/%s/%s.ogg" % ["armas/sons" if nome in ARMAS else "sons", nome]
		t.stream = load(arq) if ResourceLoader.exists(arq) else _fazer(nome)
		if t.stream is AudioStreamOggVorbis:
			t.stream.loop = nome in LACOS
		t.volume_db = -80.0
		add_child(t)
		_tocadores[nome] = t
		if nome in LACOS and not nome in ["sirene", "trem"]:
			t.play()
	for i in MOTORES + 1:
		var t := AudioStreamPlayer3D.new()
		t.stream = _tocadores["motor" if i < MOTORES else "sirene"].stream
		t.unit_size = 5.0 if i < MOTORES else 12.0
		t.max_distance = 45.0 if i < MOTORES else 140.0
		t.volume_db = -80.0
		add_child(t)
		_rua.append(t)

static func giro_do_motor(c: Carro) -> float:
	## Tom do motor: sobe dentro da marcha e cai na troca. Cada carro tem o seu "tom" nos dados.
	var marcha: float = c.dados.vmax / 4.0
	var v := absf(c.velocidade)
	var qual := minf(floorf(v / marcha), 3.0)
	var dentro := clampf(v / marcha - qual, 0.0, 1.0)
	return c.dados.tom * (0.6 + v / c.dados.vmax * 0.5 + dentro * (0.75 - qual * 0.1))

func rua(carros: Array, viaturas: Array[Carro], ouvinte: Vector3, dt: float) -> void:
	## Motores dos carros mais perto e a sirene da viatura mais perto, vindo do lugar certo.
	var d := func(c: Carro) -> float: return c.global_position.distance_squared_to(ouvinte)
	var perto := carros.filter(func(c: Carro) -> bool: return d.call(c) < 2000.0)
	perto.sort_custom(func(a: Carro, b: Carro) -> bool: return d.call(a) < d.call(b))
	var vi: Carro = null
	for c in viaturas:
		if not vi or d.call(c) < d.call(vi):
			vi = c
	for i in _rua.size():
		var c: Carro = vi if i == MOTORES else (perto[i] if i < perto.size() else null)
		var t := _rua[i]
		if not c:
			t.stop()
			continue
		if not t.playing:
			t.play()
		t.global_position = c.global_position + Vector3(0, 0.6, 0)
		t.volume_db = -7.0 if i < MOTORES else -5.0
		if i < MOTORES:
			t.pitch_scale = lerpf(t.pitch_scale, giro_do_motor(c), 1.0 - exp(-dt * 6.0))

func volume(nome: String, v: float) -> void:
	_tocadores[nome].volume_db = linear_to_db(clampf(v, 0.0001, 1.0))

static func abafar(sim: bool) -> void:
	## Debaixo da água só se ouve o grave.
	if AudioServer.get_bus_effect_count(0) == 0:
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 480.0
		AudioServer.add_bus_effect(0, f)
	AudioServer.set_bus_effect_enabled(0, 0, sim)

func tom(nome: String, p: float) -> void:
	_tocadores[nome].pitch_scale = maxf(0.05, p)

func tocar(nome: String, v := 0.5, p := 1.0) -> void:
	volume(nome, v)
	tom(nome, p)
	_tocadores[nome].play()

func _fazer(nome: String) -> AudioStreamWAV:
	var dur: float = {"vento": 4.0, "coracao": 1.0, "motor": 0.5, "motor_moto": 0.5, "pneu": 0.5, "sirene": 1.6, "chiado": 1.5, "passo": 0.14, "luz": 0.9, "golpe": 0.5, "batida": 0.4, "buzina": 0.5, "ponto": 0.25, "poder": 0.6, "sumir": 0.6, "gelo": 0.7, "trovao": 0.8, "asas": 1.0, "batidao": 1.6, "vento_giro": 0.6, "mar": 9.0, "trem": 1.2, "respingo": 0.7, "bracada": 0.55, "bolhas": 0.8, "apito": 2.4, "sino": 0.55, "nitro": 1.6}[nome]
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
			"sirene": s = 0.22 * signf(sin(TAU * (620.0 if k < 0.5 else 465.0) * t)) + 0.12 * sin(TAU * (1240.0 if k < 0.5 else 930.0) * t)
			"pneu": s = r * 0.2
			"motor", "motor_moto": s = 0.5 * (fposmod(t * 44.0, 1.0) - 0.5) + 0.3 * sin(TAU * 88.0 * t) + g * 0.8
			"chiado": s = r * 0.25 * (0.4 + 0.6 * float(fposmod(t * 7.0, 1.0) > 0.3)) + 0.08 * sin(TAU * 1900.0 * t)
			"passo": s = g * 3.0 * exp(-t * 34.0)
			"luz": s = (0.4 * sin(TAU * 120.0 * t) + 0.2 * r) * exp(-t * 4.0)
			"batida": s = (r * 0.8 + g * 3.0) * exp(-t * 12.0)
			"buzina": s = 0.25 * (signf(sin(TAU * 392.0 * t)) + signf(sin(TAU * 494.0 * t))) * minf(1.0, (dur - t) * 20.0)
			"ponto": s = 0.5 * sin(TAU * (660.0 if t < 0.1 else 990.0) * t) * exp(-t * 9.0)
			"poder": s = 0.3 * sin(TAU * (300.0 + 500.0 * k) * t) * sin(PI * k) + 0.15 * sin(TAU * (600.0 + 1000.0 * k) * t) * sin(PI * k)
			"sumir": s = 0.35 * sin(TAU * (700.0 - 500.0 * k) * t) * (1.0 - k) + g * 1.5 * sin(PI * k)
			"gelo": s = (0.25 * sin(TAU * 1760.0 * t) + 0.2 * sin(TAU * 2637.0 * t) + r * 0.3 * float(fposmod(t * 23.0, 1.0) < 0.2)) * exp(-t * 5.0)
			"trovao": s = (g * 5.0 + g2 * 10.0 + 0.4 * sin(TAU * (70.0 - 30.0 * k) * t)) * exp(-t * 4.0)
			"asas": s = 0.22 * signf(sin(TAU * (118.0 + 8.0 * sin(TAU * 6.0 * t)) * t)) * sin(PI * k)
			"batidao": s = 0.8 * sin(TAU * 58.0 * t) * exp(-fposmod(t, 0.4) * 14.0) + r * 0.25 * exp(-fposmod(t + 0.2, 0.4) * 30.0) + 0.14 * signf(sin(TAU * [220.0, 262.0, 220.0, 330.0][int(t / 0.2) % 4] * t)) * exp(-fposmod(t, 0.2) * 10.0)
			"vento_giro": s = g * 4.0 * absf(sin(TAU * 4.0 * t)) * sin(PI * k)
			"mar": s = (g * 1.6 + r * 0.10) * (0.10 + 0.55 * pow(maxf(0.0, sin(TAU * k)), 3.0) + 0.40 * pow(maxf(0.0, sin(TAU * (k * 2.0 + 0.55))), 4.0)) * minf(1.0, minf(k, 1.0 - k) * 40.0)
			"trem":  # ronco do motor e as rodas na emenda do trilho, de duas em duas
				var bate := exp(-t * 26.0) + 0.8 * exp(-absf(t - 0.17) * 30.0) * float(t > 0.17) + 0.7 * exp(-absf(t - 0.6) * 26.0) * float(t > 0.6) + 0.6 * exp(-absf(t - 0.77) * 30.0) * float(t > 0.77)
				s = g * 1.5 + 0.18 * sin(TAU * 55.0 * t) + 0.12 * sin(TAU * 82.5 * t) + bate * (g * 3.0 + 0.3 * sin(TAU * 95.0 * t))
			"respingo": s = (r * 0.5 * exp(-t * 9.0) + g * 3.4 * exp(-t * 5.0)) * minf(1.0, t * 90.0)
			"bracada": s = (r * 0.22 + g * 2.2) * sin(PI * minf(1.0, k * 1.3)) * exp(-t * 3.5)
			"bolhas": s = 0.3 * sin(TAU * (260.0 + 420.0 * fposmod(t * 7.3, 1.0)) * t) * exp(-fposmod(t * 7.3, 1.0) * 5.0) * (1.0 - k) + g * 0.5 * (1.0 - k)
			"apito": s = (0.20 * sin(TAU * 311.0 * t) + 0.17 * sin(TAU * 370.0 * t) + 0.16 * sin(TAU * 466.0 * t) + 0.06 * signf(sin(TAU * 311.0 * t)) + g * 0.25) * minf(1.0, t * 9.0) * minf(1.0, (dur - t) * 4.0)
			"sino": s = (0.35 * sin(TAU * 880.0 * t) + 0.22 * sin(TAU * 2217.0 * t) + 0.12 * sin(TAU * 3520.0 * t)) * exp(-t * 9.0)
			"golpe": s = (g * 4.0 + 0.6 * sin(TAU * 60.0 * t)) * exp(-t * 9.0)
			"nitro":  # estalo da válvula, o chiado do gás e o ronco grosso subindo
				s = r * 0.55 * exp(-t * 40.0) + (r * 0.22 + g * 2.5) * minf(1.0, t * 6.0) * (1.0 - k) + 0.22 * signf(sin(TAU * (70.0 + 50.0 * k) * t)) * sin(PI * minf(1.0, k * 1.4)) * (1.0 - k * 0.6)
		dados.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = dados
	if nome in LACOS:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w
