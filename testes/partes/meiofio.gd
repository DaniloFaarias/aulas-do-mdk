extends ParteRobo
## Carro no meio-fio: sobe do asfalto para a calçada e desce de volta, devagar, sem travar como numa parede.

func _init() -> void:
	ordem = 8

func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	return jogo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1))

func jogar() -> void:
	if not jogo.cidade is CidadeNova:
		return
	var c: CidadeNova = jogo.cidade
	var p := jogo.jogador
	var sobe := 0
	var desce := 0
	var vezes := 0
	var ruins := []
	for k in c.planta.ladrilhos.keys():
		var q: Dictionary = c.planta.ladrilhos[k]
		if vezes >= 12 or not q.has("calcada"):
			continue
		var x: Array = q.calcada[0]
		var d: PackedFloat32Array = c.dados.slice(x[0], x[0] + x[1] * 8)
		var i: int = 8 * (int(x[1]) / 2)
		if d.size() < i + 8 or d[i + 6] < 0.14:  # só onde há meio-fio de verdade, fora das rampas
			continue
		var b := Vector3(d[i], d[i + 1], d[i + 2])
		var n := Vector3(d[i + 3], 0, d[i + 4]).normalized()
		c.pedacos.garantir(b, 40.0)
		await _espera(0.2)
		var rua := _raio(b - n * 4.0 + Vector3(0, 3, 0), b - n * 4.0 - Vector3(0, 3, 0))
		var cal := _raio(b + n * 2.5 + Vector3(0, 3, 0), b + n * 2.5 - Vector3(0, 3, 0))
		var cal2 := _raio(b + n * 3.2 + Vector3(0, 3, 0), b + n * 3.2 - Vector3(0, 3, 0))
		var cal0 := _raio(b + n * 0.7 + Vector3(0, 3, 0), b + n * 0.7 - Vector3(0, 3, 0))
		if rua.is_empty() or cal.is_empty() or cal2.is_empty() or cal0.is_empty() or cal.position.y - rua.position.y < 0.08 or absf(cal2.position.y - cal.position.y) > 0.1 or absf(cal0.position.y - cal.position.y) > 0.1:
			continue  # calçada larga de verdade: 3,2 m de piso na mesma altura depois do meio-fio
		# a calçada tem de ter lugar para o carro: nada de poste ou parede logo depois do meio-fio
		var lado := Vector3(-n.z, 0, n.x)
		var tapa := false  # poste, banco ou lixeira na frente do carro: ali ele não passa mesmo
		for e: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for y: float in [0.4, 0.62, 0.8]:
				tapa = tapa or not _raio(b - n * 0.6 + lado * e * 0.95 + Vector3(0, y, 0), b + n * 3.5 + lado * e * 0.95 + Vector3(0, y, 0)).is_empty()
		if tapa:
			continue
		vezes += 1
		_limpar_rua(b, 30.0)
		if p.carro:
			var velho := p.carro
			p.sair()
			jogo.transito.largar(velho)
			velho.free()
		var carro := jogo.transito.criar("hatch", rua.position + Vector3(0, 0.3, 0) - n * 2.0, atan2(-n.x, -n.z))
		p.entrar(carro)
		await _espera(0.4)
		p.comando.mover = Vector2(0, 1)
		var t := 0.0
		while t < 5.0 and ((carro.global_position - b).dot(n) < 1.6 or carro.global_position.y < rua.position.y + 0.08):
			await _espera(0.05)
			t += 0.05
			carro.velocidade = minf(carro.velocidade, 5.0)  # devagar, como quem estaciona
		p.comando.mover = Vector2.ZERO
		carro.velocidade = 0.0  # freia em cima da calçada, como quem estaciona
		var subiu: bool = (carro.global_position - b).dot(n) >= 1.6 and carro.global_position.y > rua.position.y + 0.08
		sobe += int(subiu)
		# e desce de ré
		await _espera(0.5)
		p.comando.mover = Vector2(0, -1)
		t = 0.0
		while t < 6.0 and (carro.global_position - b).dot(n) > -1.5:
			await _espera(0.05)
			t += 0.05
			carro.velocidade = maxf(carro.velocidade, -5.0)
		p.comando.mover = Vector2.ZERO
		var desceu: bool = (carro.global_position - b).dot(n) <= -1.5
		desce += int(desceu)
		if not subiu or not desceu:
			ruins.append([b.snappedf(0.1), snappedf(cal.position.y - rua.position.y, 0.01), subiu, desceu, snappedf((carro.global_position - b).dot(n), 0.1)])
	_confere(vezes >= 5 and sobe >= vezes - 1, "o carro sobe do asfalto para a calçada", "%d de %d; %s" % [sobe, vezes, ruins.slice(0, 4)])
	_confere(vezes >= 5 and desce >= vezes - 1, "e desce de volta para a rua", "%d de %d" % [desce, vezes])
