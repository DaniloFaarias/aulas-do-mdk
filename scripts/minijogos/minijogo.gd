class_name Minijogo
extends RefCounted
## Base dos jogos das máquinas do fliperama. A tela tem 320 por 200 pontos. Cada jogo só faz contas em passo()
## e desenha em desenhar(): quem lê tecla, toca som e guarda recorde é a MaquinaTela. Assim o robô joga sem tela.

const LARG := 320.0
const ALTO := 200.0

var pontos := 0
var vidas := 3
var acabou := false
var t := 0.0
var sons: Array = []          ## [nome, volume, tom] para a máquina tocar
var _pisca := 0.0             ## acabou de perder uma vida: pisca e nada pega

static var _turma: Texture2D

func passo(dt: float, _d: Vector2, _botao: bool, _apertou: bool) -> void:
	t += dt
	_pisca = maxf(0.0, _pisca - dt)

func desenhar(_c: CanvasItem) -> void:
	pass

func robo() -> Array:
	## [direção, botão]: um jeito simples de jogar, para a prova automática.
	return [Vector2.ZERO, false]

func som(nome: String, v := 0.4, tom := 1.0) -> void:
	sons.append([nome, v, tom])

func perdeu() -> void:
	if _pisca > 0.0 or acabou:
		return
	vidas -= 1
	_pisca = 1.6
	som("vazio", 0.45, 0.5)
	if vidas <= 0:
		acabou = true
		som("golpe", 0.5, 0.7)

func some() -> bool:
	return _pisca > 0.0 and fposmod(_pisca * 10.0, 1.0) < 0.5

const QUEM := ["danilo", "enzo", "jojo", "davi", "alizum", "kevin", "dias", "negueba", "mauro", "souza", "inspetor"]

static func boneco(c: CanvasItem, quem: String, pe: Vector2, costas := false, vira := false, cor := Color.WHITE, pula := 0.0) -> void:
	## Um da turma em 24 por 28 pontos, com o pé em pe.
	if not _turma:
		_turma = load("res://assets/fliperama/turma.png")
	var p := (pe - Vector2(12, 28 + pula)).round()
	c.draw_texture_rect_region(_turma, Rect2(p, Vector2(-24 if vira else 24, 28)), Rect2(QUEM.find(quem) * 24, 28 if costas else 0, 24, 28), cor)

static func caixa(c: CanvasItem, x: float, y: float, w: float, h: float, cor: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), cor)

static func texto(c: CanvasItem, x: float, y: float, s: String, cor: Color, tam := 10) -> void:
	c.draw_string(Estilo.forte, Vector2(roundf(x), roundf(y)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
