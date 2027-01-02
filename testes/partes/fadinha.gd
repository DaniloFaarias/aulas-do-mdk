extends ParteRobo
## A luzinha do Enzo: só ele tem, acompanha a pé e de carro, avisa do inspetor e roda no "Aprendi no joguinho".

func _init() -> void:
	ordem = 49

func _longe_dela() -> float:
	return jogo.jogador.fadinha.global_position.distance_to(jogo.jogador.global_position)

func jogar() -> void:
	var j := jogo.jogador
	var era := j.id
	jogo.ceu.hora = 12.0
	jogo.inspetor.dormir()
	jogo.trocar("danilo")
	_por(jogo.cidade.nasce + Vector3(0, 0.1, 1.5))
	_confere(j.fadinha == null, "os outros não têm fadinha")
	jogo.trocar("enzo")
	await _espera(1.5)
	var f := j.fadinha
	_confere(f != null and f.visible and _longe_dela() < 2.5, "o Enzo tem, e ela fica no ombro", _longe_dela() if f else -1.0)
	jogo.tela._fala_t = 0.0
	await _foto("fadinha_dia", PI * 0.9, -0.1)
	if fotos:  # de perto, para ver as asas
		var cam := Camera3D.new()
		jogo.add_child(cam)
		cam.fov = 30.0
		cam.global_position = f.global_position + Vector3(0.3, 0.1, 1.6)
		cam.look_at(f.global_position)
		cam.make_current()
		await _foto("fadinha_perto")
		jogo.local.camera.make_current()
		cam.queue_free()
	jogo.ceu.hora = 21.0
	await _espera(0.5)
	_confere(f._luz.light_energy > 0.2, "de noite ela ilumina um pouco", f._luz.light_energy)
	await _foto("fadinha_noite", PI * 0.9, -0.1)
	jogo.ceu.hora = 12.0
	var i := jogo.inspetor
	var casa := i.global_position
	i.acordar()
	i.na_rua = true
	i.global_position = j.global_position + Vector3(0, 0.2, -9)
	await _espera(0.8)
	_confere(f.perigo == i and f._cor.g < 0.5, "inspetor perto: fica vermelha", f._cor)
	_confere(f.global_position.z < j.global_position.z - 0.2, "e vai para o lado de onde ele vem")
	i.dormir()
	i.na_rua = false
	i.global_position = casa
	await _espera(1.2)
	_confere(f.perigo == null and f._cor.g > 0.6, "sem ele, acalma")
	var tocou: AudioStreamPlayer = jogo.sons._tocadores.fadinha
	j.comando.poder = 1
	await _espera(0.3)
	_confere(f.rodando > 0.0 and tocou.playing and tocou.volume_db > -30.0, "no Aprendi no joguinho ela roda em volta e o sininho toca", [f.rodando, tocou.volume_db])
	await _foto("fadinha_giro", PI * 0.9, -0.1)
	await _espera(2.0)
	_confere(f.rodando <= 0.0 and _longe_dela() < 2.5, "depois volta para o ombro")
	_por(jogo.cidade.nasce + Vector3(40, 0.1, 1.5))
	await _espera(0.3)
	_confere(_longe_dela() < 3.0, "levado para longe, ela vai junto", _longe_dela())
	var c := jogo.transito.criar("besouro", jogo.cidade.nasce + Vector3(0, 0.3, 40), 0.0)
	jogo.transito.largar(c)
	j.entrar(c)
	await _espera(1.5)
	_confere(f.visible and _longe_dela() < 3.5, "de carro, ela voa do lado", _longe_dela())
	j.sair()
	c.queue_free()
	j.efeitos.por("invisivel", 1.0)
	await _espera(0.2)
	_confere(not f.visible, "ele some, ela some junto")
	jogo.trocar("danilo")
	await _espera(0.2)
	_confere(j.fadinha == null and not is_instance_valid(f), "trocou de pessoa, ela vai embora")
	jogo.trocar(era)
