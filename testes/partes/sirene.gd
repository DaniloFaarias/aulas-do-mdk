extends ParteRobo
## Sirene da polícia: confere sem ouvir o que dá para medir. O tom do wail e do yelp sobe e desce entre os
## limites, o laço fecha sem degrau, o volume fica perto do motor de um carro e a viatura longe soa bem mais
## baixo que a perto. No fim grava testes/fotos/sirene.wav (8 s) para alguém ouvir.

func _init() -> void:
	ordem = 9

func _tons(s: PackedFloat32Array, janela: float) -> PackedFloat32Array:
	## Frequência em cada janela, contando as passagens por zero de baixo para cima.
	var r := PackedFloat32Array()
	var n := int(Sons.HZ * janela)
	var i := 0
	while i + n <= s.size():
		var sobe := 0
		for j in range(i + 1, i + n):
			sobe += int(s[j - 1] < 0.0 and s[j] >= 0.0)
		r.append(sobe / janela)
		i += n
	return r

func _pico(s: PackedFloat32Array) -> float:
	var p := 0.0
	for v in s:
		p = maxf(p, absf(v))
	return p

func _varre(nome: String, dur: float, baixo: float, alto: float, ciclos: int, janela: float) -> void:
	var s := Sons.amostras_sirene(nome, dur)
	var f := _tons(s, janela)
	var menor := 99999.0
	var maior := 0.0
	var viradas := 0  # quantas vezes o tom passa de subindo para descendo
	var subindo := f[1] > f[0]
	for i in f.size():
		menor = minf(menor, f[i])
		maior = maxf(maior, f[i])
		if i > 0 and absf(f[i] - f[i - 1]) > 30.0:
			var agora := f[i] > f[i - 1]
			viradas += int(subindo and not agora)
			subindo = agora
	_confere(menor > baixo - 80.0 and menor < baixo + 120.0 and maior > alto - 150.0 and maior < alto + 80.0,
		"%s: o tom varre de ~%.0f a ~%.0f Hz" % [nome, baixo, alto], "%.0f a %.0f Hz" % [menor, maior])
	_confere(viradas >= ciclos - 1 and viradas <= ciclos + 1, "%s: sobe e desce %d vez(es) no laço" % [nome, ciclos], viradas)
	var degrau := absf(s[s.size() - 1] - s[0])
	# o salto do fim para o começo tem de ser do tamanho dos saltos vizinhos (mesmo tom ali), não um degrau
	var vizinho := maxf(absf(s[s.size() - 1] - s[s.size() - 2]), absf(s[1] - s[0]))
	_confere(degrau <= vizinho * 1.6 + 0.01, "%s: o laço fecha sem degrau" % nome, "fim→começo %.3f, vizinhos %.3f" % [degrau, vizinho])

func jogar() -> void:
	_varre("sirene", 3.6, 600.0, 1500.0, 1, 0.06)
	_varre("sirene_yelp", 1.12, 700.0, 1500.0, 4, 0.02)
	var wail := Sons.amostras_sirene("sirene", 3.6)
	var yelp := Sons.amostras_sirene("sirene_yelp", 1.12)
	var whoop := Sons.amostras_sirene("sirene_whoop", 0.8)
	_confere(_pico(whoop) > 0.1 and absf(whoop[whoop.size() - 1]) < 0.02, "whoop: toca e termina em silêncio")
	# não é mais onda quadrada: uma quadrada fica quase o tempo todo no pico (a antiga ficava ~100%, uma senoide ~29%)
	var no_pico := 0
	for v in wail:
		no_pico += int(absf(v) > _pico(wail) * 0.9)
	_confere(no_pico < wail.size() * 0.6, "wail: forma suave, não quadrada", "%.0f%% no pico" % (100.0 * no_pico / wail.size()))
	# volume: o pico da sirene no máximo (perto) não passa muito do motor de um carro perto (-7 dB)
	var s := Sons.new()
	var motor := s._fazer("motor")
	var mp := 0.0
	for i in motor.data.size() / 2:
		mp = maxf(mp, absf(motor.data.decode_s16(i * 2)) / 30000.0)
	s.free()
	var sir := _pico(wail) * Sons.ganho_sirene(0.0)
	var mot := mp * db_to_linear(-7.0)
	_confere(sir <= mot * 0.6, "sirene perto não é mais alta que o motor de um carro perto", "sirene %.3f, motor %.3f" % [sir, mot])
	var perto := Sons.ganho_sirene(8.0)
	var longe := Sons.ganho_sirene(60.0)
	_confere(linear_to_db(longe) < linear_to_db(perto) - 15.0, "viatura a 60 m soa bem mais baixo que a 8 m", "%.1f dB contra %.1f dB" % [linear_to_db(longe), linear_to_db(perto)])
	_confere(Sons.ganho_sirene(Sons.SIRENE_LONGE) <= 0.0001, "longe demais não se ouve")
	_confere(Sons.ganho_sirene(8.0, true, true) < Sons.ganho_sirene(8.0, true) and Sons.ganho_sirene(8.0, true) < perto, "dentro do carro e com rádio a sirene fica mais baixa")
	_gravar(wail, yelp, whoop)
	if jogo:
		await _na_rua()

func _na_rua() -> void:
	## No jogo: a sirene toca de onde está a viatura mais perto e cala quando não há viatura.
	var sons: Sons = jogo.sons
	var c := jogo.transito.criar("viatura", jogo.jogador.global_position + Vector3(20, 0.3, 0), 0.0) if jogo.transito.has_method("criar") else null
	if c == null:
		return
	var vs: Array[Carro] = [c]
	sons.rua([], vs, jogo.jogador.global_position, 1.0 / 60.0)
	_confere(sons._sirene[0].playing and sons._sirene[0].global_position.distance_to(c.global_position) < 2.0, "a sirene toca de onde está a viatura")
	_confere(sons._sirene[2].playing, "viatura nova dá um whoop")
	sons.rua([], [] as Array[Carro], jogo.jogador.global_position, 1.0 / 60.0)
	_confere(not sons._sirene[0].playing and not sons._sirene[1].playing, "sem viatura, sem sirene")
	jogo.transito.largar(c)
	c.free()

func _gravar(wail: PackedFloat32Array, yelp: PackedFloat32Array, whoop: PackedFloat32Array) -> void:
	## 8 s para ouvir: wail 5 s, whoop e yelp até o fim, com uma emenda curta entre eles.
	var hz := Sons.HZ
	var saida := PackedFloat32Array()
	for i in hz * 5:
		saida.append(wail[i % wail.size()])
	var emenda := int(hz * 0.05)
	for i in hz * 3:
		var v := yelp[i % yelp.size()]
		if i < whoop.size():
			v = whoop[i] + v * clampf(float(i - whoop.size() + emenda) / emenda, 0.0, 1.0)
		if i < emenda:
			v = lerpf(saida[saida.size() - 1], v, float(i) / emenda)
		saida.append(v)
	var b := PackedByteArray()
	b.resize(saida.size() * 2)
	for i in saida.size():
		b.encode_s16(i * 2, int(clampf(saida[i], -1.0, 1.0) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = b
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://testes/fotos"))
	_confere(w.save_to_wav("res://testes/fotos/sirene.wav") == OK, "grava testes/fotos/sirene.wav")
