class_name Sons
extends Node
## Sons do jogo. Se existe assets/sons/<nome>.ogg, toca o arquivo; senão, faz por código.
## A origem de cada arquivo está em assets/CREDITOS.md.

const HZ := 22050
const LACOS := ["vento", "coracao", "motor", "motor_moto", "pneu", "sirene", "sirene_yelp", "chiado", "mar", "trem"]  ## tocam sem parar; só o volume muda
const ARMAS := ["tiro", "escopeta", "matraca", "fuzil", "vazio", "recarrega", "bomba_escopeta", "estouro", "pavio", "ploft", "vidro", "gude", "elastico", "arremesso", "tacada", "jato", "compra", "ricochete", "sininho"]
const MOTORES := 3        ## quantos carros da rua se ouvem ao mesmo tempo
var _tocadores := {}
var _rua: Array[AudioStreamPlayer3D] = []   ## motores dos carros da rua
## Sirene da viatura mais perto: o "wail" (sobe e desce devagar), o "yelp" (rápido, quando ela está perto
## e correndo) e o "whoop" curto quando ela aparece. O volume cai com a distância por Sons.ganho_sirene.
const SIRENE_DB := -11.0       ## teto do volume, parecido com o motor de um carro perto
const SIRENE_PERTO := 8.0      ## até aqui a sirene está no máximo; depois cai com a distância
const SIRENE_LONGE := 150.0    ## daqui em diante não se ouve mais
const YELP_PERTO := 30.0       ## a viatura mais perto que isto, andando, troca para o yelp
var _sirene: Array[AudioStreamPlayer3D] = []  ## wail, yelp e whoop
var _yelp := 0.0               ## 0 é wail, 1 é yelp; vai de um para o outro aos poucos
var _viatura: Carro = null     ## de quem é a sirene que toca agora

func _ready() -> void:
	for nome in LACOS + ["passo", "luz", "golpe", "batida", "buzina", "ponto", "poder", "sumir", "gelo", "trovao", "asas", "batidao", "vento_giro", "respingo", "bracada", "bolhas", "apito", "sino", "nitro", "sirene_whoop"] + ARMAS:
		var t := AudioStreamPlayer.new()
		var arq := "res://assets/%s/%s.ogg" % ["armas/sons" if nome in ARMAS else "sons", nome]
		t.stream = load(arq) if ResourceLoader.exists(arq) else _fazer(nome)
		if t.stream is AudioStreamOggVorbis:
			t.stream.loop = nome in LACOS
		t.volume_db = -80.0
		add_child(t)
		_tocadores[nome] = t
		if nome in LACOS and not nome.begins_with("sirene") and nome != "trem":
			t.play()
	for i in MOTORES:
		var t := AudioStreamPlayer3D.new()
		t.stream = _tocadores["motor"].stream
		t.unit_size = 5.0
		t.max_distance = 45.0
		t.volume_db = -80.0
		add_child(t)
		_rua.append(t)
	for nome in ["sirene", "sirene_yelp", "sirene_whoop"]:
		var t := AudioStreamPlayer3D.new()
		t.stream = _tocadores[nome].stream
		t.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED  # a distância é por ganho_sirene
		t.max_distance = SIRENE_LONGE
		t.volume_db = -80.0
		add_child(t)
		_sirene.append(t)

static func ganho_sirene(d: float, no_carro := false, radio := false) -> float:
	## Volume da sirene (0 a 1) a d metros: cheio até SIRENE_PERTO, depois cai como som de verdade
	## (metade da pressão a cada dobro da distância) e some de vez em SIRENE_LONGE.
	## Dentro do carro a lata abafa um pouco, e com o rádio ligado mais um pouco.
	var g := SIRENE_PERTO / maxf(d, SIRENE_PERTO) * clampf((SIRENE_LONGE - d) / 30.0, 0.0, 1.0)
	return g * db_to_linear(SIRENE_DB) * (0.6 if no_carro else 1.0) * (0.6 if radio else 1.0)

static func giro_do_motor(c: Carro) -> float:
	## Tom do motor: sobe dentro da marcha e cai na troca. Cada carro tem o seu "tom" nos dados.
	var marcha: float = c.dados.vmax / 4.0
	var v := absf(c.velocidade)
	var qual := minf(floorf(v / marcha), 3.0)
	var dentro := clampf(v / marcha - qual, 0.0, 1.0)
	return c.dados.tom * (0.6 + v / c.dados.vmax * 0.5 + dentro * (0.75 - qual * 0.1))

func rua(carros: Array, viaturas: Array[Carro], ouvinte: Vector3, dt: float, no_carro := false) -> void:
	## Motores dos carros mais perto e a sirene da viatura mais perto, vindo do lugar certo.
	var d := func(c: Carro) -> float: return c.global_position.distance_squared_to(ouvinte)
	var perto := carros.filter(func(c: Carro) -> bool: return d.call(c) < 2000.0)
	perto.sort_custom(func(a: Carro, b: Carro) -> bool: return d.call(a) < d.call(b))
	var vi: Carro = null
	for c in viaturas:
		if not vi or d.call(c) < d.call(vi):
			vi = c
	for i in _rua.size():
		var c: Carro = perto[i] if i < perto.size() else null
		var t := _rua[i]
		if not c:
			t.stop()
			continue
		if not t.playing:
			t.play()
		t.global_position = c.global_position + Vector3(0, 0.6, 0)
		t.volume_db = -7.0
		t.pitch_scale = lerpf(t.pitch_scale, giro_do_motor(c), 1.0 - exp(-dt * 6.0))
	_tocar_sirene(vi, ouvinte, dt, no_carro)

func _tocar_sirene(vi: Carro, ouvinte: Vector3, dt: float, no_carro: bool) -> void:
	if not is_instance_valid(vi):
		for t in _sirene:
			t.stop()
		_viatura = null
		return
	var d := vi.global_position.distance_to(ouvinte)
	var radio := no_carro and Radio.aqui != null and Radio.aqui.volume > 0.05
	var g := ganho_sirene(d, no_carro, radio)
	# perto e correndo atrás de alguém: yelp; parada procurando ou longe: wail
	var quer := 1.0 if d < YELP_PERTO and absf(vi.velocidade) > 3.0 else 0.0
	_yelp = move_toward(_yelp, quer, dt * 2.5)
	for i in 2:
		var t := _sirene[i]
		if not t.playing:
			t.play(randf() * t.stream.get_length())
		var parte := (1.0 - _yelp) if i == 0 else _yelp
		t.volume_db = linear_to_db(maxf(g * sqrt(parte), 0.00001))  # troca de igual potência
	for t in _sirene:
		t.global_position = vi.global_position + Vector3(0, 1.4, 0)
	if vi != _viatura and not vi.has_meta("whoop"):  # viatura nova chegando: um whoop só
		vi.set_meta("whoop", true)
		_sirene[2].volume_db = linear_to_db(maxf(g, 0.00001))
		_sirene[2].play()
	_viatura = vi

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

static func forma_sirene(k: float, subida: float) -> float:
	## De 0 a 1 e de volta, num ciclo k de 0 a 1: sobe até "subida" e desce no resto, em meias ondas de
	## cosseno, que chegam em cima e embaixo sem quina (o tom não dá tranco).
	if k < subida:
		return 0.5 - 0.5 * cos(PI * k / subida)
	return 0.5 + 0.5 * cos(PI * (k - subida) / (1.0 - subida))

static func amostras_sirene(nome: String, dur: float) -> PackedFloat32Array:
	## Sirene de polícia feita por código. A fase anda somando a frequência de cada instante, e o total de
	## voltas é arredondado para um número inteiro: assim o laço fecha na mesma fase, sem estalo.
	## Timbre: senoide com uns harmônicos fracos e uma saturação leve, como a corneta do alto-falante.
	var n := int(HZ * dur)
	var f := PackedFloat32Array()
	f.resize(n)
	var voltas := 0.0
	for i in n:
		var k := float(i) / n
		match nome:
			"sirene": f[i] = 600.0 + 900.0 * forma_sirene(k, 0.42)                    # wail, um ciclo de 3,6 s
			"sirene_yelp": f[i] = 700.0 + 800.0 * forma_sirene(fposmod(k * 4.0, 1.0), 0.35)  # 4 por ciclo de 1,12 s
			_: f[i] = 480.0 + 1000.0 * forma_sirene(minf(k * 1.25, 0.999), 0.55)       # whoop: sobe e cai uma vez
		voltas += f[i] / HZ
	var ajuste := maxf(1.0, roundf(voltas)) / voltas if nome != "sirene_whoop" else 1.0
	var s := PackedFloat32Array()
	s.resize(n)
	var fase := 0.0
	for i in n:
		var v := sin(fase) + 0.28 * sin(2.0 * fase) + 0.12 * sin(3.0 * fase) + 0.05 * sin(5.0 * fase)
		var a := 0.36
		if nome == "sirene_whoop":
			var k := float(i) / n
			a *= minf(1.0, k * 30.0) * minf(1.0, (1.0 - k) * 6.0)
		s[i] = a * tanh(1.4 * v) / tanh(1.4)
		fase = fmod(fase + TAU * f[i] * ajuste / HZ, TAU)
	return s

func _fazer(nome: String) -> AudioStreamWAV:
	var dur: float = {"vento": 4.0, "coracao": 1.0, "motor": 0.5, "motor_moto": 0.5, "pneu": 0.5, "sirene": 3.6, "sirene_yelp": 1.12, "sirene_whoop": 0.8, "chiado": 1.5, "passo": 0.14, "luz": 0.9, "golpe": 0.5, "batida": 0.4, "buzina": 0.5, "ponto": 0.25, "poder": 0.6, "sumir": 0.6, "gelo": 0.7, "trovao": 0.8, "asas": 1.0, "batidao": 1.6, "vento_giro": 0.6, "mar": 9.0, "trem": 1.2, "respingo": 0.7, "bracada": 0.55, "bolhas": 0.8, "apito": 2.4, "sino": 0.55, "nitro": 1.6}[nome]
	var n := int(HZ * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var sir := amostras_sirene(nome, dur) if nome.begins_with("sirene") else PackedFloat32Array()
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
			"sirene", "sirene_yelp", "sirene_whoop": s = sir[i]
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
