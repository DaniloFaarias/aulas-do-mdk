class_name Personagem
extends CharacterBody3D
## Qualquer um da turma. Obedece a um Comando e não sabe quem está mandando.

signal caiu
signal acertou(forte: bool)
signal pousou(queda: float)
signal agiu(nome: String)   ## pular, soco, esquiva, recuo ou subir
signal apanhou_remoto(dano: float, empurrao: Vector3, forte: bool)  ## só no boneco remoto: a Rede manda para o dono

const ANDAR := 2.0
const CORRER := 6.2
const AGACHADO := 1.2
const ARRANCA := 15.0        ## m/s² para ganhar velocidade
const FREIA := 21.0          ## para perder
const NO_AR := 5.0           ## quanto dá para corrigir no pulo
const PULO := 6.0            ## sobe 1 m
const SOBE := 18.0           ## gravidade subindo
const DESCE := 27.0          ## e caindo, para o pulo ter peso
const ALCANCE := 1.45        ## do soco
const T_SOCO := 0.40
const T_ESQUIVA := 0.44
const T_SUBIR := 0.50
const V_PRANCHA := 10.0
const V_VOO := 9.0
const ALTO_VOO := 4.6        ## metros acima do chão
const ENTRA_NA_AGUA := 1.22  ## mais fundo que isto, ele perde o pé e nada
const SAI_DA_AGUA := 1.08
const BOIA := 1.15           ## quanto do corpo fica dentro da água
const NADA := 2.0
const NADA_RAPIDO := 3.7
const AFOGA := 9.0           ## dano por segundo debaixo da água e sem fôlego

@export var id := "danilo"

var comando := Comando.new()
var vida := 100.0
var folego := 100.0
var carro: Carro = null
var barulho := 0.0  ## até quantos metros ele é ouvido
var lanterna: SpotLight3D
var _visual: Node3D
var _anim: Animador
var _agacha := 0.0
var _cansado := false
var acao := ""               ## "", soco, esquiva, recuo, subir ou apanhar
var _t := 0.0                ## tempo da ação
var _dura := 1.0
var _dir := Vector3.ZERO     ## para onde vai a esquiva
var _bateu := false
var _combo := 0              ## o terceiro soco seguido é o forte
var _desde_soco := 9.0
var _descanso := 0.0         ## entre uma esquiva e outra
var _fora := 0.0             ## tempo sem pisar no chão
var _quer_pular := 0.0       ## pulo apertado um pouco antes de pisar também vale
var _pulou := false
var _de := Vector3.ZERO
var _ate := Vector3.ZERO
signal ajudou(quem: Personagem, o_que: String)  ## alguém da turma fez o seu truque na briga
var _truque := 0.0
var _soca := 0.0
var amigo_de: Personagem = null  ## se for da turma, segue este
var vaga := 0
var efeitos := Efeitos.new() ## poderes agindo nele: protegido, rapido, folego, invisivel, voando, surfando...
var controla: Inspetor = null  ## inspetor que ele dirige com o poder do Mauro
var levado_por: Personagem = null  ## quem voa com ele
var mirando := false         ## de arma apontada: anda devagar, virado para onde olha
var em_cena := false         ## parado e a salvo enquanto passa uma cutscene
var nadando := false
var submerso := false        ## de cabeça dentro da água: gasta fôlego
var molhado := 0.0           ## segundos que ele ainda pinga
var embalo := Vector3.ZERO   ## velocidade do trem que o leva; quem escreve é o Trem
var embalo_giro := 0.0
var remoto := false          ## é o boneco de quem joga noutro computador: a Rede move, ele só se anima
var _musica: AudioStreamPlayer3D  ## a música do passinho, só em quem já dançou
var remoto_vel := 0.0        ## velocidade que a Rede mandou, para o passo da animação
var _bracada := 0.0
var mochila: Mochila = null  ## a mochila a jato, se pegou uma
var desmonte: Desmonte = null  ## as peças soltas de quem caiu sem vida
var _sem_vida := 0.0
var fadinha: Fadinha = null    ## a luzinha que voa em volta do Enzo
var mola := 1.0              ## multiplica o pulo; quem muda é o código do sapo

const DEGRAU := 0.32   ## o meio-fio tem 15 cm; um degrau de escada, uns 20

func _ready() -> void:
	add_to_group("personagens")
	collision_layer = 2
	collision_mask = 1 | 4 | 8 | 16
	floor_max_angle = deg_to_rad(57)  # o escadão mais íngreme do morro tem 51 graus
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.28
	capsula.height = 1.75
	forma.shape = capsula
	forma.position.y = 0.88
	add_child(forma)
	lanterna = SpotLight3D.new()
	lanterna.light_color = Color(1.0, 0.94, 0.8)
	lanterna.light_energy = 5.0
	lanterna.spot_range = 20.0
	lanterna.spot_angle = 27.0
	lanterna.spot_attenuation = 0.8
	lanterna.shadow_enabled = true
	lanterna.position = Vector3(0.22, 1.35, -0.32)
	add_child(lanterna)
	vestir(id)

func vestir(novo: String) -> void:
	id = novo
	efeitos.limpar()
	if is_instance_valid(desmonte):
		desmonte.juntar()
	desmonte = null
	_sem_vida = 0.0
	if _visual:
		_visual.queue_free()
	_visual = (load("res://assets/bonecos/%s.glb" % id) as PackedScene).instantiate()
	_visual.rotation.y = PI  # o modelo olha para +Z e o Godot anda para -Z
	add_child(_visual)
	_anim = Animador.new(_visual)
	Roupas.aplicar(self)  # boné, óculos e o resto que ele comprou na Boné e Cia
	var tem: bool = Partida.personagens.get(id, {}).get("companhia", "") == "fadinha"
	if fadinha and not tem:
		fadinha.queue_free()
		fadinha = null
	elif tem and not fadinha:
		fadinha = Fadinha.new()
		fadinha.dono = self
		add_child(fadinha)

func _subir_degrau(rumo: Vector3) -> void:
	## Meio-fio e degrau baixo: a cápsula sozinha não sobe nem 15 cm. Se cabe por cima da parede
	## da frente, o corpo sobe e segue em cima.
	if get_wall_normal().dot(rumo) > -0.5:  # só a parede de frente; o que passa de 32 cm, como carro e gente, não cabe por cima
		return
	var t := global_transform
	if test_move(t, Vector3(0, DEGRAU, 0)):
		return
	t.origin.y += DEGRAU
	var frente := rumo * 0.2
	if test_move(t, frente):
		return
	t.origin += frente
	var k := KinematicCollision3D.new()
	if not test_move(t, Vector3(0, -DEGRAU - 0.05, 0), k) or k.get_normal().y < 0.7:
		return
	global_position = t.origin + k.get_travel()
	reset_physics_interpolation()

func _cuidar_das_pecas(dt: float) -> void:
	## Sem vida, desmonta; com a vida de volta, remonta. Vale para o jogador, o amigo e o boneco remoto.
	if vida <= 0.0:
		if carro:
			return
		if is_instance_valid(desmonte) and desmonte.voltando:
			desmonte.juntar()
			desmonte = null
			_sem_vida = 0.0
		_sem_vida += dt
		if amigo_de and _sem_vida > LEVANTA:  # o amigo caído se remonta sozinho, meio amassado
			vida = 50.0
			return
		if not is_instance_valid(desmonte) and _sem_vida > 0.05:  # um instante para a arma e os poderes saírem do corpo
			desmonte = Desmonte.soltar(self, _visual, velocity)
		return
	_sem_vida = 0.0
	if is_instance_valid(desmonte) and not desmonte.voltando:
		desmonte.remontar(global_position)

func _physics_process(dt: float) -> void:
	_cuidar_das_pecas(dt)
	if em_cena:
		barulho = 0.0
		velocity = Vector3.ZERO  # congelado: nem carro nem gente empurra
		return
	if remoto and not carro:
		velocity = Vector3.ZERO
		if vida <= 0.0:
			_anim.atualizar(dt, 0.0, Animador.CAIDO)
		else:
			_animar(dt, remoto_vel)
		return
	efeitos.passar(dt)
	if carro:
		_largar_acao()
		_fora = 0.0
		nadando = false
		submerso = Agua.nivel(global_position) - global_position.y > 1.1
		if submerso:
			_prender_folego(dt, 5.0)
		global_transform = carro.assento(self)
		_visual.scale = Vector3.ONE * (1.0 if carro.dados.has("moto") or carro is Barco else 0.72)  # cabeção tem que caber
		var de_pe: bool = carro.motorista == self and carro.dados.get("de_pe", false)
		_anim.atualizar(dt, 0.0, Animador.NO_LEME if de_pe else Animador.NA_MOTO if carro.dados.has("moto") else Animador.SENTADO)
		barulho = 25.0 if absf(carro.velocidade) > 2.0 else 0.0
		return
	if vida <= 0.0:
		_largar_acao()
		var tona := Agua.nivel(global_position) - 0.35
		velocity = Vector3(0, velocity.y - DESCE * dt if global_position.y > tona else clampf(tona - global_position.y, 0.0, 0.8), 0)
		move_and_slide()
		_anim.atualizar(dt, 0.0, Animador.CAIDO)
		return
	if amigo_de:
		_seguir()
	if nadando and (is_instance_valid(levado_por) or efeitos.tem("voando")):
		_sair_da_agua()
	if is_instance_valid(levado_por):
		_de_carona(dt)
		return
	if mochila:
		if comando.jato:
			comando.jato = false
			mochila.alternar()
		elif comando.pular and _fora > 0.2 and not nadando and acao == "" and mochila.ligar():
			comando.pular = false  # pular no ar liga o jato
		elif not mochila.ligada and not nadando and not comando.mirar:
			mochila.quer_sair(dt)
		if mochila.ligada:
			if nadando:
				_sair_da_agua()
			_jato(dt)
			return
	comando.jato = false
	if efeitos.tem("voando"):
		_voar(dt)
		return
	var agua := Agua.nivel(global_position)  # -INF onde não há
	var prof := agua - global_position.y
	var boiando := efeitos.tem("surfando") and prof > -0.12 and Agua.fundura(global_position) > 0.2
	if (nadando or prof > ENTRA_NA_AGUA) and not efeitos.tem("surfando") and acao != "subir":
		_nadar(dt, agua)
		return
	if nadando:
		_sair_da_agua()
	submerso = false
	molhado = maxf(0.0, molhado - dt)
	if efeitos.tem("controlando") or efeitos.tem("na_roda"):
		_largar_acao()  # as teclas agora são do inspetor
	_decidir(dt)
	if acao == "subir":
		_subir()
		_animar(dt, 0.0)
		return
	var querer := Vector3(comando.mover.x, 0, -comando.mover.y).limit_length(1.0).rotated(Vector3.UP, comando.olhar)
	if efeitos.tem("controlando") or efeitos.tem("na_roda"):
		querer = Vector3.ZERO
	var correndo := comando.correr and not _cansado and not comando.agachar and not mirando and querer.length() > 0.1
	folego = clampf(folego + (-16.0 * _treino_corrida() if correndo and not efeitos.tem("folego") else 11.0) * dt, 0.0, 100.0)
	if folego <= 0.0:
		_cansado = true
	elif folego > 25.0:
		_cansado = false
	var v := AGACHADO if comando.agachar else (CORRER if correndo else ANDAR)
	v *= 1.4 if efeitos.tem("rapido") else 1.0
	if efeitos.tem("surfando"):
		v = V_PRANCHA
	if efeitos.tem("break"):
		v = ANDAR
	if prof > 0.25 and not boiando:  # água pela perna pesa
		v *= lerpf(0.95, 0.5, prof / ENTRA_NA_AGUA)
	var plano := Vector3(velocity.x, 0, velocity.z)
	var antes := plano
	var chao := is_on_floor() or boiando and velocity.y <= 0.0
	match acao:
		"esquiva", "recuo":
			var k := _t / _dura
			plano = _dir * (9.0 if acao == "esquiva" else 6.0) * (1.0 - k * k)
		"bundada":
			plano = _dir * 15.0
		"soco":
			plano = plano.move_toward(-global_basis.z * (1.6 if _t < 0.16 else 0.2), 30.0 * dt)
		"apanhar", "escorrega":
			plano = plano.move_toward(Vector3.ZERO, 14.0 * dt)
		_:
			var alvo := querer * v
			# mudar de direção correndo custa: o corpo precisa frear antes
			plano = plano.move_toward(alvo, (NO_AR if not chao else (7.0 if efeitos.tem("surfando") else FREIA if alvo.length() < plano.length() or alvo.dot(plano) < 0.0 else ARRANCA)) * dt)
	var queda := velocity.y
	velocity = Vector3(plano.x, (-0.5 if chao and velocity.y <= 0.0 else velocity.y - (SOBE if velocity.y > 0.0 else DESCE) * dt), plano.z)
	if boiando and velocity.y <= 0.0:  # a prancha corre na superfície
		velocity.y = clampf(prof * 9.0, -2.0, 5.0)
	move_and_slide()
	if chao and querer.length() > 0.1 and is_on_wall():
		_subir_degrau(Vector3(querer.x, 0, querer.z).normalized())
	if is_on_floor() or boiando and queda <= 0.0:
		if _fora > 0.12 and queda < -2.0:
			_anim.amassa = clampf(-queda / 9.0, 0.25, 1.0)
			pousou.emit(-queda)
		_fora = 0.0
		_pulou = false
	else:
		_fora += dt
	var giro := 0.0
	if mirando and acao in ["", "arremessa"]:
		rotation.y = lerp_angle(rotation.y, comando.olhar, 1.0 - exp(-dt * 20.0))
	elif acao == "" and querer.length() > 0.1:
		var antes_y := rotation.y
		var rapido := 11.0 if plano.length() < 3.0 else 8.0
		rotation.y = lerp_angle(rotation.y, atan2(-querer.x, -querer.z), 1.0 - exp(-dt * (rapido if is_on_floor() else 3.0)))
		giro = angle_difference(antes_y, rotation.y) / dt
	# o corpo pende para onde a força vai
	var forca := global_basis.inverse() * ((plano - antes) / dt)
	var pende := Vector2(clampf(-forca.z * 0.014, -0.22, 0.22), clampf(-giro * plano.length() * 0.012, -0.25, 0.25)) if acao == "" and is_on_floor() else Vector2.ZERO
	_anim.inclina = _anim.inclina.lerp(pende, 1.0 - exp(-dt * 9.0))
	_agacha = move_toward(_agacha, 1.0 if comando.agachar else 0.0, dt * 5.0)
	var real := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if prof > 0.1 and real > 0.4 and is_on_floor():
		molhado = maxf(molhado, 6.0)
		_bracada += real * dt
		if _bracada > 0.85:
			_bracada = 0.0
			Agua.mundo.respingo(global_position, 0.12 + real * 0.03)
	barulho = 0.0 if real < 0.4 else (2.5 if comando.agachar else (14.0 if correndo else 6.0))
	_animar(dt, real if acao in ["", "arremessa", "tacada"] else 0.0)

func _animar(dt: float, vel: float) -> void:
	_anim.acao = acao
	_anim.batendo_asas = false
	_anim.dancando = efeitos.tem("dancando") and vel < 0.4
	_cantar(efeitos.tem("passinho") and vel < 0.4)
	_anim.na_prancha = efeitos.tem("surfando")
	_anim.acao_k = clampf(_t / _dura, 0.0, 1.0)
	_anim.no_ar = move_toward(_anim.no_ar, 1.0 if _fora > 0.08 and acao == "" else 0.0, dt * 9.0)
	_anim.amassa = move_toward(_anim.amassa, 0.0, dt * 5.0)
	_anim.atualizar(dt, vel, Animador.DE_PE, _agacha)

func _cantar(sim: bool) -> void:
	## O passinho do Negueba e a música dele começam e param juntos, aqui e no boneco de quem joga noutro computador.
	if sim and not _anim.passinho:
		if not _musica:
			_musica = AudioStreamPlayer3D.new()
			_musica.stream = load("res://assets/musicas/negueba_danca.ogg")
			_musica.unit_size = 9.0
			_musica.max_distance = 50.0
			_musica.volume_db = -5.0
			add_child(_musica)
		_musica.play()
	elif not sim and _anim.passinho:
		_musica.stop()
	_anim.passinho = sim

func _largar_acao() -> void:
	acao = ""
	_t = 0.0
	_quer_pular = 0.0
	comando.pular = false
	comando.golpear = false
	comando.esquivar = false

func _comecar(nome: String, dura: float) -> void:
	acao = nome
	_t = 0.0
	_dura = dura
	agiu.emit(nome)

func intocavel() -> bool:
	## Na maior parte da esquiva nenhum golpe pega.
	return em_cena or efeitos.tem("protegido") or acao in ["esquiva", "recuo"] and _t < _dura * 0.8

func _decidir(dt: float) -> void:
	## Lê os toques do Comando e troca de ação.
	_t += dt
	_desde_soco += dt
	_descanso = maxf(0.0, _descanso - dt)
	_quer_pular = 0.13 if comando.pular else maxf(0.0, _quer_pular - dt)
	comando.pular = false
	if acao == "soco" and not _bateu and _t >= 0.15:
		_bateu = true
		_acertar()
	if acao != "" and _t >= _dura:
		if acao == "subir":
			global_position = _ate
		acao = ""
	var livre := acao == ""
	if comando.esquivar and (livre or acao == "soco") and _descanso <= 0.0 and _fora < 0.1 and folego >= 15.0 and not _cansado:
		var querer := Vector3(comando.mover.x, 0, -comando.mover.y).rotated(Vector3.UP, comando.olhar)
		folego -= 15.0
		_descanso = T_ESQUIVA + 0.25
		if querer.length() > 0.2:
			_dir = querer.normalized()
			rotation.y = atan2(-_dir.x, -_dir.z)
			_comecar("esquiva", T_ESQUIVA)
		else:  # sem direção, pula para trás de olho no perigo
			_dir = global_basis.z
			_comecar("recuo", T_ESQUIVA * 0.8)
	elif comando.golpear and (livre or (acao == "soco" and _t > T_SOCO * 0.7)) and _fora < 0.1:
		_combo = _combo + 1 if _desde_soco < 0.9 else 0
		_desde_soco = 0.0
		_bateu = false
		_anim.lado = 1.0 if _combo % 2 == 0 else -1.0
		_anim.forte = _combo % 3 == 2
		var a := _alvo_do_soco(2.4, 0.0)
		if a:  # vira para quem está na frente
			var d := a.global_position - global_position
			rotation.y = atan2(-d.x, -d.z)
		_comecar("soco", T_SOCO)
	elif livre and _quer_pular > 0.0:
		if _fora < 0.1 and _achar_borda(1.45):
			_quer_pular = 0.0
			_comecar("subir", T_SUBIR)
		elif _fora < 0.1 and not _pulou:
			_quer_pular = 0.0
			_pulou = true
			velocity.y = PULO * mola
			agiu.emit("pular")
	elif livre and _fora > 0.15 and velocity.y < 2.0 and comando.mover.length() > 0.3 and _achar_borda(1.05):
		_comecar("subir", T_SUBIR)  # no ar, agarra a beirada
	comando.esquivar = false
	comando.golpear = false

# ---------- água ----------

func _prender_folego(dt: float, gasto: float) -> void:
	## Debaixo da água. Acabou o fôlego, afoga aos poucos.
	folego = clampf(folego - (0.0 if efeitos.tem("folego") else gasto) * dt, 0.0, 100.0)
	if folego <= 0.0:
		_cansado = true
		levar_dano(AFOGA * dt)

func _sair_da_agua() -> void:
	nadando = false
	submerso = false
	_visual.position.y = 0.0
	_visual.rotation.x = 0.0

func _nadar(dt: float, agua: float) -> void:
	## Boia sozinho. Correr nada rápido e gasta fôlego, agachar mergulha e, soltando, ele volta à tona.
	## Pular sobe na beira, no píer ou no barco que estiver na frente.
	if not nadando:
		nadando = true
		comando.sacar = "mao"
		Agua.mundo.respingo(global_position, clampf(-velocity.y * 0.11, 0.25, 1.0))
	molhado = 12.0
	if comando.pular and _achar_borda(ENTRA_NA_AGUA + 1.15):
		_largar_acao()
		_sair_da_agua()
		_comecar("subir", T_SUBIR * 1.4)
		return
	_largar_acao()
	var querer := Vector3(comando.mover.x, 0, -comando.mover.y).limit_length(1.0).rotated(Vector3.UP, comando.olhar)
	if efeitos.tem("controlando") or efeitos.tem("na_roda"):
		querer = Vector3.ZERO
	var rapido := comando.correr and not _cansado and querer.length() > 0.1
	var prof := agua - global_position.y
	submerso = prof > 1.55
	if submerso:
		_prender_folego(dt, 11.0 if rapido else 5.0)
	else:
		folego = clampf(folego + (-9.0 if rapido and not efeitos.tem("folego") else 4.0 if querer.length() > 0.1 else 9.0) * dt, 0.0, 100.0)
		if folego <= 0.0:
			_cansado = true
	if _cansado and folego > 25.0:
		_cansado = false
	var v := (NADA_RAPIDO if rapido else (1.3 if _cansado else NADA)) * (1.4 if efeitos.tem("rapido") else 1.0)
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(querer * v, 5.0 * dt)  # a água segura quem quer mudar de rumo
	var sobe: float
	if comando.agachar:
		sobe = -1.5 if querer.length() < 0.1 else minf(v * sin(comando.inclinar) - 0.5, -0.9 if prof < 1.8 else 9.0)
	else:
		sobe = clampf((prof - BOIA + sin(Time.get_ticks_msec() * 0.0014 + vaga) * 0.05) * 3.0, -2.0, 1.9)
	var y := move_toward(velocity.y, sobe, (9.0 + absf(velocity.y) * 5.0) * dt)
	var chao := agua - Agua.fundura(global_position) + 0.25  # longe da costa não há chão montado: vale a conta
	if y < 0.0 and global_position.y < chao:
		y = 0.0
	velocity = Agua.mundo.segura(global_position, Vector3(plano.x, y, plano.z))
	move_and_slide()
	_fora = 0.0
	_pulou = false
	prof = agua - global_position.y
	if prof < 0.2 or is_on_floor() and prof < SAI_DA_AGUA:
		_sair_da_agua()
	var anda := plano.length()
	if querer.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-querer.x, -querer.z), 1.0 - exp(-dt * 3.5))
	barulho = 0.0 if submerso else (10.0 if rapido else 3.0)
	_bracada += dt * anda / 2.6
	if _bracada > 1.0:
		_bracada = 0.0
		Agua.mundo.bracada(global_position + Vector3(0, minf(prof, 1.3), 0) - global_basis.z * 0.5, submerso, rapido)
	_agacha = 0.0
	_anim.acao = ""
	_anim.no_ar = 0.0
	_anim.amassa = 0.0
	_anim.nado = move_toward(_anim.nado, clampf(anda / 1.0, 0.0, 1.0), dt * 3.0)
	_visual.position.y = lerpf(0.14, 0.58, _anim.nado) if nadando else 0.0  # deitado, o corpo todo vai para a tona
	_visual.rotation.x = lerpf(_visual.rotation.x, clampf(velocity.y * -0.22, -0.7, 0.7) if submerso else 0.0, 1.0 - exp(-dt * 4.0)) if nadando else 0.0
	_anim.atualizar(dt, anda, Animador.NADANDO)

# ---------- poderes que mudam o corpo ----------

func _voar(dt: float) -> void:
	## Asas de mosca: sobe até ALTO_VOO acima do chão e anda para onde o Comando manda. Agachar desce.
	_largar_acao()
	var querer := Vector3(comando.mover.x, 0, -comando.mover.y).limit_length(1.0).rotated(Vector3.UP, comando.olhar)
	var chao := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, -40, 0), 1))
	var alto: float = maxf(chao.position.y if chao else 0.0 if Agua.nivel(global_position) == -INF else -INF, Agua.nivel(global_position)) + (1.0 if comando.agachar else ALTO_VOO)
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(querer * V_VOO, 16.0 * dt)
	velocity = Vector3(plano.x, clampf((alto - global_position.y) * 2.5, -5.0, 5.0), plano.z)
	move_and_slide()
	if querer.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-querer.x, -querer.z), 1.0 - exp(-dt * 7.0))
	_fora = 0.2
	barulho = 8.0
	_anim.no_ar = 1.0
	_anim.batendo_asas = true
	_anim.inclina = _anim.inclina.lerp(Vector2(plano.length() * 0.07, 0), 1.0 - exp(-dt * 5.0))
	_anim.atualizar(dt, 0.0)

func pegar_mochila() -> void:
	if mochila:
		return
	mochila = Mochila.new()
	mochila.dono = self
	add_child(mochila)

func largar_mochila() -> void:
	## Tira a mochila das costas. No ar, cai.
	if mochila:
		mochila.queue_free()
		mochila = null

func _jato(dt: float) -> void:
	## Mochila a jato: paira sozinho, subir sobe e subir negativo desce. O corpo acompanha a câmera, se inclina
	## para onde vai e escorrega um pouco no ar antes de parar. Dá para atirar com arma de uma mão.
	_largar_acao()
	var local := Vector3(comando.mover.x, 0, -comando.mover.y).limit_length(1.0)
	var querer := local.rotated(Vector3.UP, comando.olhar) * mochila.anda
	var plano := Vector3(velocity.x, 0, velocity.z)
	plano = plano.move_toward(querer, (mochila.arranca if querer.length() > 0.5 else mochila.freia) * dt)
	var quer_y := comando.subir * (mochila.sobe if comando.subir > 0.0 else mochila.desce)
	if global_position.y > mochila.teto:
		quer_y = minf(quer_y, 0.0)
	velocity = Vector3(plano.x, move_toward(velocity.y, quer_y, 14.0 * dt), plano.z)
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, comando.olhar, 1.0 - exp(-dt * 7.0))
	if is_on_floor() and comando.subir <= 0.05:
		mochila.pousou(dt)
	elif comando.subir <= 0.0 and Agua.nivel(global_position) - global_position.y > 0.9:
		mochila.desligar()  # desceu na água: apaga e quem voava nada
	_fora = 0.2
	barulho = 14.0
	_anim.no_ar = 1.0
	var v := global_basis.inverse() * velocity
	_anim.inclina = _anim.inclina.lerp(Vector2(-v.z, v.x) * 0.028, 1.0 - exp(-dt * 5.0))
	_anim.atualizar(dt, 0.0)

func _de_carona(dt: float) -> void:
	## Pendurado em quem voa.
	_largar_acao()
	velocity = levado_por.velocity
	global_position = levado_por.global_position + levado_por.global_basis.x * 0.55 + Vector3(0, -0.5, 0)
	rotation.y = levado_por.rotation.y
	_fora = 0.2
	barulho = 0.0
	_anim.no_ar = 1.0
	_anim.magia = 1.0  # de braços para cima, segurando
	_anim.atualizar(dt, 0.0)

func bundada() -> void:
	## Avança de costas para onde a câmera olha. O impacto é com o poder do Negueba.
	_dir = Vector3.FORWARD.rotated(Vector3.UP, comando.olhar)
	rotation.y = atan2(_dir.x, _dir.z)
	_comecar("bundada", 0.38)

func gastar_folego() -> void:
	folego = 0.0
	_cansado = true

func conjurar() -> void:
	_anim.magia = 1.0

# ---------- subir ----------

func _achar_borda(ate: float) -> bool:
	## Procura um obstáculo baixo bem na frente, com lugar para ficar em pé em cima.
	var espaco := get_world_3d().direct_space_state
	var f := -global_basis.z
	var topo := Vector3.INF
	for longe in [0.55, 0.8]:
		var p: Vector3 = global_position + f * longe
		var h := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, ate + 0.05, 0), p + Vector3(0, 0.35, 0), 1 | 8))
		if h and h.normal.y > 0.7:
			topo = h.position
			if h.collider is Carro and h.collider.plano().length() > 1.0:
				return false
			break
	if topo == Vector3.INF:
		return false
	var forma := CapsuleShape3D.new()
	forma.radius = 0.24
	forma.height = 1.6
	var cabe := PhysicsShapeQueryParameters3D.new()
	cabe.shape = forma
	cabe.collision_mask = 1 | 8
	cabe.transform.origin = topo + Vector3(0, 0.90, 0)
	if not espaco.intersect_shape(cabe, 1).is_empty():
		return false
	# e o caminho para cima tem de estar livre
	if espaco.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), Vector3(global_position.x, topo.y + 1.6, global_position.z), 1)):
		return false
	_de = global_position
	_ate = topo + Vector3(0, 0.03, 0)
	return true

func _subir() -> void:
	var k := clampf(_t / _dura, 0.0, 1.0)
	var alto := smoothstep(0.1, 0.7, k)
	var frente := smoothstep(0.45, 1.0, k)
	global_position = Vector3(lerpf(_de.x, _ate.x, frente), lerpf(_de.y, _ate.y, alto), lerpf(_de.z, _ate.z, frente))
	velocity = Vector3.ZERO
	_fora = 0.0

# ---------- briga ----------

func _alvo_do_soco(alcance: float, abertura: float) -> Node3D:
	## O mais perto na frente: inspetor, pedestre ou alguém que não seja da mesma turma.
	var melhor: Node3D = null
	for g in ["inimigos"] if amigo_de else ["inimigos", "pedestres", "personagens"]:  # quem ajuda na briga não acerta quem passa
		for o: Node3D in get_tree().get_nodes_in_group(g):
			if o == self or not o.visible or (o is Personagem and (o.carro or o.vida <= 0.0 or o.amigo_de == self or amigo_de == o or (amigo_de and o.amigo_de == amigo_de))):
				continue
			var d := o.global_position - global_position
			if absf(d.y) > 1.2:
				continue
			d.y = 0.0
			if d.length() < alcance and (d.length() < 0.3 or d.normalized().dot(-global_basis.z) > abertura):
				alcance = d.length()
				melhor = o
	return melhor

func _acertar() -> void:
	var o := _alvo_do_soco(ALCANCE, 0.45)
	if not o:
		return
	var forte := _combo % 3 == 2
	var d := o.global_position - global_position
	d.y = 0.0
	d = d.normalized()
	if o.has_method("levar_golpe"):
		o.levar_golpe(d, forte, self)
	elif o.get_parent() is Gente:
		o.get_parent().levar_golpe(o, d, self)
	acertou.emit(forte)

func levar_golpe(d: Vector3, forte: bool, _quem: Node3D) -> void:
	if intocavel() or carro:
		return
	if remoto:  # quem apanha de verdade está no outro computador
		apanhou_remoto.emit(16.0 if forte else 8.0, d * (5.0 if forte else 2.5), forte)
		return
	levar_dano(16.0 if forte else 8.0)
	_balancar(d * (5.0 if forte else 2.5))

func _balancar(v: Vector3) -> void:
	if carro or vida <= 0.0 or acao == "subir":
		return
	velocity.x = v.x
	velocity.z = v.z
	_anim.lado = -_anim.lado
	_comecar("apanhar", 0.35)

func escorregar() -> void:
	## Pisou no que não devia: vai ao chão e levanta sozinho.
	if intocavel() or carro or vida <= 0.0 or acao in ["subir", "escorrega"]:
		return
	_comecar("escorrega", 1.5)

func arremessar(v: Vector3) -> void:
	## Jogado longe pelo trem: vai ao chão e levanta sozinho, se ainda tiver vida.
	_largar_acao()
	_comecar("escorrega", 1.7)
	velocity = v

func mostrar(sim: bool) -> void:
	_visual.visible = sim

func apontar_lanterna(inclinacao: float) -> void:
	lanterna.rotation = Vector3(inclinacao, comando.olhar - rotation.y, 0)

func levar_dano(q: float) -> void:
	if vida <= 0.0 or em_cena or efeitos.tem("protegido"):
		return
	if remoto:
		apanhou_remoto.emit(q, Vector3.ZERO, false)
		return
	if id in Jogo.TURMA:  # a academia: cada nível de força tira 12% da pancada
		q *= 1.0 - 0.12 * Partida.treino.forca
	vida = maxf(0.0, vida - q)
	if vida <= 0.0:
		caiu.emit()

func _treino_corrida() -> float:
	## A academia: cada nível de corrida gasta 15% menos fôlego. Só a turma treina.
	return 1.0 - 0.15 * Partida.treino.corrida if id in Jogo.TURMA else 1.0

const BRIGA_PERTO := 7.0      ## quem persegue a turma a menos disto do amigo leva
const LEVANTA := 12.0         ## segundos até o amigo caído se remontar

func _quem_ameaca() -> Inspetor:
	## O inspetor mais perto que está atrás da turma. Com o amigo agachado ninguém puxa briga.
	var melhor: Inspetor = null
	var perto := BRIGA_PERTO
	if amigo_de.comando.agachar or amigo_de.carro or amigo_de.vida <= 0.0 or nadando:
		return null
	for i: Inspetor in get_tree().get_nodes_in_group("inimigos"):
		if i.estado != Inspetor.Estado.PERSEGUE or i.fora() or i.perdido():
			continue
		var d := i.global_position.distance_to(amigo_de.global_position)
		if d < perto and absf(i.global_position.y - global_position.y) < 1.5:
			perto = d
			melhor = i
	return melhor

func _ajudar(i: Inspetor) -> void:
	## Cada um do seu jeito (dados/personagens.json, "briga"): o truque quando dá, e soco quem é de soco.
	var b: Dictionary = Partida.personagens.get(id, {}).get("briga", {})
	var d := i.global_position - global_position
	d.y = 0.0
	comando.agachar = false
	comando.olhar = atan2(-d.x, -d.z)
	if b.has("cura") and _truque <= 0.0 and amigo_de.vida < 60.0 and global_position.distance_to(amigo_de.global_position) < 5.0:
		_truque = float(b.recarga)
		amigo_de.vida = minf(100.0, amigo_de.vida + float(b.cura))
		ajudou.emit(self, b.diz)
	elif b.has("feitico") and _truque <= 0.0 and d.length() < 5.0:
		_truque = float(b.recarga)
		i.enfeiticar(b.feitico, float(b.dura), self)
		ajudou.emit(self, b.diz)
	var bate: bool = b.get("soco", true)
	var para := 1.1 if bate else 3.2
	comando.mover = Vector2(0, 1) if d.length() > para else Vector2.ZERO
	comando.correr = d.length() > 2.0
	if bate and d.length() < ALCANCE and _soca <= 0.0:
		_soca = randf_range(1.0, 1.5)
		if b.get("forte", false):  # este já entra com o soco de fechar a conta
			_combo = 1
			_desde_soco = 0.0
		comando.golpear = true

func _seguir() -> void:
	## A turma anda ao lado, sem tapar a câmera. Se um inspetor vem para cima, ajuda.
	var dt := get_physics_process_delta_time()
	_truque = maxf(0.0, _truque - dt)
	_soca = maxf(0.0, _soca - dt)
	var i := _quem_ameaca()
	if i:
		_ajudar(i)
		return
	var a: float = amigo_de.rotation.y + [1.45, -1.45, 0.85, -0.85][vaga % 4]
	var lugar := amigo_de.global_position + Vector3(-sin(a), 0, -cos(a)) * (1.8 if vaga < 2 else 3.0)
	var d := lugar - global_position
	d.y = 0.0
	comando.olhar = atan2(-d.x, -d.z)
	comando.mover = Vector2(0, 1) if d.length() > 0.7 else Vector2.ZERO
	comando.correr = d.length() > 2.5
	comando.agachar = nadando and amigo_de.submerso
	comando.inclinar = amigo_de.comando.inclinar
	if nadando and not amigo_de.nadando:
		comando.pular = true  # sobe na beira por onde o amigo subiu
	if d.length() > 28.0:
		global_position = amigo_de.global_position + Vector3(-sin(a), 0.3, -cos(a)) * 2.0
		reset_physics_interpolation()

func entrar(c: Carro) -> void:
	_largar_acao()
	if nadando:
		_sair_da_agua()
	_visual.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	carro = c
	if c.motorista:
		c.passageiros.append(self)
	else:
		c.motorista = self
		if not c.ligado and not c is Barco and not c is Aeronave:
			c.set_meta("frio", true)  # o jogo toca a partida
		c.ligado = true
		c.do_transito = false
	collision_layer = 0
	lanterna.visible = false

func sair() -> void:
	_visual.scale = Vector3.ONE
	var lado := -1.0 if carro.motorista == self or vaga % 2 else 1.0
	global_position = carro.global_position + carro.global_basis.x * lado * (carro.dados.W / 2 + 0.5) + carro.global_basis.z * vaga * 0.7 + Vector3(0, 0.15, 0)
	if carro is Barco:
		global_position = carro.desembarque(self)
	rotation = Vector3(0, carro.rotation.y, 0)
	if carro.motorista == self:
		carro.motorista = null
		carro.ligado = false
		carro.acender(false)
	carro.passageiros.erase(self)
	carro = null
	collision_layer = 2
	velocity = Vector3.ZERO
