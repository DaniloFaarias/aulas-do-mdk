extends Poder
## Davi, pai dos minis.

class Mini:
	## Um Davi pequeno: corre atrás do item ou do objetivo da missão e leva o inspetor embora.
	extends CharacterBody3D
	var jogo: Jogo
	var pai: Personagem
	var bicho: Inspetor       ## o inspetor que está atrás dele
	var falta := 11.0
	var vaga := 0
	var _anim: Animador
	var _desvia := 0.0
	var _lado := 1.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1 | 8 | 16
		var forma := CollisionShape3D.new()
		var bola := SphereShape3D.new()
		bola.radius = 0.2
		forma.shape = bola
		forma.position.y = 0.21
		add_child(forma)
		var m: Node3D = (load("res://assets/bonecos/davi.glb") as PackedScene).instantiate()
		m.rotation.y = PI
		m.scale = Vector3.ONE * 0.42
		add_child(m)
		_anim = Animador.new(m)

	func _physics_process(dt: float) -> void:
		falta -= dt
		if falta <= 0.0 or not is_instance_valid(pai):
			Enfeite.onda(jogo, global_position, 0.7, Color(0.9, 0.8, 0.5), 0.25)
			queue_free()
			return
		var p := global_position
		var alvo := pai.global_position + Vector3(cos(falta * 1.3 + vaga * 1.6), 0, sin(falta * 1.3 + vaga * 1.6)) * 4.0
		if is_instance_valid(bicho) and bicho.efeitos.tem("distraido"):
			var d := p - bicho.global_position
			d.y = 0.0
			alvo = p + (d.normalized() * 1.5 + (p - pai.global_position).normalized()) * 4.0
		elif not Partida.itens.is_empty():
			alvo = Partida.itens[vaga % Partida.itens.size()]
		elif jogo.alvo_atual() != Vector3.INF:
			alvo = jogo.alvo_atual()
		var vai := alvo - p
		vai.y = 0.0
		var v := 6.8 if vai.length() > 1.0 else 0.0
		_desvia -= dt
		if v > 0.0 and _desvia <= 0.0 and is_on_wall():  # esbarrou: contorna
			_desvia = 0.7
			_lado = [-1.0, 1.0].pick_random()
		vai = vai.normalized().rotated(Vector3.UP, _lado * 1.3 if _desvia > 0.0 else 0.0)
		velocity = Vector3(vai.x * v, velocity.y - 18.0 * dt if not is_on_floor() else -0.5, vai.z * v)
		move_and_slide()
		if v > 0.0:
			rotation.y = lerp_angle(rotation.y, atan2(-vai.x, -vai.z), 1.0 - exp(-dt * 10.0))
		_anim.atualizar(dt, v)

func minis(p: Personagem, d: Dictionary) -> String:
	var bichos := poderes.inimigos(p.global_position, d.raio)
	for k in int(d.quantos):
		var m := Mini.new()
		m.jogo = jogo
		m.pai = p
		m.vaga = k
		m.falta = d.dura
		m.position = p.global_position + Vector3(cos(TAU * k / 4 + 0.7), 0.25, sin(TAU * k / 4 + 0.7)) * Vector3(0.8, 1, 0.8)
		jogo.add_child(m)
		m.reset_physics_interpolation()
		m.add_to_group("minis")
		poderes.minis.append(m)
	for k in bichos.size():
		bichos[k].enfeiticar("distraido", d.dura, poderes.minis[-1 - k % int(d.quantos)])
		if k < int(d.quantos):  # cada um corre do seu
			poderes.minis[-1 - k].bicho = bichos[k]
	onda(p, 3.0, Color(1.0, 0.85, 0.4))
	return ""

func moinho(p: Personagem, d: Dictionary) -> String:
	## Gira de cabeça para baixo; a cada volta sai uma onda que derruba.
	var t := [0.0, 0.0]
	poderes.durante(p, d, ["break", "protegido"], func(dt: float) -> bool:
		t[0] += dt
		t[1] -= dt
		# de ponta-cabeça: a cabeça fica no chão e o corpo roda em volta dela
		var alto := smoothstep(0.0, 0.3, t[0]) * (1.0 - smoothstep(d.dura - 0.3, d.dura, t[0]))
		p._visual.transform = Transform3D(Basis(Vector3.UP, t[0] * TAU / d.volta) * Basis(Vector3.RIGHT, PI * alto), Vector3(0, 1.78 * alto, 0))
		if t[1] <= 0.0:
			t[1] = d.volta
			derrubar(p, d, d.raio)
			jogo.gente.assustar(p.global_position, d.raio)
			onda(p, d.raio, Color(1.0, 0.7, 0.25))
		return true, func(): p._visual.transform = EM_PE)
	return ""

func calma(p: Personagem, d: Dictionary) -> String:
	Partida.procurado = 0.0
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("fugindo", d.dura, p)
	onda(p, d.raio, Color(0.6, 0.85, 1.0))
	return ""
