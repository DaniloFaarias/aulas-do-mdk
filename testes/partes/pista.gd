extends ParteRobo
## Boneco, carro e câmera medidos num chão vazio, antes de abrir a cidade. As medidas estão em testes/pista.gd.

func _init() -> void:
	ordem = 1
	precisa_da_cidade = false

func jogar() -> void:
	_poses()
	await _pista()

func _poses() -> void:
	## Toca todas as animações num boneco: juntas válidas, pé no chão e troca de pose sem pulo.
	var m: Node3D = (load("res://assets/bonecos/danilo.glb") as PackedScene).instantiate()
	add_child(m)
	var a := Animador.new(m)
	_confere(Animador._clipes.size() == 28, "28 animações carregam", Animador._clipes.size())
	var ruins := []
	for nome in Animador._clipes:
		for k in 41:
			a._clipe(nome, k / 40.0)
			if not a._h.is_finite() or a._h.length() > 1.0 or a._q.any(func(q): return not q.is_normalized()):
				ruins.append(nome)
				break
	_confere(ruins.is_empty(), "poses são válidas", ruins)
	var pe := func() -> float:  # ponto mais baixo dos dois pés
		var y := INF
		for l in ["L", "R"]:
			y = minf(y, (m.find_child("canela_" + l, true, false) as Node3D).to_global(Vector3(0, -0.297, 0)).y)
		return y
	for t in [["parado", 0.0, 0.0], ["andando", 2.0, 0.0], ["correndo", 6.2, 0.0], ["agachado", 1.0, 1.0]]:
		var baixo := INF
		var alto := -INF
		var salto := 0.0
		var antes := Quaternion.IDENTITY
		for k in 240:
			a.atualizar(1.0 / 60.0, t[1], Animador.DE_PE, t[2])
			var q := (a._j[6] as Node3D).quaternion
			if k > 60:
				baixo = minf(baixo, pe.call())
				alto = maxf(alto, pe.call())
				salto = maxf(salto, rad_to_deg(q.angle_to(antes)))
			antes = q
		_confere(baixo > -0.12 and baixo < 0.08 and alto < 0.32, "pé no chão " + t[0], "de %.2f a %.2f m" % [baixo, alto])
		_confere(salto < 25.0, "perna sem pulo " + t[0], "%.1f graus por quadro" % salto)
	m.free()

func _pista() -> void:
	## Mede a física do carro num chão vazio, antes de abrir a cidade.
	Carro.carregar()
	var pi := Pista.new()
	add_child(pi)
	var fr := await pi.frenagem()
	var solta := await pi.curva(false)
	var mao := await pi.curva(true)
	var salto := await pi.salto(Carro.tipos.keys())
	for t in Carro.tipos:
		var nome: String = Carro.tipos[t].nome
		var f: Dictionary = fr[t]
		_confere(f.metros > 7.5 and f.metros < 18.0 and f.mergulho < -1.0 and f.empina > 0.5, nome + " freia com peso", "%.1f m a 54 km/h, mergulha %.1f°, empina %.1f°" % [f.metros, -f.mergulho, f.empina])
		var s: Dictionary = solta[t]
		var m: Dictionary = mao[t]
		_confere(s.graus > 3.0 and s.graus < 20.0, nome + " solta a traseira", "%.0f° sem freio de mão" % s.graus)
		_confere(m.graus > 12.0 and m.graus < 60.0 and m.graus > s.graus * 1.8, nome + " derrapa no freio de mão", "%.0f°" % m.graus)
		_confere(s.recupera < 1.5 and m.recupera < 1.5 and s.rodou < 45.0 and m.rodou < 45.0, nome + " volta para a reta sozinho", "%.2f s sem e %.2f s com freio de mão" % [s.recupera, m.recupera])
		_confere(s.inclina < -15.0 if Carro.tipos[t].has("moto") else s.inclina > 1.5, nome + " inclina na curva", "%.1f°" % s.inclina)
		var j: Dictionary = salto[t]
		_confere(absf(j.rampa - 14.0) < 2.0, nome + " acompanha a rampa", "%.1f°" % j.rampa)
		_confere(j.ar > 0.4 and j.ar < 1.4 and j.chao and j.tomba < 5.0 and j.afunda < -0.02 and j.depois > j.antes * 0.7, nome + " pousa e segue", "%.2f s no ar, sobe a %.1f m, afunda %.0f cm, %.0f → %.0f m/s" % [j.ar, j.altura, -j.afunda * 100, j.antes, j.depois])
	for t in Carro.tipos:
		var c := pi.carro(t, Vector3(0, 0, 600))
		var esq: Node3D = c._rodas[0]
		var pintou := false
		for m: MeshInstance3D in c.get_node("casco").find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mt := m.get_active_material(i) as StandardMaterial3D
				pintou = pintou or (mt and mt.albedo_color.is_equal_approx(c.cor))
		var meia: float = 0.0 if c.dados.has("moto") else c.dados.W / 2
		_confere(pintou and c._rodas.size() == (2 if c.dados.has("moto") else 4) and absf(esq.position.z + c.dados.eixo) < 0.03 and absf(absf(esq.position.x) - meia) < 0.25, Carro.tipos[t].nome + " tem pintura e rodas no lugar")
		pi.limpa()
	var pneu := await pi.canto()
	_confere(pneu[0] < 0.05 and pneu[1] > 0.5, "pneu canta só quando derrapa", "%.2f na reta, %.2f derrapando" % pneu)
	_confere(fr.onibus.metros > fr.hatch.metros * 1.3 and fr.esportivo.metros < fr.hatch.metros, "cada um freia do seu jeito")
	var b := await pi.beirada()
	_confere(b.passou > 12.0 and b.altura < 0.1 and b.tomba < 5.0, "cai do degrau sem travar", "%.0f m" % b.passou)
	_confere(b.torto < 5.0 and b.deriva < 3.0, "pousa de lado sem capotar", "%.1f°" % b.torto)
	var g := await pi.meio_fio()
	_confere(g.passou > 20.0 and g.inclina > 1.0, "sobe no meio-fio e inclina", "%.1f°" % g.inclina)
	var igual := await pi.batida("hatch", "hatch")
	var pesado := await pi.batida("onibus", "hatch")
	var leve := await pi.batida("hatch", "onibus")
	_confere(igual.b > 6.0 and igual.a < 9.0, "batida mexe com os dois", "15 m/s: quem bate fica com %.1f, o outro sai a %.1f" % [igual.a, igual.b])
	_confere(pesado.b > igual.b * 1.3 and pesado.a > 8.0 and pesado.b < 22.0, "ônibus leva o carro embora", "%.1f e %.1f m/s" % [pesado.a, pesado.b])
	_confere(leve.b < igual.b * 0.5 and leve.a < 2.0, "carro quase não mexe o ônibus", "%.1f e %.1f m/s" % [leve.a, leve.b])
	var fila := await pi.fila()
	_confere(fila.values().all(func(f): return f > 0.3 and f < 6.0), "todos param atrás de um carro parado", "a %.1f m, o ônibus a %.1f m" % [fila.hatch, fila.onibus])
	var em_cima := await pi.montado()
	_confere(em_cima.values().all(func(y): return y < 0.1), "ninguém fica montado em outro carro", em_cima.values().map(func(y): return snappedf(y, 0.01)))
	var w := await pi.parede()
	_confere(w.raspa > 10.0 and w.sai > 3.0, "raspar na parede não gruda", "segue a %.1f m/s e sai %.1f m para o lado" % [w.raspa, w.sai])
	_confere(w.volta > 1.0 and w.frente > -10.1, "bate de frente e volta", "%.1f m/s" % w.volta)
	var cam := await pi.camera()
	_confere(cam.mao and cam.graus > 20.0, "Espaço puxa o freio de mão pelo Comando", "%.0f° de deriva" % cam.graus)
	_confere(cam.passo < 2.0 and cam.tranco < 0.2 and cam.atraso < 55.0 and cam.fim < 3.0, "câmera acompanha a derrapagem sem tranco", "gira até %.0f°/s, fica a até %.0f° do bico e volta a %.1f°" % [cam.passo * 60, cam.atraso, cam.fim])
	var pu := await pi.pulo()
	_confere(pu.altura > 0.85 and pu.altura < 1.15 and pu.ar > 0.4 and pu.ar < 0.8, "pulo sobe um metro e não repete no ar", "%.2f m, %.2f s" % [pu.altura, pu.ar])
	var co := await pi.corrida()
	_confere(co.arranca > 0.2 and co.arranca < 0.7 and co.para > 0.4 and co.para < 1.6 and co.volta > 0.4 and co.volta < 1.1, "corrida tem peso", "arranca em %.2f s, para em %.1f m, meia-volta em %.2f s" % [co.arranca, co.para, co.volta])
	var baixo := await pi.escalada(1.2)
	var alto := await pi.escalada(2.8)
	_confere(absf(baixo - 1.2) < 0.08 and alto < 0.1, "sobe em obstáculo baixo, não em muro alto", "%.2f m e %.2f m" % [baixo, alto])
	var lu := await pi.briga()
	_confere(lu.frente == 1 and lu.costas == 0 and lu.empurra > 0.1, "soco acerta só quem está na frente", "empurra %.1f m" % lu.empurra)
	_confere(lu.cai and lu.levanta, "inspetor cai com cinco socos e levanta depois")
	_confere(lu.dano > 30.0 and lu.esquivou == 0.0, "esquiva na hora certa evita o golpe", "parado perde %.0f, esquivando perde %.0f" % [lu.dano, lu.esquivou])
	_confere(lu.andou > 1.8 and lu.andou < 3.6 and lu.recuo > 0.8 and lu.recuo < 2.4 and lu.folego > 10.0, "esquiva anda e gasta fôlego", "%.1f m, para trás %.1f m, fôlego %.0f" % [lu.andou, lu.recuo, lu.folego])
	var ca := await pi.camera_a_pe()
	_confere(ca.dentro == 0 and ca.tapada == 0, "câmera não atravessa parede", "360 giros num canto, chega a %.2f m da cabeça" % ca.minimo)
	_confere(ca.treme < 1.0 and ca.sobe < 4.0, "câmera não treme", "%.2f cm de tranco, %.1f cm por quadro nos degraus" % [ca.treme, ca.sobe])
	_tempo += 75.0
	pi.free()
