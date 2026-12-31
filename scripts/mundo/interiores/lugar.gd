class_name Lugar
extends Node3D
## Um lugar em que se entra. A origem é o meio do prédio, no piso, e a frente olha para +z. As paredes de
## fora e o que segura quem encosta nelas são do ladrilho (Casas._oca); daqui saem o forro, as paredes por
## dentro, as portas, os móveis e as luzes. Cada cômodo é uma obra com a sua camada de luz.
## Monta-se aos poucos, um passo por quadro: montar() só enche a fila "passos".

const PAREDE := 0.25          ## grossura da parede de fora
const DIVISA := 0.2           ## e da de dentro

var inter: Interiores
var nome := ""
var dados: Dictionary
var w := 0.0                  ## meia largura, por dentro
var d := 0.0                  ## meio fundo, por dentro
var alto := 3.0
var breu := false
var portas: Array[PortaLugar] = []
var passos: Array[Callable] = []
var acaso := RandomNumberGenerator.new()
var _luzes: Array = []        ## [luz, força, falha]
var _acesas := []             ## [material de lâmpada, cor]
var _t := 0.0
var jogo: Jogo:
	get: return inter.jogo

func montar() -> void:
	pass

func preparar() -> void:
	w = float(dados.w) / 2 - PAREDE
	d = float(dados.d) / 2 - PAREDE
	alto = dados.alto
	breu = dados.get("breu", false)
	acaso.seed = hash(nome)

# ---------- hora, gente e aviso ----------

func aberto() -> bool:
	return not dados.has("hora") or Rotina.aberta(dados.hora, jogo.ceu.hora)

func horario() -> String:
	var f: Array = Rotina.dados().lojas.get(dados.get("hora", "loja"), [[8, 19]])[0]
	var h := func(x: float) -> String: return "%dh" % int(x) if fposmod(x, 1.0) < 0.01 else "%dh%02d" % [int(x), int(fposmod(x, 1.0) * 60)]
	return "abre das %s às %s" % [h.call(float(f[0])), h.call(float(f[1]))]

func dentro(p: Vector3) -> bool:
	var q := to_local(p)
	return absf(q.x) < w + 0.1 and absf(q.z) < d + 0.1 and q.y > float(dados.get("fundo", -1.0)) and q.y < alto + 0.3

func avisar(quem: Node3D, t: String) -> void:
	if quem == jogo.jogador:
		jogo.tela.falar(t, 5.0)

func som(nome_: String, v: float, tom: float, onde: Vector3) -> void:
	jogo.armas._som_em(onde, nome_, v, tom)

func atualizar(dt: float, gente: Array) -> void:
	_t += dt
	for p in portas:
		p.atualizar(dt, gente)
	var liga := jogo.cidade.apagao <= 0.0
	for l in _luzes:
		var k := 1.0 if liga else 0.0
		if l[2]:  # mau contato
			var n := sin(_t * 7.3) + sin(_t * 23.0) * 0.6 + sin(_t * 2.1)
			k *= 1.0 if n > -0.5 else 0.06
		l[0].light_energy = l[1] * k
		if l.size() > 3:
			(l[3] as StandardMaterial3D).albedo_color = (l[4] as Color) * lerpf(0.10, 1.0, k)

# ---------- obra ----------

func obra(camada := 0) -> ObraLugar:
	var o := ObraLugar.new()
	o.luz = 1 << (12 + camada % 8)
	o.interior = true
	o.breu = breu
	o.grupo = "nav_" + nome
	return o

static func furada(x0: float, x1: float, y0: float, y1: float, vaos: Array) -> Array[Rect2]:
	## A parede menos os buracos, em retângulos. vaos: [meio, largura, de, até, ...].
	var xs := [x0, x1]
	for v in vaos:
		for x in [v[0] - v[1] / 2.0, v[0] + v[1] / 2.0]:
			if x > x0 and x < x1:
				xs.append(x)
	xs.sort()
	var r: Array[Rect2] = []
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < 0.005:
			continue
		var m: float = (xs[i] + xs[i + 1]) / 2
		var tira := vaos.filter(func(v): return absf(v[0] - m) < v[1] / 2.0)
		tira.sort_custom(func(a, b): return a[2] < b[2])
		var y := y0
		for v in tira:
			if v[2] > y + 0.005:
				r.append(Rect2(xs[i], y, xs[i + 1] - xs[i], minf(v[2], y1) - y))
			y = maxf(y, v[3])
		if y < y1 - 0.005:
			r.append(Rect2(xs[i], y, xs[i + 1] - xs[i], y1 - y))
	return r

func pano(o: ObraLugar, lado: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, m: Dictionary, vaos := [], solida := true) -> void:
	## Uma parede vista de dentro do cômodo. lado: n (z0), s (z1), o (x0) ou l (x1).
	## m: parede, barra (altura; 0 = sem), mat_barra, rodape.
	var n: Vector3 = {"n": Vector3.BACK, "s": Vector3.FORWARD, "o": Vector3.RIGHT, "l": Vector3.LEFT}[lado]
	var ao_x := lado in ["n", "s"]
	var fixo: float = {"n": z0, "s": z1, "o": x0, "l": x1}[lado]
	var de := x0 if ao_x else z0
	var ate := x1 if ao_x else z1
	var barra: float = m.get("barra", 0.0)
	for r in furada(de, ate, y0, y1, vaos):
		var s := r.get_center().x
		var no := func(y: float) -> Vector3: return Vector3(s, y, fixo) if ao_x else Vector3(fixo, y, s)
		var corte := clampf(y0 + barra, r.position.y, r.end.y)
		if corte > r.position.y:
			o.face(no.call((r.position.y + corte) / 2), n, r.size.x, corte - r.position.y, m.mat_barra)
		if r.end.y > corte:
			o.face(no.call((corte + r.end.y) / 2), n, r.size.x, r.end.y - corte, m.parede)
		if barra > 0.0 and corte < r.end.y and corte > r.position.y:
			o.caixa(Vector3(r.size.x, 0.05, 0.03) if ao_x else Vector3(0.03, 0.05, r.size.x), no.call(corte) + n * 0.015, m.get("rodape", m.mat_barra), false)
		if r.position.y < y0 + 0.02:
			o.caixa(Vector3(r.size.x, 0.12, 0.025) if ao_x else Vector3(0.025, 0.12, r.size.x), no.call(y0 + 0.06) + n * 0.012, m.get("rodape", m.mat_barra if barra > 0.0 else m.parede), false)
		if solida:
			var g := DIVISA * 0.9
			o.colisor(Vector3(r.size.x, r.size.y, g) if ao_x else Vector3(g, r.size.y, r.size.x), no.call(r.get_center().y) - n * g / 2)
			if r.size.x > 0.8 and r.size.y > 1.2:
				o.tapume(Vector3(r.size.x + 0.2, r.size.y + 0.2, 0.05) if ao_x else Vector3(0.05, r.size.y + 0.2, r.size.x + 0.2), no.call(r.get_center().y) - n * 0.08)

func comodo(o: ObraLugar, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, m: Dictionary, vaos := {}) -> void:
	## Piso, forro e quatro paredes. m também leva piso e teto. O lado que fica na parede de fora não
	## precisa segurar ninguém, mas segura igual: assim nada depende do ladrilho.
	o.pe = y0
	o.quad(m.piso, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1))
	o.quad(m.teto, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0))
	o.colisor(Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), Vector3((x0 + x1) / 2, y0 - 0.15, (z0 + z1) / 2))
	o.colisor(Vector3(x1 - x0, 0.16, z1 - z0), Vector3((x0 + x1) / 2, y1 + 0.08, (z0 + z1) / 2))
	for l in ["n", "s", "l", "o"]:
		pano(o, l, x0, x1, z0, z1, y0, y1, m, vaos.get(l, []))

func da_frente(x0 := -INF, x1 := INF) -> Array:
	## Os vãos da parede da frente que caem neste trecho.
	return dados.vaos.filter(func(v): return v[0] > x0 and v[0] < x1)

func batente(o: ObraLugar, p: Vector3, giro: float, larg: float, alto_: float, mat: Material, fundo := 0.3, de := 0.0) -> void:
	## Moldura em volta de um vão. p = meio dele, no piso. de > 0: tem peitoril.
	var antes := o.t
	o.t = o.t * Transform3D(Basis(Vector3.UP, giro), p)
	for s: float in [-1.0, 1.0]:
		o.caixa(Vector3(0.1, alto_ - de, fundo + 0.06), Vector3(s * (larg / 2 + 0.03), (alto_ + de) / 2, 0), mat, false)
	o.caixa(Vector3(larg + 0.16, 0.1, fundo + 0.06), Vector3(0, alto_ + 0.04, 0), mat, false)
	if de == 0.0:  # soleira: tapa a fresta entre um piso e outro
		o.caixa(Vector3(larg, 0.02, fundo), Vector3(0, -0.004, 0), mat, false)
	if de > 0.0:
		o.caixa(Vector3(larg + 0.2, 0.06, fundo + 0.16), Vector3(0, de - 0.02, 0), mat, false)
	o.t = antes

func frente(o: ObraLugar, camada: int, tinta: Color, moldura: Material) -> void:
	## Portas e vidros da parede da rua, como dizem os vãos dos dados.
	var z := float(dados.d) / 2 - PAREDE / 2
	for v in dados.vaos:
		var p := Vector3(v[0], 0, z)
		batente(o, p, 0.0, v[1], v[3], moldura, PAREDE + 0.04, v[2])
		match v[4]:
			"vidro":
				_vitrine(o, p, v)
			"porta", "enrolar":
				var x := PortaLugar.new()
				x.position = p + Vector3(0, 0, 0.02)
				x.montar(self, ("trancada" if dados.get("trancada", false) else "vidro" if dados.has("hora") or nome == "hospital" else "madeira") if v[4] == "porta" else "enrolar", v[1], v[3], 1 << (12 + camada), tinta)
				portas.append(x)
				add_child(x)
		if v[2] < 0.01:  # rampinha na soleira: sobe a pé e de carro
			var sobe: float = dados.piso
			o.colisor(Vector3(v[1] + 0.3, 0.1, 1.1), Vector3(v[0], -sobe / 2 - 0.05, z + PAREDE / 2 + 0.45), 0.0, atan2(sobe + 0.02, 1.0))
			o.quad(o.foto("cimento", 1.6), Vector3(v[0] - v[1] / 2, -sobe, z + PAREDE / 2 + 0.9), Vector3(v[0] - v[1] / 2, 0.004, z - 0.12), Vector3(v[0] + v[1] / 2, 0.004, z - 0.12), Vector3(v[0] + v[1] / 2, -sobe, z + PAREDE / 2 + 0.9))

func _vitrine(o: ObraLugar, p: Vector3, v: Array) -> void:
	var h: float = v[3] - v[2]
	var c := p + Vector3(0, v[2] + h / 2, 0)
	var ferro := o.cor(Color(0.16, 0.16, 0.18), 0.4)
	for f: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
		o.face(c + f * 0.01, f, v[1], h, ObraLugar.vidro())
	o.colisor(Vector3(v[1], h, 0.08), c)
	var n := maxi(1, roundi(v[1] / 1.6))
	for k in range(1, n):
		o.caixa(Vector3(0.05, h, 0.07), c + Vector3(-v[1] / 2.0 + v[1] * k / n, 0, 0), ferro, false)

func porta(o: ObraLugar, camada: int, p: Vector3, giro: float, larg: float, alto_: float, tipo: String, tinta: Color, moldura: Material) -> PortaLugar:
	## Porta de dentro, numa divisa.
	batente(o, p, giro, larg, alto_, moldura, DIVISA + 0.02)
	var x := PortaLugar.new()
	x.position = p
	x.rotation.y = giro
	x.montar(self, tipo, larg, alto_, 1 << (12 + camada), tinta)
	portas.append(x)
	add_child(x)
	return x

func lampada(o: ObraLugar, camada: int, p: Vector3, forca := 1.5, alcance := 8.0, tipo := "tubo", falha := false, c := Color(1.0, 0.91, 0.78), giro := 0.0) -> OmniLight3D:
	## tipo: "tubo" fluorescente no forro, "globo" pendurado, "bulbo" no fio ou "" só a luz.
	var l := OmniLight3D.new()
	l.position = p - Vector3(0, 0.45, 0)
	l.light_color = c
	l.light_energy = forca
	l.omni_range = alcance
	l.omni_attenuation = 1.0
	l.light_specular = 0.3
	l.light_cull_mask = 1 | (1 << (12 + camada % 8))
	l.distance_fade_enabled = true
	l.distance_fade_begin = 38.0
	l.distance_fade_length = 10.0
	add_child(l)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c.lightened(0.45)
	_luzes.append([l, forca, falha, m, m.albedo_color])
	match tipo:
		"tubo":
			o.caixa(Vector3(1.7, 0.06, 0.24), p - Vector3(0, 0.03, 0), o.cor(Color(0.84, 0.84, 0.82)), false, giro)
			for s: float in [-0.055, 0.055]:
				var q := Basis(Vector3.UP, giro) * Vector3(0.78, 0, 0)
				var r := Basis(Vector3.UP, giro) * Vector3(0, 0, s)
				o.tubo(p - q + r - Vector3(0, 0.08, 0), p + q + r - Vector3(0, 0.08, 0), 0.02, m, 6)
		"globo":
			o.tubo(p, p - Vector3(0, 0.35, 0), 0.012, o.cor(Color(0.15, 0.13, 0.12)), 4)
			o.torno([[0.02, -0.34], [0.26, -0.52], [0.27, -0.54]], p, o.cor(Color(0.55, 0.20, 0.13), 0.4), 14)
			o.torno([[0.0, -0.62], [0.07, -0.58], [0.09, -0.52], [0.05, -0.45]], p, m, 10)
		"bulbo":
			o.tubo(p, p - Vector3(0, 0.4, 0), 0.008, o.cor(Color(0.08, 0.08, 0.08)), 4)
			o.torno([[0.0, -0.56], [0.045, -0.52], [0.05, -0.47], [0.02, -0.4]], p, m, 8)
	return l

func letra(t: String, p: Vector3, tam: float, giro := 0.0, c := Color(0.95, 0.90, 0.78), camada := -1, contorno := 0) -> Label3D:
	## camada < 0: brilha sozinha, como letreiro.
	var l := Label3D.new()
	l.text = t
	l.font = Estilo.forte
	l.font_size = 72
	l.pixel_size = tam / 72.0
	l.modulate = c
	l.outline_modulate = Color(0.06, 0.05, 0.05)
	l.outline_size = contorno
	l.shaded = camada >= 0
	if camada >= 0:
		l.layers = 1 << (12 + camada % 8)
	l.position = p
	l.rotation.y = giro
	l.double_sided = false
	l.visibility_range_end = 40.0
	add_child(l)
	return l

func ponto(p: Vector3, alcance: float, dica_: Variant, faz: Callable) -> PontoLugar:
	## Uma coisa de usar com E. dica_ é o texto ou uma função de quem está perto.
	var x := PontoLugar.new()
	x.position = p
	x.alcance = alcance
	x.dica_ = dica_
	x.faz = faz
	add_child(x)
	return x

func atendente(modelo: String, p: Vector3, giro: float, parado := "bracos") -> AtendenteLugar:
	var x := AtendenteLugar.new()
	x.position = p
	x.rotation.y = giro
	x.montar(modelo, parado)
	x.lugar = self
	add_child(x)
	return x

func sombra_de_cima(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	## Embaixo da terra o sol não entra: uma tampa que só faz sombra.
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(x1 - x0 + 3.0, 0.4, z1 - z0 + 3.0)
	n.mesh = b
	n.position = Vector3((x0 + x1) / 2, y, (z0 + z1) / 2)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(n)
