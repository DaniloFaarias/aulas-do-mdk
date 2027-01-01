class_name Trama
extends RefCounted
## O que trânsito e gente precisam saber das ruas e só se calcula uma vez: por onde se vira em cada
## cruzamento, a que velocidade, quem cruza com quem, onde é a faixa de pedestre e a quina da calçada.
## Aqui cada sentido é um número: trecho * 2 para ir de a para b, e mais 1 para voltar.

const CALCADA := 2.9
const PASSO := 4.0            ## de quanto em quanto o perfil de velocidade guarda um valor
const CORRE := {"rua": 10.0, "avenida": 14.0, "rodovia": 21.0, "estrada": 15.0}  ## m/s
const PESO := {"rua": 1, "avenida": 2, "rodovia": 3, "estrada": 1}                ## quem tem a preferência

var cid: Cidade
var ruas: Ruas
var sent: Array = []                       ## número -> [trecho, 1 ou -1], como em Ruas
var comp := PackedFloat32Array()
var faixa := PackedFloat32Array()          ## do eixo até o meio da pista de quem vai
var de := PackedInt32Array()
var ate := PackedInt32Array()
var corte := PackedFloat32Array()          ## a esta distância do fim, o carro começa a virar
var segue: Array[PackedInt32Array] = []    ## para onde dá para ir no fim
var meio_fio := 0.07
var enterrada := {}                        ## trechos que o morro cobre (o desenho da região ainda tem disso): ninguém passa
var _curvas: Array[Curve3D] = []
var _bocas := []                           ## por trecho, onde a esquina começa em cada ponta
var _faixas := {}                          ## sentido que sai do cruzamento -> metros até a faixa pintada
var _quinas := {}
var _viradas := {}
var _perfis := {}
var _cruzam := {}
var _custos := {}

static func da(c: Cidade) -> Trama:
	## Uma só por cidade.
	if not c.has_meta("trama"):
		var nova := Trama.new()
		nova._montar(c)
		c.set_meta("trama", nova)
	return c.get_meta("trama")

func _montar(c: Cidade) -> void:
	cid = c
	ruas = c.ruas
	meio_fio = Vias.MEIO_FIO if c is CidadeNova else 0.07
	for i in ruas.trechos.size():
		var e: Dictionary = ruas.trechos[i]
		_curvas.append(e.curva)
		for d in [1, -1]:
			sent.append([i, d])
			comp.append(e.comp)
			faixa.append(e.faixa if e.largura < 12.0 else 2.3)  # rua larga tem uma pista e mais o acostamento, onde há carro parado
			de.append(e.a if d > 0 else e.b)
			ate.append(e.b if d > 0 else e.a)
	if c is CidadeNova:  # esquina arredondada e faixa pintada: vale o que está no chão
		_bocas = c.planta.bocas
		for f in c.planta.faixas:
			var t := int(f[0])
			_faixas[t * 2 if f[2] > 0.0 else t * 2 + 1] = f[1] if f[2] > 0.0 else comp[t * 2] - f[1]
	for s in sent.size():
		var larga := 0.0
		for x in ruas.saem[ate[s]]:
			larga = maxf(larga, ruas.trechos[x[0]].largura / 2)
		larga += 2.4 if grau(ate[s]) > 1 else 0.0
		if grau(ate[s]) > 2:
			larga = clampf(boca(s ^ 1) + 0.5, larga, larga + 4.0)
		corte.append(minf(larga, comp[s] * 0.4))
	if c is CidadeNova:
		for i in ruas.trechos.size():
			for k in int(comp[i * 2] / 6.0):
				var p := _curvas[i].sample_baked(k * 6.0 + 3.0)
				if c.regiao.altura(p.x, p.z) > p.y + 1.2:
					enterrada[i] = true
	for s in sent.size():
		var r := PackedInt32Array()
		var fim := PackedInt32Array()   # só se não houver outro jeito
		for x in ruas.proximos(sent[s]):
			var k := numero(x)
			(r if grau(ate[k]) > 1 and k != s ^ 1 and not enterrada.has(k >> 1) else fim).append(k)
		segue.append(r if not r.is_empty() else fim)

func boca(s: int) -> float:
	return 0.0 if _bocas.is_empty() else float(_bocas[s >> 1][s & 1])

static func numero(s: Array) -> int:
	return s[0] * 2 + (0 if s[1] > 0 else 1)

func grau(n: int) -> int:
	return ruas.saem[n].size()

func tipo(s: int) -> String:
	return ruas.trechos[s >> 1].tipo

func entrada(s: int) -> float:
	## O começo útil do sentido: antes disso o carro ainda está virando.
	return corte[s ^ 1]

func ponto(s: int, d: float, lado := 0.0) -> Vector3:
	## O mesmo que Ruas.ponto(), com metade das contas.
	var c := _curvas[s >> 1]
	var a := d if s & 1 == 0 else comp[s] - d
	var p := c.sample_baked(a)
	if lado == 0.0:
		return p
	var b := minf(a + 0.8, comp[s])
	var v := c.sample_baked(b) - c.sample_baked(b - 0.8)
	var r := Vector3(-v.z, 0, v.x).normalized() * lado
	return p + r if s & 1 == 0 else p - r

func ladeira(s: int, d: float) -> float:
	## Quanto sobe por metro naquele ponto do sentido.
	d = clampf(d, 3.0, maxf(3.0, comp[s] - 3.0))
	return (ponto(s, d + 3.0).y - ponto(s, d - 3.0).y) / 6.0

func rumo(s: int, d: float) -> Vector3:
	return ruas.direcao(sent[s], d)

func achar(p: Vector3, longe := 60.0) -> Array:
	## [sentido de a para b, distância, quanto está fora do eixo (direita é positivo)]. Vazio se não há rua.
	var r := ruas.perto(p, longe)
	if r.is_empty():
		return []
	var s: int = r.trecho * 2
	var v := rumo(s, r.d)
	return [s, r.d, (p - r.em).dot(Vector3(-v.z, 0, v.x))]

# ---------- carros ----------

func virada(s: int, p: int) -> Dictionary:
	## O caminho de quem sai de s e entra em p: {curva, comp, v}. v é a velocidade que não canta pneu.
	var k := s * 100000 + p
	if _viradas.has(k):
		return _viradas[k]
	var a := ponto(s, comp[s] - corte[s], faixa[s])
	var b := ponto(p, entrada(p), faixa[p])
	var da_ := rumo(s, comp[s] - corte[s])
	var db := rumo(p, entrada(p))
	var giro := minf(da_.angle_to(db), 2.8)
	var puxa := a.distance_to(b) * (0.333 if giro < 0.2 else 4.0 / 3.0 * tan(giro / 4.0) / (2.0 * sin(giro / 2.0)))
	var c := Curve3D.new()
	c.bake_interval = 0.8
	c.add_point(a, Vector3.ZERO, da_ * puxa)
	c.add_point(b, -db * puxa)
	var l := c.get_baked_length()
	var v := 30.0
	var antes := da_
	var n := maxi(3, ceili(l / 1.5))
	for i in n:
		var d := c.sample_baked(l * (i + 1) / n) - c.sample_baked(l * i / n)
		d.y = 0.0
		d = d.normalized()
		v = minf(v, sqrt(4.2 * (l / n) / maxf(0.001, antes.angle_to(d))) if i > 0 else v)
		antes = d
	var quebra := absf(ladeira(s, comp[s] - 5.0)) + absf(ladeira(p, 5.0))
	if quebra > 0.2:  # esquina em ladeira: devagar, que o chão entorta
		v = minf(v, 4.5)
	var r := {"curva": c, "comp": l, "v": maxf(v, 2.6), "de": s, "para": p}
	_viradas[k] = r
	return r

func limite(s: int, d: float) -> float:
	## Velocidade boa naquele ponto, pelo tipo da rua e pela curva, já freando antes dela.
	if not _perfis.has(s):
		_perfis[s] = _perfil(s)
	var p: PackedFloat32Array = _perfis[s]
	var x := clampf(d / PASSO, 0.0, p.size() - 1.001)
	return lerpf(p[int(x)], p[int(x) + 1], x - int(x))

func _perfil(s: int) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	var n := maxi(1, ceili(comp[s] / PASSO))
	for i in n + 1:
		var d := i * PASSO
		var dobra := rumo(s, d - 3.0).angle_to(rumo(s, d + 3.0)) / 6.0
		var meio := clampf(d, 4.0, maxf(4.0, comp[s] - 4.0))
		var salta := absf(ponto(s, meio - 4.0).y + ponto(s, meio + 4.0).y - 2.0 * ponto(s, meio).y) / 16.0  # lombada e fundo de ladeira
		var boa: float = minf(CORRE.get(tipo(s), 10.0), minf(sqrt(3.4 / maxf(0.0001, dobra)), sqrt(4.0 / maxf(0.0001, salta))))
		r.append(minf(boa, 8.0) if absf(ladeira(s, d)) > 0.22 else boa)
	for i in range(n - 1, -1, -1):
		r[i] = minf(r[i], sqrt(r[i + 1] * r[i + 1] + 2.0 * 2.2 * PASSO))
	return r

func cruzam(s1: int, p1: int, s2: int, p2: int) -> bool:
	## Quem faz uma virada atrapalha quem faz a outra?
	if s1 == s2:
		return false  # vão em fila
	if p1 == p2:
		return true
	var k := Vector4i(s1, p1, s2, p2)
	if not _cruzam.has(k):
		var a: Curve3D = virada(s1, p1).curva
		var b: Curve3D = virada(s2, p2).curva
		var bate := false
		for q in a.get_baked_points():
			bate = bate or b.get_closest_point(q).distance_to(q) < 2.4
		_cruzam[k] = bate
		_cruzam[Vector4i(s2, p2, s1, p1)] = bate
	return _cruzam[k]

func parada(s: int) -> float:
	## Onde fica o para-choque de quem espera, contado do fim do sentido.
	return travessia(s ^ 1) + (1.7 if _faixas.is_empty() else 2.7)

func pare(s: int, L: float) -> float:
	## Até onde vai o meio do carro de comprimento L que espera a vez. Em rua curtinha, o rabo sobra para trás.
	return clampf(comp[s] - parada(s) - L / 2, minf(entrada(s) + 1.0, comp[s] - corte[s] - 0.4), comp[s] - corte[s] - 0.4)

# ---------- calçada ----------

func tem_calcada(t: int) -> bool:
	return ruas.trechos[t].tipo != "estrada" and not ruas.trechos[t].ponte

func meio_da_calcada(t: int) -> float:
	return ruas.trechos[t].largura / 2 + CALCADA / 2

func calcada(t: int, lado: int, d: float) -> Vector3:
	return ponto(t * 2, d, meio_da_calcada(t) * lado) + Vector3(0, meio_fio, 0)

func quina(s: int, lado: int) -> Dictionary:
	## Saindo do cruzamento por s, a calçada deste lado (1 = direita) encosta na de qual rua?
	## {a: distância da quina em s, b: distância dela na vizinha, viz: sentido que sai, lado: lado de lá}
	var k := s * 2 + (1 if lado > 0 else 0)
	if _quinas.has(k):
		return _quinas[k]
	var u := rumo(s, 4.0)
	var menor := TAU + 1.0
	var viz := s
	for x in ruas.saem[de[s]]:
		var o := numero(x)
		if o == s:
			continue
		var w := rumo(o, 4.0)
		var g := fposmod((atan2(w.z, w.x) - atan2(u.z, u.x)) * lado, TAU)
		if g < menor:
			menor = g
			viz = o
	var h1 := meio_da_calcada(s >> 1)
	var h2 := meio_da_calcada(viz >> 1)
	var a := 0.6
	var b := 0.6
	if menor < PI - 0.35:
		var sn := maxf(sin(menor), 0.25)
		a = clampf((h2 + h1 * cos(menor)) / sn, 0.6, comp[s] * 0.42)
		b = clampf((h1 + h2 * cos(menor)) / sn, 0.6, comp[viz] * 0.42)
		if menor > 0.7:  # a esquina é redonda: corta por dentro dela
			a = minf(maxf(a, boca(s) - 0.6), comp[s] * 0.42)
			b = minf(maxf(b, boca(viz) - 0.6), comp[viz] * 0.42)
	var r := {"a": a, "b": b, "viz": viz, "lado": -lado}
	if menor > PI + 0.35 and viz != s:  # por fora da curva: dá a volta em vez de cortar pelo asfalto
		var w := rumo(viz, 4.0)
		var bico := -(u + w).normalized()
		var h := (h1 + h2) / 2
		r.meio = ruas.nos[de[s]] + bico * h * (1.05 if cid is CidadeNova else 1.0 / maxf(0.7, cos((menor - PI) / 2))) + Vector3(0, meio_fio, 0)
	elif viz != s:  # duas ruas quase juntas: as calçadas não se encontram, e ali se dá meia-volta
		var p := ponto(s, a, h1 * lado)
		r.fim = p.distance_to(ponto(viz, b, -h2 * lado)) > (4.0 if menor < 0.7 else 11.0)
		for q in [0.25, 0.5, 0.75]:  # nem se corta pelo asfalto
			var m := p.lerp(ponto(viz, b, -h2 * lado), q)
			var x := ruas.perto(m, 20.0)
			r.fim = r.fim or not x.is_empty() and x.longe < ruas.trechos[x.trecho].largura / 2 - 0.2
	_quinas[k] = r
	return r

func travessia(s: int) -> float:
	## A faixa de pedestre de quem sai do cruzamento por s: distância até o meio dela.
	return _faixas[s] if _faixas.has(s) else minf(maxf(quina(s, 1).a, quina(s, -1).a) + 0.55, comp[s] * 0.44)

func fechado_por(s: int, seg: float) -> bool:
	## O sinal no fim deste sentido está vermelho e continua assim por mais esse tempo?
	if ruas.aberto(sent[s]):
		return false
	var a := cid._t
	var b := ruas.t
	var abre := false
	for k in [0.5, 1.0]:
		cid._t = a + seg * k
		ruas.t = b + seg * k
		abre = abre or ruas.aberto(sent[s])
	cid._t = a
	ruas.t = b
	return not abre

func fechou_agora(s: int, seg: float) -> bool:
	## O sinal deste sentido, que está fechado, ainda estava aberto há esse tempo?
	cid._t -= seg
	ruas.t -= seg
	var r: bool = ruas.aberto(sent[s])
	cid._t += seg
	ruas.t += seg
	return r

# ---------- caminhos ----------

func custos(t: int, d: float) -> PackedFloat32Array:
	## Quantos metros de rua faltam de cada cruzamento até o ponto a d metros do começo do trecho t.
	var k := Vector2i(t, roundi(d / 10.0))
	if _custos.has(k):
		return _custos[k]
	var r := PackedFloat32Array()
	r.resize(ruas.nos.size())
	r.fill(INF)
	var fila := [[d, ruas.trechos[t].a], [comp[t * 2] - d, ruas.trechos[t].b]]
	r[fila[0][1]] = d
	r[fila[1][1]] = minf(r[fila[1][1]], comp[t * 2] - d)
	while not fila.is_empty():
		var m := 0
		for i in fila.size():
			if fila[i][0] < fila[m][0]:
				m = i
		var x: Array = fila[m]
		fila[m] = fila[-1]
		fila.pop_back()
		if x[0] > r[x[1]]:
			continue
		for y in ruas.saem[x[1]]:
			if enterrada.has(y[0]):
				continue
			var o: int = ate[numero(y)]
			var c: float = x[0] + ruas.trechos[y[0]].comp
			if c < r[o]:
				r[o] = c
				fila.append([c, o])
	if _custos.size() > 40:
		_custos.clear()
	_custos[k] = r
	return r

func rota(s: int, d: float, p: int, q: float) -> PackedInt32Array:
	## Sentidos de (s, d) até (p, q) sem dar meia-volta: serve ao ônibus. Vazio se não há como.
	if s == p and q > d:
		return PackedInt32Array([s])
	var custo := {s: comp[s] - d}
	var veio := {}
	var fila := [s]
	while not fila.is_empty():
		var m := 0
		for i in fila.size():
			if custo[fila[i]] < custo[fila[m]]:
				m = i
		var x: int = fila[m]
		fila[m] = fila[-1]
		fila.pop_back()
		if x == p and veio.has(p):
			break
		for y in segue[x]:
			var c: float = custo[x] + comp[y]
			if y != x ^ 1 and (not custo.has(y) or c < custo[y] or (y == s and not veio.has(y))):
				custo[y] = c if y != s else custo[s]
				veio[y] = x
				if y != s:
					fila.append(y)
	if not veio.has(p):
		return PackedInt32Array()
	var r := PackedInt32Array([p])
	var x: int = veio[p]
	while x != s and r.size() < 300:
		r.insert(0, x)
		x = veio[x]
	r.insert(0, s)
	return r
