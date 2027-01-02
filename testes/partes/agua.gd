extends ParteRobo
## Nado, mergulho, carro que afunda, barco e trem. Só roda na região: "-- nova agua".
## "1de3" faz a água, "2de3" os barcos e "3de3" o trem. Com "fotos", tira as fotos em vez de conferir.

const MAR := Vector3(300, 0, 660)      ## longe do píer, com o fundo a oito metros

var c: CidadeNova
var p: Personagem

func _init() -> void:
	ordem = 82

func jogar() -> void:
	if OS.has_environment("PERFIL"):
		c = jogo.cidade
		for g in range(0, 360, 12):
			var s := ""
			for r in range(80, 180, 8):
				var q := Vector3(1126 + cos(deg_to_rad(g)) * r * 1.0, 0, -408 + sin(deg_to_rad(g)) * r * 0.55)
				s += "%.0f%s " % [c.regiao.altura(q.x, q.z), "R" if not c.ruas.perto(q, 7.0).is_empty() else ""]
			print(g, " ", s)
	if not jogo.cidade is CidadeNova:
		_confere(Agua.nivel(Vector3(0, -20, 0)) == -INF, "na cidade em grade não há água para nadar")
		return
	c = jogo.cidade
	p = jogo.jogador
	p.visible = true
	var f := _fatia()
	var partes := [_agua, _barcos, _trem] if not fotos else [_fotos_agua, _fotos_barco, _fotos_trem]
	for i in partes.size():
		if f[1] == 1 or i % int(f[1]) == int(f[0]) - 1:
			await partes[i].call()
	_solta()

func _solta() -> void:
	p.comando.mover = Vector2.ZERO
	p.comando.correr = false
	p.comando.agachar = false
	p.comando.inclinar = 0.0

func _na_agua(em: Vector3) -> void:
	## Solta o jogador na água, já boiando.
	_solta()
	em.y = c.regiao.altura(em.x, em.z)
	c.pedacos.garantir(em, 60.0)
	em.y = Agua.nivel(em) - 0.9
	_por(em)
	p.vida = 100.0
	p.folego = 100.0
	p._cansado = false
	await _espera(1.6)

func _prof(q: Node3D) -> float:
	return Agua.nivel(q.global_position) - q.global_position.y

# ---------- água ----------

func _agua() -> void:
	print("   -- nado")
	var alto := MAR + Vector3(0, c.regiao.mar + 5.0, 0)
	c.pedacos.garantir(MAR, 80.0)
	var antes: int = Agua.mundo.respingos
	_por(alto)
	await _espera(3.0)
	_confere(p.nadando and absf(_prof(p) - Personagem.BOIA) < 0.25 and Agua.fundura(p.global_position) > 5.0, "cai no mar fundo e boia", "corpo %.2f dentro, fundo a %.1f" % [_prof(p), Agua.fundura(p.global_position)])
	_confere(Agua.mundo.respingos > antes, "cair na água respinga", Agua.mundo.respingos - antes)
	var de := p.global_position
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(1, 0)
	await _espera(3.0)
	var anda := _reto(de, p.global_position)
	_confere(p.nadando and anda > 3.5 and anda < 7.0, "nada na superfície", "%.1f m em 3 s" % anda)
	_confere(p._anim.nado > 0.9 and p._visual.position.y > 0.3, "deita para nadar")
	de = p.global_position
	var f := p.folego
	p.comando.correr = true
	await _espera(3.0)
	_confere(_reto(de, p.global_position) > anda * 1.4 and p.folego < f - 15.0, "correr nada mais rápido e gasta fôlego", "%.1f m, fôlego %.0f" % [_reto(de, p.global_position), p.folego])
	_solta()
	p.folego = 100.0
	p.comando.agachar = true
	await _espera(2.6)
	_confere(p.submerso and _prof(p) > 3.5 and p.folego < 92.0, "agachar mergulha e gasta fôlego", "%.1f m, fôlego %.0f" % [_prof(p), p.folego])
	await _espera(5.0)
	_confere(Agua.fundura(p.global_position) - _prof(p) > 0.1, "não passa do fundo", "%.2f m acima dele" % (Agua.fundura(p.global_position) - _prof(p)))
	_solta()
	await _espera(6.0)
	_confere(not p.submerso and absf(_prof(p) - Personagem.BOIA) < 0.3, "soltou, volta à tona", _prof(p))
	await _praia()
	await _afoga()
	await _poderes()
	await _turma_e_inspetor()
	await _carro_na_agua()
	await _na_agua(Vector3(1170, 0, -408))
	_confere(p.nadando and p.global_position.y > 33.0, "a represa tem fundura para nadar", "%.1f m" % Agua.fundura(p.global_position))
	var lago: Array = c.reservas.lago
	c.pedacos.garantir(Vector3(lago[0], 0, lago[1]), 30.0)
	_por(Vector3(lago[0], c.planta.planos.lago + 0.1, lago[1] - 5.0))
	await _espera(1.0)
	_confere(not p.nadando and _prof(p) > 0.02 and _prof(p) < 0.4, "no lago da praça a água só molha o pé", _prof(p))

func _praia() -> void:
	await _na_agua(Vector3(300, 0, 625))
	p.comando.olhar = 0.0
	p.comando.mover = Vector2(0, 1)
	var t := 0.0
	var molhou := 0.0
	while t < 40.0 and p.global_position.y < c.regiao.mar + 0.8:
		await _espera(0.1)
		t += 0.1
		molhou = maxf(molhou, p.molhado)
	_solta()
	await _espera(0.3)
	_confere(not p.nadando and p.is_on_floor() and p.global_position.y > c.regiao.mar, "sai andando na praia", "%.0f s, em %s" % [t, p.global_position])
	_confere(molhou > 1.0, "sai molhado")
	var mundo: Agua = Agua.mundo
	var aqui := p.global_position
	var perto := mundo.ondas_em(aqui)
	var anda := []
	for d in [10.0, 20.0, 30.0, 60.0, 90.0]:
		anda.append(mundo.ondas_em(Vector3(aqui.x, c.chao(aqui.x, aqui.z - d), aqui.z - d)))
	_confere(perto > 0.7 and range(1, 5).all(func(i): return anda[i] <= anda[i - 1]) and anda[3] == 0.0 and anda[4] == 0.0, "a onda se ouve com o pé na areia, some andando para a cidade e a 60 m já não existe", "%.2f, %s" % [perto, anda])
	_confere(mundo.ondas_em(aqui + Vector3(0, 60, 0)) == 0.0, "do alto não se ouve a onda")
	var fora := []
	for b in JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade_nova.json")).bairros:
		if b[0] != "Praia" and mundo.ondas_em(Vector3(b[1], c.chao(b[1], b[2]), b[2])) > 0.0:
			fora.append(b[0])
	_confere(fora.is_empty(), "no meio dos outros bairros não toca onda nenhuma", fora)
	await _espera(2.0)
	_confere(jogo.sons._tocadores.ondas.playing and jogo.sons._tocadores.ondas.volume_db > -16.0 and jogo.sons._tocadores.ondas.volume_db < -8.0, "na praia a onda toca, mansa", "%.0f dB" % jogo.sons._tocadores.ondas.volume_db)
	var x: Array = Agua.mundo.pieres[0]
	var lado: Vector3 = x[1].cross(Vector3.UP)
	await _na_agua(x[0] + x[1] * (x[2] - 12.0) + lado * (BarcoPier.LARGO / 2 + 0.7))
	p.rotation.y = atan2(lado.x, lado.z)
	await _espera(0.2)
	p.comando.pular = true
	await _espera(1.2)
	_confere(not p.nadando and p.global_position.y > x[3] - 0.2, "Espaço sobe da água para o píer", p.global_position.y - x[3])

func _afoga() -> void:
	await _na_agua(MAR)
	p.comando.agachar = true
	p.folego = 6.0
	await _espera(4.0)
	_confere(p.folego <= 0.0 and p.vida < 95.0 and p.vida > 20.0, "sem fôlego, afoga aos poucos", "vida %.0f" % p.vida)
	p.vida = 6.0
	await _espera(1.5)
	_confere(p.vida <= 0.0, "afogou")
	await _espera(5.0)
	_solta()
	_confere(p.vida >= 99.0 and _reto(p.global_position, c.pontos.get("leito", c.acorda)) < 3.0 and not p.nadando, "acorda no hospital", p.global_position)
	await _na_agua(MAR)
	p.em_cena = true
	var de := p.global_position
	var fo := p.folego
	await _espera(1.0)
	_confere(p.global_position.distance_to(de) < 0.01 and p.folego == fo, "em cena ninguém nada nem afunda")
	p.em_cena = false

func _poderes() -> void:
	await _na_agua(MAR)
	p.efeitos.por("surfando", 6.0)
	p.comando.olhar = PI
	p.comando.mover = Vector2(1, 0)
	await _espera(1.5)
	var de := p.global_position
	await _espera(2.0)
	_confere(not p.nadando and absf(_prof(p)) < 0.35 and _reto(de, p.global_position) > 14.0, "a prancha corre em cima da água", "%.1f m em 2 s, %.2f fora" % [_reto(de, p.global_position), -_prof(p)])
	p.efeitos.tirar("surfando")
	_solta()
	await _espera(1.5)
	_confere(p.nadando, "acabou a prancha, cai na água")
	p.efeitos.por("voando", 4.0)
	await _espera(2.5)
	_confere(_prof(p) < -2.5 and not p.nadando, "as asas tiram da água e voam por cima", "%.1f m" % -_prof(p))
	p.efeitos.tirar("voando")

func _turma_e_inspetor() -> void:
	await _na_agua(MAR)
	jogo.chamar_turma()
	await _espera(3.0)
	_confere(jogo.turma.size() == 3 and jogo.turma.all(func(a): return a.nadando and _prof(a) < 1.6), "a turma nada junto", jogo.turma.map(func(a): return snappedf(_prof(a), 0.1)))
	jogo.chamar_turma()
	var beira := Vector3(300, 0, 596)
	while c.regiao.altura(300, beira.z) < c.regiao.mar + 1.0:
		beira.z -= 1.0
	await _na_agua(Vector3(300, 0, beira.z + 13.0))
	var i := Inspetor.new()
	i.na_rua = true
	jogo.add_child(i)
	i.global_position = Vector3(300, c.regiao.altura(300, beira.z - 6.0) + 0.2, beira.z - 6.0)
	i.acordar()
	i.presa = p
	i.estado = Inspetor.Estado.PERSEGUE
	i._nav.target_position = p.global_position
	var fundo := 0.0
	var vigiou := false
	for k in 100:
		await _espera(0.1)
		i._perdeu = 0.0 if k < 40 else i._perdeu
		fundo = maxf(fundo, _prof(i))
		vigiou = vigiou or Agua.mundo.vigiando(i)
	_confere(fundo < 0.7 and fundo > -0.6 and vigiou, "o inspetor para na beira e fica olhando", "entrou %.2f, a %.1f m do jogador" % [fundo, i.global_position.distance_to(p.global_position)])
	_por(Vector3(300, c.regiao.altura(300, beira.z - 18.0), beira.z - 18.0))
	await _espera(1.0)
	_confere(not Agua.mundo.vigiando(i) and i.is_physics_processing(), "quem ele olhava saiu da água, ele volta a andar")
	i.free()

func _carro_na_agua() -> void:
	c.pedacos.garantir(MAR, 60.0)
	_por(MAR + Vector3(0, c.regiao.mar + 1.0, 0))
	var k := jogo.transito.criar("hatch", MAR + Vector3(6, c.regiao.mar + 2.0, 0), 0.0)
	await get_tree().physics_frame
	p.vida = 100.0
	p.entrar(k)
	await _espera(1.5)
	var y0 := k.global_position.y
	_confere(Agua.mundo.afundou(k) and p.carro == k and _prof(k) < 1.6, "o carro cai na água e boia um pouco", _prof(k))
	_confere(not k.is_in_group("carros") and not k.ligado, "e não liga mais")
	await _espera(1.0)
	await _usa()
	await _espera(0.6)
	_confere(p.carro == null and p.nadando, "E tira de dentro do carro que afunda")
	await _espera(5.0)
	_confere(k.global_position.y < y0 - 1.5, "o carro desce devagar", "%.1f m" % (y0 - k.global_position.y))
	await _espera(9.0)
	_confere(absf(k.global_position.y - c.regiao.altura(k.global_position.x, k.global_position.z)) < 0.5, "e para no fundo", _prof(k))
	_confere(jogo.transito.mais_perto(k.global_position, 4.0) != k, "ninguém entra nele de novo")
	k.queue_free()
	var o := jogo.transito.criar("hatch", MAR + Vector3(-6, c.regiao.mar + 1.0, 0), 0.0)
	await get_tree().physics_frame
	p.entrar(o)
	await _espera(9.0)
	_confere(p.carro == null and p.vida > 50.0, "quem não sai é solto quando o teto some", "vida %.0f" % p.vida)
	o.queue_free()

# ---------- barcos ----------

func _barco(tipo: String) -> Barco:
	for b in Agua.mundo.barcos:
		if b.tipo == tipo and not b.motorista:
			return b
	return null

func _barcos() -> void:
	print("   -- barcos")
	_confere(Agua.mundo.barcos.size() >= 6 and Agua.mundo.pieres.size() == 3, "há barcos nos três píeres", Agua.mundo.barcos.size())
	var ruins := []
	for b in Agua.mundo.barcos:
		if Agua.fundura(b.global_position) < b.dados.calado + 0.2:
			ruins.append([b.tipo, b.global_position, Agua.fundura(b.global_position)])
	_confere(ruins.is_empty(), "todos boiam, nenhum encalhado", ruins)
	for x in Agua.mundo.pieres:  # do chão firme até a ponta, andando
		c.pedacos.garantir(x[0], 60.0)
		var de: Vector3 = x[0] - x[1] * 5.0
		_por(Vector3(de.x, c.chao(de.x, de.z), de.z))
		p.comando.olhar = atan2(-x[1].x, -x[1].z)
		p.comando.mover = Vector2(0, 1)
		p.comando.correr = true
		p.folego = 100.0
		p._cansado = false
		await _espera((x[2] + 3.0) / 6.0)
		_solta()
		await _espera(0.4)
		_confere(absf(p.global_position.y - x[3]) < 0.2 and (p.global_position - x[0]).dot(x[1]) > x[2] * 0.6, "anda da terra até a ponta do píer", "%.1f de %.0f m, altura %.2f" % [(p.global_position - x[0]).dot(x[1]), x[2], p.global_position.y - x[3]])
	var bichos: Array = Agua.mundo.find_children("*", "AguaBichos", false, false)
	_confere(bichos.size() == 1 and bichos[0].bandos.size() == 5, "gaivotas no mar e peixes em todo píer")
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/barcos.json")).subida  # da estrada até a represa, a pé
	_por(Vector3(r.de[0], c.chao(r.de[0], r.de[1]), r.de[1]))
	c.pedacos.garantir(p.global_position, 80.0)
	p.folego = 100.0
	p.comando.olhar = atan2(r.de[0] - r.ate[0], r.de[1] - r.ate[1])
	p.comando.mover = Vector2(0, 1)
	await _espera(27.0)
	_solta()
	_confere(p.global_position.y > 34.5, "sobe a pé da estrada até a represa", p.global_position)
	for tipo in ["lancha", "bote", "pesqueiro"]:
		await _navegar(tipo)
	var b := _barco("lancha")
	await _na_agua(b.global_position + b.global_basis.x * (b.dados.W / 2 + 1.0) * (1.0 if _longe_do_pier(b, 1.0) else -1.0))
	await _usa()
	_confere(p.carro == b, "sobe no barco também de dentro da água")
	b.global_position.x += 60.0
	b.global_position.z = 680.0
	await _espera(0.5)
	await _usa()
	await _espera(1.5)
	_confere(p.carro == null and p.nadando, "desce longe da terra e nada", _prof(p))

func _longe_do_pier(b: Barco, s: float) -> bool:
	var q := b.global_position + b.global_basis.x * s * 3.0
	return Agua.mundo.pieres.all(func(x): return absf((q - x[0]).dot(x[1].cross(Vector3.UP))) > 2.0 or absf((q - x[0]).dot(x[1])) > 60.0)

func _navegar(tipo: String) -> void:
	var b := _barco(tipo)
	var x: Array = Agua.mundo.pieres[0]
	for y in Agua.mundo.pieres:
		if _reto(y[0], b.global_position) < _reto(x[0], b.global_position):
			x = y
	var d := (b.global_position - (x[0] as Vector3)).dot(x[1])
	c.pedacos.garantir(b.global_position, 60.0)
	_por(x[0] + x[1] * d + Vector3(0, 0.1, 0))
	await _espera(0.4)
	_confere(jogo.dica().contains(b.dados.nome), "do píer dá para subir: " + b.dados.nome, jogo.dica())
	jogo.chamar_turma()
	await _espera(0.2)
	await _usa()
	await _espera(0.3)
	_confere(p.carro == b and b.motorista == p and b.passageiros.size() >= mini(2, int(b.dados.vagas) - 1), "%s: assume o leme e a turma sobe" % tipo, b.passageiros.size())
	var de := b.global_position
	p.comando.mover = Vector2(0, 1)
	await _espera(6.0)
	var andou := _reto(de, b.global_position)
	_confere(andou > b.dados.vmax * 2.0 and b.velocidade > b.dados.vmax * 0.5, "%s: anda" % tipo, "%.0f m em 6 s, a %.1f m/s" % [andou, b.velocidade])
	_confere(b.rastro.pontos() > 10, "%s: deixa rastro" % tipo, b.rastro.pontos())
	_confere(p.global_position.distance_to(b.global_position) < b.dados.L and absf(b.global_position.y - b.agua) < 0.01, "%s: leva quem está nele" % tipo)
	var g := b.rotation.y
	p.comando.mover = Vector2(1, 0.6)
	await _espera(2.0)
	_confere(angle_difference(g, b.rotation.y) < -0.4, "%s: vira para a direita" % tipo, "%.0f graus" % rad_to_deg(angle_difference(g, b.rotation.y)))
	p.comando.mover = Vector2(0, -1)
	await _espera(3.0)
	p.comando.mover = Vector2.ZERO
	await _espera(4.0)
	_confere(absf(b.velocidade) < 2.0, "%s: a água freia" % tipo, b.velocidade)
	# de cara para a terra
	b.global_position = de + (x[1] as Vector3).cross(Vector3.UP) * 14.0 * (1.0 if tipo != "pesqueiro" else -1.0)
	b.rotation.y = atan2(x[1].x, x[1].z)
	b.velocidade = 0.0
	b.reset_physics_interpolation()
	p.comando.mover = Vector2(0, 1)
	await _espera(9.0)
	_solta()
	var fundo := Agua.fundura(b.global_position - Vector3(0, 0.3, 0))
	_confere(fundo > 0.3 and absf(b.velocidade) < 3.0, "%s: encalha antes da terra" % tipo, "%.1f m de água, a %.1f m/s" % [fundo, b.velocidade])
	b.global_position = de
	b.rotation.y = atan2(-x[1].x, -x[1].z)
	b.velocidade = 0.0
	b.lateral = 0.0
	await _espera(0.5)
	await _usa()
	await _espera(0.6)
	_confere(p.carro == null and b.motorista == null and b.passageiros.is_empty() and absf(p.global_position.y - x[3]) < 0.3, "%s: desce no píer com a turma" % tipo, p.global_position.y - x[3])
	jogo.chamar_turma()

# ---------- trem ----------

func _trem() -> void:
	print("   -- trem")
	var t := Agua.mundo.trem
	jogo.ceu.hora = 12.0
	t._trocar(false)
	_confere(t.carros.size() == 4 and t.paradas.size() == 2, "locomotiva, dois carros e uma gôndola, com duas estações")
	await _estacoes(t)
	await _carona(t)
	await _atropela(t)
	await _cancela(t)
	await _de_madrugada(t)

func _por_trem(t: Trem, onde: float, v := 0.0) -> void:
	t.d = t._l0 + fposmod(onde - t._l0, t.total())
	t.v = v
	t.estado = Trem.ANDA
	t.parada = 0
	for i in t.paradas.size():  # a próxima dali para a frente
		if fposmod(t.paradas[i].d - t.d, t.total()) < fposmod(t.paradas[t.parada].d - t.d, t.total()):
			t.parada = i
	t._por_no_lugar(true)

func _estacoes(t: Trem) -> void:
	for i in t.paradas.size():
		var s: Dictionary = t.paradas[i]
		_por_trem(t, s.d - 220.0, 13.0)
		var disse := t.chega_em(i)
		var levou := 0.0
		while t.estado != Trem.PARADO and levou < 60.0:
			await _espera(0.1)
			levou += 0.1
		_confere(t.parada == i and absf(t.d - s.d) < 0.1 and t.v == 0.0 and absf(levou - disse) < 5.0, "para na " + s.nome, "%.1f s, prometeu %.1f" % [levou, disse])
		await _espera(2.0)
		var vagao: StaticBody3D = t.carros[1].no
		var fora: Vector3 = vagao.global_transform * Vector3(s.lado * 3.0, 1.6, -3.15)
		c.pedacos.garantir(fora, 60.0)
		_por(fora)
		await _espera(0.5)
		_confere(p.is_on_floor() and absf((vagao.global_transform.affine_inverse() * p.global_position).y - 0.6) < 0.35, "a plataforma está na altura da porta", (vagao.global_transform.affine_inverse() * p.global_position).y)
		var entra: Vector3 = -vagao.global_basis.x * s.lado
		p.comando.olhar = atan2(-entra.x, -entra.z)
		p.comando.mover = Vector2(0, 1)
		await _espera(1.35)
		_solta()
		await _espera(0.2)
		var l := vagao.global_transform.affine_inverse() * p.global_position
		_confere(t.leva(p) and absf(l.x) < 1.3 and l.y > 0.5, "entra andando pela porta", l)
		var falta := t.falta
		while t.estado == Trem.PARADO and falta < 60.0:
			await _espera(0.1)
			falta += 0.0
		_confere(t.estado == Trem.ANDA and t._abre == 0.0, "fecha a porta e parte")

func _carona(t: Trem) -> void:
	for x in [["dentro", 1, Vector3(0, 0.80, 0.5)], ["no teto", 2, Vector3(0.4, 3.6, 1.0)], ["na gôndola", 3, Vector3(0.6, 0.80, 2.0)]]:
		_por_trem(t, t.paradas[0].d + 60.0, 12.0)
		var n: StaticBody3D = t.carros[x[1]].no
		c.pedacos.garantir(n.global_position, 80.0)
		await get_tree().physics_frame
		_por(n.global_transform * x[2] - Vector3(0, 0.2, 0))
		await _espera(0.5)
		var l0 := n.global_transform.affine_inverse() * p.global_position
		var de := p.global_position
		var d0 := t.d
		while t.d - d0 < 230.0:
			await _espera(0.2)
			if OS.has_environment("VER"):
				print("      ", snappedf(t.d, 0.1), " ", n.global_transform.affine_inverse() * p.global_position, " ", p.is_on_floor(), " ", p.velocity, " ", p.vida, _esbarra(p))
		var l1 := n.global_transform.affine_inverse() * p.global_position
		_confere(l0.distance_to(l1) < 0.35 and t.leva(p) and p.is_on_floor(), "leva quem está %s por 230 m sem derrubar" % x[0], "%.0f m, escorregou %.2f" % [_reto(de, p.global_position), l0.distance_to(l1)])
		if x[1] != 1:
			continue
		p.comando.olhar = n.rotation.y
		p.comando.mover = Vector2(0, 1)
		await _espera(1.0)
		_solta()
		var l2 := n.global_transform.affine_inverse() * p.global_position
		_confere(l2.z < l1.z - 1.2 and l2.y > 0.5, "anda por dentro do carro com ele andando", l1.z - l2.z)
		_confere(p.embalo.length() > 6.0, "a câmera sabe a velocidade do trem", p.embalo.length())
	# até o fim da linha e de volta à cidade, por baixo da terra
	_por_trem(t, t._l1 - 60.0, 12.0)
	var n: StaticBody3D = t.carros[1].no
	c.pedacos.garantir(n.global_position, 80.0)
	await get_tree().physics_frame
	_por(n.global_transform * Vector3(0, 0.62, 0.5))
	await _espera(0.4)
	var fundo := false
	var s := 0.0
	while s < 45.0 and not (fundo and not t.no_tubo(t.d - t.carros[1].atras)):
		await _espera(0.2)
		s += 0.2
		fundo = fundo or p.global_position.y < Trem.FUNDO + 10.0
	await _espera(1.0)
	var l := n.global_transform.affine_inverse() * p.global_position
	_confere(fundo and t.leva(p) and absf(l.x) < 1.3 and l.y > 0.5 and p.global_position.y > -1.0, "passa por baixo da terra e sai do outro lado da cidade com quem está dentro", "%s, %.0f s" % [l, s])
	_por(Vector3(t._boca.origin.x, Trem.FUNDO + 0.5, t._boca.origin.z) - t._boca.basis.z * 60.0)
	_por_trem(t, t.paradas[1].d - 300.0, 5.0)
	await _espera(4.0)
	_confere(p.global_position.y > -3.0, "ninguém fica preso no túnel", p.global_position)

func _atropela(t: Trem) -> void:
	var k: float = t.paradas[0].d + 60.0
	for quem in ["jogador", "inspetor", "carro"]:
		_por_trem(t, k, 11.0)
		var em: Vector3 = t._ponto(k + 40.0)[0]
		c.pedacos.garantir(em, 60.0)
		_por(em + (Vector3.ZERO if quem == "jogador" else Vector3(0, 0, 14)))
		p.vida = 100.0
		var o: CharacterBody3D = p
		if quem == "inspetor":
			o = Inspetor.new()
			jogo.add_child(o)
			o.global_position = em + Vector3(0, 0.3, 0)
			o.acordar()
		elif quem == "carro":
			o = jogo.transito.criar("hatch", em + Vector3(0, 0.4, 0), t._lugar(k + 40.0, 6.0).basis.get_euler().y + PI / 2)
		var maior := 0.0
		for i in 45:
			await _espera(0.1)
			if is_instance_valid(o):
				var l: Vector3 = t.carros[0].no.global_transform.affine_inverse() * o.global_position
				if absf(l.z) < 5.0:
					maior = maxf(maior, absf(l.x))
		match quem:
			"jogador":
				_confere(p.vida < 75.0 and p.vida >= 1.0, "o trem derruba quem está no trilho, sem matar", "vida %.0f" % p.vida)
				_confere(_reto(p.global_position, em) > 1.7 and not t.leva(p), "e joga para fora do caminho", "%.1f m" % _reto(p.global_position, em))
			"inspetor":
				_confere(o.fora() or o._tonto > 0.0, "derruba o inspetor também")
				o.free()
			"carro":
				_confere(_reto(o.global_position, em) > 2.0, "e empurra o carro parado no trilho", "%.1f m" % _reto(o.global_position, em))
				o.queue_free()
	p.vida = 100.0

func _cancela(t: Trem) -> void:
	_confere(t.passagens.size() >= 6, "toda rua que cruza o trilho tem sinal", t.passagens.size())
	var x: Dictionary = t.passagens[t.passagens.size() / 2]
	_por_trem(t, x.d - 300.0, 13.0)
	await _espera(2.6)
	_confere(not x.fechada and x.bracos[0].rotation.z < -1.0, "sem trem, a cancela fica aberta")
	_por_trem(t, x.d - 90.0, 13.0)
	await _espera(2.5)
	_confere(x.fechada and absf(x.bracos[0].rotation.z) < 0.1 and x.barra[0].is_in_group("pedestres"), "o trem vem: a cancela desce e o trânsito vê")
	_por_trem(t, x.d + 90.0, 13.0)
	await _espera(2.5)
	_confere(not x.fechada and not x.barra[0].is_in_group("pedestres"), "passou, abre")

func _de_madrugada(t: Trem) -> void:
	_por(c.nasce)
	jogo.ceu.hora = 1.0
	_por_trem(t, t._l1 + t._tubo * 0.8, 6.0)
	await _espera(0.5)
	_confere(t.fantasma and t._gente.all(func(g): return not g.visible) and not t._farol.visible and t._dentro.all(func(l): return not l.visible), "de madrugada o trem passa apagado e sem ninguém")
	jogo.ceu.hora = 12.0
	await _espera(0.3)
	_confere(not t.fantasma and t._gente.size() > 4 and t._gente[0].visible, "de dia ele volta com gente", t._gente.size())

# ---------- fotos ----------

func _tira(nome: String, de: Vector3, para: Vector3) -> void:
	var cam := jogo.local.camera
	jogo.local.set_process(false)
	cam.global_position = de
	cam.look_at(para)
	jogo.tela.visible = false
	await robo._foto("agua_" + nome)
	jogo.tela.visible = true
	jogo.local.set_process(true)

func _fotos_agua() -> void:
	jogo.ceu.hora = 15.0
	await _na_agua(Vector3(352, 0, 640))
	p.comando.olhar = 0.35
	p.comando.mover = Vector2(0, 1)
	jogo.local.virar_para(0.35, -0.12)
	await _espera(2.2)
	await _foto("agua_nadando", 0.35, -0.12)
	await _tira("nado_lado", p.global_position + Vector3(2.6, 2.4, 0.4), p.global_position + Vector3(0, 0.9, 0))
	p.comando.mover = Vector2.ZERO
	await _espera(1.6)
	await _tira("boia", p.global_position + Vector3(2.2, 2.0, 1.6), p.global_position + Vector3(0, 1.0, 0))
	p.comando.agachar = true
	p.comando.mover = Vector2(0, 1)
	p.comando.inclinar = -0.4
	await _espera(2.6)
	await _foto("agua_mergulho", 0.35, 0.1)
	_solta()
	var k := jogo.transito.criar("taxi", Vector3(310, c.regiao.mar + 1.5, 640), 0.6)
	await _espera(5.0)
	await _tira("carro", k.global_position + Vector3(6, 0, 5) + Vector3(0, 4.0, 0), Vector3(k.global_position.x, c.regiao.mar, k.global_position.z))

func _fotos_barco() -> void:
	jogo.ceu.hora = 16.0
	var x: Array = Agua.mundo.pieres[0]
	c.pedacos.garantir(x[0], 260.0)
	_por(x[0] + x[1] * 14.0)
	await _espera(0.6)
	await _tira("praia", Vector3(352, -1.5, 634), Vector3(322, -6.5, 596))
	var pesca := _barco("pesqueiro")
	await _tira("pesqueiro", pesca.global_position + Vector3(-6.5, 3.4, 5.5), pesca.global_position + Vector3(0, 1.0, 0))
	var bote := _barco("bote")
	await _tira("bote", bote.global_position + Vector3(4.0, 2.6, 3.2), bote.global_position + Vector3(0, 0.3, 0))
	var b := _barco("lancha")
	await _tira("lancha_parada", b.global_position + Vector3(4.6, 2.8, 5.0), b.global_position + Vector3(0, 0.6, 0))
	p.entrar(b)
	p.lanterna.visible = false
	p.comando.mover = Vector2(0, 1)
	await _espera(3.0)
	p.comando.mover = Vector2(0.7, 1)
	await _espera(1.6)
	await _tira("lancha", b.global_position + b.global_basis * Vector3(6.5, 3.4, -7.0), b.global_position + b.global_basis * Vector3(0, 0, 4.0))
	await _foto("agua_lancha_camera", b.rotation.y, -0.2)

func _fotos_trem() -> void:
	var t := Agua.mundo.trem
	jogo.ceu.hora = 15.5
	jogo.ceu.atualizar(0.0)
	var quais := ["estacao", "viaduto", "tunel", "dentro", "madrugada", "vila", "cancela"]
	for n in quais:
		if _fatia()[1] == 3 and OS.has_environment("QUAL") and not n in OS.get_environment("QUAL").split(","):
			continue
		match n:
			"estacao", "vila":
				var s: Dictionary = t.paradas[0 if n == "estacao" else 1]
				_por(s.em + Vector3(0, 1.5, 0) + t._ponto(s.d)[1].cross(Vector3.UP) * s.lado * 3.0)
				c.pedacos.garantir(s.em, 300.0)
				_por_trem(t, s.d - 0.5, 0.5)
				await _espera(2.5)
				var x := t._lugar(s.d, 11.0)
				await _tira(n, x * Vector3(s.lado * 5.2, 3.0, -13.0), x * Vector3(-0.6, 1.5, 8.0))
				if n == "vila":
					await _tira("vila_alto", x * Vector3(s.lado * 22.0, 14.0, -26.0), x * Vector3(0, 1.0, 14.0))
			"viaduto":
				var k := int(c.marcos._viaduto / 2.0)
				var q: Vector3 = c.marcos._trilho[k][0]
				_por(q + Vector3(0, 0.5, 0) + c.marcos._trilho[k][1].cross(Vector3.UP) * 2.6)
				c.pedacos.garantir(q, 300.0)
				_por_trem(t, k * 2.0 + 18.0, 12.0)
				await _espera(0.1)
				var r := c.ruas.perto(q - Vector3(0, 8, 0), 20.0)
				var rua := c.ruas.direcao([r.trecho, 1], r.d)
				await _tira(n, r.em - rua * 40.0 + Vector3(0, 4.5, 0), q + Vector3(0, 0.5, 0))
				await _tira("viaduto_2", r.em + rua * 34.0 + rua.cross(Vector3.UP) * 5.0 + Vector3(0, 12.5, 0), q)
			"tunel":
				for qual in 2:
					var k := c.marcos.boca(qual)
					var q: Vector3 = c.marcos._trilho[k][0]
					var dentro: Vector3 = c.marcos._trilho[k][1] * (-1.0 if qual == 0 else 1.0)
					_por(q - dentro * 20.0 + dentro.cross(Vector3.UP) * 4.0 + Vector3(0, 1.0, 0))
					c.pedacos.garantir(q, 300.0)
					_por_trem(t, k * 2.0 + (30.0 if qual == 0 else -8.0), 10.0)
					await _espera(0.1)
					await _tira("tunel_%d" % qual, q - dentro * 24.0 + dentro.cross(Vector3.UP) * 9.0 + Vector3(0, 5.0, 0), q + Vector3(0, 2.5, 0))
			"dentro":
				_por_trem(t, t.paradas[0].d + 60.0, 12.0)
				var v: StaticBody3D = t.carros[1].no
				c.pedacos.garantir(v.global_position, 200.0)
				_por(v.global_transform * Vector3(0.1, 0.75, -1.0))
				await _espera(1.0)
				jogo.local._pe = Vector3.INF
				await _foto("agua_trem_dentro", v.rotation.y + 0.25, -0.05)
			"cancela":
				var x: Dictionary = t.passagens[4]
				_por(x.em + Vector3(0, 0.5, 9.0))
				c.pedacos.garantir(x.em, 200.0)
				_por_trem(t, x.d - 26.0, 11.0)
				await _espera(1.0)
				_por_trem(t, x.d - 12.0, 11.0)
				await _espera(0.2)
				for q in x.bracos:
					q.rotation.z = 0.0
				var b: Node3D = x.barra[0]
				var fora: Vector3 = ((b.global_position - x.em) * Vector3(1, 0, 1)).normalized()
				await _tira(n, x.em + fora * 17.0 + Vector3(0, 3.4, 0), x.em + Vector3(0, 1.0, 0))
			"madrugada":
				var s: Dictionary = t.paradas[0]
				_por(s.em + Vector3(0, 1.5, 0) + t._ponto(s.d)[1].cross(Vector3.UP) * s.lado * 3.0)
				c.pedacos.garantir(s.em, 300.0)
				jogo.ceu.hora = 1.0
				jogo.ceu.atualizar(4.0)
				t.fantasma = true
				_por_trem(t, s.d - 0.5, 0.5)
				await _espera(2.0)
				var x := t._lugar(s.d, 11.0)
				await _tira(n, x * Vector3(s.lado * 4.6, 2.6, -14.0), x * Vector3(-0.6, 1.7, 4.0))
				jogo.ceu.hora = 15.5
