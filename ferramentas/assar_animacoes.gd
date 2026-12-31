extends SceneTree
## Converte a Universal Animation Library (Quaternius, CC0) para as juntas dos nossos bonecos.
## Os modelos não mudam: daqui sai só uma lista de poses, em assets/animacoes/turma.json.
## Uso: godot --headless --path . -s ferramentas/assar_animacoes.gd -- <biblioteca1.glb> <biblioteca2.glb>

const FPS := 24.0
const JUNTAS := ["corpo", "cabeca", "braco_L", "braco_R", "antebraco_L", "antebraco_R", "perna_L", "perna_R", "canela_L", "canela_R"]
const QUADRIL := 0.53      ## altura do quadril dos nossos bonecos
## nome nosso: [nome na biblioteca, repete?]
const QUAIS := {
	"parado": ["Idle_Loop", true], "conversa": ["Idle_Talking_Loop", true], "bracos": ["Idle_FoldArms_Loop", true], "telefone": ["Idle_TalkingPhone_Loop", true],
	"anda": ["Walk_Loop", true], "anda_formal": ["Walk_Formal_Loop", true], "corre": ["Jog_Fwd_Loop", true], "dispara": ["Sprint_Loop", true],
	"agacha": ["Crouch_Idle_Loop", true], "agacha_anda": ["Crouch_Fwd_Loop", true],
	"pula": ["Jump_Start", false], "no_ar": ["Jump_Loop", true], "pousa": ["Jump_Land", false],
	"rola": ["Roll", false], "soco_1": ["Punch_Jab", false], "soco_2": ["Punch_Cross", false],
	"apanha": ["Hit_Chest", false], "apanha_2": ["Hit_Head", false], "cai": ["Death01", false], "levanta": ["LayToIdle", false],
	"escala": ["ClimbUp_1m_RM", false], "danca": ["Dance_Loop", true],
	"zumbi": ["Zombie_Idle_Loop", true], "zumbi_anda": ["Zombie_Walk_Fwd_Loop", true], "zumbi_golpe": ["Zombie_Scratch", false],
	"boia": ["Swim_Idle_Loop", true], "nada": ["Swim_Fwd_Loop", true],
	"sim": ["Yes", false], "nao": ["Idle_No_Loop", true], "mexe": ["Interact", false],
}
## os dois arquivos dão nomes diferentes aos ossos
const OSSOS := {
	"quadril": ["DEF-hips", "pelvis"], "pescoco": ["DEF-neck", "neck_01"], "cabeca": ["DEF-head", "Head"],
	"braco_L": ["DEF-upper_arm.L", "upperarm_l"], "braco_R": ["DEF-upper_arm.R", "upperarm_r"],
	"antebraco_L": ["DEF-forearm.L", "lowerarm_l"], "antebraco_R": ["DEF-forearm.R", "lowerarm_r"],
	"mao_L": ["DEF-hand.L", "hand_l"], "mao_R": ["DEF-hand.R", "hand_r"],
	"perna_L": ["DEF-thigh.L", "thigh_l"], "perna_R": ["DEF-thigh.R", "thigh_r"],
	"canela_L": ["DEF-shin.L", "calf_l"], "canela_R": ["DEF-shin.R", "calf_r"],
	"pe_L": ["DEF-foot.L", "foot_l"], "pe_R": ["DEF-foot.R", "foot_r"],
}

var _sai := {}

func _init() -> void:
	_rodar.call_deferred()

func _rodar() -> void:
	for caminho in OS.get_cmdline_user_args():
		var doc := GLTFDocument.new()
		var est := GLTFState.new()
		if doc.append_from_file(caminho, est) != OK:
			push_error("não abriu " + caminho)
			continue
		var cena := doc.generate_scene(est)
		root.add_child(cena)
		var tocador: AnimationPlayer = cena.find_children("*", "AnimationPlayer", true, false)[0]
		var esq: Skeleton3D = cena.find_children("*", "Skeleton3D", true, false)[0]
		for nome in QUAIS:
			var achou := ""
			for a in tocador.get_animation_list():
				if a.trim_suffix("_Loop") == QUAIS[nome][0].trim_suffix("_Loop"):
					achou = a
			if achou != "" and not _sai.has(nome):
				_assar(nome, tocador, achou, esq)
		cena.free()
	for nome in QUAIS:
		if not _sai.has(nome):
			push_error("faltou " + nome)
	DirAccess.make_dir_recursive_absolute("res://assets/animacoes")
	FileAccess.open("res://assets/animacoes/turma.json", FileAccess.WRITE).store_string(JSON.stringify({"fps": FPS, "juntas": JUNTAS, "poses": _sai}, "", false))
	quit()

func _osso(esq: Skeleton3D, nome: String) -> int:
	for n in OSSOS[nome]:
		var i := esq.find_bone(n)
		if i < 0:
			i = esq.find_bone(n.replace(".", "_"))
		if i >= 0:
			return i
	push_error("sem osso " + nome)
	return 0

func _tronco(g: Callable) -> Basis:
	var y: Vector3 = (g.call("pescoco").origin - g.call("quadril").origin).normalized()
	var x: Vector3 = g.call("braco_L").origin - g.call("braco_R").origin
	x = (x - y * x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

func _membro(cima: Vector3, baixo: Vector3, joelho: bool) -> Array:
	## Duas direções viram duas rotações: a de cima livre, a de baixo só dobra.
	var y := -cima
	var dobra := cima.cross(baixo) if joelho else baixo.cross(cima)
	var padrao := Vector3.RIGHT - y * Vector3.RIGHT.dot(y)
	var x := dobra + padrao * 0.12
	x = (x - y * x.dot(y)).normalized()
	var b := Basis(x, y, x.cross(y)).orthonormalized()
	var ang := acos(clampf(cima.dot(baixo), -1.0, 1.0))
	return [b.get_rotation_quaternion(), Quaternion(Vector3.RIGHT, ang if joelho else -ang)]

func _assar(nome: String, tocador: AnimationPlayer, anim: String, esq: Skeleton3D) -> void:
	var ids := {}
	for o in OSSOS:
		ids[o] = _osso(esq, o)
	var para_mundo := esq.global_transform
	var descanso := func(o: String) -> Transform3D: return para_mundo * esq.get_bone_global_rest(ids[o])
	var agora := func(o: String) -> Transform3D: return para_mundo * esq.get_bone_global_pose(ids[o])
	var t0 := _tronco(descanso)
	var cab0: Basis = descanso.call("cabeca").basis.orthonormalized()
	var alto: float = (descanso.call("perna_L").origin.y + descanso.call("perna_R").origin.y) / 2
	var meio0: Vector3 = (descanso.call("perna_L").origin + descanso.call("perna_R").origin) / 2
	var esc := QUADRIL / alto
	var dura := tocador.get_animation(anim).length
	var laco: bool = QUAIS[nome][1]
	var n := maxi(2, int(round(dura * FPS)) + (0 if laco else 1))
	var dados := []
	var pe := Vector2(INF, -INF)
	var soco := [0.0, 0.0]
	var antes := []
	tocador.stop()
	esq.reset_bone_poses()  # senão a pose de um clipe vaza para o seguinte
	tocador.play(anim)
	for i in n:
		var t := dura * i / (n if laco else n - 1)
		tocador.seek(t, true)
		esq.force_update_all_bone_transforms()
		var tr := _tronco(agora) * t0.inverse()
		var q := {"corpo": tr.get_rotation_quaternion()}
		var cab: Basis = agora.call("cabeca").basis.orthonormalized() * cab0.inverse()
		q["cabeca"] = (tr.inverse() * cab).get_rotation_quaternion()
		for l in ["L", "R"]:
			var a: Vector3 = agora.call("braco_" + l).origin
			var b: Vector3 = agora.call("antebraco_" + l).origin
			var c: Vector3 = agora.call("mao_" + l).origin
			var r := _membro(tr.inverse() * (b - a).normalized(), tr.inverse() * (c - b).normalized(), false)
			q["braco_" + l] = r[0]
			q["antebraco_" + l] = r[1]
			var alcance := (c - agora.call("quadril").origin as Vector3).z
			if alcance > soco[0]:
				soco = [alcance, t / dura]
			a = agora.call("perna_" + l).origin
			b = agora.call("canela_" + l).origin
			c = agora.call("pe_" + l).origin
			r = _membro((b - a).normalized(), (c - b).normalized(), true)
			q["perna_" + l] = r[0]
			q["canela_" + l] = r[1]
			if l == "L":
				pe = Vector2(minf(pe.x, c.z - a.z), maxf(pe.y, c.z - a.z))
		var quadril: Vector3 = ((agora.call("perna_L").origin + agora.call("perna_R").origin) / 2 - meio0) * esc
		if nome == "escala":  # quem sobe é o personagem, não a pose
			quadril = Vector3.ZERO
		for v in [quadril.x, quadril.y, quadril.z]:
			dados.append(snappedf(v, 0.001))
		for k in JUNTAS.size():
			var z: Quaternion = q[JUNTAS[k]].normalized()
			if antes.size() > k and antes[k].dot(z) < 0.0:
				z = -z
			if antes.size() > k:
				antes[k] = z
			else:
				antes.append(z)
			for v in [z.x, z.y, z.z, z.w]:
				dados.append(snappedf(v, 0.001))
	# passada: metros por ciclo, para o pé não patinar
	_sai[nome] = {"dura": snappedf(dura, 0.001), "laco": laco, "n": n, "passada": snappedf((pe.y - pe.x) * esc * 2.0, 0.01), "impacto": snappedf(soco[1], 0.01), "d": dados}
	print("%-12s %-22s %.2f s  %d poses  passada %.2f  impacto %.2f" % [nome, anim, dura, n, _sai[nome].passada, soco[1]])
