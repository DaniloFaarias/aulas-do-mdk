class_name Roupas
extends RefCounted
## O que se compra na Boné e Cia: boné, óculos, corrente, colete e jaqueta. Cada peça é feita aqui, por
## código, no formato da cabeça ou do tronco de quem vai usar, e fica pendurada na junta do boneco
## (cabeca, corpo, braco_R e braco_L), como a arma fica na mão. O arquivo do boneco não muda.
## O que cada um veste mora em Partida.visual[id][lugar]; aplicar() veste de novo quando o boneco nasce.

const LUGAR := {"bone": "cabeca", "oculos": "olhos", "corrente": "pescoco", "colete": "tronco", "jaqueta": "tronco"}
const JUNTA := {"cabeca": "cabeca", "olhos": "cabeca", "pescoco": "corpo", "tronco": "corpo"}
const OLHO := Vector2(0.30, 0.385)   ## onde fica o olho esquerdo na foto do rosto (u, v); o direito é 1 - u

static var _pontos := {}   ## boneco/junta -> vértices da malha, no espaço da junta
static var _prontas := {}  ## boneco + peça -> [ArrayMesh, ...]

static func aplicar(p: Node3D) -> void:
	## Tira o que o boneco vestia e veste o que Partida diz. Serve para quem nasce, troca ou é chamado.
	var corpo: Node3D = p.get("_visual")
	if not is_instance_valid(corpo):
		return
	for n in corpo.find_children("roupa_*", "", true, false):
		n.get_parent().remove_child(n)
		n.queue_free()
	var veste: Dictionary = Partida.visual.get(p.get("id"), {})
	for lugar in veste:
		if veste[lugar] is Dictionary and JUNTA.has(lugar):
			vestir(corpo, String(p.get("id")), lugar, veste[lugar])

static func vestir(corpo: Node3D, id: String, lugar: String, s: Dictionary) -> void:
	var junta: Node3D = corpo.find_child(JUNTA[lugar], true, false)
	if junta == null:
		return
	var chave := id + "|" + JSON.stringify(s)
	if not _prontas.has(chave):
		_prontas[chave] = _fazer(corpo, id, s)
	var feitas: Array = _prontas[chave]
	for i in feitas.size():
		if feitas[i] == null:
			continue
		var onde: Node3D = junta if i == 0 else corpo.find_child(["braco_R", "braco_L"][i - 1], true, false)
		if onde == null:
			continue
		var m := MeshInstance3D.new()
		m.name = "roupa_" + lugar + ("" if i == 0 else "_" + "RL"[i - 1])
		m.mesh = feitas[i]
		onde.add_child(m)

static func _fazer(corpo: Node3D, id: String, s: Dictionary) -> Array:
	## Devolve a malha da junta principal e, na jaqueta, as das mangas.
	var cab: Node3D = corpo.find_child("cabeca", true, false)
	var tronco: Node3D = corpo.find_child("corpo", true, false)
	match String(s.get("peca", "")):
		"bone":
			return [_bone(_de(id, cab), s)]
		"oculos":
			return [_oculos(_de(id, cab), _rosto(cab), s)]
		"corrente":
			return [_corrente(_de(id, tronco), _tris(id, tronco), s)]
		"colete", "jaqueta":
			var r := [_colete(_de(id, tronco), _tris(id, tronco), s, tronco)]
			if s.peca == "jaqueta":
				for lado in ["braco_R", "braco_L"]:
					var b: Node3D = corpo.find_child(lado, true, false)
					r.append(_manga(_tris(id, b), s) if b else null)
			return r
	return []

# ---------- medir o boneco ----------

static func _de(id: String, junta: Node3D) -> PackedVector3Array:
	## Os vértices das malhas penduradas na junta (sem o rosto), no espaço dela.
	var k := id + "/" + junta.name
	if _pontos.has(k):
		return _pontos[k]
	var r := PackedVector3Array()
	for m in junta.get_children():
		if m is MeshInstance3D and m.name != "rosto" and not String(m.name).begins_with("roupa_") and m.mesh:
			for i in m.mesh.get_surface_count():
				for v: Vector3 in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					r.append(m.transform * v)
	_pontos[k] = r
	return r

static func _tris(id: String, junta: Node3D) -> PackedVector3Array:
	## Os triângulos das malhas da junta, três pontos cada, no espaço dela.
	var k := id + "/" + junta.name + "/t"
	if _pontos.has(k):
		return _pontos[k]
	var r := PackedVector3Array()
	for m in junta.get_children():
		if m is MeshInstance3D and m.name != "rosto" and not String(m.name).begins_with("roupa_") and m.mesh:
			for i in m.mesh.get_surface_count():
				var arr: Array = m.mesh.surface_get_arrays(i)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ii = arr[Mesh.ARRAY_INDEX]
				var n: int = ii.size() if ii != null else vs.size()
				for q in n:
					r.append(m.transform * vs[ii[q] if ii != null else q])
	_pontos[k] = r
	return r

static func _corte(tris: PackedVector3Array, o: Vector3, e: Vector3, u: Vector3, v: Vector3, t: float) -> Array:
	## O contorno do boneco no plano que corta o eixo e na altura t: ângulo e distância de cada ponto.
	var a := PackedFloat32Array()
	var r := PackedFloat32Array()
	for i in range(0, tris.size(), 3):
		for j in 3:
			var p0 := tris[i + j]
			var p1 := tris[i + (j + 1) % 3]
			var h0 := (p0 - o).dot(e) - t
			var h1 := (p1 - o).dot(e) - t
			if (h0 > 0.0) == (h1 > 0.0) or h0 == h1:
				continue
			var q := p0.lerp(p1, h0 / (h0 - h1)) - o
			q -= e * q.dot(e)
			a.append(atan2(q.dot(u), q.dot(v)))
			r.append(q.length())
	return [a, r]

static func _contorno(tris: PackedVector3Array, o: Vector3, e: Vector3, u: Vector3, v: Vector3, ts: Array, S: int) -> PackedFloat32Array:
	## O maior contorno entre os cortes ts, em S gomos; gomo vazio copia o vizinho, depois alisa.
	var l := PackedFloat32Array()
	l.resize(S)
	l.fill(-1.0)
	for t: float in ts:
		var c := _corte(tris, o, e, u, v, t)
		var aa: PackedFloat32Array = c[0]
		var rr: PackedFloat32Array = c[1]
		for i in aa.size():
			var f := fposmod(aa[i], TAU) / TAU * S
			for k in [int(f) % S, int(f + 0.5) % S]:
				l[k] = maxf(l[k], rr[i])
	if l.count(-1.0) == S:
		l.fill(0.05)
	for volta in S:
		if not l.has(-1.0):
			break
		var n := l.duplicate()
		for k in S:
			if l[k] < 0.0:
				n[k] = maxf(l[(k + S - 1) % S], l[(k + 1) % S])
		l = n
	for volta in 2:
		var n := l.duplicate()
		for k in S:
			n[k] = maxf(l[k], (l[(k + S - 1) % S] + l[(k + 1) % S]) * 0.5)
		l = n
	return l

static func _caixa(pts: PackedVector3Array) -> AABB:
	var a := AABB(pts[0], Vector3.ZERO)
	for v in pts:
		a = a.expand(v)
	return a

static func _polar(pts: PackedVector3Array, o: Vector3, e: Vector3, u: Vector3, v: Vector3) -> Array:
	## Cada vértice visto do eixo: ângulo (0 = para v), distância do eixo e altura ao longo dele.
	var a := PackedFloat32Array()
	var r := PackedFloat32Array()
	var t := PackedFloat32Array()
	for p in pts:
		var q := p - o
		var h := q.dot(e)
		q -= e * h
		a.append(atan2(q.dot(u), q.dot(v)))
		r.append(q.length())
		t.append(h)
	return [a, r, t]

static func _maior(P: Array, ang: float, meia: float, t0: float, t1: float) -> float:
	## O vértice mais longe do eixo nesse gomo e nessa faixa de altura; -1 se não tem nenhum.
	var a: PackedFloat32Array = P[0]
	var r: PackedFloat32Array = P[1]
	var t: PackedFloat32Array = P[2]
	var m := -1.0
	for i in a.size():
		if t[i] >= t0 and t[i] <= t1 and r[i] > m and absf(angle_difference(a[i], ang)) < meia:
			m = r[i]
	return m

static func _anel(P: Array, S: int, t0: float, t1: float, antes := PackedFloat32Array()) -> PackedFloat32Array:
	## O contorno do boneco numa altura, em S gomos. Gomo vazio copia o vizinho; depois alisa os dentes.
	var l := PackedFloat32Array()
	for k in S:
		l.append(_maior(P, TAU * k / S, PI / S * 1.7, t0, t1))
	if l.count(-1.0) == S:
		for k in S:
			l[k] = antes[k] * 0.6 if antes.size() == S else 0.05
	for volta in S:
		if not l.has(-1.0):
			break
		var n := l.duplicate()
		for k in S:
			if l[k] < 0.0:
				n[k] = maxf(l[(k + S - 1) % S], l[(k + 1) % S])
		l = n
	for volta in 2:
		var n := l.duplicate()
		for k in S:
			n[k] = maxf(l[k], (l[(k + S - 1) % S] + l[(k + 1) % S]) * 0.5)
		l = n
	return l

static func _no(l: PackedFloat32Array, ang: float) -> float:
	## O raio do anel num ângulo qualquer, entre dois gomos.
	var S := l.size()
	var f := fposmod(ang, TAU) / TAU * S
	var k := int(f) % S
	return lerpf(l[k], l[(k + 1) % S], f - floorf(f))

static func _rosto(cab: Node3D) -> Array:
	## Onde ficam os olhos: a foto do rosto cobre a malha "rosto"; acha o ponto pela coordenada da foto.
	var m: MeshInstance3D = cab.find_child("rosto", false, false)
	if m == null or m.mesh == null:
		return []
	var arr := m.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var olhos := []
	for alvo: Vector2 in [OLHO, Vector2(1.0 - OLHO.x, OLHO.y)]:
		# média dos três vértices mais perto na foto, pesada pela distância
		var perto := []
		for i in vs.size():
			perto.append([uv[i].distance_to(alvo), i])
		perto.sort_custom(func(x, y): return x[0] < y[0])
		var soma := Vector3.ZERO
		var peso := 0.0
		for q in perto.slice(0, 3):
			var w: float = 1.0 / (float(q[0]) + 0.001)
			soma += m.transform * vs[q[1]] * w
			peso += w
		olhos.append(soma / peso)
	return olhos

# ---------- as peças ----------

static func _bone(pts: PackedVector3Array, s: Dictionary) -> ArrayMesh:
	var cor := Color(s.get("cor", "#222222"))
	var cor2 := Color(s.get("cor2", "#dddddd"))
	var estilo := String(s.get("estilo", "reto"))
	var ab := _caixa(pts)
	var c := Vector3(ab.get_center().x, 0, ab.get_center().z)
	var topo := ab.end.y
	var base := topo - ab.size.y * 0.37
	var P := _polar(pts, c, Vector3.UP, Vector3.RIGHT, Vector3.BACK)
	var m := Malha.new()
	const S := 32
	const N := 7
	const FOLGA := 0.022
	var aneis: Array[PackedVector3Array] = []
	var ys := []
	var r0 := PackedFloat32Array()
	for i in N:
		var f := float(i) / (N - 1)
		var y := base + (topo - base) * sin(f * PI / 2) * 0.94
		var l := _anel(P, S, y - 0.012, INF, r0)
		if i == 0:
			r0 = l
		var anel := PackedVector3Array()
		for k in S:
			# nunca mais fino que uma cúpula redonda: mecha de cabelo não fura a copa
			var r := maxf(l[k], r0[k] * sqrt(maxf(0.0, 1.0 - pow(f * 0.94, 2.0))) * 0.92) + FOLGA
			var a := TAU * k / S
			anel.append(c + Vector3(sin(a) * r, y, cos(a) * r))
		aneis.append(anel)
		ys.append(y)
	var topo_c := c + Vector3(0, topo + FOLGA * 1.2, 0)
	var tras := estilo == "tras"
	for i in N - 1:
		for k in S:
			var a := TAU * (k + 0.5) / S
			var frente := absf(angle_difference(a, 0.0))
			var tinta := cor
			if not tras and i >= 1 and i <= 2 and frente < 0.24:
				tinta = cor2  # a estampa da frente
			elif tras and i == 0 and frente < 0.3:
				tinta = cor.darkened(0.55)  # o vão da regulagem, que agora fica na testa
			m.quad(aneis[i][k], aneis[i][(k + 1) % S], aneis[i + 1][(k + 1) % S], aneis[i + 1][k], tinta, 0, aneis[i][k] - c - Vector3(0, base, 0))
	for k in S:
		m.tri(aneis[N - 1][k], aneis[N - 1][(k + 1) % S], topo_c, cor, 0, Vector3.UP)
	# costuras: seis gomos descendo do botão; a da frente fica de fora, que ali vai a estampa
	for g in 6:
		var k := int(S * (g + 0.5) / 6.0)
		for i in N - 1:
			var p0: Vector3 = aneis[i][k]
			var p1: Vector3 = aneis[i + 1][k]
			var fora := (p0 - c - Vector3(0, base, 0)).normalized()
			var lado := fora.cross(p1 - p0).normalized() * 0.004
			m.quad(p0 - lado + fora * 0.002, p0 + lado + fora * 0.002, p1 + lado + fora * 0.002, p1 - lado + fora * 0.002, cor.darkened(0.3), 0, fora)
	# botão no alto
	_botao(m, topo_c, 0.03, 0.012, cor.darkened(0.12))
	# aba
	var dir := PI if tras else 0.0
	var reta := estilo == "reto"
	var comp := (0.27 if reta else 0.24) * clampf(ab.size.x / 0.74, 0.9, 1.25)
	const B := 16
	var ap := deg_to_rad(66)
	var frente_v := Vector3(sin(dir), 0, cos(dir))
	var filas := []  # 4 filas, de dentro para fora, de pontos de cima
	for j in 4:
		filas.append(PackedVector3Array())
	for b in B + 1:
		var phi := lerpf(-ap, ap, float(b) / B)
		var a := dir + phi
		var raio := _no(r0, a) + FOLGA - 0.004
		var dentro := c + Vector3(sin(a) * raio, base + 0.004, cos(a) * raio)
		var quanto := comp * pow(maxf(0.0, cos(phi / ap * PI / 2)), 0.55)
		var rumo := (Vector3(sin(a), 0, cos(a)) * 0.3 + frente_v * 0.7).normalized()
		for j in 4:
			var t := j / 3.0
			var p := dentro + rumo * quanto * t
			if reta:
				p.y += quanto * t * 0.07
			else:
				p.y -= quanto * t * 0.17 + pow(sin(phi / ap * PI / 2), 2.0) * 0.05 * t * t
			filas[j].append(p)
	var embaixo := cor.darkened(0.35) if not reta else Color(0.18, 0.30, 0.22)
	const GROSSA := 0.014
	for j in 3:
		for b in B:
			var q: Array = [filas[j][b], filas[j][b + 1], filas[j + 1][b + 1], filas[j + 1][b]]
			m.quad(q[0], q[1], q[2], q[3], cor, 0, Vector3.UP)
			var d := Vector3(0, GROSSA, 0)
			m.quad(q[3] - d, q[2] - d, q[1] - d, q[0] - d, embaixo, 0, Vector3.DOWN)
	for b in B:  # a borda
		var p0: Vector3 = filas[3][b]
		var p1: Vector3 = filas[3][b + 1]
		m.quad(p0, p0 - Vector3(0, GROSSA, 0), p1 - Vector3(0, GROSSA, 0), p1, cor.darkened(0.2), 0, (p0 + p1) / 2 - c - Vector3(0, base, 0))
	if reta:  # o adesivo dourado que ninguém tira
		var b0 := int(B * 0.32)
		var centro: Vector3 = filas[1][b0].lerp(filas[2][b0], 0.6) + Vector3(0, 0.003, 0)
		_disco(m, centro, Vector3.UP, 0.026, Color(0.86, 0.70, 0.26), 1)
		_disco(m, centro + Vector3(0, 0.001, 0), Vector3.UP, 0.016, Color(0.95, 0.88, 0.55), 1)
	return m.pronta(_mats(s), 0.011)

static func _oculos(pts: PackedVector3Array, olhos: Array, s: Dictionary) -> ArrayMesh:
	var armacao := Color(s.get("cor", "#111111"))
	var lente := Color(s.get("cor2", "#20282c"))
	var m := Malha.new()
	var ab := _caixa(pts)
	if olhos.size() < 2:
		olhos = [Vector3(-0.095, 0.29, 0.29), Vector3(0.095, 0.29, 0.29)]
	var c := Vector3(ab.get_center().x, 0, ab.get_center().z)
	const LARG := 0.082   ## meia largura da lente
	const ALT := 0.05     ## meia altura
	const S := 20
	var frente: float = maxf(olhos[0].z, olhos[1].z) + 0.03
	var meio_y: float = (olhos[0].y + olhos[1].y) / 2 - 0.004
	for o: Vector3 in olhos:
		var x0 := o.x
		var borda := PackedVector3Array()
		var fora := PackedVector3Array()
		for k in S:
			var a := TAU * k / S
			# lente de aviador: mais larga em cima, caída para fora embaixo
			var ex := cos(a) * LARG
			var ey := sin(a) * ALT * (1.0 if sin(a) > 0.0 else 1.15)
			if sin(a) < 0.0:
				ex += signf(x0) * -sin(a) * 0.012
			var sq := pow(absf(cos(a)), 0.7) * signf(cos(a)) * LARG  # um pouco quadrada
			ex = lerpf(ex, sq, 0.35)
			var p := Vector3(x0 + ex, meio_y + ey, frente - absf(ex) * 0.18 * signf(ex * x0))
			borda.append(p)
			var dn := Vector3(ex / LARG, ey / ALT, 0).normalized()
			fora.append(p + dn * 0.012)
		var cen := Vector3(x0, meio_y, frente + 0.004)
		for k in S:
			m.tri(borda[k], borda[(k + 1) % S], cen, lente, 2, Vector3.BACK)
			m.tri(borda[(k + 1) % S], borda[k], cen - Vector3(0, 0, 0.004), lente.darkened(0.4), 2, Vector3.FORWARD)
			# armação: aro com espessura
			var d := Vector3(0, 0, 0.008)
			m.quad(borda[k] + d, fora[k] + d, fora[(k + 1) % S] + d, borda[(k + 1) % S] + d, armacao, 1, Vector3.BACK)
			m.quad(fora[k] + d, fora[k] - d, fora[(k + 1) % S] - d, fora[(k + 1) % S] + d, armacao, 1, fora[k] - cen)
			m.quad(borda[(k + 1) % S] - d, fora[(k + 1) % S] - d, fora[k] - d, borda[k] - d, armacao, 1, Vector3.FORWARD)
		# haste até a orelha, encostada no lado da cabeça
		var lado := signf(x0)
		var de := Vector3(x0 + lado * (LARG + 0.01), meio_y + ALT * 0.55, frente - 0.01)
		var P := _polar(pts, c, Vector3.UP, Vector3.RIGHT, Vector3.BACK)
		var rl := _maior(P, lado * PI / 2, 0.2, meio_y - 0.04, meio_y + 0.08)
		var orelha := Vector3(c.x + lado * maxf(rl * 0.92, absf(de.x - c.x) + 0.02), meio_y + 0.02, c.z - 0.05)
		var quina := Vector3(de.x + lado * 0.025, de.y, frente - 0.07)  # encosta no rosto e entra no cabelo
		_barra(m, de, quina, 0.012, 0.007, armacao, 1)
		_barra(m, quina, orelha, 0.012, 0.007, armacao, 1)
	# ponte entre as lentes
	var e0: Vector3 = olhos[0]
	var e1: Vector3 = olhos[1]
	var l0 := Vector3(e0.x + signf(e1.x - e0.x) * LARG * 0.92, meio_y + ALT * 0.55, frente + 0.004)
	var l1 := Vector3(e1.x - signf(e1.x - e0.x) * LARG * 0.92, meio_y + ALT * 0.55, frente + 0.004)
	var meio := (l0 + l1) / 2 + Vector3(0, 0.012, 0.008)
	_barra(m, l0, meio, 0.01, 0.007, armacao, 1)
	_barra(m, meio, l1, 0.01, 0.007, armacao, 1)
	return m.pronta(_mats(s))

static func _corrente(pts: PackedVector3Array, tris: PackedVector3Array, s: Dictionary) -> ArrayMesh:
	## Elos de ouro em volta do pescoço, caindo no peito, com um pingente de cebola.
	var ouro := Color(s.get("cor", "#d8a832"))
	var claro := Color(s.get("cor2", "#f0d880"))
	var m := Malha.new()
	var ab := _caixa(pts)
	var c := Vector3(ab.get_center().x, 0, ab.get_center().z)
	var alto := ab.end.y
	var fundo := minf(0.30, ab.size.y * 0.33)
	var caminho := PackedVector3Array()
	const Q := 72
	var cortes := {}
	for q in Q:
		var a := TAU * q / Q
		var y := alto - 0.06 - fundo * pow((1.0 + cos(a)) / 2.0, 2.2)
		var faixa := snappedf(y, 0.02)
		if not cortes.has(faixa):
			cortes[faixa] = _contorno(tris, c, Vector3.UP, Vector3.RIGHT, Vector3.BACK, [faixa - 0.02, faixa, faixa + 0.02], 48)
		var r := _no(cortes[faixa], a)
		caminho.append(c + Vector3(sin(a) * (r + 0.014), y, cos(a) * (r + 0.014)))
	# elos a cada 2,6 cm, um deitado e outro em pé
	var total := 0.0
	for q in Q:
		total += caminho[q].distance_to(caminho[(q + 1) % Q])
	var n := int(total / 0.026)
	var qi := 0
	var feito := 0.0
	for e in n:
		var alvo := e * total / n
		while feito + caminho[qi].distance_to(caminho[(qi + 1) % Q]) < alvo:
			feito += caminho[qi].distance_to(caminho[(qi + 1) % Q])
			qi = (qi + 1) % Q
		var seg := caminho[qi].distance_to(caminho[(qi + 1) % Q])
		var p := caminho[qi].lerp(caminho[(qi + 1) % Q], (alvo - feito) / maxf(seg, 0.0001))
		var tan := (caminho[(qi + 1) % Q] - caminho[qi]).normalized()
		var fora := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
		var giro := fora if e % 2 == 0 else tan.cross(fora).normalized()
		_elo(m, p, tan, giro, 0.015, 0.0055, ouro if e % 2 == 0 else ouro.lightened(0.08))
	# pingente: uma cebola de ouro, pendurada no ponto mais baixo da frente, encostada no peito
	var pe: Vector3 = caminho[0]
	var y_ceb := pe.y - 0.07
	var peito := _no(_contorno(tris, c, Vector3.UP, Vector3.RIGHT, Vector3.BACK, [y_ceb - 0.04, y_ceb, y_ceb + 0.04], 48), 0.0)
	var cebola := Vector3(pe.x, y_ceb, c.z + maxf(peito + 0.03, pe.z - c.z))
	_barra(m, pe, cebola + Vector3(0, 0.045, 0), 0.007, 0.007, ouro, 1)
	_torno(m, [[0.0, -0.045], [0.02, -0.035], [0.036, -0.012], [0.038, 0.004], [0.026, 0.022], [0.008, 0.036], [0.004, 0.05], [0.0, 0.052]], cebola, claro, 1, 12)
	return m.pronta(_mats(s))

static func _colete(pts: PackedVector3Array, tris: PackedVector3Array, s: Dictionary, tronco: Node3D) -> ArrayMesh:
	## Por cima da camisa, aberto na frente e com cava para o braço. A jaqueta tem faixa no peito.
	var cor := Color(s.get("cor", "#3c5c8a"))
	var cor2 := Color(s.get("cor2", "#d9c38f"))
	var jaqueta := String(s.get("peca", "")) == "jaqueta"
	var m := Malha.new()
	var ab := _caixa(pts)
	var c := Vector3(ab.get_center().x, 0, ab.get_center().z)
	var ombro := ab.end.y - 0.12
	var br: Node3D = tronco.find_child("braco_R", false, false)
	if br:
		ombro = minf(ombro, br.position.y + 0.04)
	var y0 := ab.position.y + 0.06
	var y1 := minf(ab.end.y - 0.03, ombro + 0.08)
	const S := 40
	const N := 11
	const FOLGA := 0.018
	var passo := (y1 - y0) / (N - 1)
	var aneis: Array[PackedVector3Array] = []
	var ys := PackedFloat32Array()
	for i in N:
		var y := y0 + passo * i
		var l := _contorno(tris, c, Vector3.UP, Vector3.RIGHT, Vector3.BACK, [y - passo * 0.6, y - passo * 0.3, y, y + passo * 0.3, y + passo * 0.6], S)
		var anel := PackedVector3Array()
		for k in S:
			var a := TAU * k / S
			var r := l[k] + FOLGA + (0.01 if i == 0 else 0.0)
			anel.append(c + Vector3(sin(a) * r, y, cos(a) * r))
		aneis.append(anel)
		ys.append(y)
	var cava := y1 - 0.3 * (y1 - y0)   # daqui para cima, o braço passa pelo lado
	if br:
		cava = minf(cava, br.position.y - 0.1)
	var abre_em := func(i: int) -> float:  # a abertura da frente vira um V em cima
		var f := float(i) / (N - 1)
		return lerpf(0.30, 0.66, f * f) if not jaqueta else lerpf(0.22, 0.5, f * f)
	var buraco := func(i: int, a: float) -> bool:
		var frente := absf(angle_difference(a, 0.0))
		var lado := absf(frente - PI / 2)
		return frente < abre_em.call(i) or (ys[i] + 0.01 >= cava and lado < (0.5 if not jaqueta else 0.42))
	for i in N - 1:
		for k in S:
			var a := TAU * (k + 0.5) / S
			if buraco.call(i, a) or buraco.call(i + 1, a):
				continue
			var frente := absf(angle_difference(a, 0.0))
			var tinta := cor
			var borda: bool = i == 0 or frente < abre_em.call(i + 1) + 0.16 or buraco.call(mini(i + 2, N - 1), a) and ys[i] >= cava - passo * 2.0
			if borda:
				tinta = cor2 if not jaqueta else cor.darkened(0.45)  # barra, beirada e cava com costura
			elif jaqueta and (i == 5 or i == 6):
				tinta = cor2  # a faixa do peito
			elif not jaqueta and i == 3 and frente > abre_em.call(i) + 0.3 and frente < abre_em.call(i) + 0.75:
				tinta = cor.darkened(0.3)  # a tampa do bolso
			var q: Array = [aneis[i][k], aneis[i][(k + 1) % S], aneis[i + 1][(k + 1) % S], aneis[i + 1][k]]
			m.quad(q[0], q[1], q[2], q[3], tinta, 0, q[0] - Vector3(c.x, q[0].y, c.z))
	# ombro: fecha a parte de cima em direção ao pescoço, menos na frente
	var yt := ys[N - 1]
	for k in S:
		var a := TAU * (k + 0.5) / S
		if absf(angle_difference(a, 0.0)) < abre_em.call(N - 1):
			continue
		var p0: Vector3 = aneis[N - 1][k]
		var p1: Vector3 = aneis[N - 1][(k + 1) % S]
		var d0 := c.lerp(p0, 0.6)
		var d1 := c.lerp(p1, 0.6)
		d0.y = yt + 0.04
		d1.y = yt + 0.04
		m.quad(p0, p1, d1, d0, cor, 0, Vector3.UP + (p0 - Vector3(c.x, p0.y, c.z)).normalized())
	if not jaqueta:  # botões de pressão na beirada
		for i in [2, 4, 6]:
			for lado: float in [-1.0, 1.0]:
				var a: float = (abre_em.call(i) + 0.08) * lado
				var p: Vector3 = aneis[i][0]
				var r := _no(_contorno(tris, c, Vector3.UP, Vector3.RIGHT, Vector3.BACK, [ys[i]], S), a) + FOLGA + 0.004
				p = c + Vector3(sin(a) * r, ys[i], cos(a) * r)
				_disco(m, p, Vector3(sin(a), 0, cos(a)), 0.011, Color(0.82, 0.74, 0.50), 1)
	return m.pronta(_mats(s), 0.012)

static func _manga(tris: PackedVector3Array, s: Dictionary) -> ArrayMesh:
	## Manga curta: tubo em volta do começo do braço, no formato dele.
	if tris.size() < 9:
		return null
	var cor := Color(s.get("cor", "#1e1f23"))
	var cor2 := Color(s.get("cor2", "#b5382d"))
	var ab := _caixa(tris)
	# o braço sai da junta (0, 0, 0) para o lado onde está a malha
	var e := ab.get_center().normalized()
	var longe := 0.0
	for p in tris:
		longe = maxf(longe, p.dot(e))
	var u := e.cross(Vector3.BACK)
	if u.length() < 0.1:
		u = e.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := u.cross(e).normalized()
	var m := Malha.new()
	const S := 20
	const N := 5
	var aneis: Array[PackedVector3Array] = []
	var fim := longe * 0.5
	for i in N:
		var t := lerpf(0.0, fim, float(i) / (N - 1))
		var l := _contorno(tris, Vector3.ZERO, e, u, v, [t - fim / 8, t, t + fim / 8], S)
		var anel := PackedVector3Array()
		for k in S:
			var a := TAU * k / S
			var r := l[k] + 0.018 + 0.004 * i
			anel.append(e * t + (u * sin(a) + v * cos(a)) * r)
		aneis.append(anel)
	for i in N - 1:
		for k in S:
			var q: Array = [aneis[i][k], aneis[i][(k + 1) % S], aneis[i + 1][(k + 1) % S], aneis[i + 1][k]]
			var meio: Vector3 = e * q[0].dot(e)
			m.quad(q[0], q[1], q[2], q[3], cor2 if i == N - 2 else cor, 0, q[0] - meio)
	return m.pronta(_mats(s), 0.012)

# ---------- pedacinhos ----------

static func _mats(s: Dictionary) -> Array:
	## 0 = pano; 1 = metal e plástico; 2 = lente.
	var pano := StandardMaterial3D.new()
	pano.vertex_color_use_as_albedo = true
	pano.vertex_color_is_srgb = true
	pano.roughness = 0.9
	pano.cull_mode = BaseMaterial3D.CULL_DISABLED
	var duro := StandardMaterial3D.new()
	duro.vertex_color_use_as_albedo = true
	duro.vertex_color_is_srgb = true
	var metal := String(s.get("peca", "")) == "corrente" or String(s.get("estilo", "")) == "espelho"
	duro.metallic = 0.85 if metal else 0.0
	duro.roughness = 0.32 if metal else 0.45
	var lente := StandardMaterial3D.new()
	lente.vertex_color_use_as_albedo = true
	lente.vertex_color_is_srgb = true
	lente.metallic = 0.9 if String(s.get("estilo", "")) == "espelho" else 0.2
	lente.roughness = 0.08
	return [pano, duro, lente]

static func _disco(m: Malha, p: Vector3, n: Vector3, r: float, c: Color, sup: int) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u).normalized()
	const S := 12
	for k in S:
		var a0 := TAU * k / S
		var a1 := TAU * (k + 1) / S
		m.tri(p + (u * cos(a0) + v * sin(a0)) * r, p + (u * cos(a1) + v * sin(a1)) * r, p, c, sup, n)

static func _botao(m: Malha, p: Vector3, r: float, h: float, c: Color) -> void:
	_torno(m, [[r, -h * 0.5], [r * 0.9, h * 0.4], [r * 0.5, h * 0.9], [0.0, h]], p, c, 0, 10)

static func _torno(m: Malha, perfil: Array, p: Vector3, c: Color, sup: int, lados: int) -> void:
	## Sólido de giro: perfil [raio, altura] de baixo para cima.
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		for j in perfil.size() - 1:
			var q0: Array = perfil[j]
			var q1: Array = perfil[j + 1]
			var v00 := p + Vector3(sin(a0) * q0[0], q0[1], cos(a0) * q0[0])
			var v01 := p + Vector3(sin(a1) * q0[0], q0[1], cos(a1) * q0[0])
			var v10 := p + Vector3(sin(a0) * q1[0], q1[1], cos(a0) * q1[0])
			var v11 := p + Vector3(sin(a1) * q1[0], q1[1], cos(a1) * q1[0])
			var fora := Vector3(sin(a0 + PI / lados), 0, cos(a0 + PI / lados))
			m.quad(v00, v01, v11, v10, c, sup, fora + Vector3(0, 0.001, 0))

static func _barra(m: Malha, a: Vector3, b: Vector3, larg: float, grossa: float, c: Color, sup: int) -> void:
	## Haste chata de a até b.
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * grossa / 2
	var v := d.cross(u).normalized() * larg / 2
	var cantos := [u + v, -u + v, -u - v, u - v]
	for k in 4:
		var c0: Vector3 = cantos[k]
		var c1: Vector3 = cantos[(k + 1) % 4]
		m.quad(a + c0, b + c0, b + c1, a + c1, c, sup, c0 + c1)

static func _elo(m: Malha, p: Vector3, tan: Vector3, n: Vector3, r: float, g: float, c: Color) -> void:
	## Um anel achatado: comprido ao longo da corrente, deitado no plano que n diz.
	var u := tan
	var w := n.cross(u).normalized()
	const A := 8
	const B := 4
	for i in A:
		for j in B:
			var pts := []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * q[0] / A
				var b: float = TAU * q[1] / B
				var centro := u * cos(a) * r + w * sin(a) * r * 0.62
				var fora := (u * cos(a) + w * sin(a)).normalized()
				pts.append(p + centro + (fora * cos(b) + n * sin(b)) * g)
			var meio := p + u * cos(TAU * (i + 0.5) / A) * r + w * sin(TAU * (i + 0.5) / A) * r * 0.62
			m.quad(pts[0], pts[1], pts[2], pts[3], c, 1, (pts[0] + pts[2]) / 2 - meio)


class Malha:
	## Junta triângulos por material, solda os vértices iguais e calcula as normais no fim.
	var pos := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var cor := [PackedColorArray(), PackedColorArray(), PackedColorArray()]
	var idx := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var _solda := [{}, {}, {}]

	func _v(p: Vector3, c: Color, s: int) -> int:
		var k := Vector3i((p * 4000.0).round())
		var chave := "%d,%d,%d,%s" % [k.x, k.y, k.z, c.to_html()]
		if _solda[s].has(chave):
			return _solda[s][chave]
		pos[s].append(p)
		cor[s].append(c)
		_solda[s][chave] = pos[s].size() - 1
		return pos[s].size() - 1

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, s: int, fora := Vector3.ZERO) -> void:
		## fora diz para que lado a face olha; a ordem dos pontos se acerta sozinha.
		if fora != Vector3.ZERO and (b - a).cross(c - a).dot(fora) < 0.0:
			var t := b
			b = c
			c = t
		if (b - a).cross(c - a).length_squared() < 1e-12:
			return
		idx[s].append_array([_v(a, col, s), _v(b, col, s), _v(c, col, s)])

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, s: int, fora := Vector3.ZERO) -> void:
		tri(a, b, c, col, s, fora)
		tri(a, c, d, col, s, fora)

	func pronta(mats: Array, contorno := 0.0) -> ArrayMesh:
		## contorno > 0: a casca preta de fora, do mesmo jeito que os bonecos têm.
		var am := ArrayMesh.new()
		if contorno > 0.0:
			_contorno(am, contorno)
		for s in 3:
			if idx[s].is_empty():
				continue
			var nor := PackedVector3Array()
			nor.resize(pos[s].size())
			var ii: PackedInt32Array = idx[s]
			var pp: PackedVector3Array = pos[s]
			for t in range(0, ii.size(), 3):
				var n := (pp[ii[t + 1]] - pp[ii[t]]).cross(pp[ii[t + 2]] - pp[ii[t]])
				for q in 3:
					nor[ii[t + q]] += n
			for i in nor.size():
				nor[i] = nor[i].normalized() if nor[i].length_squared() > 0.0 else Vector3.UP
			var ordem := PackedInt32Array()
			ordem.resize(ii.size())
			for t in range(0, ii.size(), 3):  # o Godot desenha a frente no sentido horário
				ordem[t] = ii[t]
				ordem[t + 1] = ii[t + 2]
				ordem[t + 2] = ii[t + 1]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = pp
			arr[Mesh.ARRAY_NORMAL] = nor
			arr[Mesh.ARRAY_COLOR] = cor[s]
			arr[Mesh.ARRAY_INDEX] = ordem
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(am.get_surface_count() - 1, mats[s])
		return am

	func _contorno(am: ArrayMesh, grossa: float) -> void:
		## Casca um pouco maior, virada do avesso: só aparece a borda, atrás da peça.
		var soma := {}
		for t in range(0, idx[0].size(), 3):
			var a: Vector3 = pos[0][idx[0][t]]
			var b: Vector3 = pos[0][idx[0][t + 1]]
			var c: Vector3 = pos[0][idx[0][t + 2]]
			var n := (b - a).cross(c - a)
			for p in [a, b, c]:
				var k := Vector3i((p * 4000.0).round())
				soma[k] = soma.get(k, Vector3.ZERO) + n
		var vs := PackedVector3Array()
		for t in range(0, idx[0].size(), 3):
			for q in [0, 1, 2]:  # na ordem de antes: do lado de fora ela fica de costas
				var p: Vector3 = pos[0][idx[0][t + q]]
				var n: Vector3 = soma[Vector3i((p * 4000.0).round())]
				vs.append(p + (n.normalized() if n.length_squared() > 0.0 else Vector3.ZERO) * grossa)
		if vs.is_empty():
			return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.03, 0.03, 0.035)
		am.surface_set_material(am.get_surface_count() - 1, m)
