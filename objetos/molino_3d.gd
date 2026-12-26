class_name Molino3D
extends Area3D

## MOLINO DE AGUA (15/10, Juego; referencia de Pablo: la rueda de TotK que gira con el agua y «al impactar en el molino este gira
## habilitando un mecanismo»). Una rueda de palas sobre una casilla de agua (canal, cauce o río). Giro REALISTA (23/11, Pablo: «revisa el
## movimiento del molino para que sea realista en el giro»); antes era todo o nada (VEL_MAX si la corriente pasaba del umbral, si no 0):
##   · VELOCIDAD PROPORCIONAL A LA CORRIENTE: la rueda busca ω_obj = (componente de la corriente en el plano de la rueda) / RADIO × EFICIENCIA,
##     con tope VEL_MAX y 0 por debajo de ROZ_ESTATICO u/s (el rozamiento de los cojinetes). Con medio caudal se arrastra; con todo gira con brío.
##   · SENTIDO: las palas de abajo (las que están dentro del agua) van CON el agua. Deducción con `rotate_object_local(RIGHT, ω)` (NO `rotate_x`, que gira alrededor del X del padre y con la rueda girada 90° en Y la hacía girar de lado: error de la versión anterior) (rotación a derechas
##     alrededor del eje X local; la velocidad de un punto es ω · (eje × r)): el punto de abajo es r = (0,−R,0). Con `vertical=si` el eje X local es el
##     X del mundo (1,0,0) y (1,0,0)×(0,−R,0) = (0,0,−R): ω > 0 lleva las palas de abajo hacia −Z. Con `vertical=no` la rueda va girada 90° en Y y su X local
##     es (0,0,−1): (0,0,−1)×(0,−R,0) = (−R,0,0): ω > 0 las lleva hacia −X. Por eso ω_obj = corriente · dir_abajo() (−Z o −X) / R × EFICIENCIA; el signo sale solo
##     de la corriente, y escenario_molino_giro lo comprueba con la transformada real de la rueda, no con esta cuenta.
##   · INERCIA: dω/dt = (ω_obj − ω)/TAU; TAU_AGUA con agua, TAU_SECO sin ella (y además un rozamiento constante que la acaba parando). Sin saltos.
##   · LA RUEDA SE MOJA: el eje se coloca para que la PUNTA de las palas quede PUNTA_SOBRE_FONDO sobre el fondo de su casilla (cauce hondo, canal de ruinas,
##     río `~`; el suelo si es una casilla seca). Los postes van de la orilla (el suelo a los lados) al eje. Si el foso es más hondo que la rueda no se escala:
##     el eje queda por debajo de la orilla y la rueda asoma por encima de ella lo que le sobre.
## `girando(si)` es el DISPARADOR del mecanismo: activo cuando |ω del agua| pasa de la velocidad que daría la corriente `umbral` (ω_umbral = umbral/RADIO × EFICIENCIA)
## y se suelta por debajo del 80 % de ella (histéresis: no parpadea). Así `umbral` sigue significando lo que significaba para los mapas que ya lo usan.
## HECHIZO DE AGUA (clave `hechizo=si|no`, si): el chorro la empuja `T_IMPULSO` s en el sentido de su dirección proyectada en el plano de la rueda (así se activa sin
## arroyo, de un golpe, y luego se frena con la misma inercia). Con `hechizo=no` el golpe es solo un empujón visible y corto (EMPUJON, se frena solo) que NUNCA cuenta para
## `girando`: el mecanismo lo mueve únicamente el agua del cauce.
## `velocidad` es la velocidad angular actual (rad/s, con signo), por si el mecanismo quiere ir a su ritmo.
## Se dibuja solo (eje + rueda de palas que gira de verdad): el modelo bueno lo pondrá el Pipeline encima con `visual`.

signal girando(si: bool)
signal impulso_pala

const T_IMPULSO: float = 6.0            ## s que gira tras un hechizo de agua (con `hechizo=si`)
const VEL_MAX: float = 3.0              ## rad/s: tope de la rueda y velocidad a la que la lleva un hechizo de agua
const EFICIENCIA: float = 0.8           ## la rueda no coge toda la velocidad del agua (las palas resbalan, el agua sale)
const ROZ_ESTATICO: float = 0.05        ## u/s de corriente (en el plano de la rueda) por debajo de los cuales no se mueve
const TAU_AGUA: float = 1.2             ## s: constante de tiempo de la rueda con agua que la mueve
const TAU_SECO: float = 2.5             ## s: sin agua frena más despacio (solo el rozamiento del eje)
const ROZ_EJE: float = 0.06             ## rad/s² de rozamiento constante al frenar: con la exponencial sola no llegaría a pararse
const EMPUJON: float = 2.0              ## rad/s que da un golpe de agua cuando `hechizo=no`
const TAU_EMPUJON: float = 1.0          ## s que tarda en apagarse ese empujón
const HISTERESIS: float = 0.8           ## `girando` se suelta por debajo de este tanto de ω_umbral
const PUNTA_SOBRE_FONDO: float = 0.1    ## u: la punta de las palas queda así sobre el fondo de su casilla
const RADIO: float = 0.75
const PALAS: int = 8
## 8/12 (Pablo: «revisa y usa el molino de agua que hay»): la rueda de los molinos de agua (no la del vapor) es la pieza del pack Provencal; si el archivo no está
## (el pack puede faltar en otra máquina) se vuelve a las primitivas de siempre (eje y palas de caja).
const RUEDA_MODELO: String = "res://arte/piezas/prov_watermill_wheel.tscn"

var celda: Vector2i = Vector2i.ZERO
var umbral: float = 0.3                 ## u/s de corriente a partir de la cual gira
## RF04 (15/12, plan de reactividad): con `partes=si` el agua solo empuja si da en las PALAS; en el EJE (los muñones que asoman a los lados) salpica y no empuja.
## Sin pedirlo, todo el molino es un solo receptor, como siempre. Cajas en el marco de la rueda SIN girar (X = el eje), ver objetos/partes_reactivo.gd.
const PARTES: Array = [
	{"id": "eje", "cajas": [[Vector3(0.62, 0.0, 0.0), Vector3(0.3, 0.3, 0.3)], [Vector3(-0.62, 0.0, 0.0), Vector3(0.3, 0.3, 0.3)]]},
	{"id": "palas", "cajas": [[Vector3(0.0, 0.0, 0.0), Vector3(0.32, 0.95, 0.95)]]},
]
var partes: bool = false
var ultima_parte: String = ""           ## la parte del último impacto de agua ("" = sin partes o fuera de todas)
var golpes_eje: int = 0                 ## impactos de agua que dieron en el eje y no empujaron (las pruebas)
var impactos_descartados: int = 0       ## avisos repetidos del mismo impacto
var vertical: bool = true               ## el eje cruza la casilla de este a oeste (la rueda mira al norte-sur: agua que corre N-S)
var hechizo: bool = true                ## ¿lo mueve el chorro de un hechizo de agua como una corriente (T_IMPULSO s)? No: solo un empujón que no cuenta para `girando`
var velocidad: float = 0.0              ## ω total (rad/s, con signo)
var activo: bool = false
var fondo: float = 0.0                  ## y (mundo) del fondo de la casilla bajo la rueda, calculado al preparar
var _cy: float = RADIO * 1.1            ## y local del eje sobre el suelo de la casilla (se recalcula en preparar)
var _t_impulso: float = 0.0
var _signo_impulso: float = 1.0
var _w_agua: float = 0.0                ## la parte de ω que viene del agua (corriente y chorro sostenido): la que cuenta para `girando`
var _w_golpe: float = 0.0               ## el empujón de un golpe con `hechizo=no`: no cuenta
var _rueda: Node3D = null
## 8/12 (láminas de fuego del bosque de Pablo, puzles 9 y 10). Dos maneras nuevas de mover (o no) la rueda; las pone quien monta la pieza ANTES de añadirla:
##   · ATASCO DE RESINA (`atasco=si`, «el eje de resina»): un pegote de resina ámbar en el eje la tiene clavada aunque el agua corra. Un golpe de FUEGO lo funde
##     (T_FUNDIR s, gotea) y desde entonces gira como un molino normal. Mientras está atascada la corriente no cuenta para `girando`.
##   · VAPOR (`vapor=si`, «el molinillo de vapor»): un cuenco de agua de piedra en la casilla de al lado (CUENCO_LADO), unido a la rueda por un caño. FUEGO al
##     cuenco (o a la rueda): hierve T_VAPOR s, sale vapor por el caño y la rueda gira a VEL_MAX mientras hierve. No necesita agua en el cauce.
## 8/12 (integración en el juego): T_FUNDIR era 1,2 s y no daba tiempo a ver cómo escurría; ahora ~3 s (AJUSTABLE por Pablo) y escalonado (`curva_fundido`):
## primero se ablanda y brilla, luego cuelga y gotea más deprisa y al final se suelta. La rueda queda libre al acabar el tiempo.
const T_FUNDIR: float = 3.0
const FUNDIR_ABLANDA: float = 0.3       ## fracción de T_FUNDIR que se ablanda (casi no se mueve, solo brilla)
const FUNDIR_ESCURRE: float = 0.85      ## hasta aquí cuelga y gotea más deprisa; el resto, se suelta del todo
const BRILLO_RESINA: float = 0.4        ## × la luz interior del shader en el juego (el laboratorio la ve a 1): con el bloom parecía un caramelo con luz propia
const TOSTADO_RESINA: float = 0.6       ## 0..1: tira los ámbares a un naranja más tostado, sin amarillo ni salmón
const T_VAPOR: float = 8.0
const COLOR_RESINA: Color = Color(0.85, 0.45, 0.1)
var atasco: bool = false
var vapor: bool = false
var hierve_s: float = 0.0               ## s de hervor que le quedan al cuenco (`vapor`)
var _fundir_s: float = -1.0             ## > 0 mientras la resina se funde
var _resina: Array = []                 ## pegotes de resina (ResinaColgante)
var _cuenco: Node3D = null
var _humo: CPUParticles3D = null
var _brasas: OmniLight3D = null


## 8/12 (playtest de Pablo del 10: «no se entiende qué hay que accionar ni cómo eso abriría la reja»): `cuenco=n|e|s|o` pone el cuenco en ese lado (si no, el de
## siempre). Con la rueda de cara a la cámara (`vertical=no`) el cuenco va al este o al oeste, a la vista.
var cuenco_dir: Vector2i = Vector2i.ZERO
var _engranaje: Node3D = null
var _cadena: Node3D = null
var _llamas: CPUParticles3D = null
const COLOR_LATON: Color = Color(0.78, 0.58, 0.26)
const COLOR_HIERRO: Color = Color(0.22, 0.22, 0.24)


## Casilla (relativa) del cuenco del molino de vapor: `cuenco_dir` si se dio; si no, al oeste con el eje N-S (vertical), al norte con el eje E-O.
func cuenco_lado() -> Vector2i:
	if cuenco_dir != Vector2i.ZERO:
		return cuenco_dir
	return Vector2i(-1, 0) if vertical else Vector2i(0, -1)


func preparar(p_celda: Vector2i, p_umbral: float = 0.3, p_vertical: bool = true) -> void:
	celda = p_celda
	umbral = p_umbral
	vertical = p_vertical
	position = Terreno3D.centro_de(celda, Terreno3D.alto_suelo)
	fondo = _fondo_de(celda)
	# El eje sobre el fondo: la punta (RADIO bajo el eje) a PUNTA_SOBRE_FONDO sobre él. En suelo seco da casi el RADIO×1,1 de siempre.
	_cy = fondo + PUNTA_SOBRE_FONDO + RADIO - Terreno3D.alto_suelo


## y del fondo de la casilla bajo la rueda: el cajón del canal de ruinas, el lecho del río `~` o del cauce hondo (foso), y el suelo en una casilla seca.
static func _fondo_de(c: Vector2i) -> float:
	if not Terreno3D.hay_mundo():
		return Terreno3D.alto_suelo
	if Terreno3D.es_canal_ruinas(c):
		return Terreno3D.fondo_canal_en(c)
	if Terreno3D.letra_de(c) == "~":
		return Terreno3D.alto_agua - Terreno3D.LECHO_AGUA
	if Terreno3D.es_hueco_cauce(c):
		return Terreno3D.fondo_cauce()
	return Terreno3D.alto_suelo


## Hacia dónde (X, Z del mundo) van las palas de abajo con ω > 0: ver la deducción de la cabecera.
func dir_abajo() -> Vector2:
	return Vector2(0.0, -1.0) if vertical else Vector2(-1.0, 0.0)


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(RADIO * 2.2, RADIO * 2.4, RADIO * 2.2)
	forma.shape = caja
	forma.position = Vector3(0.0, _cy, 0.0)
	add_child(forma)
	_dibujar()
	_montar_embrague()
	if atasco:
		_montar_resina()
	if vapor:
		_montar_cuenco()
		var forma_c := CollisionShape3D.new()
		var caja_c := BoxShape3D.new()
		caja_c.size = Vector3(1.2, 1.2, 1.2)
		forma_c.shape = caja_c
		var lado: Vector2i = cuenco_lado()
		forma_c.position = Vector3(lado.x * Terreno3D.casilla, 0.6, lado.y * Terreno3D.casilla)
		add_child(forma_c)
	set_physics_process(true)


## Dos pegotes de resina ámbar, uno a cada lado de la rueda, sobre el eje.
func _montar_resina() -> void:
	# 8/12 (Pablo, 2.ª pasada): una sola masa viscosa por lado (unión redondeada al eje, cuello y gota que se forma, cae y vuelve a formarse; ver
	# `ResinaColgante`). Al fundirse (`poner_fundido`) escurre y deja un charco. Los dos lados van desfasados.
	var i: int = 0
	for lado in [-1.0, 1.0]:
		var colg := ResinaColgante.new()
		# 3.ª pasada: cada pegote lleva su semilla (cuello curvado, gota descentrada, charco irregular propios; los dos lados no son iguales)
		colg.montar(maxf(_cy - 0.12, 0.2), 0.12, 0.5 * float(i), true, true, 1.0, 1 + i + absi(celda.x * 31 + celda.y * 17) % 997)
		var off: float = lado * Terreno3D.casilla * 0.3
		colg.position = Vector3(off, _cy, 0.0) if vertical else Vector3(0.0, _cy, off)
		add_child(colg)
		# 8/12: la luz y el tono del juego; el charco seco no pasa de la casilla (el pegote está a ±0,3 casillas del centro y la pared a 0,5);
		# y si bajo el pegote hay agua, no hay charco: la gota entra en el agua (anillo, onda e hilos).
		colg.configurar_aspecto(BRILLO_RESINA, TOSTADO_RESINA)
		colg.final_gota = true
		colg.radio_charco_max = maxf(Terreno3D.casilla * 0.5 - absf(off) - 0.08, 0.1)
		colg.sonda_agua = _sonda_agua.bind(colg)
		colg.sonda_flujo = _sonda_flujo.bind(colg)
		_resina.append(colg)
		i += 1


## y LOCAL (del pegote) de la superficie del agua bajo él, o NAN si no hay agua (bajo la simulación, con al menos un par de centímetros).
func _sonda_agua(colg: Node3D) -> float:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or not is_instance_valid(colg) or not colg.is_inside_tree():
		return NAN
	var p: Vector3 = colg.global_position
	if sim.profundidad_en(p) < 0.03:
		return NAN
	return sim.superficie_en(p) - p.y


## Dirección (mundo, horizontal) de la corriente bajo el pegote.
func _sonda_flujo(colg: Node3D) -> Vector3:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or not is_instance_valid(colg) or not colg.is_inside_tree():
		return Vector3.ZERO
	var v: Vector2 = sim.corriente_en(colg.global_position)
	return Vector3(v.x, 0.0, v.y)


## Fundido escalonado: progreso de tiempo u (0..1) -> fundido visual k (0..1): ablanda y brilla (0..0,3), cuelga y gotea más deprisa (hasta 0,8), se suelta.
static func curva_fundido(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	if u < FUNDIR_ABLANDA:
		return 0.3 * smoothstep(0.0, 1.0, u / FUNDIR_ABLANDA)
	if u < FUNDIR_ESCURRE:
		var v: float = (u - FUNDIR_ABLANDA) / (FUNDIR_ESCURRE - FUNDIR_ABLANDA)
		return lerpf(0.3, 0.8, v * v * (3.0 - 2.0 * v))
	return lerpf(0.8, 1.0, (u - FUNDIR_ESCURRE) / (1.0 - FUNDIR_ESCURRE))


## El cuenco de piedra con agua en la casilla de al lado y el caño (cobre) que lleva su vapor a la rueda.
## 8/12 (playtest de Pablo: «no hay un objetivo claro para el fuego», «el disco parece una pieza provisional y tapa la zona»): el cuenco es más pequeño y
## va sobre un HOGAR de piedras con LEÑA debajo (lo que se enciende, en el color de la madera seca, distinto de postes y rueda); al calentarlo la leña
## arde de verdad. El caño sube del cuenco y entra por el centro de la rueda, sin cruzarse con nada.
func _montar_cuenco() -> void:
	var lado: Vector2i = cuenco_lado()
	var p: Vector3 = Vector3(lado.x * Terreno3D.casilla, 0.0, lado.y * Terreno3D.casilla)
	_cuenco = Node3D.new()
	_cuenco.position = p
	add_child(_cuenco)
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.55, 0.52, 0.47)
	piedra.roughness = 0.95
	# hogar: un anillo de piedras
	for k in range(9):
		var a: float = TAU * float(k) / 9.0
		var pi_ := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.17
		sp.height = 0.24
		pi_.mesh = sp
		pi_.material_override = piedra
		pi_.position = Vector3(cos(a) * 0.55, 0.1, sin(a) * 0.55)
		_cuenco.add_child(pi_)
	# leña cruzada dentro del hogar
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.42, 0.27, 0.15)
	madera.roughness = 0.9
	var corte := StandardMaterial3D.new()
	corte.albedo_color = Color(0.82, 0.66, 0.44)
	for k in range(4):
		var tronco := MeshInstance3D.new()
		var cl := CylinderMesh.new()
		cl.top_radius = 0.075
		cl.bottom_radius = 0.085
		cl.height = 0.85
		tronco.mesh = cl
		tronco.material_override = madera
		tronco.rotation = Vector3(0.0, PI * 0.25 * k, PI * 0.5)
		tronco.position = Vector3(0.0, 0.09 + 0.07 * (k % 2), 0.0)
		_cuenco.add_child(tronco)
	# dos patas de piedra a los lados del fuego y el cuenco encima
	for s in [-1.0, 1.0]:
		var pata := MeshInstance3D.new()
		var bp := BoxMesh.new()
		bp.size = Vector3(0.16, 0.5, 0.3)
		pata.mesh = bp
		pata.material_override = piedra
		pata.position = Vector3(s * 0.42, 0.25, 0.0)
		_cuenco.add_child(pata)
	var taza := MeshInstance3D.new()
	var ct := CylinderMesh.new()
	ct.top_radius = 0.46
	ct.bottom_radius = 0.3
	ct.height = 0.3
	taza.mesh = ct
	taza.position = Vector3(0.0, 0.65, 0.0)
	taza.material_override = piedra
	_cuenco.add_child(taza)
	var agua := MeshInstance3D.new()
	var ca := CylinderMesh.new()
	ca.top_radius = 0.4
	ca.bottom_radius = 0.4
	ca.height = 0.02
	agua.mesh = ca
	agua.position = Vector3(0.0, 0.79, 0.0)
	var ma := StandardMaterial3D.new()
	ma.albedo_color = Color(0.35, 0.72, 0.78)
	ma.roughness = 0.1
	agua.material_override = ma
	_cuenco.add_child(agua)
	# caño de cobre: sube del borde del cuenco que da a la rueda y entra horizontal hasta el cubo de la rueda
	var cobre := StandardMaterial3D.new()
	cobre.albedo_color = Color(0.72, 0.42, 0.24)
	cobre.metallic = 0.6
	cobre.roughness = 0.4
	var hacia: Vector3 = -p.normalized()                       # del cuenco a la rueda
	var borde: Vector3 = p + hacia * 0.36
	var y_eje: float = maxf(_cy, 0.95)
	var sube := MeshInstance3D.new()
	var cs := CylinderMesh.new()
	cs.top_radius = 0.07
	cs.bottom_radius = 0.07
	cs.height = y_eje - 0.7
	sube.mesh = cs
	sube.material_override = cobre
	sube.position = borde + Vector3(0.0, 0.7 + cs.height * 0.5, 0.0)
	add_child(sube)
	var cano := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.07
	cc.bottom_radius = 0.07
	cc.height = borde.length() - 0.12
	cano.mesh = cc
	cano.material_override = cobre
	cano.position = borde * 0.5 + Vector3(0.0, y_eje, 0.0)
	cano.rotation = Vector3(0.0, 0.0, PI * 0.5) if lado.x != 0 else Vector3(PI * 0.5, 0.0, 0.0)
	add_child(cano)
	var codo := MeshInstance3D.new()
	var sc := SphereMesh.new()
	sc.radius = 0.1
	sc.height = 0.2
	codo.mesh = sc
	codo.material_override = cobre
	codo.position = borde + Vector3(0.0, y_eje, 0.0)
	add_child(codo)
	# llamas de la leña (rojo-naranja, nunca amarillo): solo mientras hierve
	_llamas = CPUParticles3D.new()
	_llamas.emitting = false
	_llamas.amount = 36
	_llamas.lifetime = 0.6
	_llamas.direction = Vector3.UP
	_llamas.spread = 15.0
	_llamas.initial_velocity_min = 0.6
	_llamas.initial_velocity_max = 1.1
	_llamas.gravity = Vector3(0.0, 0.8, 0.0)
	_llamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_llamas.emission_sphere_radius = 0.22
	_llamas.scale_amount_min = 0.5
	_llamas.scale_amount_max = 1.0
	var fm := SphereMesh.new()
	fm.radius = 0.1
	fm.height = 0.2
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.vertex_color_use_as_albedo = true
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.material = mf
	_llamas.mesh = fm
	var gf := Gradient.new()
	gf.set_color(0, Color(1.0, 0.45, 0.12, 0.95))
	gf.set_color(1, Color(0.85, 0.15, 0.05, 0.0))
	_llamas.color_ramp = gf
	_llamas.position = Vector3(0.0, 0.2, 0.0)
	_cuenco.add_child(_llamas)
	_humo = CPUParticles3D.new()
	_humo.emitting = false
	_humo.amount = 40
	_humo.lifetime = 1.6
	_humo.direction = Vector3(0.0, 1.0, 0.0)
	_humo.spread = 18.0
	_humo.initial_velocity_min = 0.6
	_humo.initial_velocity_max = 1.1
	_humo.gravity = Vector3(0.0, 0.4, 0.0)
	_humo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_humo.emission_sphere_radius = 0.35
	_humo.scale_amount_min = 0.6
	_humo.scale_amount_max = 1.3
	var bm := SphereMesh.new()
	bm.radius = 0.22
	bm.height = 0.44
	var mh := StandardMaterial3D.new()
	mh.albedo_color = Color(0.95, 0.95, 0.93, 0.45)
	mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mh.vertex_color_use_as_albedo = true
	bm.material = mh
	_humo.mesh = bm
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.8))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	_humo.color_ramp = grad
	_humo.position = Vector3(0.0, 0.85, 0.0)
	_cuenco.add_child(_humo)
	_brasas = OmniLight3D.new()
	_brasas.light_color = Color(1.0, 0.45, 0.15)       # rojo-naranja, nunca amarillo
	_brasas.light_energy = 0.0
	_brasas.omni_range = 2.5
	_brasas.position = Vector3(0.0, 0.3, 0.0)
	_cuenco.add_child(_brasas)


## El fuego funde la resina (`atasco`) o pone a hervir el cuenco (`vapor`).
func _calor() -> void:
	if atasco and _fundir_s < 0.0:
		_fundir_s = T_FUNDIR
	if vapor:
		hierve_s = T_VAPOR
		if _humo != null:
			_humo.emitting = true
		if _llamas != null:
			_llamas.emitting = true


## Monta el modelo de la rueda dentro de `_rueda` y devuelve su madera (para el eje y los postes), o null si no se pudo (entonces se dibujan las primitivas).
## El modelo gira alrededor de su Z (la rueda es lo más fino en Z): se gira 90° en Y para que ese eje sea la X local de `_rueda`, se centra en su caja y se
## escala UNIFORME hasta que el radio exterior (las puntas de los cangilones) sea RADIO, como las palas de antes. Sin colisión: la casilla la bloquea el canal.
func _rueda_de_modelo() -> StandardMaterial3D:
	if not ResourceLoader.exists(RUEDA_MODELO):
		return null
	var ps: PackedScene = load(RUEDA_MODELO) as PackedScene
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return null
	var cuerpo: Node = inst.get_node_or_null("cuerpo")
	if cuerpo != null:
		inst.remove_child(cuerpo)
		cuerpo.free()
	var caja: AABB = _limites_modelo(inst, Transform3D.IDENTITY)
	if caja.size.x <= 0.01 or caja.size.y <= 0.01 or caja.size.z >= minf(caja.size.x, caja.size.y) * 0.9:
		inst.free()
		return null
	var s: float = RADIO / (maxf(caja.size.x, caja.size.y) * 0.5)
	var giro := Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * s)
	var pivote := Node3D.new()
	pivote.name = "ModeloRueda"
	pivote.transform = Transform3D(giro, -(giro * caja.get_center()))
	pivote.add_child(inst)
	_rueda.add_child(pivote)
	var madera := StandardMaterial3D.new()
	var malla: MeshInstance3D = inst.get_node_or_null("modelo/malla") as MeshInstance3D
	if malla != null and malla.get_surface_override_material(0) is StandardMaterial3D:
		madera = (malla.get_surface_override_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	madera.uv1_triplanar = true
	madera.uv1_scale = Vector3.ONE * 0.9
	return madera


func _limites_modelo(nodo: Node, acumulada: Transform3D) -> AABB:
	var t: Transform3D = acumulada * (nodo as Node3D).transform if nodo is Node3D else acumulada
	var caja := AABB()
	var vacia: bool = true
	if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null:
		caja = t * (nodo as MeshInstance3D).mesh.get_aabb()
		vacia = false
	for hijo in nodo.get_children():
		var sub: AABB = _limites_modelo(hijo, t)
		if sub.size != Vector3.ZERO:
			caja = sub if vacia else caja.merge(sub)
			vacia = false
	return caja


func _dibujar() -> void:
	_rueda = Node3D.new()
	_rueda.position = Vector3(0.0, _cy, 0.0)
	if not vertical:
		_rueda.rotation.y = PI * 0.5
	add_child(_rueda)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.36, 0.2)
	if vapor:
		# 8/12: la rueda del vapor es de latón, con aro y cubo: se lee como RUEDA (de canto parecía un travesaño más) y no se confunde con la leña
		var laton := StandardMaterial3D.new()
		laton.albedo_color = COLOR_LATON
		laton.metallic = 0.7
		laton.roughness = 0.35
		mat = laton
		var aro := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = RADIO - 0.07
		tm.outer_radius = RADIO + 0.03
		aro.mesh = tm
		aro.rotation.z = PI * 0.5
		aro.material_override = laton
		_rueda.add_child(aro)
		var cubo := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.2
		cm.height = 0.3
		cubo.mesh = cm
		cubo.rotation.z = PI * 0.5
		cubo.material_override = laton
		_rueda.add_child(cubo)
	# 8/12: en los molinos de agua la rueda es el modelo del pack (aros, ocho radios, cubo y cangilones); el eje y los postes toman su madera.
	var con_modelo: bool = false
	if not vapor:
		var madera: StandardMaterial3D = _rueda_de_modelo()
		if madera != null:
			con_modelo = true
			mat = madera
	var eje := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.08
	cil.bottom_radius = 0.08
	cil.height = Terreno3D.casilla * 0.9
	eje.mesh = cil
	eje.rotation.z = PI * 0.5               # el eje tumbado, de este a oeste
	eje.material_override = mat
	_rueda.add_child(eje)
	for k in range(0 if con_modelo else PALAS):
		var pala := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.06, RADIO, 0.6)
		pala.mesh = b
		var brazo := Node3D.new()
		brazo.rotation.x = float(k) * TAU / float(PALAS)
		pala.position = Vector3(0.0, RADIO * 0.5, 0.0)
		pala.material_override = mat
		brazo.add_child(pala)
		_rueda.add_child(brazo)
	# Dos postes que sostienen el eje: de la orilla (el suelo, y local 0) al eje. Si el eje queda por debajo de la orilla (foso), el poste sube desde el
	# eje hasta un poco por encima de la orilla (la horquilla del cojinete); si queda por encima, baja hasta la orilla.
	var y0: float = minf(0.0, _cy - 0.1)
	var y1: float = maxf(_cy + 0.1, 0.25)
	var yc: float = (y0 + y1) * 0.5
	for lado in [-1.0, 1.0]:
		var poste := MeshInstance3D.new()
		var p := BoxMesh.new()
		p.size = Vector3(0.12, y1 - y0, 0.12)
		poste.mesh = p
		poste.position = Vector3(lado * Terreno3D.casilla * 0.42, yc, 0.0) if vertical else Vector3(0.0, yc, lado * Terreno3D.casilla * 0.42)
		poste.material_override = mat
		add_child(poste)


## 8/12 (playtest de Pablo del 10: «la cuerda llega hasta la polea superior, pero no se aprecia cómo conecta con la reja», «es necesario que la cuerda no sea
## accesible»): la TRANSMISIÓN propia del molino de vapor, en lugar de la cuerda con poleas de ConexionesPuzle3D (que la salta para este molino). Un engranaje
## de hierro en el extremo del eje que da a la cámara gira con la rueda, y una CADENA de hierro sube de él a otro engranaje en lo alto del marco de la reja.
## Es hierro: el fuego no le hace nada y no se confunde con madera ni cuerda. Solo dibujo (la regla `cuando=molino.girando hace=reja.abrir` es la que abre).
func enlazar(destino: Node3D) -> void:
	if _rueda == null or destino == null or not is_inside_tree() or not destino.is_inside_tree():
		return
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = COLOR_HIERRO
	hierro.metallic = 0.5
	hierro.roughness = 0.5
	# el extremo del eje: el que mira a la cámara (+Z) si el eje va de norte a sur; si no, el que da a la reja
	var a: Vector3 = _rueda.global_basis.x.normalized()
	var s: float = 1.0
	if absf(a.z) > 0.5:
		s = signf(a.z)
	else:
		s = signf(a.dot(destino.global_position - global_position))
	# RF07 (14/12): el engranaje de la transmisión es el PIÑÓN DEL EMBRAGUE (antes iba pegado a la rueda y giraba siempre, trabajara o no).
	_lado_embrague = s
	_colocar_pinon()
	_engranaje = _pinon
	var desde: Vector3 = _eje_fijo.to_global(Vector3(s * X_PINON, 0.0, 0.0)) + Vector3.UP * 0.3
	var hacia_m: Vector3 = (global_position - destino.global_position)
	hacia_m.y = 0.0
	var arriba: Vector3 = destino.global_position + Vector3(0.0, 2.35, 0.0) + hacia_m.normalized() * Terreno3D.casilla * 0.38
	arriba.z = desde.z
	var g2: Node3D = _hacer_engranaje(0.2, 8, hierro)
	_engranaje_alto = g2
	add_child(g2)
	g2.global_position = arriba
	g2.global_basis = _rueda.global_basis
	_cadena = Node3D.new()
	add_child(_cadena)
	var v: Vector3 = arriba - desde
	var n: int = maxi(int(v.length() / 0.13), 2)
	var eslabon := BoxMesh.new()
	eslabon.size = Vector3(0.05, 0.16, 0.09)
	var ey: Vector3 = v.normalized() if v.length() > 0.01 else Vector3.UP
	var ex: Vector3 = ey.cross(Vector3.BACK)
	if ex.length() < 0.1:
		ex = ey.cross(Vector3.RIGHT)
	ex = ex.normalized()
	var ez: Vector3 = ex.cross(ey).normalized()
	for i in range(n + 1):
		var e := MeshInstance3D.new()
		e.mesh = eslabon
		e.material_override = hierro
		_cadena.add_child(e)
		e.global_position = desde + v * (float(i) / float(n))
		e.global_basis = Basis(ex, ey, ez)
		e.rotate_object_local(Vector3.UP, PI * 0.5 * float(i % 2))


## Un engranaje (disco con dientes) en el plano YZ local: gira alrededor de su X local, como la rueda.
func _hacer_engranaje(r: float, dientes: int, mat: Material, grosor: float = 0.08) -> Node3D:
	var g := Node3D.new()
	var disco := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = grosor
	disco.mesh = cm
	disco.rotation.z = PI * 0.5
	disco.material_override = mat
	g.add_child(disco)
	for k in range(dientes):
		var brazo := Node3D.new()
		brazo.rotation.x = TAU * float(k) / float(dientes)
		var d := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(grosor, 0.1, 0.09)
		d.mesh = bm
		d.position = Vector3(0.0, r + 0.04, 0.0)
		d.material_override = mat
		brazo.add_child(d)
		g.add_child(brazo)
	return g


## --- Contrato con los hechizos: solo el agua la empuja ---

func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo_lanzado: Hechizo = null) -> void:
	if rune_data != null and (atasco or vapor) and Materia.calienta(Materia.de(hechizo_lanzado if hechizo_lanzado != null else rune_data)):
		_calor()
		return
	if rune_data == null or not Materia.riega(Materia.de(hechizo_lanzado if hechizo_lanzado != null else rune_data)):
		return
	if partes:
		if not PartesReactivo.consumir(self, PartesReactivo.clave_de(hechizo_lanzado)):
			impactos_descartados += 1
			return
		ultima_parte = parte_en(Lanzador3D.ultimo_impacto)
		if ultima_parte == "eje":
			golpes_eje += 1
			return
	if atasco:
		_w_golpe = 0.0
		return
	# Sentido: el de la dirección del chorro proyectada en el plano de la rueda (las palas de abajo van con el chorro). Sin componente, +1.
	var d := Vector2(direccion.x, direccion.z)
	var en_plano: float = d.dot(dir_abajo())
	var s: float = 1.0 if (d.length() < 0.001 or absf(en_plano) < 0.1 * d.length()) else signf(en_plano)
	if hechizo:
		_t_impulso = T_IMPULSO
		_signo_impulso = s
	else:
		_w_golpe = s * EMPUJON
		impulso_pala.emit()


## RF04: la parte del molino en la que cae un punto del mundo ("" si no se sabe el punto o no cae en ninguna). Marco: el centro de la rueda, con X a lo largo del eje, sin el giro de la rueda.
func parte_en(punto: Vector3) -> String:
	if not punto.is_finite():
		return ""
	var marco := Transform3D(Basis(Vector3.UP, 0.0 if vertical else PI * 0.5), Vector3(0.0, _cy, 0.0))
	var local: Vector3 = to_local(punto) if is_inside_tree() else punto - position
	return PartesReactivo.resolver(PARTES, marco.affine_inverse() * local, Reactivo3D.radio_impacto)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo_lanzado: Hechizo = null) -> bool:
	if rune_data != null and Materia.calienta(Materia.de(hechizo_lanzado if hechizo_lanzado != null else rune_data)):
		return atasco or vapor
	return rune_data != null and Materia.riega(Materia.de(hechizo_lanzado if hechizo_lanzado != null else rune_data))


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, _cy, 0.0))


## y (mundo) de la punta más baja de las palas.
func punta_y() -> float:
	return to_global(Vector3(0.0, _cy - RADIO, 0.0)).y


## La rueda (el nodo que gira), para quien quiera medir su transformada.
func rueda() -> Node3D:
	return _rueda


## Corriente bajo la rueda (X, Z; u/s), 0 sin simulación.
func flujo() -> Vector2:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return Vector2.ZERO
	return sim.corriente_en(Terreno3D.centro_de(celda, 0.0))


## Corriente bajo la rueda (u/s, módulo), 0 sin simulación.
func corriente() -> float:
	return flujo().length()


## ω a la que llevaría la rueda una corriente de `v_plano` u/s a lo largo del plano de la rueda (con tope y rozamiento estático).
static func omega_de(v_plano: float) -> float:
	if absf(v_plano) < ROZ_ESTATICO:
		return 0.0
	return clampf(v_plano / RADIO * EFICIENCIA, -VEL_MAX, VEL_MAX)


## ω a partir de la cual el mecanismo da la rueda por girando: la que daría una corriente `umbral`.
func omega_umbral() -> float:
	return maxf(umbral / RADIO * EFICIENCIA, 0.01)


func _physics_process(delta: float) -> void:
	_t_impulso = maxf(_t_impulso - delta, 0.0)
	var w_obj: float = omega_de(flujo().dot(dir_abajo()))
	if hechizo and _t_impulso > 0.0:
		w_obj = _signo_impulso * VEL_MAX
	if vapor:
		hierve_s = maxf(hierve_s - delta, 0.0)
		if hierve_s > 0.0:
			w_obj = VEL_MAX
		if _humo != null and _humo.emitting and hierve_s <= 0.0:
			_humo.emitting = false
			if _llamas != null:
				_llamas.emitting = false
		if _brasas != null:
			_brasas.light_energy = 1.2 if hierve_s > 0.0 else 0.0
	if atasco:
		if _fundir_s > 0.0:
			_fundir_s -= delta
			var k: float = clampf(_fundir_s / T_FUNDIR, 0.0, 1.0)
			for r in _resina:
				if is_instance_valid(r):
					(r as ResinaColgante).poner_fundido(curva_fundido(1.0 - k))    # escalonado: se ablanda, escurre y gotea más, se suelta (en seco deja un charco)
			if _fundir_s <= 0.0:
				atasco = false          # la rueda queda libre cuando se suelta la última gota
				for r in _resina:
					if is_instance_valid(r):
						(r as ResinaColgante).soltar_ultima()    # cae, el hilo se recoge y lo que queda se desvanece; luego se libera solo
				_resina.clear()
		else:
			# clavada: la corriente empuja pero la rueda solo tiembla
			w_obj = 0.0
			_w_agua = 0.0
			if _rueda != null and flujo().length() > ROZ_ESTATICO:
				_rueda.rotate_object_local(Vector3.RIGHT, sin(Time.get_ticks_msec() * 0.03) * 0.004)
	if w_obj != 0.0:
		_w_agua += (w_obj - _w_agua) * (1.0 - exp(-delta / TAU_AGUA))
	else:
		_w_agua -= _w_agua * (1.0 - exp(-delta / TAU_SECO))
		_w_agua = move_toward(_w_agua, 0.0, ROZ_EJE * delta)
		if absf(_w_agua) < 0.01:
			_w_agua = 0.0
	# El empujón de un golpe sin `hechizo`: se apaga solo.
	if _w_golpe != 0.0:
		_w_golpe -= _w_golpe * (1.0 - exp(-delta / TAU_EMPUJON))
		_w_golpe = move_toward(_w_golpe, 0.0, ROZ_EJE * delta)
		if absf(_w_golpe) < 0.01:
			_w_golpe = 0.0
	velocidad = clampf(_w_agua + _w_golpe, -VEL_MAX, VEL_MAX)
	if _rueda != null:
		_rueda.rotate_object_local(Vector3.RIGHT, velocidad * delta)   # alrededor del eje X LOCAL de la rueda (rotate_x gira alrededor del X del PADRE: con la rueda girada 90° en Y la haría girar de lado)
	_sonar_eje()
	var w_um: float = omega_umbral()
	var ahora: bool = absf(_w_agua) > (w_um * HISTERESIS if activo else w_um)
	if ahora != activo:
		activo = ahora
		_embragar(activo)
		girando.emit(activo)
	# RF07: el piñón solo gira cuando la rueda TRABAJA. Con un empujón o con poca agua la rueda da vueltas y el piñón se queda quieto.
	if activo and _pinon != null:
		_pinon.rotate_object_local(Vector3.RIGHT, velocidad * delta)
		if _engranaje_alto != null and is_instance_valid(_engranaje_alto):
			_engranaje_alto.rotate_object_local(Vector3.RIGHT, velocidad * delta * 1.6)      # más pequeño: gira más deprisa


## --- RF07 (plan de reactividad, 14/12): el EMBRAGUE. Girar no es transmitir fuerza ---
## Enseñanza del estudio de TOTK: la rueda hidráulica gira y manda señales por caminos distintos. Aquí la rueda ya separaba por dentro «gira» (`velocidad`)
## de «trabaja» (`activo`, lo que emite `girando`), pero no se veía. Ahora, en un extremo del eje hay un PIÑÓN de hierro:
##   · rueda parada o girando libre (empujón, poca agua): el piñón está SEPARADO de la rueda, oscuro y quieto;
##   · al engranar: se desliza hasta la rueda, suena un golpe seco, se vuelve de latón y gira con ella;
##   · al soltar: se separa con un golpe más sordo y se para, aunque la rueda siga dando vueltas por inercia.
## Solo dibujo y sonido: no cambia cuándo se emite `girando` ni lo que abre.
const X_PINON: float = 0.39             ## u desde el centro de la rueda, a lo largo del eje, con el piñón engranado: pegado al costado de la rueda (en la foto, a 0,62 quedaba suelto)
const HUECO_PINON: float = 0.34         ## u que se separa cuando no engrana: un hueco que se ve desde la cámara
const GROSOR_PINON: float = 0.18        ## u de canto: la cámara lo ve de canto, y con 0,08 era una raya
const T_EMBRAGAR: float = 0.14          ## s que tarda en deslizarse
const SFX_EMBRAGUE: String = "vagoneta_junta"      ## golpe metálico de enganche (reaprovechado; no hay uno propio)
var enganches: int = 0                  ## veces que ha engranado (las pruebas)
var sueltas: int = 0                    ## veces que ha soltado (las pruebas)
var _eje_fijo: Node3D = null            ## como la rueda (misma posición y orientación) pero sin girar: de él cuelga el piñón
var _pinon: Node3D = null
var _engranaje_alto: Node3D = null      ## el engranaje de lo alto de la reja (molino de vapor)
var _mat_pinon: StandardMaterial3D = null
var _lado_embrague: float = 1.0
var _tw_embrague: Tween = null


func _montar_embrague() -> void:
	if _rueda == null:
		return
	_eje_fijo = Node3D.new()
	_eje_fijo.position = _rueda.position
	_eje_fijo.rotation = _rueda.rotation
	add_child(_eje_fijo)
	_mat_pinon = StandardMaterial3D.new()
	_mat_pinon.albedo_color = COLOR_HIERRO
	_mat_pinon.metallic = 0.5
	_mat_pinon.roughness = 0.5
	_pinon = _hacer_engranaje(0.3, 10, _mat_pinon, GROSOR_PINON)
	_eje_fijo.add_child(_pinon)
	# El extremo que da a la cámara (+Z) si el eje va de norte a sur; si va de este a oeste, el del este.
	var a: Vector3 = _eje_fijo.basis.x.normalized()
	_lado_embrague = signf(a.z) if absf(a.z) > 0.5 else 1.0
	_colocar_pinon()


func _colocar_pinon() -> void:
	if _pinon != null:
		_pinon.position = Vector3(_lado_embrague * (X_PINON + (0.0 if activo else HUECO_PINON)), 0.0, 0.0)


## ¿Está el piñón metido en la rueda? (las pruebas y el laboratorio)
func engranado() -> bool:
	return activo


## El piñón del embrague (las pruebas miden si gira).
func pinon() -> Node3D:
	return _pinon


func _embragar(si: bool) -> void:
	if si:
		enganches += 1
	else:
		sueltas += 1
	if _pinon == null:
		return
	Sfx3D.play(self, SFX_EMBRAGUE, 0.0 if si else -5.0, 1.25 if si else 0.8)
	if _tw_embrague != null and _tw_embrague.is_valid():
		_tw_embrague.kill()
	var x: float = _lado_embrague * (X_PINON + (0.0 if si else HUECO_PINON))
	_tw_embrague = create_tween().set_parallel(true)
	_tw_embrague.tween_property(_pinon, "position:x", x, T_EMBRAGAR).set_trans(Tween.TRANS_BACK if si else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw_embrague.tween_property(_mat_pinon, "albedo_color", COLOR_LATON if si else COLOR_HIERRO, T_EMBRAGAR * 2.0)
	_tw_embrague.tween_property(_mat_pinon, "metallic", 0.8 if si else 0.5, T_EMBRAGAR * 2.0)
	if si:
		# un latido corto al encajar: el golpe se ve además de oírse
		_pinon.scale = Vector3.ONE * 1.25
		_tw_embrague.tween_property(_pinon, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## --- Sonido (6/12/2026, revisión SFX H08) ---
## El bucle del eje suena mientras la rueda gira DE VERDAD (|velocidad|, también el empujón de un golpe), con tono y volumen según
## esa velocidad, y se apaga con fundido al pararse. Arranca y para con histéresis para no encenderse y apagarse a cada fotograma.
const W_SUENA: float = 0.15             ## rad/s a partir de los que suena el eje
const W_CALLA: float = 0.08             ## rad/s por debajo de los que se apaga
var _eje_sfx: AudioStreamPlayer3D = null
var _eje_db: float = 0.0


func _sonar_eje() -> void:
	var w: float = absf(velocidad)
	if _eje_sfx == null and w > W_SUENA:
		_eje_sfx = Sfx3D.ambiente(self, "molino_eje")
		if _eje_sfx != null:
			_eje_db = _eje_sfx.volume_db
	elif _eje_sfx != null and w < W_CALLA:
		Sfx3D.parar(_eje_sfx)
		_eje_sfx = null
	if _eje_sfx != null:
		var k: float = clampf(w / VEL_MAX, 0.0, 1.0)
		_eje_sfx.pitch_scale = lerpf(0.75, 1.1, k)
		_eje_sfx.volume_db = _eje_db + linear_to_db(lerpf(0.3, 1.0, k))


## El bucle del eje, mientras suena (para las pruebas); null si está parado.
func sonido_eje() -> AudioStreamPlayer3D:
	return _eje_sfx
