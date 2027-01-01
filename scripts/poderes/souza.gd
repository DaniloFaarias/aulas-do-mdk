extends Poder
## Souza, o sumido.

signal piscou(p: Personagem, de: Vector3)  ## a tela da loucura mostra o clarão

const COBERTO := 9.0        ## teto mais baixo que isto em cima da cabeça: lugar fechado, não pisca
var piscadas := 0           ## para o robô
var _piscar := {}           ## Personagem -> segundos até piscar sozinho
var _de_novo := {}          ## Personagem -> segundos até a tecla poder piscar de novo

func loucura(p: Personagem, d: Dictionary) -> String:
	## A cidade ondula e troca de cor; nenhum inspetor sabe para onde ir. E o Souza, louco, pisca
	## alguns metros para a frente: sozinho enquanto anda, ou na hora com a mesma tecla.
	poderes.alucinar(d.dura)
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("fugindo", d.dura, p)
	jogo.transito.cegas = maxf(jogo.transito.cegas, d.dura)
	onda(p, 12.0, Color(0.8, 0.3, 1.0))
	_piscar[p] = 1.2
	poderes.durante(p, d, ["louco"], func(dt: float): return _louco(p, d, dt), func():
		_piscar.erase(p)
		_de_novo.erase(p))
	return ""

func loucura_de_novo(p: Personagem, d: Dictionary) -> String:
	if _de_novo.get(p, 0.0) > 0.0:
		return ""  # apertou duas vezes seguidas: ignora sem avisar
	if not piscar(p, d):
		return "Não dá pra piscar daqui."
	return ""

func _louco(p: Personagem, d: Dictionary, dt: float) -> bool:
	_de_novo[p] = maxf(0.0, _de_novo.get(p, 0.0) - dt)
	_piscar[p] = _piscar.get(p, 1.0) - dt
	if _piscar[p] <= 0.0:
		var anda := Vector2(p.velocity.x, p.velocity.z).length() > 1.0
		_piscar[p] = d.pisca_cada if anda and piscar(p, d) else 0.4
	return true

func pode_piscar(p: Personagem) -> bool:
	## Nunca no carro, na água, pendurado, numa cena ou num lugar fechado.
	if p.carro or p.nadando or p.submerso or p.em_cena or Partida.cena != "" or p.vida <= 0.0 or p.controla:
		return false
	if is_instance_valid(p.levado_por) or p.efeitos.tem("voando") or p.efeitos.tem("surfando") or not p.is_on_floor():
		return false
	return not _fechado(p.global_position) and Agua.nivel(p.global_position) < p.global_position.y - 0.3

func destino(p: Personagem, d: Dictionary) -> Vector3:
	## Um lugar livre, com chão, à frente de quem anda; Vector3.INF se não houver.
	if not pode_piscar(p):
		return Vector3.INF
	var frente := Vector3(p.velocity.x, 0, p.velocity.z)
	if frente.length() < 1.0:
		frente = -p.global_basis.z
		frente.y = 0.0
	frente = frente.normalized()
	var de := p.global_position
	var ss := jogo.get_world_3d().direct_space_state
	for dist: float in d.pisca:
		var q := de + frente * dist
		# nada no caminho: nem parede, nem carro, nem poste
		var rq := PhysicsRayQueryParameters3D.create(de + Vector3(0, 1.1, 0), q + Vector3(0, 1.1, 0), 1 | 8 | 16)
		if not ss.intersect_ray(rq).is_empty():
			continue
		var baixo := ss.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 2.0, 0), q - Vector3(0, 3.0, 0), 1))
		if baixo.is_empty() or baixo.normal.y < 0.75 or absf(baixo.position.y - de.y) > 1.2:
			continue  # fora do mapa, buraco, barranco ou muro
		var chao: Vector3 = baixo.position
		if Agua.nivel(chao) > chao.y - 0.05 or _fechado(chao):
			continue
		var f := PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.38
		c.height = 1.7
		f.shape = c
		f.collision_mask = 1 | 8 | 16
		f.transform.origin = chao + Vector3(0, 0.95, 0)
		if ss.intersect_shape(f, 1).is_empty():
			return chao
	return Vector3.INF

func piscar(p: Personagem, d: Dictionary) -> bool:
	var q := destino(p, d)
	if q == Vector3.INF:
		return false
	var de := p.global_position
	Enfeite.onda(jogo, de, 2.2, Color(0.55, 0.15, 0.85), 0.35)
	p.global_position = q + Vector3(0, 0.05, 0)
	p.velocity.y = 0.0
	p.reset_physics_interpolation()
	Enfeite.onda(jogo, q, 2.8, Color(0.95, 0.75, 0.2), 0.35)
	jogo.sons.tocar("sumir", 0.4, 1.5)
	piscadas += 1
	_de_novo[p] = d.pisca_de_novo
	piscou.emit(p, de)
	return true

func _fechado(q: Vector3) -> bool:
	## Dentro de loja, lugar do terror ou debaixo de teto.
	if jogo.interiores and jogo.interiores.dentro(q):
		return true
	var o := q + Vector3(0, 1.6, 0)
	var rq := PhysicsRayQueryParameters3D.create(o, o + Vector3(0, COBERTO, 0), 1)
	return not jogo.get_world_3d().direct_space_state.intersect_ray(rq).is_empty()

func espantar(p: Personagem, d: Dictionary) -> String:
	for i in poderes.inimigos(p.global_position, d.raio):
		i.enfeiticar("fugindo", d.dura, p)
		i._tonto = maxf(i._tonto, d.tonto)
		i._empurrao = para_fora(p, i) * d.empurra
	jogo.gente.assustar(p.global_position, d.raio, d.dura)
	Enfeite.letra(p, "6 7", Color(1.0, 0.8, 0.3), 1.5)
	onda(p, d.raio, Color(1.0, 0.45, 0.25))
	return ""

func fome(p: Personagem, d: Dictionary) -> String:
	## Suga a energia de quem persegue.
	var r := poderes.inimigos(p.global_position, d.raio)
	for i in r:
		i.enfeiticar("lento", d.dura, p)
	p.vida = minf(100.0, p.vida + d.cura + d.cura_cada * r.size())
	p.folego = 100.0
	p._cansado = false
	Enfeite.letra(p, "+", Color(0.8, 0.4, 1.0))
	onda(p, d.raio, Color(0.6, 0.25, 0.85))
	return ""
