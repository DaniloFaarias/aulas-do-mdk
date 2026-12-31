class_name Poder
extends RefCounted
## Base dos poderes. Cada personagem tem um arquivo com uma função por poder, com o mesmo nome do "id" em
## dados/poderes.json. Ela recebe quem usou e os números, e devolve "" se deu certo ou o aviso do que faltou.
## Pode ser qualquer Personagem: jogador, amigo ou, depois, alguém pela rede.

const EM_PE := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)

var poderes: Poderes
var jogo: Jogo

func onda(p: Personagem, raio: float, c: Color) -> void:
	Enfeite.onda(jogo, p.global_position, raio, c)

func para_fora(p: Node3D, o: Node3D) -> Vector3:
	var d := o.global_position - p.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else -p.global_basis.z

func derrubar(p: Personagem, d: Dictionary, raio: float) -> int:
	## Joga longe e deixa no chão os inspetores no raio.
	var r := poderes.inimigos(p.global_position, raio)
	for i in r:
		i.derrubar(d.tonto, para_fora(p, i) * d.empurra)
	return r.size()

func sumir(p: Personagem, d: Dictionary) -> String:
	if randf() < d.falha:
		return d.fala_falha
	Enfeite.vulto(p._visual, true)
	poderes.durante(p, d, ["invisivel"], Callable(), func(): Enfeite.vulto(p._visual, false))
	return ""
