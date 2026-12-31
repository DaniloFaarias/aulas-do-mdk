class_name Radar
extends Control
## Radar redondo. Gira com a câmera: o que está na sua frente fica em cima.

const RAIO := 100.0
const PERTO := 1.5       ## pontos por metro a pé
const LONGE := 0.8       ## e em velocidade

var tela: Tela
var escala := PERTO
var giro := 0.0
var custo := 0.0         ## microssegundos por quadro, em média
var desenho: DesenhoMapa
var _centro := Vector3.ZERO
var _gastou := 0         ## no desenho dos ícones
var _cima := Control.new()

func _init() -> void:
	custom_minimum_size = Vector2.ONE * RAIO * 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	desenho = DesenhoMapa.new([tela.malha, tela.rota.borda, tela.rota.miolo], tela.fundo_mapa)
	add_child(desenho)
	_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cima.draw.connect(_icones)
	add_child(_cima)

func _draw() -> void:
	draw_circle(Vector2.ONE * RAIO, RAIO + 4.0, Color8(8, 9, 10), true, -1.0, true)

func onde(p: Vector3) -> Vector2:
	## Lugar do mundo -> ponto do radar, sem recorte.
	return Vector2.ONE * RAIO + (Vector2(p.x - _centro.x, p.z - _centro.z) * escala).rotated(giro)

func na_borda(p: Vector2) -> Vector2:
	var d := p - Vector2.ONE * RAIO
	return Vector2.ONE * RAIO + d.limit_length(RAIO - 8.0)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var t := Time.get_ticks_usec()
	var j := tela.jogo.jogador
	var ritmo := j.carro.plano().length() if j.carro else 0.0
	escala = lerpf(escala, lerpf(PERTO, LONGE, smoothstep(4.0, 28.0, ritmo)), 1.0 - exp(-dt * 1.8))
	_centro = (j.carro if j.carro else j).get_global_transform_interpolated().origin
	giro = tela.jogo.local.camera.global_rotation.y
	desenho.apontar(Vector2(_centro.x, _centro.z), Vector2.ONE * RAIO, escala, giro)
	desenho.recortar(get_global_transform() * (Vector2.ONE * RAIO), RAIO)
	_cima.queue_redraw()
	custo = lerpf(custo, Time.get_ticks_usec() - t + _gastou, 0.05)

func _icones() -> void:
	var t := Time.get_ticks_usec()
	var c := Vector2.ONE * RAIO
	for m in tela.lugares() + tela.marcas():
		var p := onde(m[0])
		if p.distance_to(c) > RAIO - 8.0:
			if not m[3]:
				continue
			p = na_borda(p)
		Estilo.icone(_cima, p, {"forma": m[5], "raio": m[2], "cor": m[1], "letra": m[4]})
	var j := tela.jogo.jogador
	Estilo.seta(_cima, c, giro - (j.carro.global_rotation.y if j.carro else j.global_rotation.y), 11.0)
	var n := c + Vector2(0, -RAIO - 1.0).rotated(giro)
	_cima.draw_circle(n, 10.0, Estilo.ESCURO, true, -1.0, true)
	Estilo.escrever(_cima, n, "N", 12)
	_gastou = Time.get_ticks_usec() - t
