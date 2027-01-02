class_name Trem
extends Node3D
## O trem da região. Dá a volta sempre no mesmo sentido: some na terra depois da vila, corre por baixo e
## sai do outro lado da cidade. Para nas estações, leva quem estiver dentro ou em cima, avisa na
## passagem de nível e, de madrugada, vem apagado e vazio. Os números estão em dados/trem.json.
## O trilho é o de Marcos. "d" é a distância da ponta do trilho; além dele vem o tubo.

enum { ANDA, PARADO }

const FUNDO := -46.0         ## altura do tubo: debaixo de tudo
const FORA := 11.0           ## quanto o meio de um carro entra na boca antes de passar para o tubo
const AVISO := 9.5           ## segundos antes, a passagem de nível começa a tocar

var jogo: Jogo
var cid: CidadeNova
var dados: Dictionary
var carros: Array = []       ## {no: StaticBody3D, tipo, comp, atras, portas, formas}
var d := 0.0                 ## onde está o meio da locomotiva
var v := 0.0
var estado := ANDA
var parada := 0              ## a próxima, ou aquela em que está
var falta := 0.0             ## segundos até partir
var fantasma := false
var voltas := 0
var paradas: Array = []      ## {nome, em: Vector3, d, lado, tempo}
var passagens: Array = []    ## {em, d, luzes, bracos, barra, fechada}
var _l0 := 0.0               ## d em que a volta começa e acaba no trilho
var _l1 := 0.0
var _tubo := 0.0
var _boca: Transform3D       ## começo do tubo
var _abre := 0.0             ## portas, de 0 a 1
var _apitou := -1
var _ronco: AudioStreamPlayer3D
var _apito: AudioStreamPlayer3D
var _farol: SpotLight3D
var _dentro: Array[OmniLight3D] = []
var _gente: Array[Node3D] = []
var _luz := StandardMaterial3D.new()
var _pisca: Array[StandardMaterial3D] = []
var _levados := {}           ## quem está no trem -> índice do carro
var _bateu := {}             ## quem já levou -> até quando
var _perdido := {}           ## a pé no tubo -> segundos
var _t := 0.0

func _ready() -> void:
	name = "trem"
	process_physics_priority = -10  # anda antes de quem ele leva
	dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/trem.json"))
	var m := cid.marcos
	_l0 = m.boca(0) * 2.0 - FORA
	_l1 = m.boca(1) * 2.0 + FORA
	_tubo = dados.tunel
	_luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_luz.albedo_color = Color(1.0, 0.95, 0.82)
	for i in 2:
		var p := StandardMaterial3D.new()
		p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pisca.append(p)
	_fazer_tubo()
	var atras := 0.0
	var antes := 0.0
	for tipo in dados.comboio:
		var comp: float = dados.comprimentos[tipo]
		if antes > 0.0:
			atras += (antes + comp) / 2 + dados.engate
		antes = comp
		_carro(tipo, comp, atras)
	var meio: float = (carros[-1].atras + carros[-1].comp / 2 - carros[0].comp / 2) / 2  # do meio da locomotiva ao do comboio
	for p in dados.paradas:
		var k := m.parada(p.na)
		paradas.append({"nome": p.nome, "d": k * 2.0 + meio, "em": m._trilho[k][0], "lado": p.lado, "tempo": p.tempo})
	_por_passagens()
	_sons()
	d = paradas[0].d - 260.0 if paradas[0].d > 300.0 else _l0
	_por_no_lugar(true)

# ---------- caminho ----------

func total() -> float:
	return _l1 - _l0 + _tubo

func _ponto(x: float) -> Array:
	## [posição, direção] a x metros, já dando a volta. O trecho é escolhido pelo meio do carro.
	x = _l0 + fposmod(x - _l0, total())
	if x >= _l1:
		return [_boca * Vector3(0, 0, -(x - _l1)), -_boca.basis.z]
	var t: Array = cid.marcos._trilho
	var k := clampi(int(x / 2.0), 0, t.size() - 2)
	var f := x / 2.0 - k
	return [t[k][0].lerp(t[k + 1][0], f), (t[k + 1][0] - t[k][0]).normalized()]

func no_tubo(x: float) -> bool:
	return fposmod(x - _l0, total()) >= _l1 - _l0

func _lugar(x: float, comp: float) -> Transform3D:
	## O carro se apoia nos dois truques, como de verdade: na curva o meio dele corta por dentro.
	var h := comp / 2 - 2.2
	var a: Vector3
	var b: Vector3
	if no_tubo(x):
		var p := _ponto(x)
		a = p[0] + p[1] * h
		b = p[0] - p[1] * h
	else:
		x = _l0 + fposmod(x - _l0, total())
		var t: Array = cid.marcos._trilho
		var em := func(y: float) -> Vector3:
			var k := clampi(int(y / 2.0), 0, t.size() - 2)
			return t[k][0].lerp(t[k + 1][0], y / 2.0 - k)
		a = em.call(x + h)
		b = em.call(x - h)
	return Transform3D(Basis.looking_at((a - b).normalized()), (a + b) / 2 + Vector3(0, 0.15, 0))

func velocidade() -> Vector3:
	return -carros[0].no.global_basis.z * v

# ---------- montagem ----------

func _carro(tipo: String, comp: float, atras: float) -> void:
	var n := StaticBody3D.new()
	n.collision_layer = 1
	n.collision_mask = 0
	n.name = "%s_%d" % [tipo, carros.size()]
	add_child(n)
	var portas := []
	var formas := []
	var caixas := []
	match tipo:
		"locomotiva":
			TremMalha.locomotiva(n, comp, dados.cores, _luz)
			caixas = TremMalha.formas_locomotiva(comp)
			_farol = SpotLight3D.new()
			_farol.position = Vector3(0, 2.3, -comp / 2 + 0.1)
			_farol.rotation.x = -0.06
			_farol.light_color = Color(1.0, 0.93, 0.76)
			_farol.light_energy = 9.0
			_farol.spot_range = 60.0
			_farol.spot_angle = 24.0
			n.add_child(_farol)
			_boneco(n, Vector3(0.65, 1.12, -1.7), 0.0, false)
		"passageiros":
			portas = TremMalha.passageiros(n, comp, dados.cores, _luz)
			caixas = TremMalha.formas_passageiros(comp)
			var l := OmniLight3D.new()
			l.position = Vector3(0, 2.6, 0)
			l.omni_range = 7.5
			l.light_color = Color(1.0, 0.92, 0.74)
			l.light_energy = 1.3
			l.distance_fade_enabled = true
			l.distance_fade_begin = 80.0
			n.add_child(l)
			_dentro.append(l)
			var s := RandomNumberGenerator.new()
			s.seed = carros.size() * 7
			for e: float in [-1.0, 1.0]:
				for z: float in [-5.0, -1.5, 0.2, 1.7, 5.1]:
					if s.randf() < 0.6:
						_boneco(n, Vector3(e * 1.02, TremMalha.PISO - 0.02, z + s.randf_range(-0.2, 0.2)), -e * PI / 2, true)
		_:
			TremMalha.gondola(n, comp, dados.cores)
			caixas = TremMalha.formas_gondola(comp)
	for q in caixas:
		_forma(n, q[0], q[1])
	for p in portas:
		if p[3] < 0.0:  # uma forma por par de folhas
			formas.append([_forma(n, Vector3(0.10, 2.0, TremMalha.VAO), Vector3(p[0].position.x, TremMalha.PISO + 1.0, p[2] + TremMalha.VAO / 4)), p[1]])
	carros.append({"no": n, "tipo": tipo, "comp": comp, "atras": atras, "portas": portas, "formas": formas, "tubo": true})

func _forma(n: Node3D, tam: Vector3, p: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = tam
	c.shape = f
	c.position = p
	n.add_child(c)
	return c

func _boneco(n: Node3D, p: Vector3, giro: float, sentado: bool) -> void:
	## Gente parada, com uma pose só. Some na madrugada.
	var g := GenteVisual.montar(GenteVisual.sortear(4100 + _gente.size() * 31, {"idade": ["jovem", "adulto", "adulto", "idoso"][_gente.size() % 4]}))
	g.position = p
	g.rotation.y = PI + giro
	n.add_child(g)
	Animador.new(g).atualizar(0.0, 0.0, Animador.SENTADO if sentado else Animador.NO_LEME)
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 75.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gente.append(g)

func _fazer_tubo() -> void:
	## O caminho por baixo da terra: só quem está no trem vê.
	var a: Array = cid.marcos._trilho[cid.marcos.boca(0)]
	var p: Vector3 = a[0]
	_boca = Transform3D(Basis.looking_at(a[1]), Vector3(p.x, FUNDO, p.z) - a[1] * (_tubo + 30.0))
	var n := StaticBody3D.new()
	n.name = "tubo"
	n.collision_mask = 0
	add_child(n)
	n.global_transform = _boca
	var m := Molde.new()
	var escuro := Molde.tinta("cimento", Color(0.20, 0.19, 0.17), 0.35, 1.0)
	var comp := _tubo + 60.0
	var z := -_tubo / 2
	for q in [[Vector3(6.4, 0.5, comp), Vector3(0, -0.65, z)], [Vector3(6.4, 0.5, comp), Vector3(0, 5.5, z)], [Vector3(0.5, 6.6, comp), Vector3(-2.95, 2.4, z)], [Vector3(0.5, 6.6, comp), Vector3(2.95, 2.4, z)]]:
		m._seis_faces(q[0] / 2, q[1], Basis(), escuro)
		_forma(n, q[0], q[1])
	for e: float in [-1.0, 1.0]:
		m._seis_faces(Vector3(3.2, 3.3, 0.2), Vector3(0, 2.4, z + e * comp / 2), Basis(), Molde.tinta("", Color(0.01, 0.01, 0.01)))
		m.caixa(Vector3(0.08, 0.14, comp), Vector3(e * 0.75, 0.0, z), Molde.tinta("", Color(0.4, 0.34, 0.3), 1.0, 0.4, 0.5), false)
	for k in 5:
		m.caixa(Vector3(0.10, 0.22, 0.5), Vector3(-2.66, 3.2, -8.0 - k * (_tubo - 16.0) / 4.0), Molde.tinta("", Color(0.9, 0.5, 0.15)), false)
	m.malhas(n, 200.0)

# ---------- passagem de nível ----------

func _por_passagens() -> void:
	var t: Array = cid.marcos._trilho
	var k := 0
	while k < t.size():
		if not t[k][3]:
			k += 1
			continue
		var de := k
		while k < t.size() and t[k][3]:
			k += 1
		var meio: Vector3 = t[(de + k) / 2][0]
		var r := cid.ruas.perto(meio, 20.0)
		if r.is_empty():
			continue
		_passagem(r, (de + k))

func _passagem(r: Dictionary, onde: float) -> void:
	var e: Dictionary = cid.ruas.trechos[r.trecho]
	var x := {"em": r.em, "d": onde, "bracos": [], "barra": [], "fechada": false, "som": null}
	var n := Node3D.new()
	add_child(n)
	var dir := cid.ruas.direcao([r.trecho, 1], r.d)
	var trilho: Vector3 = _ponto(onde)[1] * Vector3(1, 0, 1)
	var torto := maxf(0.5, absf(dir.cross(trilho.normalized()).y))
	for s: float in [-1.0, 1.0]:
		var vem: Vector3 = dir * s                    # quem vem por aqui anda para lá
		var direita := vem.cross(Vector3.UP)
		var longe: float = (4.2 + e.largura / 2 * sqrt(1.0 - torto * torto)) / torto
		var p: Vector3 = r.em - vem * longe + direita * (e.largura / 2 + 0.55)
		p.y = cid.chao(p.x, p.z)
		var g := atan2(-vem.x, -vem.z)                # +z para quem chega
		var b := Basis(Vector3.UP, g)
		var no := Node3D.new()
		no.position = p
		no.rotation.y = g
		n.add_child(no)
		var m := Molde.new()
		var branco := Molde.tinta("", Color(0.82, 0.81, 0.76), 1.0, 0.6)
		var preto := Molde.tinta("", Color(0.07, 0.07, 0.07), 1.0, 0.6)
		var verm := Molde.tinta("", Color(0.68, 0.10, 0.08), 1.0, 0.55)
		m.cilindro(0.07, 0.07, 3.3, Vector3.ZERO, branco, 10)
		m.caixa(Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0), Molde.tinta("", Color(0.45, 0.46, 0.45), 1.0, 0.6), false)
		for q: float in [-1.0, 1.0]:  # cruz de santo andré
			var c := Vector3(cos(0.70 * q), sin(0.70 * q), 0)
			m.cano(Vector3(0, 2.95, 0.09) - c * 0.62, Vector3(0, 2.95, 0.09) + c * 0.62, 0.075, branco, 4)
			m.cano(Vector3(0, 2.95, 0.10) - c * 0.64, Vector3(0, 2.95, 0.10) - c * 0.42, 0.079, verm, 4)
			m.cano(Vector3(0, 2.95, 0.10) + c * 0.42, Vector3(0, 2.95, 0.10) + c * 0.64, 0.079, verm, 4)
			m.cano(Vector3(q * 0.34, 2.2, -0.04), Vector3(q * 0.34, 2.2, 0.06), 0.20, preto, 18)
			m.cano(Vector3(q * 0.34, 2.2, 0.05), Vector3(q * 0.34, 2.2, 0.09), 0.13, _pisca[0 if q < 0.0 else 1], 16)
		m.caixa(Vector3(0.8, 0.06, 0.06), Vector3(0, 2.2, -0.05), preto, false)
		m.malhas(no, 220.0)
		var braco := Node3D.new()  # a cancela, que fecha só a mão de quem chega
		braco.position = Vector3(-0.1, 0.98, 0.32)
		no.add_child(braco)
		m = Molde.new()
		var comp: float = e.largura / 2 + 0.2
		for k in 6:
			m.caixa(Vector3(comp / 6.0, 0.10, 0.05), Vector3(-(k + 0.5) * comp / 6.0, 0, 0), verm if k % 2 == 0 else branco, false)
		m.caixa(Vector3(0.34, 0.26, 0.10), Vector3(0.24, 0, 0), preto, false)
		m.malhas(braco, 220.0)
		braco.rotation.z = -1.35
		x.bracos.append(braco)
		var a := Node3D.new()  # o que o trânsito enxerga: fica enterrado, ninguém esbarra
		a.set_meta("anteparo", true)
		a.set_meta("asfalto", true)
		a.position = r.em - vem * (longe - 0.4) + direita * e.largura / 4 - Vector3(0, 1.9, 0)
		n.add_child(a)
		x.barra.append(a)
	var som := AudioStreamPlayer3D.new()
	som.unit_size = 7.0
	som.max_distance = 80.0
	som.position = r.em + Vector3(0, 2.5, 0)
	n.add_child(som)
	x.som = som
	passagens.append(x)

func _ver_passagens(dt: float) -> void:
	var fim: float = carros[-1].atras + carros[-1].comp / 2
	var pisca := fposmod(_t, 1.0) < 0.5
	for i in 2:
		_pisca[i].albedo_color = Color(0.20, 0.03, 0.03)
	var alguma := false
	for x in passagens:
		var ate := fposmod(x.d - d + fim + 6.0, total()) - fim - 6.0   # negativo: está passando
		var fecha: bool = ate < maxf(v, 4.0) * AVISO + 8.0 and not (estado == PARADO and ate > 0.0 and falta > 4.0) and not fantasma
		if fecha != x.fechada:
			x.fechada = fecha
			for a: Node3D in x.barra:
				if fecha:
					a.add_to_group("pedestres")
				else:
					a.remove_from_group("pedestres")
		alguma = alguma or fecha
		for b: Node3D in x.bracos:
			b.rotation.z = move_toward(b.rotation.z, 0.0 if fecha else -1.35, dt * 0.6)
		if fecha and jogo.sons and not x.som.playing:
			x.som.stream = jogo.sons._tocadores.sino.stream
			x.som.play()
	if alguma:
		_pisca[0 if pisca else 1].albedo_color = Color(1.0, 0.13, 0.08)

# ---------- andar ----------

func _physics_process(dt: float) -> void:
	_t += dt
	if not _espera_cena():
		_mandar(dt)
	_por_no_lugar(false)
	_portas(dt)
	_ver_passagens(dt)
	_bater()
	_achar_perdidos(dt)
	_barulho(dt)

func _espera_cena() -> bool:
	## Se quem está no trem entrou numa cena, o trem espera ela acabar.
	if _levados.keys().any(func(q): return is_instance_valid(q) and q is Personagem and q.em_cena):
		v = 0.0
		return true
	return false

func _mandar(dt: float) -> void:
	var alvo: Dictionary = paradas[parada]
	if estado == PARADO:
		v = 0.0
		falta -= dt
		if falta <= 0.0 and _abre <= 0.0:
			estado = ANDA
			parada = (parada + 1) % paradas.size()
			_apitar(0.8)
		return
	var longe := fposmod(alvo.d - d, total())
	var vmax: float = dados.madrugada.velocidade if fantasma else dados.velocidade
	var pode := minf(vmax, sqrt(maxf(0.0, 2.0 * dados.freia * longe)) + 0.12)
	v = minf(pode, v + dados.arranca * dt) if v < pode else maxf(pode, v - dados.freia * 1.6 * dt)
	var anda := v * dt
	if longe <= anda + 0.02 or longe > total() - 1.0:
		d = alvo.d
		v = 0.0
		estado = PARADO
		falta = dados.madrugada.tempo if fantasma else alvo.tempo
	else:
		if longe < 170.0 and _apitou != parada:
			_apitou = parada
			_apitar(1.0)
		elif longe > 200.0:
			_apitou = -1
		d += anda
	if d >= _l0 + total():
		d -= total()
		voltas += 1
	if no_tubo(d) and no_tubo(d - carros[-1].atras):
		_trocar(jogo.ceu.madrugada())

func _trocar(noite: bool) -> void:
	## Só muda de cara debaixo da terra, onde ninguém vê. Com gente dentro, fica como está.
	if fantasma == noite or not _levados.is_empty():
		return
	fantasma = noite
	for g in _gente:
		g.visible = not noite

func chega_em(qual: int) -> float:
	## Mais ou menos quantos segundos faltam para o trem parar na estação.
	var t := 0.0
	var de := d
	var i := parada
	if estado == PARADO:
		if qual == parada:
			return 0.0
		t = falta
		i = (parada + 1) % paradas.size()
	for k in paradas.size():
		var longe := fposmod(paradas[i].d - de, total())
		t += longe / dados.velocidade + dados.velocidade * (0.5 / dados.arranca + 0.5 / dados.freia) * (1.0 if k > 0 or v < 1.0 else 0.5)
		if i == qual:
			return t
		t += paradas[i].tempo
		de = paradas[i].d
		i = (i + 1) % paradas.size()
	return t

func _por_no_lugar(primeira: bool) -> void:
	## Move os carros e, junto com cada um, quem está nele.
	var agora := {}
	for i in carros.size():
		var c: Dictionary = carros[i]
		var n: StaticBody3D = c.no
		var de := n.global_transform
		var x: float = d - c.atras
		var para := _lugar(x, c.comp)
		var tubo := no_tubo(x)
		var pulou: bool = primeira or tubo != c.tubo
		c.tubo = tubo
		if not primeira:
			for g in ["personagens", "inimigos"]:
				for q: CharacterBody3D in get_tree().get_nodes_in_group(g):
					if not agora.has(q) and _esta_nele(q, de, c):
						agora[q] = i
						_levar(q, de, para, pulou)
		n.global_transform = para
		PhysicsServer3D.body_set_state(n.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, para)  # vale já, para quem anda neste passo
		if pulou:
			n.reset_physics_interpolation()
	for q in _levados:
		if is_instance_valid(q) and not agora.has(q) and q is Personagem:
			q.velocity += q.embalo * Vector3(1, 0, 1)  # pulou fora: sai com a velocidade do trem
			q.embalo = Vector3.ZERO
			q.embalo_giro = 0.0
	_levados = agora

func _esta_nele(q: CharacterBody3D, de: Transform3D, c: Dictionary) -> bool:
	if q is Personagem and q.carro:
		return false
	var p := q.global_position
	if absf(p.x - de.origin.x) + absf(p.z - de.origin.z) > 14.0:
		return false
	var l := de.affine_inverse() * p
	return absf(l.x) < TremMalha.LARG / 2 + 0.12 and absf(l.z) < c.comp / 2 + dados.engate / 2 and l.y > TremMalha.PISO - 0.2 and l.y < TremMalha.TETO + 2.2

func _levar(q: CharacterBody3D, de: Transform3D, para: Transform3D, pulou: bool) -> void:
	var muda := para * de.affine_inverse()
	var antes := q.global_position
	q.global_position = muda * antes
	var giro := angle_difference(de.basis.get_euler().y, para.basis.get_euler().y)
	q.rotation.y += giro
	PhysicsServer3D.body_set_state(q.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, q.global_transform)
	if q is Personagem:
		q._de = muda * q._de  # se estava subindo em alguma coisa, ela andou junto
		q._ate = muda * q._ate
		q._dir = q._dir.rotated(Vector3.UP, giro)
		q.embalo = -para.basis.z * v
		q.embalo_giro = giro * Engine.physics_ticks_per_second
	if pulou:
		q.reset_physics_interpolation()

func leva(q: Node3D) -> bool:
	return _levados.has(q)

func _portas(dt: float) -> void:
	var abre := estado == PARADO and falta > 2.2
	_abre = move_toward(_abre, 1.0 if abre else 0.0, dt * 0.9)
	var lado: float = paradas[parada].lado
	var k := smoothstep(0.0, 1.0, _abre)
	for c in carros:
		for p in c.portas:
			p[0].position.z = p[2] + (p[3] * k if p[1] == lado else 0.0)
		for f in c.formas:
			f[0].disabled = f[1] == lado and _abre > 0.35

# ---------- quem está na frente ----------

func _bater() -> void:
	if v < 1.0:
		return
	var n: StaticBody3D = carros[0].no
	var volta := n.global_transform.affine_inverse()
	var h: float = carros[0].comp / 2
	var agora := Engine.get_physics_frames()
	for g in ["personagens", "inimigos", "pedestres", "carros"]:
		for q: Node3D in get_tree().get_nodes_in_group(g):
			if q.has_meta("anteparo") or q is Carro and q.remoto or jogo.transito.espelho and not q is Personagem or absf(q.global_position.x - n.global_position.x) + absf(q.global_position.z - n.global_position.z) > 20.0 or _levados.has(q):
				continue
			var l := volta * q.global_position
			var larg := TremMalha.LARG / 2 + 0.35
			var frente := h + 0.9 + v * 0.03
			if q is Carro:
				var cruza := absf(q.global_basis.z.dot(n.global_basis.x))
				larg += lerpf(q.dados.W, q.dados.L, cruza) / 2
				frente += lerpf(q.dados.L, q.dados.W, cruza) / 2
			if absf(l.x) > larg or l.z < -frente or l.z > -h + 1.5 or l.y < -1.2 or l.y > 2.6 or _bateu.get(q, 0) > agora:
				continue
			_bateu[q] = agora + 75
			_jogar(q, 1.0 if l.x >= 0.0 else -1.0)

func _jogar(q: Node3D, s: float) -> void:
	var n: StaticBody3D = carros[0].no
	var lado := n.global_basis.x * s
	var fora := lado * (6.0 + v * 0.28) + velocidade() * 0.45
	if q is Personagem:
		if q.carro or q.em_cena or q.vida <= 0.0:
			return
		q.levar_dano(minf(12.0 + v * 2.6, maxf(0.0, q.vida - 1.0)))  # derruba com força, mas não mata na hora
		q.arremessar(fora + Vector3(0, 3.6, 0))
	elif q is Inspetor:
		q.derrubar(8.0, fora)
	elif q is Carro:
		q.empurrar(velocidade() * 0.9 - q.plano() * 0.6 + lado * 5.0, n.global_position)
		if q.motorista:
			q.motorista.levar_dano(minf(v * 1.6, maxf(0.0, q.motorista.vida - 1.0)))
	elif q.get_parent() is Gente:
		q.get_parent().levar_golpe(q, lado * 3.4, null)
	else:
		return
	if jogo.sons:
		Agua.mundo.som("batida", q.global_position, 1.1, 0.6)

func _achar_perdidos(dt: float) -> void:
	## Quem pulou do trem debaixo da terra acha a saída pela boca do lado da cidade.
	for q: Personagem in get_tree().get_nodes_in_group("personagens"):
		if q.global_position.y > FUNDO + 14.0 or _levados.has(q):
			_perdido.erase(q)
			continue
		_perdido[q] = _perdido.get(q, 0.0) + dt
		if _perdido[q] > 2.5:
			_perdido.erase(q)
			var b: Array = cid.marcos._trilho[cid.marcos.boca(0) + 5]
			q.global_position = b[0] + b[1].cross(Vector3.UP) * 4.0 + Vector3(0, 0.6, 0)
			q.velocity = Vector3.ZERO
			q.reset_physics_interpolation()

# ---------- som e luz ----------

func _sons() -> void:
	_ronco = AudioStreamPlayer3D.new()
	_ronco.unit_size = 13.0
	_ronco.max_distance = 260.0
	_ronco.attenuation_filter_cutoff_hz = 2600.0
	add_child(_ronco)
	_apito = AudioStreamPlayer3D.new()
	_apito.unit_size = 38.0
	_apito.max_distance = 700.0
	add_child(_apito)

func _apitar(forte: float) -> void:
	if not jogo.sons or no_tubo(d):
		return
	_apito.stream = jogo.sons._tocadores.apito.stream
	_apito.pitch_scale = 0.62 if fantasma else 1.0
	_apito.volume_db = linear_to_db(forte * (0.7 if fantasma else 0.9))
	_apito.play()

func _barulho(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not jogo.sons or not cam:
		return
	if not _ronco.playing:
		_ronco.stream = jogo.sons._tocadores.trem.stream
		_ronco.play()
	if not fantasma:  # ninguém sentado tapa a câmera de quem viaja
		for g in _gente:
			g.visible = g.global_position.distance_squared_to(cam.global_position - Vector3(0, 0.9, 0)) > 1.7
	var perto: Dictionary = carros[0]  # o som vem do carro mais perto de quem ouve: chega, passa e vai embora
	for c in carros:
		if c.no.global_position.distance_squared_to(cam.global_position) < perto.no.global_position.distance_squared_to(cam.global_position):
			perto = c
	_ronco.global_position = perto.no.global_position + Vector3(0, 1.0, 0)
	_apito.global_position = carros[0].no.global_position + Vector3(0, 3.5, 0)
	var k := clampf(v / dados.velocidade, 0.0, 1.0)
	_ronco.pitch_scale = (0.45 + 0.65 * k) * (0.7 if fantasma else 1.0)
	_ronco.volume_db = linear_to_db(0.18 + 0.75 * k)
	var acesa: bool = not fantasma and (jogo.ceu.noite > 0.35 or no_tubo(d))
	_farol.visible = acesa
	for l in _dentro:
		l.visible = acesa
	_luz.albedo_color = Color(0.05, 0.05, 0.045) if fantasma else (Color(1.0, 0.95, 0.80) if acesa else Color(0.78, 0.76, 0.70))
