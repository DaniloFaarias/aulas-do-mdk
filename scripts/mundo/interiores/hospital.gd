extends Lugar
## Hospital Santa Aurora: recepção com cadeira e senha, corredor e a enfermaria onde a turma acorda.
## Só o meio do prédio tem o que ver; as alas ficam atrás de porta com aviso.

const R := 7.6        ## meia largura da recepção
const E := 17.4       ## até onde vai a enfermaria

func montar() -> void:
	passos.append_array([_recepcao, _balcao, _cadeiras, _enfermaria, _leitos, _luz])

func _m(o: ObraLugar) -> Dictionary:
	return {"piso": o.foto("ceramica", 2.4, Color(0.94, 0.98, 0.96), 0.35), "teto": o.foto("teto", 3.0, Color(0.96, 0.97, 0.95)), "parede": o.foto("reboco", 2.6, Color(0.97, 0.98, 0.93)), "barra": 1.25, "mat_barra": o.foto("reboco", 2.6, Color(0.52, 0.76, 0.68)), "rodape": o.cor(Color(0.34, 0.54, 0.48), 0.5)}

func _recepcao() -> void:
	var o := obra(0)
	comodo(o, -R, R, -d, d, 0.0, alto, _m(o), {"s": da_frente(), "l": [[1.4, 1.9, 0.0, 2.4]]})
	var mold := o.cor(Color(0.80, 0.82, 0.80), 0.4)
	frente(o, 0, Color(0.72, 0.76, 0.76), mold)
	porta(o, 0, Vector3(R + 0.1, 0, 1.4), PI / 2, 1.9, 2.4, "vidro", Color(0.70, 0.76, 0.74), mold)
	letra("ENFERMARIA", Vector3(R - 0.03, 2.75, 1.4), 0.2, -PI / 2, Color(0.20, 0.42, 0.38), 0)
	letra("RECEPÇÃO", Vector3(R + 0.23, 2.75, 1.4), 0.2, PI / 2, Color(0.20, 0.42, 0.38), 1)
	# porta de mentira das outras alas
	o.caixa(Vector3(0.06, 2.4, 1.8), Vector3(-R + 0.03, 1.2, 1.4), o.cor(Color(0.60, 0.70, 0.68), 0.4), false)
	for s: float in [-0.45, 0.45]:
		o.face(Vector3(-R + 0.07, 1.6, 1.4 + s), Vector3.RIGHT, 0.5, 0.6, o.cor(Color(0.12, 0.16, 0.18), 0.15))
	letra("CIRURGIA\nSÓ O JOJO", Vector3(-R + 0.04, 2.78, 1.4), 0.17, PI / 2, Color(0.62, 0.16, 0.12), 0)
	for c in [[Color(0.80, 0.22, 0.18), 0.55], [Color(0.86, 0.66, 0.16), 0.75], [Color(0.24, 0.50, 0.70), 0.95]]:  # faixas no chão que levam à enfermaria
		o.quad(o.cor(c[0]), Vector3(-0.8 + c[1], 0.004, d), Vector3(-0.8 + c[1], 0.004, 1.0 + c[1]), Vector3(-0.68 + c[1], 0.004, 1.0 + c[1]), Vector3(-0.68 + c[1], 0.004, d))
		o.quad(o.cor(c[0]), Vector3(-0.8 + c[1], 0.004, 1.12 + c[1]), Vector3(-0.8 + c[1], 0.004, 1.0 + c[1]), Vector3(R, 0.004, 1.0 + c[1]), Vector3(R, 0.004, 1.12 + c[1]))
	o.terminar(self, 100.0)

func _balcao() -> void:
	var o := obra(0)
	o.camada = 16
	var claro := o.foto("madeira", 1.2, Color(0.92, 0.76, 0.58), 0.5)
	o.balcao(Vector3(-0.6, 0, -3.4), 5.4, claro, o.cor(Color(0.90, 0.91, 0.88), 0.3), 0.0, 1.05, 0.7, o.cor(Color(0.52, 0.76, 0.68), 0.5))
	o.peca("classic_laptop", Vector3(-1.4, 1.05, -3.45), PI + 0.2, 1.0)
	o.peca("medical_box", Vector3(0.9, 1.05, -3.4), 0.3, 1.0)
	for k in 5:
		o.caixa(Vector3(0.22, 0.02, 0.3), Vector3(0.1, 1.06 + k * 0.02, -3.4), o.cor([Color(0.92, 0.90, 0.82), Color(0.80, 0.66, 0.42)][k % 2]), false, 0.1 * k)
	# arquivo e estante atrás
	for k in 3:
		o.peca("drawer_cabinet", Vector3(-3.7 + k * 1.2, 0, -d + 0.35), 0.0, 1.0)
	o.caixa(Vector3(0.12, 0.86, 0.06), Vector3(3.0, 2.0, -d + 0.05), o.cor(Color(0.78, 0.16, 0.14)), false)
	o.caixa(Vector3(0.86, 0.12, 0.06), Vector3(3.0, 2.0, -d + 0.052), o.cor(Color(0.78, 0.16, 0.14)), false)
	letra("SANTA AURORA", Vector3(-0.6, 2.72, -d + 0.05), 0.42, 0.0, Color(0.20, 0.42, 0.38), 0)
	letra("cuida de quem chega andando e de quem não chega", Vector3(-0.6, 2.36, -d + 0.05), 0.13, 0.0, Color(0.30, 0.38, 0.36), 0)
	o.caixa(Vector3(0.95, 0.42, 0.12), Vector3(-0.6, 2.5, -2.6), o.cor(Color(0.08, 0.08, 0.09), 0.4), false)  # senha
	for s: float in [-0.35, 0.35]:
		o.tubo(Vector3(-0.6 + s, 2.7, -2.6), Vector3(-0.6 + s, alto, -2.6), 0.01, o.cor(Color(0.3, 0.3, 0.3)), 4)
	letra("SENHA 67", Vector3(-0.6, 2.5, -2.53), 0.2, 0.0, Color(1.0, 0.32, 0.20), -1)
	o.terminar(self, 60.0)
	atendente("gente_8", Vector3(-0.6, 0, -4.4), 0.0)
	ponto(Vector3(-0.6, 0.95, -2.8), 2.6, func(q): return "falar na recepção" if to_local(q.global_position).z > -3.3 else "", func(q): inter.servicos.abrir(q, self, "hospital"))

func _cadeiras() -> void:
	var o := obra(0)
	o.camada = 16
	var az := o.cor(Color(0.20, 0.44, 0.56), 0.45)
	var f := o.cor(Color(0.62, 0.64, 0.66), 0.3)
	for q in [[-5.0, 3.2, 0.0], [-5.0, 4.9, PI], [5.0, 4.6, PI]]:
		var antes := o.t
		o.t = o.t * Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0, q[1]))
		o.caixa(Vector3(3.2, 0.05, 0.06), Vector3(0, 0.38, 0), f, false)
		for s: float in [-1.35, 1.35]:
			o.caixa(Vector3(0.05, 0.38, 0.05), Vector3(s, 0.19, 0), f, false)
			o.caixa(Vector3(0.06, 0.03, 0.5), Vector3(s, 0.015, 0), f, false)
		for k in 5:
			var x := -1.28 + k * 0.64
			o.caixa(Vector3(0.52, 0.05, 0.46), Vector3(x, 0.44, 0.02), az, false)
			o.quad(az, Vector3(x - 0.26, 0.5, -0.2), Vector3(x - 0.26, 0.88, -0.29), Vector3(x + 0.26, 0.88, -0.29), Vector3(x + 0.26, 0.5, -0.2))
			o.quad(az, Vector3(x + 0.26, 0.5, -0.23), Vector3(x + 0.26, 0.88, -0.32), Vector3(x - 0.26, 0.88, -0.32), Vector3(x - 0.26, 0.5, -0.23))
		o.colisor(Vector3(3.2, 0.5, 0.5), Vector3(0, 0.25, 0))
		o.t = antes
	o.peca("wheelchair_01", Vector3(6.2, 0, -0.9), -2.4, 1.0, true)
	o.peca("planter_box_01", Vector3(-7.0, 0, 6.6), 0.0, 0.8, true)
	o.peca("planter_box_01", Vector3(7.0, 0, 6.6), 0.0, 0.8, true)
	o.peca("Television_01", Vector3(-R + 0.35, 2.1, 5.4), PI / 2, 0.9)
	o.caixa(Vector3(0.6, 0.05, 0.6), Vector3(-R + 0.32, 2.06, 5.4), o.cor(Color(0.25, 0.25, 0.25)), false)
	for q in [["SILÊNCIO.\nTEM GENTE FINGINDO\nQUE DORME.", R - 0.03, 4.4, -PI / 2], ["LAVE AS MÃOS.\nA CEBOLA NÃO PERDOA.", -R + 0.03, -1.4, PI / 2]]:
		o.caixa(Vector3(0.02, 0.75, 1.3), Vector3(q[1], 1.95, q[2]), o.cor(Color(0.93, 0.92, 0.84)), false)
		letra(q[0], Vector3(q[1] - signf(q[1]) * 0.02, 1.95, q[2]), 0.13, q[3], Color(0.16, 0.34, 0.44), 0)
	o.terminar(self, 55.0)

func _enfermaria() -> void:
	var o := obra(1)
	comodo(o, R + 0.2, E, -4.2, d, 0.0, alto, _m(o), {"o": [[1.4, 1.9, 0.0, 2.4]]})
	for k in 3:  # janela leitosa da rua
		var x := 9.4 + k * 3.0
		o.caixa(Vector3(1.7, 1.5, 0.04), Vector3(x, 1.95, d - 0.02), o.cor(Color(0.82, 0.84, 0.82), 0.4), false)
		o.face(Vector3(x, 1.95, d - 0.045), Vector3.FORWARD, 1.5, 1.3, ObraLugar.brilho(Color(0.78, 0.86, 0.86)))
		for s: float in [-1.0, 1.0]:  # cortina
			for i in 5:
				o.caixa(Vector3(0.08, 1.75, 0.05 + 0.03 * (i % 2)), Vector3(x + s * (0.62 + i * 0.075), 1.9, d - 0.1), o.cor(Color(0.60, 0.78, 0.72)), false)
	o.terminar(self, 80.0)

func _leitos() -> void:
	var o := obra(1)
	o.camada = 16
	var ferro := o.cor(Color(0.88, 0.89, 0.88), 0.35)
	var branco := o.cor(Color(0.94, 0.94, 0.91))
	var verde := o.cor(Color(0.56, 0.76, 0.70))
	for k in 4:
		var x := 9.0 + k * 2.35
		var p := Vector3(x, 0, -3.0)
		o.cama_de_ferro(p, 0.0, ferro, branco, verde if k != 1 else o.cor(Color(0.90, 0.88, 0.80)))
		o.peca("ClassicNightstand_01", p + Vector3(0.95, 0, -0.85), 0.0, 0.8)
		# soro
		o.tubo(p + Vector3(-0.7, 0.02, -0.8), p + Vector3(-0.7, 1.95, -0.8), 0.013, ferro, 6)
		o.tubo(p + Vector3(-0.86, 1.93, -0.8), p + Vector3(-0.54, 1.93, -0.8), 0.01, ferro, 5)
		o.torno([[0.0, 0.0], [0.05, 0.03], [0.055, 0.2], [0.0, 0.22]], p + Vector3(-0.84, 1.68, -0.8), o.cor(Color(0.80, 0.90, 0.95), 0.15), 9)
		o.torno([[0.16, 0.0], [0.16, 0.02], [0.0, 0.03]], p + Vector3(-0.7, 0, -0.8), ferro, 10)
		letra(str(64 + k), p + Vector3(0, 2.1, -1.16), 0.2, 0.0, Color(0.20, 0.42, 0.38), 1)
		if k > 0:  # cortina entre os leitos
			for i in 11:
				o.caixa(Vector3(0.04 + 0.03 * (i % 2), 1.75, 0.15), Vector3(x - 1.18, 1.3, -4.0 + i * 0.15), o.cor(Color(0.72, 0.86, 0.82)), false)
			o.tubo(Vector3(x - 1.18, 2.2, -4.15), Vector3(x - 1.18, 2.2, -2.3), 0.012, ferro, 5)
	o.peca("wheelchair_01", Vector3(16.4, 0, 4.8), 2.2, 1.0, true)
	o.peca("vintage_crutches_01", Vector3(E - 0.35, 0, 1.6), -PI / 2, 1.0)
	o.peca("steel_frame_shelves_01", Vector3(8.6, 0, 6.0), PI, 1.0, true)
	for k in 5:
		o.peca("medical_box", Vector3(8.15 + k * 0.22, 0.42 + 0.0, 6.0), k * 0.3, 0.8)
	letra("VOCÊ ESTÁ VIVO.\nCONFIRA NA RECEPÇÃO.", Vector3(E - 0.03, 2.3, -1.0), 0.2, -PI / 2, Color(0.20, 0.42, 0.38), 1)
	o.terminar(self, 55.0)
	atendente("gente_10", Vector3(14.9, 0, 0.6), PI)

func _luz() -> void:
	var o := obra(0)
	for x in [-4.2, 4.2]:
		for z in [-1.6, 4.4]:
			lampada(o, 0, Vector3(x, alto, z), 1.2, 8.0, "tubo", false, Color(0.96, 1.0, 0.96))
	o.terminar(self, 60.0)
	o = obra(1)
	lampada(o, 1, Vector3(10.0, alto, 0.4), 1.25, 7.5, "tubo", false, Color(0.96, 1.0, 0.96))
	lampada(o, 1, Vector3(15.0, alto, 0.4), 1.25, 7.5, "tubo", true, Color(0.96, 1.0, 0.96))
	o.terminar(self, 60.0)
