class_name Ceu
extends Node3D
## Relógio, sol, lua, cor do céu e neblina. Um minuto do jogo passa a cada segundo.
## De dia a cidade é de zoeira. Depois das 22h ela é de terror.

var hora := 17.5
var noite := 0.0   ## 0 = dia, 1 = noite fechada
var terror := 0.0  ## 0 a 1, só na madrugada
var _env := Environment.new()
var _sol := DirectionalLight3D.new()
var _ceu := ProceduralSkyMaterial.new()

func _ready() -> void:
	var w := WorldEnvironment.new()
	var s := Sky.new()
	s.sky_material = _ceu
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
	terror = move_toward(terror, 1.0 if madrugada() else 0.0, maxf(dt, 0.0) * 0.25)
	var tarde := clampf(1.0 - absf(alt - 0.05) / 0.32, 0.0, 1.0)
	var alto := Color(0.24, 0.50, 0.78).lerp(Color(0.02, 0.045, 0.07), noite)
	var baixo := Color(0.68, 0.80, 0.84).lerp(Color(0.98, 0.58, 0.30), tarde * (1.0 - noite * 0.6)).lerp(Color(0.05, 0.10, 0.12), noite)
	baixo = baixo.lerp(Color(0.05, 0.07, 0.06), terror)
	_ceu.sky_top_color = alto
	_ceu.sky_horizon_color = baixo
	_ceu.ground_horizon_color = baixo
	_ceu.ground_bottom_color = baixo.darkened(0.5)
	_env.fog_light_color = baixo
	_env.fog_density = lerpf(0.0022, 0.0055, noite) + terror * 0.011
	_env.ambient_light_color = Color(0.80, 0.86, 0.92).lerp(Color(0.42, 0.60, 0.72), noite)
	_env.ambient_light_energy = lerpf(0.62, 0.60, noite) - terror * 0.10
	_sol.rotation = Vector3(-clampf(asin(clampf(absf(alt), 0.18, 1.0)), 0.25, 1.35), 0.7 + (hora - 12.0) * 0.12, 0)
	_sol.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.62, 0.35), tarde).lerp(Color(0.55, 0.72, 0.9), noite)
	_sol.light_energy = lerpf(1.15, 0.34, noite)

func relogio() -> String:
	return "%02d:%02d" % [int(hora), int(fposmod(hora, 1.0) * 60)]
