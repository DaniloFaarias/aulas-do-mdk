extends ParteRobo
## Sons: confere sem ouvir o que dá para medir. A buzina tem as duas notas no lugar, harmônicos que caem
## (não é onda quadrada), força perto do motor, toca enquanto se segura e para quando se solta. Cada som
## novo existe, tem duração e força razoáveis, e os laços fecham sem degrau. No fim grava amostras .wav em
## testes/fotos/ (buzina.wav, passos.wav, briga.wav, carro.wav, ambiente.wav) para alguém ouvir.

func _init() -> void:
	ordem = 9

static func _forca_em(s: PackedFloat32Array, f: float) -> float:
	## Quanto de f Hz tem o som (Goertzel no trecho inteiro).
	var w := TAU * f / Sons.HZ
	var k := 2.0 * cos(w)
	var a := 0.0
	var b := 0.0
	for v in s:
		var c := v + k * a - b
		b = a
		a = c
	return sqrt(maxf(0.0, a * a + b * b - k * a * b)) / s.size()

static func _pico(s: PackedFloat32Array) -> float:
	var p := 0.0
	for v in s:
		p = maxf(p, absf(v))
	return p

static func _duas_notas(s: PackedFloat32Array, de: float, ate: float) -> Array:
	## As duas frequências mais fortes entre de e ate, de 5 em 5 Hz, a mais de 40 Hz uma da outra.
	var trecho := s.slice(0, Sons.HZ / 2)  # meio segundo basta e é mais rápido
	var lista := []
	var f := de
	while f <= ate:
		lista.append([_forca_em(trecho, f), f])
		f += 5.0
	lista.sort_custom(func(x, y): return x[0] > y[0])
	var um: float = lista[0][1]
	for x in lista:
		if absf(x[1] - um) > 40.0:
			return [minf(um, x[1]), maxf(um, x[1])]
	return [um, um]

func jogar() -> void:
	_buzinas()
	_novos()
	_gravar()
	if jogo:
		await _no_jogo()

func _buzinas() -> void:
	var motor_cheio := Sons.MOTOR_RMS * 0.26  # o motor do próprio carro, acelerando tudo (jogo._clima)
	var medias := {}
	for nome in ["buzina", "buzina_moto", "buzina_grave"]:
		var s := SonsFeitos.laco_buzina(nome)
		var tons := SonsFeitos.tons_buzina(nome)
		var achou := _duas_notas(s, tons[0] * 0.6, tons[1] * 1.4)
		_confere(absf(achou[0] - tons[0]) <= 8.0 and absf(achou[1] - tons[1]) <= 8.0, "%s: duas notas em %.0f e %.0f Hz" % [nome, tons[0], tons[1]], "achou %.0f e %.0f" % achou)
		var terca: float = tons[1] / tons[0]
		_confere(terca > 1.15 and terca < 1.3, "%s: as notas formam uma terça" % nome, "%.3f" % terca)
		# harmônicos da nota de baixo: tem os pares (a quadrada não tem) e caem no geral
		var trecho := s.slice(0, Sons.HZ / 2)
		var h := []
		for n in range(1, 7):
			h.append(_forca_em(trecho, tons[0] * n))
		_confere(h[1] > h[0] * 0.06 and h[3] > h[0] * 0.02, "%s: tem harmônicos pares (não é quadrada)" % nome, "h2/h1 %.2f, h4/h1 %.2f" % [h[1] / h[0], h[3] / h[0]])
		_confere(h[0] > h[2] and h[0] > h[5] and h[1] + h[2] > h[4] + h[5], "%s: os harmônicos decaem" % nome, h.map(func(x): return snappedf(x / h[0], 0.01)))
		var no_pico := 0
		var p := _pico(s)
		for v in s:
			no_pico += int(absf(v) > p * 0.9)
		_confere(no_pico < s.size() * 0.35, "%s: forma rica, não quadrada" % nome, "%.0f%% no pico" % (100.0 * no_pico / s.size()))
		_laco(nome, s)
		# força: perto, na altura do motor do carro acelerando; não mais alta
		var perto := SonsFeitos.rms(s) * Sons.ganho_buzina(5.0)
		_confere(perto > motor_cheio * 0.5 and perto <= motor_cheio * 1.05, "%s: perto, força parecida com a do motor" % nome, "buzina %.3f, motor %.3f" % [perto, motor_cheio])
		var soma := 0.0
		for f: float in tons:
			soma += f
		medias[nome] = soma / tons.size()
	_confere(medias.buzina_moto > medias.buzina and medias.buzina > medias.buzina_grave, "moto mais fina, ônibus e caminhão mais grave", medias)
	_confere(linear_to_db(Sons.ganho_buzina(60.0)) < linear_to_db(Sons.ganho_buzina(6.0)) - 15.0, "buzina a 60 m bem mais baixa que a 6 m")
	_confere(Sons.ganho_buzina(Sons.BUZINA_LONGE) <= 0.0001, "buzina longe demais não se ouve")
	var d := JSON.parse_string(FileAccess.get_file_as_string("res://dados/carros.json")) as Dictionary
	_confere(Sons.buzina_de(d.moto) == "buzina_moto" and Sons.buzina_de(d.onibus) == "buzina_grave" and Sons.buzina_de(d.bau) == "buzina_grave" and Sons.buzina_de(d.hatch) == "buzina", "cada veículo com a sua buzina")

func _laco(nome: String, s: PackedFloat32Array) -> void:
	var degrau := absf(s[s.size() - 1] - s[0])
	var vizinho := maxf(absf(s[s.size() - 1] - s[s.size() - 2]), absf(s[1] - s[0]))
	_confere(degrau <= vizinho * 1.6 + 0.02, "%s: o laço fecha sem degrau" % nome, "fim→começo %.3f, vizinhos %.3f" % [degrau, vizinho])

static func _centro(s: PackedFloat32Array) -> float:
	## Centro do espectro, grosseiro: a média das frequências pesada pela força, de 50 a 6400 Hz.
	var soma := 0.0
	var peso := 0.0
	var f := 50.0
	var trecho := s.slice(0, mini(s.size(), Sons.HZ / 4))
	while f < 6400.0:
		var a := _forca_em(trecho, f)
		soma += a * f
		peso += a
		f *= 1.19
	return soma / maxf(peso, 0.000001)

func _novos() -> void:
	for nome in SonsFeitos.NOMES:
		var s := SonsFeitos.amostras(nome)  # as buzinas aqui são o toque pronto, que termina em silêncio
		var dur := float(s.size()) / Sons.HZ
		var p := _pico(s)
		var r := SonsFeitos.rms(s)
		var laco: bool = nome in SonsFeitos.LACOS
		_confere(dur >= 0.15 and dur <= 10.0 and p > 0.15 and p <= 1.0 and r > 0.01, "%s: existe, com duração e força razoáveis" % nome, "%.2f s, pico %.2f, média %.3f" % [dur, p, r])
		if laco:
			_laco(nome, s)
		else:
			var fim := 0.0
			for i in range(s.size() - s.size() / 50, s.size()):
				fim = maxf(fim, absf(s[i]))
			_confere(fim < p * 0.2, "%s: termina baixinho" % nome, "%.3f" % fim)
	for nome in ["cidade", "vento"]:
		var s := SonsFeitos.amostras(nome)
		var forcas := []
		for k in range(0, s.size() - Sons.HZ / 2, Sons.HZ / 2):
			forcas.append(SonsFeitos.rms(s.slice(k, k + Sons.HZ / 2)))
		_confere(forcas.max() < forcas.min() * 1.5, "%s: fundo liso, sem subir e descer como onda" % nome, "%.2f vezes" % (forcas.max() / forcas.min()))
	var duro := _centro(SonsFeitos.amostras("passo"))
	var areia := _centro(SonsFeitos.amostras("passo_areia"))
	var grama := _centro(SonsFeitos.amostras("passo_grama"))
	_confere(areia < duro and areia < grama, "passo na areia é mais abafado que no cimento e na grama", "areia %.0f, cimento %.0f, grama %.0f Hz" % [areia, duro, grama])
	var forte := _centro(SonsFeitos.amostras("soco_forte"))
	var fraco := _centro(SonsFeitos.amostras("soco"))
	_confere(forte < fraco * 1.05, "soco forte é mais grave", "%.0f contra %.0f Hz" % [forte, fraco])
	_confere(_centro(SonsFeitos.amostras("lataria")) > 500.0, "lataria tem o agudo que o batida.ogg não tem", "%.0f Hz" % _centro(SonsFeitos.amostras("lataria")))

func _no_jogo() -> void:
	var sons: Sons = jogo.sons
	for nome in SonsFeitos.NOMES:
		_confere(sons._tocadores.has(nome) and sons._tocadores[nome].stream.get_length() > 0.1, "o jogo carrega %s" % nome)
	_confere(not sons._tocadores.buzina.stream.loop_mode, "a buzina de tocar() é um toque, não fica tocando")
	_confere(sons._tocadores.cidade.playing and sons._tocadores.grilos.playing and sons._tocadores.motor_ronco.playing, "ambiente e ronco do motor tocam em laço")
	jogo.ceu.hora = 12.0
	await _espera(2.0)
	_confere(sons._tocadores.vento.volume_db < -60.0 and sons._tocadores.mar.volume_db < -60.0 and sons._tocadores.cidade.volume_db < -28.0, "de dia, longe da praia, o fundo quase não se ouve", "vento %.0f, mar %.0f, cidade %.0f dB" % [sons._tocadores.vento.volume_db, sons._tocadores.mar.volume_db, sons._tocadores.cidade.volume_db])
	var j := jogo.jogador
	var c := jogo.transito.criar("hatch", j.global_position + Vector3(4, 0.3, 0), 0.0)
	if c == null:
		return
	# entrar: a porta abre e fecha
	j.entrar(c)
	var abriu := false
	for i in 6:  # confere quadro a quadro: o som é curto
		await _espera(1.0 / 60.0)
		abriu = abriu or sons._tocadores.porta_abre.playing
	_confere(abriu, "entrar no carro abre a porta")
	await _espera(0.6)
	_confere(sons._tocadores.porta_fecha.playing, "e fecha logo depois")
	# segura a buzina pelo Comando, como o teclado e o controle fazem
	var assusta := false
	j.comando.buzina = true
	await _espera(0.5)
	var t: AudioStreamPlayer3D = sons._buzinas[c].t if sons._buzinas.has(c) else null
	_confere(sons.buzinando(c) and t != null and t.global_position.distance_to(c.global_position) < 2.0, "segurando a buzina, ela toca do carro")
	if t:
		_confere(t.volume_db > -30.0 and t.volume_db <= Sons.BUZINA_DB + 0.5, "a buzina segurada está na força certa", "%.1f dB" % t.volume_db)
		_confere(t.stream == sons._lacos_buzina.buzina, "o hatch tem a buzina de carro")
	await _espera(1.0)
	_confere(sons.buzinando(c), "continua tocando enquanto segura (1,5 s)")
	j.comando.buzina = false
	await _espera(0.3)
	_confere(not sons.buzinando(c) and not sons._buzinas.has(c), "soltou, a buzina para")
	# toque do trânsito: curto, sozinho
	var m := jogo.transito.criar("moto", j.global_position + Vector3(-6, 0.3, 4), 0.0)
	if m:
		sons.buzinar(m, false, 0.3)
		await _espera(0.1)
		_confere(sons.buzinando(m) and sons._buzinas[m].t.stream == sons._lacos_buzina.buzina_moto, "a moto do trânsito dá um toque com a buzina fina")
		await _espera(0.6)
		_confere(not sons._buzinas.has(m), "o toque acaba sozinho")
		jogo.transito.largar(m)
		m.free()
	j.sair()
	await _espera(0.1)
	_confere(sons._tocadores.porta_abre.playing, "sair do carro abre a porta")
	await _espera(0.6)
	_confere(jogo._chao_do_passo() in ["passo", "passo_grama", "passo_areia"], "o chão dá um passo", jogo._chao_do_passo())
	jogo.transito.largar(c)
	c.free()
	await _espera(0.2)
	_confere(sons._buzinas.is_empty(), "carro sumido não deixa buzina para trás")

# ---------- amostras para ouvir ----------

static func _envelope(s: PackedFloat32Array, segura: float, ganho: float, tom := 1.0) -> PackedFloat32Array:
	## O que o jogo faz com a buzina: ataque de 12 ms, segura, solta em 70 ms.
	var r := PackedFloat32Array()
	var n := int(Sons.HZ * (segura + Sons.BUZINA_SOLTA))
	var fase := 0.0
	for i in n:
		var t := float(i) / Sons.HZ
		var g := minf(1.0, t / Sons.BUZINA_ATAQUE) if t < segura else maxf(0.0, 1.0 - (t - segura) / Sons.BUZINA_SOLTA)
		var x := fase
		var j := int(x)
		r.append(lerpf(s[j % s.size()], s[(j + 1) % s.size()], x - j) * g * ganho)
		fase += tom * (1.0 - 0.025 * (1.0 - g))
	return r

static func _silencio(s: PackedFloat32Array, seg: float) -> void:
	for i in int(Sons.HZ * seg):
		s.append(0.0)

func _salvar(nome: String, s: PackedFloat32Array) -> void:
	# força de jogo fica baixa num arquivo: sobe tudo junto, sem mudar a proporção entre os sons
	var p := _pico(s)
	var k := 0.9 / p if p > 0.0 else 1.0
	var t := PackedFloat32Array()
	for v in s:
		t.append(v * k)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://testes/fotos"))
	_confere(Sons.em_wav(t).save_to_wav("res://testes/fotos/%s.wav" % nome) == OK, "grava testes/fotos/%s.wav" % nome)

func _juntar(saida: PackedFloat32Array, s: PackedFloat32Array, ganho: float, pausa := 0.25) -> void:
	for v in s:
		saida.append(v * ganho)
	_silencio(saida, pausa)

func _gravar() -> void:
	var g := Sons.ganho_buzina(5.0)
	var b := PackedFloat32Array()
	# carro: um toque curto, um "bi-bi" e uma segurada longa; depois a moto e o ônibus
	var carro := SonsFeitos.laco_buzina("buzina")
	_juntar(b, _envelope(carro, 0.35, g), 1.0, 0.35)
	_juntar(b, _envelope(carro, 0.16, g), 1.0, 0.12)
	_juntar(b, _envelope(carro, 0.22, g), 1.0, 0.45)
	_juntar(b, _envelope(carro, 1.6, g), 1.0, 0.6)
	_juntar(b, _envelope(SonsFeitos.laco_buzina("buzina_moto"), 0.8, g), 1.0, 0.6)
	_juntar(b, _envelope(SonsFeitos.laco_buzina("buzina_grave"), 1.4, g), 1.0, 0.3)
	_salvar("buzina", b)
	var p := PackedFloat32Array()
	for chao in ["passo", "passo_grama", "passo_areia"]:
		for i in 6:
			var s := SonsFeitos.amostras(chao)
			_juntar(p, _envelope(s, float(s.size()) / Sons.HZ, 0.32, 0.9 + 0.2 * fposmod(i * 0.618, 1.0)), 1.0, 0.33)
		_silencio(p, 0.5)
	_salvar("passos", p)
	var briga := PackedFloat32Array()
	for nome in ["zunido", "soco", "zunido", "soco", "zunido", "soco_forte"]:
		_juntar(briga, SonsFeitos.amostras(nome), {"zunido": 0.22, "soco": 0.38, "soco_forte": 0.5}[nome], 0.05 if nome == "zunido" else 0.45)
	_salvar("briga", briga)
	var car := PackedFloat32Array()
	_juntar(car, SonsFeitos.amostras("porta_abre"), 0.35, 0.25)
	_juntar(car, SonsFeitos.amostras("porta_fecha"), 0.42, 0.6)
	var ronco := SonsFeitos.amostras("motor_ronco")
	for i in Sons.HZ * 3:  # ronco subindo de giro, como acelerando
		var k := float(i) / (Sons.HZ * 3)
		var x := fposmod(i * (0.7 + 0.6 * k), ronco.size())
		car.append(ronco[int(x)] * 0.26 * 0.5)
	_silencio(car, 0.5)
	_juntar(car, SonsFeitos.amostras("lataria"), 0.5, 0.3)
	_salvar("carro", car)
	var amb := PackedFloat32Array()
	_juntar(amb, SonsFeitos.amostras("cidade"), Jogo.CIDADE_AO_FUNDO, 0.0)
	_juntar(amb, SonsFeitos.amostras("cidade"), Jogo.CIDADE_AO_FUNDO, 0.3)
	_juntar(amb, SonsFeitos.amostras("grilos"), 0.05, 0.0)
	_juntar(amb, SonsFeitos.amostras("grilos"), 0.05, 0.0)
	_salvar("ambiente", amb)
