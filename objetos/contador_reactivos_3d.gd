class_name ContadorReactivos3D
extends Node3D

## CONTADOR DE REACTIVOS (Fase 14.6 · laboratorio de fuego, F1 «enciende las cuatro antorchas», 16/10, Juego). Cuenta cuántos objetos de
## una lista están ENCENDIDOS (`is_lit`: braseros, fogatas, setos que arden, cuerdas…) y avisa cuando están todos, o los que se pidan.
## Es el detector del fuego, igual que NivelAgua3D lo es del agua: no abre nada, solo avisa; quien lo escucha (una regla de Puzle3D) decide.
##
## Señales:
##   todos(si)               cambia «¿están los pedidos?». `si = true` al llegar a `minimo`, `false` al bajar de él. No sale al nacer.
##   cambio(encendidos, total)   cada vez que cambia la cuenta (para el rótulo y el HUD).
## Lectura (no hace falta señal para consultarlo): `encendidos`, `total`, `minimo`, `completo`.
##
## Cómo lee: cada fotograma, `is_lit` de cada nodo de la lista. Un nodo liberado (un seto consumido) cuenta como apagado. No hay
## señal que escuchar porque `is_lit` no tiene una común a todos los tipos (un seto no emite `llama`, un brasero sí), y son cuatro o
## cinco lecturas por fotograma.
## Rótulo flotante «ENCENDIDAS 2/4» sobre su casilla (solo si `preparar` recibe una casilla): es lo que ve el jugador.
## Qué NO hace: no enciende nada ni mira el agua; una lista vacía no está nunca completa.

signal todos(si: bool)
signal cambio(encendidos: int, total: int)

const ALTO_ROTULO: float = 1.8
const ALTO_ROTULO_PLACA: float = 0.85    ## el rótulo sobre la placa (mide 0,5 de alto)
const GEMAS_PLACA: int = 4                ## huecos que tiene el modelo de la placa
const COLOR_FALTAN: Color = Color(1.0, 0.85, 0.6)
const COLOR_TODOS: Color = Color(0.6, 1.0, 0.65)

var lista: Array = []                       ## los nodos que se cuentan (cada uno con `is_lit`)
var minimo: int = 0                         ## cuántos hacen falta (por defecto, todos)
var celda: Vector2i = Vector2i(-1, -1)
var encendidos: int = 0
var completo: bool = false
var _rotulo: Label3D = null
var _placa: PiezaFuego3D = null             ## la placa con huecos del Pipeline (`contador_placa`); null si no hay modelo o no hay casilla
var modelo: String = ""                     ## 24/11: "" o "totem" = el tótem (ver _poner_totem; sin el pack, la placa) · "placa" = la placa con gemas y el rótulo de antes


## `p_lista`: los nodos a contar. `p_minimo`: 0 = todos. `p_celda`: donde se cuelga el rótulo (x < 0 = sin rótulo, para las pruebas).
func preparar(p_lista: Array, p_minimo: int = 0, p_celda: Vector2i = Vector2i(-1, -1)) -> void:
	lista = p_lista.duplicate()
	minimo = p_minimo if p_minimo > 0 else lista.size()
	celda = p_celda
	if celda.x >= 0:
		position = Terreno3D.centro_de(celda, Terreno3D.alto_suelo)


func _ready() -> void:
	if celda.x >= 0 and modelo != "placa" and _poner_totem():      # 24/11 (Pablo: «sí, en todos»): el tótem por defecto; `modelo=placa`, la placa de antes
		_leer(false)
		set_process(true)
		return
	if celda.x >= 0:
		_rotulo = Label3D.new()
		_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_rotulo.font_size = 28
		_rotulo.outline_size = 8
		_rotulo.pixel_size = 0.005
		_rotulo.position = Vector3(0.0, ALTO_ROTULO, 0.0)
		add_child(_rotulo)
		# La placa con huecos y gemas del Pipeline (diario 108); sin su modelo no se pone nada y queda solo el rótulo, como antes.
		# El rótulo se queda (dice el número exacto, también con más de 4 reactivos) pero baja a ras de la placa.
		if PiezaFuego3D.usar_modelos and PiezaFuego3D.hay_modelo("contador_placa"):
			_placa = PiezaFuego3D.crear("contador_placa")
			add_child(_placa)
			_rotulo.position = Vector3(0.0, ALTO_ROTULO_PLACA, 0.0)
	_leer(false)
	set_process(true)


# --- TÓTEM (24/11, Pablo en el playtest de PtFuego: «¿hay una manera mejor de enseñar el progreso? Un tótem que vaya encendiendo los símbolos») ----------
## POR DEFECTO (24/11, Pablo: «sí, en todos»; `modelo=placa` vuelve a lo de antes): en vez de la placa con gemas y el rótulo «ENCENDIDAS 2/3», el TÓTEM de piedra del pack Lost Cave (`lost_totem_a`) con un SÍMBOLO tallado
## por cada reactivo que hace falta (hasta TOTEM_MAX). Va al fondo de su casilla (no la tapa: no bloquea). Sin el pack, la placa de siempre.
## 28/11 (Pablo, foto con tres zonas rodeadas): los símbolos que se encienden son los RELIEVES TALLADOS del propio modelo, en AMARILLO brillante, uno por activación:
## primero un hombro, luego el otro y el medallón de arriba el último (es el «completo»). Con 1 reactivo solo el medallón; con 2, un hombro y el medallón; con 3, los tres.
## Con más de 3 (hasta TOTEM_MAX) las primeras activaciones encienden símbolos PINTADOS (espiral, ojo; los de antes, ahora también amarillos) y las tres últimas los relieves.
## Cómo: la cara delantera del modelo es casi un plano y el relieve va en la textura, así que no hay geometría que separar. Se pone sobre la malla un segundo pase
## (`next_pass`, aditivo) con la máscara horneada `totem_relieve_mascaras.png` (herramientas/hornear_totem_relieve.gd): una máscara por UV con el detalle del relieve
## (surcos y nudos ~1, piedra lisa de la zona casi 0), así que brilla el tallado y no un parche. Los dos hombros comparten isla de UV (espejo): el lado lo decide
## el shader por la posición en la malla. El segundo pase repite el círculo de transparencia de `Ocluso3D` (cuando el tótem tapa a la jugadora, también se aclara).
## Apagado no se ve: sin energía el pase no suma nada y la piedra queda tal cual.
const TOTEM: String = "res://arte/lostcave/piezas/lost_totem_a.tscn"
const MASCARAS_RELIEVE: String = "res://presentacion/vfx/totem_relieve_mascaras.png"
## v6 (29/11, Pablo con una flecha roja al círculo pequeño de la base: «enlaza los 3 a los 3 círculos; el círculo grande cuando se completa»): las activaciones van a TRES
## INDICADORES: 0 = hombro izquierdo, 1 = hombro derecho, 2 = la BANDA DE NUDOS curvada (el panel con la trenza celta entre el círculo mediano y el pequeño de la base; v7: Pablo la rodeó en rojo, «ES ESTE»); y el ARO grande del medallón (zona 3, ZONA_ARO) deja de contar: se
## enciende SOLO cuando el puzle está COMPLETO (con su destello: es el premio) y se apaga si deja de estarlo.
##   minimo 1 -> la banda · minimo 2 -> los dos hombros · minimo 3 -> hombro, hombro, banda · minimo > 3 -> los tres indicadores para las tres últimas activaciones y
##   símbolos pintados de apoyo para las primeras. Al completar, además, el aro.
const ZONAS_RELIEVE: int = 4                   ## zonas de la máscara: 0, 1, 2 = indicadores; 3 = aro
const ZONA_ARO: int = 3
const INDICADORES_POR_CUENTA: Dictionary = {1: [2], 2: [0, 1], 3: [0, 1, 2]}
## v4 (Pablo, con referencias tipo Genshin: «solo tienes que hacer brillar el relieve; ahí brilla toda la pieza»): la piedra queda intacta y SOLO se encienden los CANALES TALLADOS,
## como líneas finas y limpias de un amarillo plano (sin multiplicar por el albedo ni velo de zona). La línea sale del propio surco: la máscara (herramientas/hornear_totem_relieve.gd)
## usa la cavidad del mapa de normales (lo hundido), la limpia (quita motas, une cortes, tira los contornos de bisel del panel) y la deja en el canal G; R y B solo dicen la zona.
const COLOR_RELIEVE_ENCENDIDO: Color = Color(1.0, 0.85, 0.2, 1.0)    ## amarillo brillante (Pablo lo pide aquí explícitamente; para el fuego siguen los naranjas)
const COLOR_LUZ_TOTEM: Color = Color(1.0, 0.8, 0.28, 1.0)             ## amarillo cálido de la luz que echa el tótem
const BRILLO_RELIEVE: float = 2.0              ## energía de la línea encendida (v4: es lo único que emite; el bloom del juego pone el halo)
const BRILLO_RELIEVE_COMPLETO: float = 2.6    ## al completar, todos brillan algo más
const LUZ_POR_RELIEVE: float = 0.03            ## v2: la luz del tótem teñía todo el cuerpo de dorado; ahora solo deja un resplandor suave en el suelo
const LUZ_COMPLETO: float = 0.1             ## v4: la piedra del tótem no debe aclararse ni teñirse; apenas un resplandor en el suelo
const LUZ_ALCANCE: float = 1.6
const DESTELLO_RELIEVE: float = 1.8            ## el pico de brillo (× lo normal) al encenderse
const T_ENCENDER: float = 0.35                 ## s de la transición (el destello ocupa los primeros 0,15)
const T_DESTELLO: float = 0.15
## Símbolos pintados de apoyo (a partir de la 4.ª activación): posición en la pieza (x; y de la fila), lado y las imágenes. Van en la placa lisa de abajo, a los lados del botón.
const SIMBOLOS_EXTRA_X: Array[float] = [-0.27, 0.27]
const SIMBOLOS_EXTRA_Y: float = 0.30
const SIMBOLOS_EXTRA_LADO: float = 0.24
const SHADER_RELIEVE: String = """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;
global uniform vec4 oc_jugador;
uniform sampler2D mascaras : filter_linear_mipmap, repeat_disable;
uniform vec4 color : source_color = vec4(1.0, 0.85, 0.2, 1.0);
uniform vec4 nivel = vec4(0.0);         // energía de: hombro izquierdo, hombro derecho, banda de nudos, aro del medallón
uniform float eje = 0.0;               // z de la malla que separa los hombros (centro del modelo)
uniform float alfa_min = 0.2;
uniform float margen = 0.1;
varying float lado;
void vertex() {
	lado = VERTEX.z - eje;
	VERTEX += NORMAL * 0.004;          // un pelo por delante de la piedra: evita el z-fighting del segundo pase
}
void fragment() {
	vec3 m = texture(mascaras, UV).rgb;
	float s = smoothstep(-0.03, 0.03, lado);
	// v4: G = la LÍNEA tallada con 1-2 texels de borde suave (el halo corto). Color plano y uniforme, nada de albedo.
	// v6: R = hombros, B = aro, R y B a la vez = banda de nudos.
	float rs = step(0.5, m.r);
	float bs = step(0.5, m.b);
	float zona = rs * (1.0 - bs) * mix(nivel.x, nivel.y, s) + rs * bs * nivel.z + bs * (1.0 - rs) * nivel.w;
	float e = zona * m.g;
	ALBEDO = color.rgb * e;
	ALPHA = 1.0;
	if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			f = VERTEX.xy * (pv.z / VERTEX.z);
		}
		float r = oc_jugador.w;
		float d = length(f - pv.xy);
		bool delante = (-VERTEX.z) < (-pv.z - margen);
		if (delante && d < r) {
			float k = smoothstep(r * 0.55, r, d);
			float alfa = mix(alfa_min, 1.0, k);
			float ruido = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			if (alfa < ruido) {
				discard;
			}
		}
	}
}
"""
static var _shader_relieve: Shader = null
const SIMBOLOS: Array[String] = ["res://arte/lostcave/texturas/T_Symbol_c_BC.png", "res://arte/lostcave/texturas/T_Symbol_b_BC.png", "res://arte/lostcave/texturas/T_Symbol_a_BC.png"]
const TOTEM_ESCALA: float = 0.6
const TOTEM_FONDO: float = 0.3               ## fracción de casilla que se corre hacia el fondo (norte)
const TOTEM_MAX: int = 5
const COLOR_APAGADO: Color = Color(0.05, 0.04, 0.035, 1.0)        ## un trazo tallado en la piedra (opaco: de día, en el bosque, a 0,85 casi no se veía)
const COLOR_ENCENDIDO: Color = COLOR_RELIEVE_ENCENDIDO            ## 28/11: los símbolos pintados de apoyo, del mismo amarillo que los relieves
const BRILLO_ENCENDIDO: float = 2.4
const SHADER_SIMBOLO: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D mascara : source_color, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(1.0);
uniform float brillo = 1.0;
void fragment() {
	float a = smoothstep(0.02, 0.3, texture(mascara, UV).a);   // engrosa el trazo: de lejos, con el mipmap, los trazos finos se perdían

	ALBEDO = color.rgb * brillo;
	ALPHA = a * color.a;
}
"""
static var _shader: Shader = null
var _totem: Node3D = null
var _simbolos: Array = []                    ## ShaderMaterial de cada símbolo PINTADO (solo con más de 3 reactivos), en orden de activación
var _relieve: ShaderMaterial = null          ## el segundo pase con las máscaras de los relieves (null sin las máscaras)
var _zonas: Array[int] = []                  ## los INDICADORES de relieve en uso, en orden de activación (0, 1, 2; el aro, ZONA_ARO, va aparte)
var _niveles: Array[float] = [0.0, 0.0, 0.0, 0.0] ## energía actual de cada zona de relieve (la que se manda al shader): hombro izq, hombro der, banda, aro
var _tweens_zona: Array = [null, null, null, null]
var _luz_totem: OmniLight3D = null
var _encendidos_vistos: int = -1


func _poner_totem() -> bool:
	if not ResourceLoader.exists(TOTEM):
		return false
	var n: Node3D = (load(TOTEM) as PackedScene).instantiate() as Node3D
	for col in n.find_children("*", "CollisionObject3D", true, false):
		col.free()                                  # no bloquea: es un marcador
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D if not n.find_children("*", "MeshInstance3D", true, false).is_empty() else null
	if malla == null:
		n.free()
		return false
	n.scale = Vector3.ONE * TOTEM_ESCALA
	n.position = Vector3(0.0, 0.0, -TOTEM_FONDO * Terreno3D.casilla)
	add_child(n)
	_totem = n
	Ocluso3D.convertir_nodo(n)
	# La cara de delante (+Z, hacia la cámara) y su alto, en las unidades de la pieza.
	var caja: AABB = malla.transform * malla.mesh.get_aabb()
	var cuantos: int = clampi(minimo, 1, TOTEM_MAX)
	# Segundo pase con los relieves (si falta la máscara horneada, todo se hace con símbolos pintados como antes de 28/11).
	var con_relieve: bool = ResourceLoader.exists(MASCARAS_RELIEVE)
	var n_relieve: int = mini(cuantos, 3) if con_relieve else 0
	_zonas.clear()
	if n_relieve > 0:
		for z in (INDICADORES_POR_CUENTA[n_relieve] as Array):
			_zonas.append(int(z))                   # 1: base · 2: los dos hombros · 3 (o más): hombro, hombro, base
	if n_relieve > 0:
		if _shader_relieve == null:
			_shader_relieve = Shader.new()
			_shader_relieve.code = SHADER_RELIEVE
		_relieve = ShaderMaterial.new()
		_relieve.shader = _shader_relieve
		_relieve.set_shader_parameter("mascaras", load(MASCARAS_RELIEVE))
		_relieve.set_shader_parameter("color", COLOR_RELIEVE_ENCENDIDO)
		_relieve.set_shader_parameter("nivel", Vector4.ZERO)
		_relieve.set_shader_parameter("eje", malla.mesh.get_aabb().get_center().z)
		_relieve.set_shader_parameter("alfa_min", Ocluso3D.ALFA_MIN)
		_relieve.set_shader_parameter("margen", Ocluso3D.MARGEN_PROFUNDIDAD)
		var base: Material = malla.get_surface_override_material(0)      # ya convertido por Ocluso3D (copia propia de esta instancia)
		if base == null:
			base = malla.get_active_material(0).duplicate() as Material
			malla.set_surface_override_material(0, base)
		base.next_pass = _relieve
	# Símbolos pintados: las activaciones que sobran por encima de los 3 relieves (se encienden las primeras).
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_SIMBOLO
	_simbolos.clear()
	for i in cuantos - n_relieve:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(SIMBOLOS_EXTRA_LADO, SIMBOLOS_EXTRA_LADO)
		q.mesh = qm
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("mascara", load(SIMBOLOS[i % SIMBOLOS.size()]))
		mat.set_shader_parameter("color", COLOR_APAGADO)
		mat.set_shader_parameter("brillo", 1.0)
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3(SIMBOLOS_EXTRA_X[i % SIMBOLOS_EXTRA_X.size()], SIMBOLOS_EXTRA_Y, caja.end.z + 0.03)
		n.add_child(q)
		_simbolos.append(mat)
	_luz_totem = OmniLight3D.new()
	_luz_totem.light_color = COLOR_RELIEVE_ENCENDIDO
	_luz_totem.omni_range = LUZ_ALCANCE
	_luz_totem.light_energy = 0.0
	_luz_totem.position = Vector3(0.0, caja.get_center().y * TOTEM_ESCALA, -TOTEM_FONDO * Terreno3D.casilla + caja.end.z * TOTEM_ESCALA + 0.5)
	add_child(_luz_totem)
	return true


## Una activación = un indicador: primero los símbolos pintados de apoyo (si hay), luego los indicadores de relieve (ver INDICADORES_POR_CUENTA). Al completar se enciende además el aro.
func _pintar_totem() -> void:
	var de: int = maxi(minimo, 1)
	var cuantos: int = _simbolos.size() + _zonas.size()
	var luces: int = int(floor(float(mini(encendidos, de)) * cuantos / float(de)))
	var animar: bool = is_inside_tree() and _encendidos_vistos >= 0
	for i in _simbolos.size():
		var mat: ShaderMaterial = _simbolos[i]
		var on: bool = i < luces
		var objetivo_color: Color = COLOR_ENCENDIDO if on else COLOR_APAGADO
		var objetivo_brillo: float = (BRILLO_ENCENDIDO * (1.5 if completo else 1.0)) if on else 1.0
		if animar:
			var tw: Tween = create_tween().set_parallel(true)
			tw.tween_property(mat, "shader_parameter/color", objetivo_color, T_ENCENDER)
			tw.tween_property(mat, "shader_parameter/brillo", objetivo_brillo, T_ENCENDER)
		else:
			mat.set_shader_parameter("color", objetivo_color)
			mat.set_shader_parameter("brillo", objetivo_brillo)
	for k in _zonas.size():
		var zona: int = _zonas[k]
		var objetivo: float = 0.0
		if _simbolos.size() + k < luces:
			objetivo = BRILLO_RELIEVE_COMPLETO if completo else BRILLO_RELIEVE
		_mover_zona(zona, objetivo, animar)
	# El aro grande: el premio de completar el puzle (con su destello); se apaga si deja de estarlo.
	_mover_zona(ZONA_ARO, BRILLO_RELIEVE_COMPLETO if completo else 0.0, animar)
	if _luz_totem != null:
		var e: float = (LUZ_COMPLETO if completo else LUZ_POR_RELIEVE * float(luces))
		var luz_color: Color = COLOR_LUZ_TOTEM if completo else COLOR_RELIEVE_ENCENDIDO      # al completar, amarillo cálido
		if animar:
			var tl: Tween = create_tween().set_parallel(true)
			tl.tween_property(_luz_totem, "light_energy", e, T_ENCENDER)
			tl.tween_property(_luz_totem, "light_color", luz_color, T_ENCENDER)
		else:
			_luz_totem.light_energy = e
			_luz_totem.light_color = luz_color
	if completo and _encendidos_vistos >= 0 and _encendidos_vistos < de and is_inside_tree():
		Sfx.play(self, "sello_ok")
	_encendidos_vistos = encendidos


## Lleva la energía de una zona de relieve a `objetivo`. Al ENCENDERSE (sube desde casi nada) hace un destello: pico de DESTELLO_RELIEVE× en T_DESTELLO y asienta hasta
## el brillo normal en lo que queda de T_ENCENDER. Apagar o cambiar de nivel es un fundido simple.
func _mover_zona(zona: int, objetivo: float, animar: bool) -> void:
	if _relieve == null:
		return
	var tw_viejo: Variant = _tweens_zona[zona]
	if tw_viejo != null and (tw_viejo as Tween).is_valid():
		(tw_viejo as Tween).kill()
	if not animar:
		_poner_nivel(objetivo, zona)
		return
	var tw: Tween = create_tween()
	_tweens_zona[zona] = tw
	if objetivo > _niveles[zona] and _niveles[zona] < 0.05:
		tw.tween_method(_poner_nivel.bind(zona), _niveles[zona], objetivo * DESTELLO_RELIEVE, T_DESTELLO)
		tw.tween_method(_poner_nivel.bind(zona), objetivo * DESTELLO_RELIEVE, objetivo, T_ENCENDER - T_DESTELLO)
	else:
		tw.tween_method(_poner_nivel.bind(zona), _niveles[zona], objetivo, T_ENCENDER)


func _poner_nivel(v: float, zona: int) -> void:
	_niveles[zona] = v
	_relieve.set_shader_parameter("nivel", Vector4(_niveles[0], _niveles[1], _niveles[2], _niveles[3]))


func total() -> int:
	return lista.size()


## Cuántos de la lista arden ahora mismo.
func contar() -> int:
	var n: int = 0
	for o in lista:
		if is_instance_valid(o) and bool(o.get("is_lit")):
			n += 1
	return n


func _process(_delta: float) -> void:
	_leer(true)


func _leer(avisar: bool) -> void:
	var n: int = contar()
	var ahora: bool = lista.size() > 0 and n >= minimo
	if n != encendidos:
		encendidos = n
		if avisar:
			cambio.emit(encendidos, lista.size())
		_pintar()
	if ahora != completo:
		completo = ahora
		_pintar()
		if avisar:
			todos.emit(completo)


func _pintar() -> void:
	if _totem != null:
		_pintar_totem()
		return
	if _placa != null:
		# Una gema por reactivo hasta 4; con más reactivos que huecos, la parte proporcional.
		var de: int = mini(maxi(minimo, 1), GEMAS_PLACA)
		_placa.poner_cuenta(int(floor(float(mini(encendidos, maxi(minimo, 1))) * de / float(maxi(minimo, 1)))), de)
	if _rotulo == null:
		return
	_rotulo.text = "ENCENDIDAS %d/%d" % [encendidos, minimo]
	_rotulo.modulate = COLOR_TODOS if completo else COLOR_FALTAN
