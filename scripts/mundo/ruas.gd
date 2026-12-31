class_name Ruas
extends RefCounted
## As ruas como um grafo: cruzamentos e trechos. Vale para a cidade em grade e para a região curva.
## Quem anda na rua (trânsito, gente, viatura) só precisa disto.
## Um "sentido" é [trecho, 1] de a para b, ou [trecho, -1] de b para a.

const CICLO := 18.0          ## tempo de um ciclo do semáforo

var nos: Array[Vector3] = []
var trechos: Array = []      ## {a, b, curva, comp, largura, tipo, nome, ponte, faixa}
var saem: Array = []         ## por cruzamento: os sentidos que saem dele
var _celas := {}             ## Vector2i de 40 m -> trechos que passam por ali
var sinal := Callable()      ## se houver, decide o verde no lugar do relógio daqui
var t := 0.0                 ## relógio dos semáforos; quem é dono das ruas avança

func cruzamento(p: Vector3) -> int:
	nos.append(p)
	saem.append([])
	return nos.size() - 1

func trecho(a: int, b: int, curva: Curve3D, largura: float, tipo := "rua", nome := "", ponte := false) -> int:
	var i := trechos.size()
	trechos.append({"a": a, "b": b, "curva": curva, "comp": curva.get_baked_length(), "largura": largura, "tipo": tipo, "nome": nome, "ponte": ponte, "faixa": largura / 4.0})
	saem[a].append([i, 1])
	saem[b].append([i, -1])
	for p in curva.get_baked_points():
		var c := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
		if not _celas.has(c):
			_celas[c] = []
		if not i in _celas[c]:
			_celas[c].append(i)
	return i

static func da_grade(c: Cidade) -> Ruas:
	var x := Ruas.new()
	for j in c.fileiras + 1:
		for i in c.colunas + 1:
			x.cruzamento(c.no(i, j))
	var id := func(i: int, j: int) -> int: return j * (c.colunas + 1) + i
	for j in c.fileiras + 1:
		for i in c.colunas + 1:
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				if i + d.x <= c.colunas and j + d.y <= c.fileiras:
					var l := Curve3D.new()
					l.add_point(c.no(i, j))
					l.add_point(c.no(i + d.x, j + d.y))
					x.trecho(id.call(i, j), id.call(i + d.x, j + d.y), l, Cidade.RUA * 2)
	x.sinal = func(s: Array) -> bool:
		var n := x.destino(s)
		return c.aberto(Vector2i(n % (c.colunas + 1), n / (c.colunas + 1)), absf(x.direcao(s, 1.0).z) > 0.5)
	return x

static func da_regiao(r: Regiao) -> Ruas:
	var x := Ruas.new()
	for p in r.nos:
		x.cruzamento(p)
	for k in r.trechos.size():
		var e: Dictionary = r.trechos[k]
		x.trecho(e.a, e.b, r.estradas[k].curva, e.largura, e.tipo, e.nome, e.ponte)
	return x

func destino(s: Array) -> int:
	return trechos[s[0]].b if s[1] > 0 else trechos[s[0]].a

func origem(s: Array) -> int:
	return trechos[s[0]].a if s[1] > 0 else trechos[s[0]].b

func ponto(s: Array, d: float, lado := 0.0) -> Vector3:
	## A d metros do começo do sentido, e lado metros à direita do eixo.
	var e: Dictionary = trechos[s[0]]
	d = clampf(d, 0.0, e.comp)
	var p: Vector3 = e.curva.sample_baked(d if s[1] > 0 else e.comp - d)
	return p if lado == 0.0 else p + direcao(s, d).cross(Vector3.UP) * lado

func direcao(s: Array, d: float) -> Vector3:
	## Para onde se vai ali, no plano.
	var e: Dictionary = trechos[s[0]]
	var a := clampf(d, 0.6, e.comp - 0.6)
	var v := ponto(s, a + 0.6) - ponto(s, a - 0.6)
	v.y = 0.0
	return v.normalized()

func perto(p: Vector3, longe := 120.0) -> Dictionary:
	## {trecho, d (a partir de a), em, longe}: a rua mais perto. Vazio se não houver nenhuma a "longe" metros.
	var melhor := {}
	var m := longe
	var c := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	var vistos := {}
	for r in range(0, ceili(longe / 40.0) + 1):
		if not melhor.is_empty() and m < (r - 1) * 40.0:
			break
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				for i in _celas.get(c + Vector2i(x, z), []):
					if vistos.has(i):
						continue
					vistos[i] = true
					var q: Vector3 = trechos[i].curva.get_closest_point(p)
					var d := Vector2(q.x - p.x, q.z - p.z).length()
					if d < m:
						m = d
						melhor = {"trecho": i, "d": trechos[i].curva.get_closest_offset(p), "em": q, "longe": d}
	return melhor

func proximos(s: Array) -> Array:
	## Os sentidos para seguir no fim deste. Voltar por onde veio, só em rua sem saída.
	var r: Array = saem[destino(s)].filter(func(x): return x[0] != s[0])
	return r if not r.is_empty() else [[s[0], -s[1]]]

func tem_semaforo(n: int) -> bool:
	return saem[n].size() >= 3 and saem[n].any(func(s): return trechos[s[0]].tipo != "estrada")

func aberto(s: Array) -> bool:
	## O sinal no fim deste sentido está verde? Ruas quase opostas abrem juntas.
	if sinal.is_valid():
		return sinal.call(s)
	var n := destino(s)
	if not tem_semaforo(n):
		return true
	var v := fposmod(t + n * 3.7, CICLO)
	return v < CICLO / 2 - 2.0 if _grupo(s, n) == 0 else (v > CICLO / 2 and v < CICLO - 2.0)

func _grupo(s: Array, n: int) -> int:
	var eixo := -direcao([saem[n][0][0], saem[n][0][1]], 0.0)
	var meu := direcao(s, trechos[s[0]].comp)
	return 0 if absf(eixo.dot(meu)) > 0.707 else 1

func rotas() -> Rotas:
	## O mesmo desenho para o GPS.
	var r := Rotas.new()
	for p in nos:
		r.cruzamento(Vector3(p.x, 0, p.z))
	for e in trechos:
		var de: int = e.a
		var n := maxi(1, roundi(e.comp / 14.0))
		for k in range(1, n + 1):
			var ate: int = e.b if k == n else r.cruzamento(e.curva.sample_baked(e.comp * k / n) * Vector3(1, 0, 1))
			r.ligar(de, ate)
			de = ate
	return r
