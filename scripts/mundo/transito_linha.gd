class_name LinhaDeOnibus
extends RefCounted
## O Circular: dá sempre a mesma volta e para nos pontos de dados/rotina.json. Longe de quem joga,
## o ônibus é só uma conta; perto, vira carro e segue a rota pelo trânsito.

const PARA := 7.0             ## segundos no ponto
const MEDIA := 7.5            ## m/s enquanto é só conta

var trama: Trama
var nome := ""
var rota := PackedInt32Array()      ## os sentidos da volta inteira
var inicio := PackedFloat32Array()  ## a quantos metros da volta começa cada um
var volta := 0.0
var paradas: Array = []             ## {i: lugar na rota, d, s, em, q}
var frota: Array = []               ## {q: metros na volta, espera, carro}

func _init(t: Trama, d: Dictionary) -> void:
	trama = t
	nome = d.nome
	var pontos := []                ## [sentido, distância]
	for p in d.pontos:
		var r := t.achar(Vector3(p[0], 0, p[1]), 150.0)
		if r.is_empty():
			continue
		var meio: float = clampf(r[1], minf(26.0, t.comp[r[0]] / 2), maxf(t.comp[r[0]] - 26.0, t.comp[r[0]] / 2))
		pontos.append([r[0], meio])
	var k := pontos.size()
	if k < 2:
		return
	for i in range(1, k + 1):       # cada ponto fica do lado da rua que encurta o caminho
		var a: Array = pontos[i - 1]
		var b: Array = pontos[i % k]
		var vai := t.rota(a[0], a[1], b[0], b[1])
		if i < k:
			var outro := t.rota(a[0], a[1], b[0] ^ 1, t.comp[b[0]] - b[1])
			if vai.is_empty() or (not outro.is_empty() and _metros(outro) < _metros(vai)):
				vai = outro
				b[0] = b[0] ^ 1
				b[1] = t.comp[b[0]] - b[1]
		if vai.is_empty():
			push_error("linha %s: não há rua até o ponto %d" % [nome, i % k])
			rota.clear()
			return
		var onde := maxi(0, rota.size() - 1)
		paradas.append({"i": onde, "d": a[1], "s": a[0], "em": t.calcada(a[0] >> 1, 1 if a[0] & 1 == 0 else -1, a[1] if a[0] & 1 == 0 else t.comp[a[0]] - a[1])})
		rota.append_array(vai.slice(0 if rota.is_empty() else 1))
	rota.resize(rota.size() - 1)    # o último é o primeiro de novo
	for s in rota:
		inicio.append(volta)
		volta += t.comp[s]
	for p in paradas:
		p.q = inicio[p.i] + p.d
	for i in int(d.carros):
		frota.append({"q": volta * i / d.carros, "espera": 0.0, "carro": null})

func _metros(r: PackedInt32Array) -> float:
	var c := 0.0
	for s in r:
		c += trama.comp[s]
	return c

func onde(q: float) -> Array:
	## [lugar na rota, distância no sentido]
	q = fposmod(q, volta)
	var i := inicio.bsearch(q, false) - 1
	return [i, q - inicio[i]]

func em(q: float) -> Vector3:
	var o := onde(q)
	return trama.ponto(rota[o[0]], o[1], trama.faixa[rota[o[0]]])

func passar(o: Dictionary, dt: float) -> void:
	## O ônibus que ninguém vê anda na conta e também espera no ponto.
	if o.espera > 0.0:
		o.espera -= dt
		return
	var antes: float = o.q
	o.q = fposmod(o.q + MEDIA * dt, volta)
	for p in paradas:
		if p.q > antes and p.q <= antes + MEDIA * dt:
			o.espera = PARA

func proxima(i: int, d: float) -> Dictionary:
	## A parada neste mesmo sentido, se ainda está para a frente.
	for p in paradas:
		if p.i == i and p.d > d - 1.0:
			return p
	return {}
