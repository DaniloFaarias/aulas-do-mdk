class_name SonsFeitos
extends RefCounted
## Sons feitos por código que entraram na rodada "sons melhores": buzinas, passos por chão, soco, porta de
## carro, a lataria da batida, o ronco do motor e o ambiente da cidade. Tudo sai daqui como amostras
## (PackedFloat32Array, de -1 a 1, a Sons.HZ); scripts/nucleo/sons.gd transforma em som e toca.
## Cada som é medido sem ouvir em testes/partes/sons.gd, que também grava amostras .wav.

const NOMES := ["buzina", "buzina_moto", "buzina_grave", "passo", "passo_grama", "passo_areia", "soco", "soco_forte",
	"zunido", "lataria", "porta_abre", "porta_fecha", "cidade", "vento", "grilos", "motor_ronco", "chuva", "fadinha"]
const LACOS := ["cidade", "vento", "grilos", "motor_ronco", "chuva"]  ## tocam em laço
## As buzinas têm duas formas: o laço (laco_buzina), que o carro toca enquanto se segura, e um toque
## "bi-biii" pronto (amostras), para quem chama Sons.tocar("buzina"), como o poder do Fusca.
const BUZINA_RMS := 0.25   ## toda buzina sai com esta força média; o volume no jogo é por Sons.ganho_buzina

static func tons_buzina(nome: String) -> Array:
	## As duas notas de cada buzina, em Hz inteiros: num laço de 1 s todas fecham a volta, sem estalo.
	## Buzina de disco de carro: ~415 e ~520 Hz, uma terça maior. Moto: mais fina, terça menor mais alta.
	## Ônibus e caminhão: corneta de ar, grave.
	match nome:
		"buzina_moto": return [590.0, 700.0]
		"buzina_grave": return [220.0, 277.0]
	return [415.0, 520.0]

static func duracao(nome: String) -> float:
	return {"buzina": 1.0, "buzina_moto": 1.0, "buzina_grave": 1.0, "passo": 0.2, "passo_grama": 0.26, "passo_areia": 0.24,
		"soco": 0.28, "soco_forte": 0.42, "zunido": 0.24, "lataria": 1.0, "porta_abre": 0.3, "porta_fecha": 0.42,
		"cidade": 8.0, "vento": 6.0, "grilos": 4.0, "motor_ronco": 1.0, "chuva": 6.0, "fadinha": 0.95}[nome]

static func amostras(nome: String, semente := 0) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome) + semente
	if nome.begins_with("buzina"):
		return toque_buzina(laco_buzina(nome))
	match nome:
		"passo", "passo_grama", "passo_areia": return _passo(nome, rng)
		"soco", "soco_forte": return _soco(nome == "soco_forte", rng)
		"zunido": return _zunido(rng)
		"lataria": return _lataria(rng)
		"porta_abre", "porta_fecha": return _porta(nome == "porta_fecha", rng)
		"cidade", "vento": return _fundo(nome == "vento", rng)
		"grilos": return _grilos(rng)
		"motor_ronco": return _ronco(rng)
		"chuva": return _chuva(rng)
		"fadinha": return _fadinha()
	return PackedFloat32Array()

# ---------- ajudas ----------

static func _a(fc: float) -> float:
	## Coeficiente de um filtro de um polo (passa-baixa) com corte em fc Hz.
	return 1.0 - exp(-TAU * fc / Sons.HZ)

static func _vazio(dur: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(Sons.HZ * dur))
	return s

static func _fechar_laco(s: PackedFloat32Array, m: int) -> PackedFloat32Array:
	## O som foi feito com m amostras a mais; o rabo é misturado no começo, e o laço fecha sem degrau.
	var n := s.size() - m
	var r := s.slice(0, n)
	for i in m:
		var k := float(i) / m
		r[i] = s[i] * k + s[n + i] * (1.0 - k)
	return r

static func _normalizar(s: PackedFloat32Array, pico: float) -> PackedFloat32Array:
	var p := 0.0
	for v in s:
		p = maxf(p, absf(v))
	if p > 0.0:
		for i in s.size():
			s[i] *= pico / p
	return s

static func rms(s: PackedFloat32Array) -> float:
	var q := 0.0
	for v in s:
		q += v * v
	return sqrt(q / maxf(1.0, s.size()))

# ---------- buzina ----------

static func toque_buzina(laco: PackedFloat32Array) -> PackedFloat32Array:
	## "Bi-biii": dois toques com o ataque e a soltura que o jogo usa, tirados do laço.
	var s := _vazio(0.62)
	for i in s.size():
		var t := float(i) / Sons.HZ
		var g := 0.0
		if t < 0.14 + Sons.BUZINA_SOLTA:
			g = minf(1.0, t / Sons.BUZINA_ATAQUE) if t < 0.14 else 1.0 - (t - 0.14) / Sons.BUZINA_SOLTA
		elif t > 0.24:
			var u := t - 0.24
			g = minf(1.0, u / Sons.BUZINA_ATAQUE) if u < 0.3 else maxf(0.0, 1.0 - (u - 0.3) / Sons.BUZINA_SOLTA)
		s[i] = laco[i % laco.size()] * g * 0.5  # metade: quem chama tocar() costuma usar força 0,45
	return s

static func laco_buzina(nome: String) -> PackedFloat32Array:
	## Duas notas de corneta ao mesmo tempo. Cada nota é uma tabela de um ciclo com harmônicos que caem
	## como 1/n^queda e sobem um pouco perto da ressonância da corneta; a soma passa por uma saturação
	## leve (o diafragma batendo), que junta as duas notas como numa buzina de verdade.
	var tons := tons_buzina(nome)
	var quantos: int = {"buzina_moto": 8, "buzina_grave": 26}.get(nome, 15)
	var queda: float = {"buzina_moto": 1.45, "buzina_grave": 0.95}.get(nome, 1.15)
	var corneta: float = {"buzina_moto": 3000.0, "buzina_grave": 1300.0}.get(nome, 2400.0)
	var sat: float = {"buzina_moto": 1.3, "buzina_grave": 2.0}.get(nome, 1.7)
	var tam := 2048
	var tabelas := []
	for f: float in tons:
		var t := PackedFloat32Array()
		t.resize(tam)
		for h in range(1, quantos + 1):
			if f * h > Sons.HZ * 0.45:
				break
			var a := pow(float(h), -queda) * (1.0 + 1.2 * exp(-pow((f * h - corneta) / 700.0, 2.0)))
			var fase := 0.37 * h * h  # fases espalhadas: a onda não fica com quina de quadrada
			for j in tam:
				t[j] += a * sin(TAU * h * j / tam + fase)
		tabelas.append(t)
	var s := _vazio(1.0)
	var fases := [0.0, 0.0]
	for i in s.size():
		var v := 0.0
		for k in tons.size():
			var x: float = fases[k] * tam
			var j := int(x)
			var t: PackedFloat32Array = tabelas[k]
			v += (lerpf(t[j % tam], t[(j + 1) % tam], x - j)) * (1.0 if k == 0 else 0.85)
			fases[k] = fmod(fases[k] + tons[k] / Sons.HZ, 1.0)
		v *= 0.35
		v *= 1.0 + 0.03 * sin(TAU * 7.0 * i / Sons.HZ)  # um tremido leve, de 7 Hz (inteiro: fecha o laço)
		s[i] = tanh(sat * v)
	var r := rms(s)
	for i in s.size():
		s[i] *= BUZINA_RMS / r
	return s

# ---------- passos ----------

static func _passo(nome: String, rng: RandomNumberGenerator) -> PackedFloat32Array:
	## Calcanhar e ponta. No duro: um baque curto e o estalo da sola. Na grama: folha amassando, sem
	## baque. Na areia: um "chuf" abafado.
	var s := _vazio(duracao(nome))
	var lp := 0.0
	var lp2 := 0.0
	var ponta := 0.055 if nome == "passo" else 0.075
	var corte: float = {"passo": 2600.0, "passo_grama": 3800.0, "passo_areia": 900.0}[nome]
	var a := _a(corte)
	for i in s.size():
		var t := float(i) / Sons.HZ
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * a
		lp2 += (lp - lp2) * a
		var env := exp(-t * 60.0) * minf(1.0, t * 900.0) + 0.6 * exp(-(t - ponta) * 75.0) * float(t > ponta)
		var v := 0.0
		match nome:
			"passo":  # sola no cimento: estalo brilhante e um baque grave curto
				v = (lp - lp2) * 2.2 * env + lp2 * 1.4 * env + 0.35 * sin(TAU * 95.0 * t) * exp(-t * 45.0)
			"passo_grama":  # folhinhas: estalinhos soltos dentro de um chiado suave
				var grao := float(rng.randf() < 0.08) * rng.randf_range(-1.0, 1.0)
				var env2 := sin(PI * minf(1.0, t / 0.2)) * (1.0 - t / duracao(nome))
				v = (lp - lp2) * 0.9 * env2 + grao * 0.5 * env2 + lp2 * 0.5 * env
			"passo_areia":  # chuf abafado, mais longo
				var env3 := pow(sin(PI * minf(1.0, t / 0.17)), 1.5) * (1.0 - t / duracao(nome))
				v = lp2 * 2.6 * env3 + lp * 0.4 * env
		s[i] = v
	return _normalizar(s, 0.8)

# ---------- briga ----------

static func _soco(forte: bool, rng: RandomNumberGenerator) -> PackedFloat32Array:
	## Soco que pega: um tapa seco (ruído agudo de poucos milésimos), o baque no corpo (grave que cai de
	## tom) e um "toc" no meio. O forte é mais grave, mais longo e com um estalo a mais.
	var s := _vazio(0.42 if forte else 0.28)
	var lp := 0.0
	var fase := 0.0
	for i in s.size():
		var t := float(i) / Sons.HZ
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * _a(1800.0)
		var tapa := (r - lp) * exp(-t * (210.0 if forte else 180.0)) * (1.1 if forte else 1.3)
		var f := (55.0 if forte else 75.0) + (70.0 if forte else 60.0) * exp(-t * 25.0)
		fase += TAU * f / Sons.HZ
		var baque := sin(fase) * exp(-t * (14.0 if forte else 22.0)) * minf(1.0, t * 600.0)
		var toc := 0.45 * sin(TAU * 240.0 * t) * exp(-t * 45.0)
		var estalo := 0.0
		if forte:
			estalo = lp * 0.9 * exp(-absf(t - 0.018) * 160.0)
		s[i] = tapa + baque * 0.95 + toc + estalo + lp * 0.5 * exp(-t * 30.0)
	return _normalizar(s, 0.85)

static func _zunido(rng: RandomNumberGenerator) -> PackedFloat32Array:
	## O braço cortando o ar: ruído numa faixa que sobe e desce, crescendo e sumindo.
	var s := _vazio(duracao("zunido"))
	var b1 := 0.0
	var b2 := 0.0
	for i in s.size():
		var k := float(i) / s.size()
		var fc := 350.0 + 1300.0 * sin(PI * minf(1.0, k * 1.2))
		var a := _a(fc)
		var r := rng.randf_range(-1.0, 1.0)
		b1 += (r - b1) * a
		b2 += (b1 - b2) * a
		s[i] = (b1 - b2) * pow(sin(PI * k), 2.0)
	return _normalizar(s, 0.6)

# ---------- carro ----------

static func _lataria(rng: RandomNumberGenerator) -> PackedFloat32Array:
	## Camada de cima da batida (o batida.ogg é quase todo grave): o estalo da chapa, a lata vibrando em
	## notas que não combinam entre si, caquinhos de vidro e coisa solta chacoalhando.
	var s := _vazio(duracao("lataria"))
	var parciais := [[233.0, 7.0, 0.5], [389.0, 9.0, 0.45], [612.0, 8.0, 0.4], [947.0, 11.0, 0.35], [1433.0, 13.0, 0.3], [2171.0, 16.0, 0.22], [3190.0, 20.0, 0.15]]
	var vidro := []
	for j in 14:
		vidro.append([rng.randf_range(0.04, 0.6), rng.randf_range(2800.0, 5200.0), rng.randf_range(0.15, 0.4)])
	var lp := 0.0
	var chacoalha := 0.0
	for i in s.size():
		var t := float(i) / Sons.HZ
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * _a(2500.0)
		var v := r * 1.1 * exp(-t * 35.0) + lp * 0.8 * exp(-t * 12.0)
		for p in parciais:
			v += p[2] * sin(TAU * p[0] * t * (1.0 + 0.004 * sin(TAU * 9.0 * t))) * exp(-t * p[1]) * minf(1.0, t * 400.0)
		for g in vidro:
			if t > g[0] and t < g[0] + 0.06:
				v += g[2] * sin(TAU * g[1] * (t - g[0])) * exp(-(t - g[0]) * 80.0)
		if i % 400 == 0:
			chacoalha = rng.randf() * float(t > 0.05 and t < 0.7)
		v += (r - lp) * 0.25 * chacoalha * (1.0 - t)
		s[i] = v * minf(1.0, (duracao("lataria") - t) * 8.0)
	return _normalizar(s, 0.85)

static func _porta(fecha: bool, rng: RandomNumberGenerator) -> PackedFloat32Array:
	## Abrir: o clique da maçaneta, o trinco soltando e a borracha descolando. Fechar: o baque grosso da
	## porta (grave curto), o trinco pegando logo depois e a lataria tremendo um tiquinho.
	var s := _vazio(duracao("porta_fecha" if fecha else "porta_abre"))
	var lp := 0.0
	var lp2 := 0.0
	for i in s.size():
		var t := float(i) / Sons.HZ
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * _a(1200.0)
		lp2 += (lp - lp2) * _a(300.0)
		var agudo := r - lp
		var v := 0.0
		if fecha:
			v = 0.9 * sin(TAU * (68.0 + 30.0 * exp(-t * 30.0)) * t) * exp(-t * 18.0) * minf(1.0, t * 800.0)
			v += 0.4 * sin(TAU * 170.0 * t) * exp(-t * 30.0) + lp2 * 2.5 * exp(-t * 25.0)
			v += agudo * 0.9 * exp(-absf(t - 0.012) * 400.0) + agudo * 0.6 * exp(-absf(t - 0.03) * 500.0)
			v += 0.12 * sin(TAU * 523.0 * t) * exp(-t * 14.0)
		else:
			v = agudo * 0.9 * exp(-t * 350.0) + agudo * 0.8 * exp(-absf(t - 0.05) * 420.0)
			v += 0.25 * sin(TAU * 1400.0 * t) * exp(-absf(t - 0.05) * 200.0)
			v += lp * 0.6 * exp(-absf(t - 0.12) * 30.0) * float(t > 0.08)  # a borracha: "fup"
		s[i] = v
	return _normalizar(s, 0.8)

static func _ronco(rng: RandomNumberGenerator) -> PackedFloat32Array:
	## Camada que vai debaixo do motor.ogg: 28 explosões por segundo (o mesmo passo do motor gravado, que
	## tem a base em 28 Hz), cada uma um sopro grave de escapamento, um pouco diferente da outra.
	## Dá corpo na faixa de 80 a 300 Hz, que o alto-falante pequeno toca, e o motor soa menos zumbido.
	var m := 1200
	var s := _vazio(1.0)
	s.resize(s.size() + m)
	var fortes := []
	for j in 29:
		fortes.append(rng.randf_range(0.7, 1.0))
	var lp := 0.0
	var lp2 := 0.0
	for i in s.size():
		var t := float(i) / Sons.HZ
		var ciclo := t * 28.0 + 0.5  # meio ciclo adiantado: a emenda do laço cai no meio de um sopro
		var dentro := fposmod(ciclo, 1.0) / 28.0
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * _a(320.0)
		lp2 += (lp - lp2) * _a(320.0)
		var f: float = fortes[int(ciclo) % 28]
		s[i] = f * (lp2 * 5.0 + 0.5 * sin(TAU * 56.0 * t) + 0.25 * sin(TAU * 112.0 * t)) * exp(-dentro * 90.0) * minf(1.0, dentro * 500.0)
	return _normalizar(_fechar_laco(s, m), 0.8)

# ---------- ambiente ----------

static func _fundo(vento: bool, rng: RandomNumberGenerator) -> PackedFloat32Array:
	## O rumor grave da cidade longe, ou o vento do terror. Liso de propósito: com o volume subindo e
	## descendo, como era, parecia onda do mar tocando em todo lugar.
	var m := 4000
	var s := _vazio(6.0 if vento else 8.0)
	s.resize(s.size() + m)
	var corte := 320.0 if vento else 130.0
	var lp := 0.0
	var lp2 := 0.0
	var grave := 0.0
	for i in s.size():
		lp += (rng.randf_range(-1.0, 1.0) - lp) * _a(corte)
		lp2 += (lp - lp2) * _a(corte)
		grave += (lp2 - grave) * _a(45.0)   # sem o que fica abaixo disto, que só faz o volume balançar
		s[i] = lp2 - grave
	return _normalizar(_fechar_laco(s, m), 0.7)

static func _fadinha() -> PackedFloat32Array:
	## Sininhos que sobem correndo e terminam num tremido de cristal. Notas e desenho nossos.
	var s := _vazio(0.95)
	var notas := [[1318.5, 0.0], [1661.2, 0.07], [1975.5, 0.13], [2489.0, 0.19], [2217.5, 0.30], [3322.4, 0.37]]  # Hz, quando entra
	for q in notas:
		for i in range(int(q[1] * Sons.HZ), s.size()):
			var t: float = float(i) / Sons.HZ - q[1]
			var treme := 1.0 + 0.35 * sin(TAU * 17.0 * t) * smoothstep(0.05, 0.3, t)
			var bate := minf(t / 0.004, 1.0) * exp(-t * 7.5)
			s[i] += bate * treme * (sin(TAU * q[0] * t) + 0.32 * sin(TAU * q[0] * 2.76 * t) * exp(-t * 16.0))
	for i in int(0.06 * Sons.HZ):  # termina no zero, sem estalo
		s[s.size() - 1 - i] *= i / (0.06 * Sons.HZ)
	return _normalizar(s, 0.55)

static func _chuva(rng: RandomNumberGenerator) -> PackedFloat32Array:
	## O chiado macio da água e, por cima, as gotas que se ouvem uma a uma.
	var m := 4000
	var s := _vazio(6.0)
	s.resize(s.size() + m)
	var lp := 0.0
	var grave := 0.0
	var gota := 0.0
	var alta := 0.0
	for i in s.size():
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * _a(3200.0)
		grave += (lp - grave) * _a(350.0)
		if rng.randf() < 260.0 / Sons.HZ:
			gota = rng.randf_range(0.3, 1.0)
		gota *= 1.0 - _a(140.0)
		alta += (r * gota - alta) * _a(5000.0)
		s[i] = (lp - grave) * 0.55 + alta * 0.5
	return _normalizar(_fechar_laco(s, m), 0.6)

static func _grilos(rng: RandomNumberGenerator) -> PackedFloat32Array:
	## Noite: dois grilos, cada um no seu compasso, e um chiado baixo de fundo.
	var s := _vazio(4.0)
	var grilos := [[4400.0, 5.0, 0.0], [4950.0, 4.0, 0.37]]  # tom, cricrilos por laço... e atraso
	for i in s.size():
		var t := float(i) / Sons.HZ
		var k := t / 4.0
		var v := 0.0
		for g in grilos:
			var fase: float = fposmod(k * g[1] * 2.0 + g[2], 1.0) * 4.0 / (g[1] * 2.0)  # segundos dentro do cricrilo
			if fase < 0.12:
				var pulso: float = pow(maxf(0.0, sin(PI * fposmod(fase * 40.0, 1.0))), 2.0)
				v += 0.5 * sin(TAU * g[0] * t) * pulso * sin(PI * fase / 0.12)
		s[i] = v + rng.randf_range(-1.0, 1.0) * 0.02
	return _normalizar(s, 0.6)
