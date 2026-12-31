class_name Cidade
extends Node3D
## A cidade inteira: ruas em grade, quadras por tipo, postes, semáforos e lugares.
## x = leste, z = sul, em metros. O desenho vem de dados/cidade.json.

const P := 84.0        ## de uma rua até a outra
const RUA := 4.6       ## metade do asfalto
const CALCADA := 2.9
const FAIXA := 2.3     ## distância do meio até a faixa de rolamento
const CICLO := 18.0    ## tempo de um ciclo do semáforo

var linhas: Array = []
var colunas := 0
var fileiras := 0
var bairros: Array = []
var plantas: Array = []      ## [Rect2, Color] para radar e mapa
var pontos := {}             ## nome do lugar -> posição
var postes: PackedVector3Array = []
var vagas: Array = []        ## carros estacionados: [posição, giro, tipo]
var colegio: Colegio
var _luzes: Array[SpotLight3D] = []
var _semaforos := {}         ## material -> quando acende
var _bulbo := StandardMaterial3D.new()
var _janela_acesa := StandardMaterial3D.new()
var _t := 0.0
var apagao := 0.0      ## segundos que as luzes ainda ficam apagadas

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/cidade.json"))
	linhas = d.quadras
	bairros = d.bairros
	colunas = linhas[0].length()
	fileiras = linhas.size()
	_bulbo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_janela_acesa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ruas()
	for nome in d.pontos:  # antes das quadras, para a calçada não pôr nada em cima
		var l: Array = d.pontos[nome]
		pontos[nome] = centro(int(l[0]), int(l[1])) + Vector3(l[2], 0, l[3])
	var q := Quadras.new(self)
	for j in fileiras:
		for i in colunas:
			q.fazer(linhas[j][i], i, j)
	_postes()
	_semaforo()
	for i in 14:
		var l := SpotLight3D.new()
		l.rotation.x = -PI / 2
		l.light_color = Color(1.0, 0.76, 0.45)
		l.spot_range = 13.0
		l.spot_angle = 60.0
		l.light_energy = 0.0
		add_child(l)
		_luzes.append(l)

func tamanho() -> Vector2:
	return Vector2(colunas, fileiras) * P

func no(i: int, j: int) -> Vector3:
	return Vector3(i * P, 0, j * P)

func centro(i: int, j: int) -> Vector3:
	return Vector3((i + 0.5) * P, 0.07, (j + 0.5) * P)

func bairro(p: Vector3) -> String:
	for b in bairros:
		if p.x >= b[1] * P and p.x < b[3] * P and p.z >= b[2] * P and p.z < b[4] * P:
			return b[0]
	return ""

func vizinhos(n: Vector2i) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var q: Vector2i = n + d
		if q.x >= 0 and q.y >= 0 and q.x <= colunas and q.y <= fileiras:
			r.append(q)
	return r

func aberto(no_: Vector2i, vertical: bool) -> bool:
	## O semáforo deste cruzamento está verde para quem vem na vertical (norte-sul)?
	var t := fposmod(_t + (no_.x * 5 + no_.y * 3) % 2 * CICLO / 2, CICLO)
	return t < CICLO / 2 - 2.0 if vertical else t > CICLO / 2 and t < CICLO - 2.0

func atualizar(dt: float, olho: Vector3, noite: float, medo: float) -> void:
	_t += dt
	if apagao > 0.0:  # o Danilo hackeou: poste e janela apagam
		apagao -= dt
		noite = 0.0
	_bulbo.albedo_color = Color(0.45, 0.44, 0.40).lerp(Color(1.0, 0.86, 0.58), noite)
	_janela_acesa.albedo_color = Color(0.20, 0.26, 0.30).lerp(Color(0.95, 0.74, 0.38), noite)
	for m in _semaforos:
		var s: Array = _semaforos[m]
		var verde := aberto(s[0], s[1])
		m.albedo_color = s[3] if verde == s[2] else s[3].darkened(0.82)
	if noite < 0.02:
		for l in _luzes:
			l.visible = false
		return
	var perto := []
	for p in postes:
		var d := Vector2(p.x - olho.x, p.z - olho.z).length_squared()
		if d < 8100.0:
			perto.append([d, p])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	for i in _luzes.size():
		_luzes[i].visible = i < perto.size()
		if i < perto.size():
			_luzes[i].position = perto[i][1]
			_luzes[i].reset_physics_interpolation()
			var falha := medo > 0.25 and randf() < medo * 0.35
			_luzes[i].light_energy = 0.1 if falha else 5.0 * noite

# ---------- ruas ----------

func _ruas() -> void:
	var asf := Texturas.material("asfalto", 0.2)
	var calc := Texturas.material("calcada", 0.5)
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = Color(0.86, 0.84, 0.72)
	var amarela := StandardMaterial3D.new()
	amarela.albedo_color = Color(0.85, 0.65, 0.18)
	var w := RUA + CALCADA
	for j in fileiras + 1:
		for i in colunas + 1:
			var c := Construtor.new()
			var o := no(i, j)
			c.caixa(Vector3(RUA * 2, 0.4, RUA * 2), o + Vector3(0, -0.2, 0), asf)
			for eixo in 2:
				if (eixo == 0 and i == colunas) or (eixo == 1 and j == fileiras):
					continue
				var d := Vector3(1, 0, 0) if eixo == 0 else Vector3(0, 0, 1)
				var s := Vector3(0, 0, 1) if eixo == 0 else Vector3(1, 0, 0)
				var m := o + d * P / 2
				var comp := P - RUA * 2
				c.caixa(d * comp + s * RUA * 2 + Vector3(0, 0.4, 0), m + Vector3(0, -0.2, 0), asf)
				for k in 9:
					c.caixa(d * 3.0 + s * 0.14 + Vector3(0, 0.02, 0), o + d * (12.0 + k * 7.5) + Vector3(0, 0.004, 0), amarela, false)
				for lado in [-1.0, 1.0]:
					c.caixa(d * (comp - 0.0) + s * CALCADA + Vector3(0, 0.4, 0), m + s * lado * (RUA + CALCADA / 2) + Vector3(0, -0.13, 0), calc)
				for ponta in [RUA + 2.0, P - RUA - 2.0]:
					for k in 8:
						c.caixa(d * 2.2 + s * 0.55 + Vector3(0, 0.02, 0), o + d * ponta + s * (-3.85 + k * 1.1) + Vector3(0, 0.005, 0), tinta, false)
			c.terminar(self, 330.0)
	var t := tamanho()
	plantas.append([Rect2(-RUA, -RUA, t.x + RUA * 2, t.y + RUA * 2), Color(0.52, 0.54, 0.55)])
	# chão em volta e morros no horizonte
	var fora := Construtor.new()
	var mato := Texturas.material("mato", 0.1)
	for l in [[Vector3(t.x + 700, 0.5, 350), Vector3(t.x / 2, -0.25, -w - 175)], [Vector3(t.x + 700, 0.5, 350), Vector3(t.x / 2, -0.25, t.y + w + 175)], [Vector3(350, 0.5, t.y + w * 2), Vector3(-w - 175, -0.25, t.y / 2)], [Vector3(350, 0.5, t.y + w * 2), Vector3(t.x + w + 175, -0.25, t.y / 2)]]:
		fora.caixa(l[0], l[1], mato)
	for k in 30:
		var a := TAU * k / 30
		fora.bola(55.0 + k * 37 % 40, Vector3(t.x / 2 + cos(a) * (t.x / 2 + 170), -12, t.y / 2 + sin(a) * (t.y / 2 + 170)), mato, 0.75)
	# muro invisível da cidade, por enquanto
	for l in [[Vector3(t.x + 60, 12, 1), Vector3(t.x / 2, 6, -26)], [Vector3(t.x + 60, 12, 1), Vector3(t.x / 2, 6, t.y + 26)], [Vector3(1, 12, t.y + 60), Vector3(-26, 6, t.y / 2)], [Vector3(1, 12, t.y + 60), Vector3(t.x + 26, 6, t.y / 2)]]:
		fora.colisor(l[0], l[1])
	fora.terminar(self)

func _postes() -> void:
	var ferro := Texturas.material("metal", 1.0, Color(0.8, 0.85, 0.85))
	var concreto := Texturas.material("reboco", 0.5, Color(0.8, 0.8, 0.78))
	var fiacao := Texturas.liso(Color(0.05, 0.05, 0.06))
	var preto := StandardMaterial3D.new()
	preto.albedo_color = Color(0.05, 0.05, 0.05)
	for j in fileiras + 1:
		var c := Construtor.new()
		for i in colunas + 1:
			for eixo in 2:
				if (eixo == 0 and i == colunas) or (eixo == 1 and j == fileiras):
					continue
				var d := Vector3(1, 0, 0) if eixo == 0 else Vector3(0, 0, 1)
				var s := Vector3(0, 0, 1) if eixo == 0 else Vector3(1, 0, 0)
				for k in 3:
					var lado := -1.0 if (j if eixo == 0 else i) % 2 else 1.0  # um lado só: é por ali que vai a fiação
					var p := no(i, j) + d * (16.0 + k * 26.0) + s * lado * (RUA + 0.55)
					c.caixa(Vector3(0.22, 6.6, 0.22), p + Vector3(0, 3.3, 0), concreto)
					c.caixa(s * 1.9 + d * 0.08 + Vector3(0, 0.08, 0), p + Vector3(0, 6.2, 0) - s * lado * 0.95, ferro, false)
					c.caixa(s * 0.6 + d * 0.26 + Vector3(0, 0.1, 0), p + Vector3(0, 6.12, 0) - s * lado * 1.8, _bulbo, false)
					c.caixa(d * 0.1 + s * 1.5 + Vector3(0, 0.1, 0), p + Vector3(0, 6.55, 0), concreto, false)
					postes.append(p + Vector3(0, 5.95, 0) - s * lado * 1.8)
					var vao := 26.0 if k < 2 else 32.0
					if k < 2 or (i < colunas - 1 if eixo == 0 else j < fileiras - 1):
						for f in 3:
							c.fio(p + s * (f - 1) * 0.6 + Vector3(0, 6.62, 0), p + d * vao + s * (f - 1) * 0.6 + Vector3(0, 6.62, 0), 0.45 + f * 0.12, fiacao)
						c.fio(p + Vector3(0, 5.5, 0), p + d * vao + Vector3(0, 5.5, 0), 0.7, fiacao)
					if (k + i * 2 + j) % 4 == 0:  # transformador
						c.cilindro(0.26, 0.26, 0.75, p + s * lado * 0.4 + Vector3(0, 5.55, 0), ferro, 8)
		c.terminar(self, 190.0)

func _semaforo() -> void:
	var ferro := Texturas.material("metal", 1.0, Color(0.4, 0.42, 0.42))
	var preto := StandardMaterial3D.new()
	preto.albedo_color = Color(0.04, 0.04, 0.04)
	for j in fileiras + 1:
		for i in colunas + 1:
			var c := Construtor.new()
			for vertical in [true, false]:
				for verde in [true, false]:
					var m := StandardMaterial3D.new()
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					_semaforos[m] = [Vector2i(i, j), vertical, verde, Color(0.2, 0.95, 0.4) if verde else Color(1.0, 0.16, 0.12)]
					for lado in [-1.0, 1.0]:
						var d := Vector3(0, 0, 1) if vertical else Vector3(1, 0, 0)
						var s := Vector3(-1, 0, 0) if vertical else Vector3(0, 0, 1)
						# fica depois do cruzamento, à direita de quem vai
						var p: Vector3 = no(i, j) + d * lado * (RUA + 0.7) + s * lado * (RUA + 0.7)
						if verde:
							c.caixa(Vector3(0.13, 4.2, 0.13), p + Vector3(0, 2.1, 0), ferro)
							c.caixa(Vector3(0.36, 0.95, 0.36), p + Vector3(0, 4.2, 0), preto, false)
						c.caixa(Vector3(0.25, 0.25, 0.25), p + Vector3(0, 3.95 if verde else 4.42, 0) - d * lado * 0.10, m, false)
			c.terminar(self, 140.0)
