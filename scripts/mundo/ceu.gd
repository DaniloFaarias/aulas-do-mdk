class_name Ceu
extends Node3D
## Relógio, sol, lua, cor do céu e neblina. Um minuto do jogo passa a cada segundo.
## De dia a cidade é de zoeira. Depois das 22h ela é de terror.

var hora := 17.5
var noite := 0.0   ## 0 = dia, 1 = noite fechada
var ar := 1.0      ## quanta neblina de dia; a região grande tem menos, para se ver longe
var terror := 0.0  ## 0 a 1, só na madrugada
## O tempo: a chuva vem e vai sozinha, e quem hospeda manda nela quando há partida em rede.
var quer_chuva := 0.0      ## para onde vai: 0 sem, 1 temporal
var chuva := 0.0           ## quanto cai agora
var molhado := 0.0         ## o chão demora mais para secar do que a chuva para passar
var clarao := 0.0          ## o relâmpago, que some num instante
var _falta := randf_range(360.0, 720.0)  ## segundos até o tempo virar
var manda := true          ## em partida alheia, não: vale o tempo de quem hospeda
static var sorteia := true ## falso: o tempo só muda quando alguém manda (o robô e as fotos)
signal trovejou(longe: float)
var _env := Environment.new()
var _sol := DirectionalLight3D.new()
var _ceu := ProceduralSkyMaterial.new()

func _ready() -> void:
	var w := WorldEnvironment.new()
	var s := Sky.new()
	s.sky_material = _ceu
	_ceu.sky_cover = _nuvens()
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	s.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = s
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.35
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.environment = _env
	add_child(w)
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sol.directional_shadow_max_distance = 90.0
	add_child(_sol)
	atualizar(0.0)

func madrugada() -> bool:
	return hora >= 22.0 or hora < 5.0

func atualizar(dt: float) -> void:
	hora = fposmod(hora + dt / 60.0, 24.0)
	var alt := sin((hora - 6.0) / 12.0 * PI)  # altura do sol
	noite = 1.0 - smoothstep(-0.16, 0.20, alt)
	_tempo(maxf(dt, 0.0))
	terror = move_toward(terror, 1.0 if madrugada() else 0.0, maxf(dt, 0.0) * 0.25)
	var tarde := clampf(1.0 - absf(alt - 0.05) / 0.32, 0.0, 1.0)
	var alto := Color(0.22, 0.45, 0.72).lerp(Color(0.02, 0.045, 0.07), noite)
	var baixo := Color(0.78, 0.79, 0.76).lerp(Color(0.98, 0.58, 0.30), tarde * (1.0 - noite * 0.6)).lerp(Color(0.05, 0.10, 0.12), noite)
	baixo = baixo.lerp(Color(0.05, 0.07, 0.06), terror)
	_ceu.sky_top_color = alto
	_ceu.sky_horizon_color = baixo
	_ceu.ground_horizon_color = baixo
	_ceu.ground_bottom_color = baixo.darkened(0.08)
	_ceu.sky_cover_modulate = Color(1.0, 0.98, 0.95).lerp(Color(1.0, 0.62, 0.45), tarde) * lerpf(0.75, 0.05, noite) * (1.0 - terror)
	_env.fog_light_color = baixo
	_env.fog_density = lerpf(0.0017 * ar, 0.0055, noite) + terror * 0.011
	_env.ambient_light_color = Color(0.80, 0.83, 0.88).lerp(Color(0.42, 0.60, 0.72), noite)
	_env.ambient_light_energy = lerpf(0.50, 0.60, noite) - terror * 0.10 + clarao * 1.6
	_sol.rotation = Vector3(-clampf(asin(clampf(absf(alt), 0.18, 1.0)), 0.25, 1.35), 0.7 + (hora - 12.0) * 0.12, 0)
	_sol.light_color = Color(1.0, 0.91, 0.76).lerp(Color(1.0, 0.62, 0.35), tarde).lerp(Color(0.55, 0.72, 0.9), noite)
	_sol.light_energy = lerpf(lerpf(0.90, 1.15, tarde), 0.34, noite)
	if chuva > 0.0:
		_fechar_o_tempo()

func _tempo(dt: float) -> void:
	if sorteia and manda:
		_falta -= dt
		if _falta <= 0.0:
			virar(0.0 if quer_chuva > 0.0 else [0.45, 0.7, 1.0].pick_random())
	chuva = move_toward(chuva, quer_chuva, dt / 14.0)  # a nuvem fecha em uns segundos
	var quer := minf(1.0, chuva * 1.6)
	molhado = move_toward(molhado, quer, dt / (12.0 if quer > molhado else 70.0))
	clarao = move_toward(clarao, 0.0, dt * 3.5)
	if chuva > 0.6 and randf() < dt / 16.0:
		relampago()

func virar(quanto: float) -> void:
	## Muda o tempo: 0 abre o céu, 1 é temporal.
	quer_chuva = clampf(quanto, 0.0, 1.0)
	_falta = randf_range(120.0, 240.0) if quer_chuva > 0.0 else randf_range(420.0, 900.0)

func relampago() -> void:
	clarao = 1.0
	trovejou.emit(randf_range(0.4, 2.5))

func _fechar_o_tempo() -> void:
	## Céu cinza, sol fraco e a vista mais curta. De noite muda pouco: já é escuro.
	var cinza := Color(0.46, 0.50, 0.54).lerp(Color(0.05, 0.07, 0.09), noite)
	var k := chuva * 0.85
	for campo in ["sky_top_color", "sky_horizon_color", "ground_horizon_color", "ground_bottom_color"]:
		var c: Color = _ceu.get(campo)
		_ceu.set(campo, c.lerp(cinza.darkened(0.25) if campo == "sky_top_color" else cinza, k).lerp(Color(0.75, 0.82, 0.95), clarao * 0.6))
	_env.fog_light_color = _env.fog_light_color.lerp(cinza, k)
	_env.fog_density += chuva * 0.0035
	_ceu.sky_cover_modulate = _ceu.sky_cover_modulate * (1.0 - chuva * 0.7)
	_sol.light_energy *= 1.0 - chuva * 0.72
	_sol.light_color = _sol.light_color.lerp(Color(0.80, 0.86, 0.95), k * 0.7)

func _nuvens() -> ImageTexture:
	## Nuvem de ruído, que some no alto e no horizonte.
	var f := FastNoiseLite.new()
	f.seed = 7
	f.frequency = 0.011
	f.fractal_octaves = 4
	var larg := 512
	var alto := 256
	var im := Image.create(larg, alto, false, Image.FORMAT_RGBA8)
	for y in alto / 2:
		var sobe := 1.0 - y / (alto / 2.0)  # 1 no alto, 0 no horizonte
		var some := smoothstep(0.04, 0.2, sobe) * (1.0 - smoothstep(0.55, 0.9, sobe))
		if some <= 0.0:
			continue
		for x in larg:
			var a := TAU * x / larg
			# amostra num cilindro, para a emenda não aparecer
			var n := f.get_noise_3d(cos(a) * 95.0, y * 2.6, sin(a) * 95.0)
			var k := smoothstep(0.05, 0.42, n) * some
			im.set_pixel(x, y, Color(k, k, k, k))
	return ImageTexture.create_from_image(im)

func relogio() -> String:
	return "%02d:%02d" % [int(hora), int(fposmod(hora, 1.0) * 60)]
