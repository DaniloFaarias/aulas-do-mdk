class_name AeronaveSom
extends RefCounted
## Barulhos em laço: o rotor do helicóptero e a hélice do teco-teco são gravações (assets/sons); sem elas, e
## para a mochila a jato, são feitos por código. Cada laço feito aqui tem um número inteiro de ciclos, para não estalar.

const HZ := 22050

static var _feitos := {}

static func laco(nome: String) -> AudioStream:
	if _feitos.has(nome):
		return _feitos[nome]
	var arq := "res://assets/sons/%s.ogg" % nome
	if ResourceLoader.exists(arq):
		var g: AudioStreamOggVorbis = load(arq)
		g.loop = true
		_feitos[nome] = g
		return g
	var dur := 1.0
	var n := int(HZ * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var g := 0.0
	var g2 := 0.0
	var ruido := RandomNumberGenerator.new()
	ruido.seed = hash(nome)
	# o ruído do começo e do fim se encontram: mistura o último pedaço com o primeiro
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / HZ
		var r := ruido.randf_range(-1.0, 1.0)
		g += (r - g) * 0.08
		g2 += (g - g2) * 0.05
		match nome:
			"rotor":  # 3 pás a uns 6 giros por segundo: 18 batidas, cada uma um sopro grave
				var fase := fposmod(t * 18.0, 1.0)
				var batida := exp(-fase * 7.0)
				s[i] = g2 * 7.0 * (0.25 + batida) + 0.22 * sin(TAU * 36.0 * t) * batida + 0.05 * sin(TAU * 1250.0 * t) + 0.03 * sin(TAU * 2500.0 * t) + g * 0.3
			"helice":  # motor de quatro cilindros e a hélice cortando o ar
				var ronco := 0.32 * (fposmod(t * 95.0, 1.0) - 0.5) + 0.18 * sin(TAU * 95.0 * t) + 0.1 * sin(TAU * 190.0 * t)
				s[i] = ronco * (0.8 + 0.2 * sin(TAU * 47.0 * t)) + g * 1.2 + g2 * 2.0
			_:  # jato: chiado forte e um ronco que treme
				s[i] = r * 0.18 + g * 1.6 + g2 * 3.0 + 0.1 * sin(TAU * 62.0 * t) * (0.7 + 0.3 * sin(TAU * 9.0 * t))
	var junta := int(HZ * 0.05)
	for i in junta:  # emenda o fim no começo
		var k := float(i) / junta
		s[n - junta + i] = lerpf(s[n - junta + i], s[i], k)
	for i in n:
		dados.encode_s16(i * 2, int(clampf(s[i] * 0.8, -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = dados
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = junta
	w.loop_end = n
	_feitos[nome] = w
	return w

static func tocador(pai: Node3D, nome: String, longe := 260.0) -> AudioStreamPlayer3D:
	var t := AudioStreamPlayer3D.new()
	t.stream = laco(nome)
	t.unit_size = 14.0
	t.max_distance = longe
	t.volume_db = -80.0
	t.attenuation_filter_cutoff_hz = 9000.0
	pai.add_child(t)
	return t
