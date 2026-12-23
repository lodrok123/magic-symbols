extends Node3D
class_name AguaOndas3D
## ONDAS QUE REACCIONAN (Fase 11.8, 12/10). Lo escribe el Pipeline.
##
## Qué es: una ecuación de ondas en una textura de `tam` × `tam` texels que cubre un cuadrado de `lado` unidades alrededor del
## OBJETIVO (la cámara o el jugador) y se mueve con él. Lo que toca el agua llama a `impulso()` y de ahí salen anillos que se
## propagan, rebotan en los bordes de la zona y se apagan. AguaRender3D suma su pendiente a la normal del agua (las caras se
## inclinan al paso de la onda) y un poco de espuma en las crestas.
##
## Por qué sin cómputo: Godot 4.7 en el modo que usa el proyecto no asegura shaders de cómputo en todas las máquinas. Se hace con
## dos SubViewport en ping-pong y un shader canvas_item: cada paso lee el estado del otro y escribe el siguiente. El estado va en
## una textura de coma flotante (RGBA16F): R = altura ahora, G = altura en el paso anterior (la ecuación de ondas necesita las dos).
##
## Idea: iWave (Godot-RealisticEnvironments), los muelles 2D de godot-WaterPack y la ecuación de ondas en dos viewports de DynamicWaterDemo; el código es nuestro.
## Las ondas valen 0 donde la simulación no tiene agua (máscara = la lectura de AguaRender3D conectado), así no cruzan la tierra.
## Lo que no hace (todavía): nacer solas donde algo atraviesa la superficie (la cámara bajo el agua de DynamicWaterDemo); el Juego llama a `impulso()`.
##
## Uso:
##   var ondas := AguaOndas3D.new(); add_child(ondas)
##   ondas.objetivo = camara_o_jugador
##   ondas.conectar(agua_render)                 # AguaRender3D: le pasa la textura y el origen cada fotograma
##   ondas.impulso(pos_mundo, 0.12, 0.8)         # el Juego llama a esto: un paso, un hechizo que cae, un objeto que flota
##
## `fuerza` es la altura (u) que se levanta en el centro: un paso ~0,05, un hechizo que cae ~0,2. `radio` en unidades del mundo.

## Texels por lado y unidades que cubre la zona (0,16 u por texel con los valores de partida).
@export var tam: int = 256
@export var lado: float = 40.0
## Pasos de onda por segundo (la ecuación es estable hasta c² = 0,5; con 60 pasos se ven suaves).
@export var pasos_por_segundo: float = 60.0
## Velocidad al cuadrado de la onda en texels² por paso (≤ 0,5 por estabilidad). Más = las ondas corren más.
@export var velocidad2: float = 0.15
## Lo que queda de la altura tras cada paso (1 = no se apaga nunca).
@export var amortiguacion: float = 0.99
## Cuánto pesa la onda en el dibujo del agua (pendiente y espuma de crestas).
@export var fuerza_dibujo: float = 1.0
## Altura del agua (Y) a la que se proyecta el rayo de la cámara cuando el objetivo es una Camera3D.
@export var nivel_y: float = 0.0
## Quien manda dónde está la zona: una Camera3D (se usa el punto del suelo al que mira) o cualquier Node3D (su posición).
var objetivo: Node3D = null

const MAX_IMPULSOS: int = 8

const CODIGO: String = """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D estado : filter_nearest, repeat_disable;   // R altura ahora, G altura en el paso anterior (del otro SubViewport)
uniform vec2 desplaza = vec2(0.0);                           // la zona se movió: el estado se lee desplazado (en uv)
uniform float c2 = 0.32;
uniform float amort = 0.985;
uniform vec4 imp[8];                                         // xy uv, z fuerza (u), w radio (uv)
uniform int n_imp = 0;
uniform sampler2D mascara : filter_nearest, hint_default_black, repeat_disable;   // la lectura de la simulación: G = profundidad (sin agua = onda 0)
uniform vec4 mascara_rect = vec4(0.0, 0.0, 1.0, 1.0);   // ancho y alto (u) del mundo que cubre la máscara (en zw; xy = 0)
uniform vec3 zona = vec3(0.0, 0.0, 1.0);                // esquina (x, z) y lado (u) de la zona de ondas
uniform float mascara_activa = 0.0;
uniform float minima = 0.05;
uniform float borra = 0.0;                              // 1 = escribe agua en calma sin leer nada (los primeros fotogramas)

vec2 leer(vec2 uv) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return vec2(0.0);                                    // fuera de la zona, agua en calma
	}
	return texture(estado, uv).rg;
}

void fragment() {
	vec2 px = 1.0 / vec2(textureSize(estado, 0));
	vec2 uv = UV + desplaza;
	vec2 s = leer(uv);
	float h = s.r;
	float hp = s.g;
	float vec_suma = leer(uv + vec2(px.x, 0.0)).r + leer(uv - vec2(px.x, 0.0)).r + leer(uv + vec2(0.0, px.y)).r + leer(uv - vec2(0.0, px.y)).r;
	float hn = (2.0 * h - hp + c2 * (vec_suma - 4.0 * h)) * amort;
	for (int i = 0; i < 8; i++) {
		if (i >= n_imp) {
			break;
		}
		vec2 d = (UV - imp[i].xy);
		float r = max(imp[i].w, 0.0001);
		hn += imp[i].z * exp(-dot(d, d) / (r * r));
	}
	if (mascara_activa > 0.5) {
		// Donde la simulación dice que no hay agua las ondas valen 0: no cruzan la tierra ni rebotan fuera de la orilla.
		vec2 mu = (zona.xy + UV * zona.z) / mascara_rect.zw;
		if (mu.x < 0.0 || mu.y < 0.0 || mu.x > 1.0 || mu.y > 1.0 || texture(mascara, mu).g < minima) {
			hn = 0.0;
			h = 0.0;
		}
	}
	if (borra > 0.5 || !(abs(hn) < 4.0) || !(abs(h) < 4.0)) {      // la negación también caza los valores que no son un número
		hn = 0.0;
		h = 0.0;
	}
	COLOR = vec4(hn, h, 0.0, 1.0);
}
"""

var _vp: Array[SubViewport] = []
var _mat: Array[ShaderMaterial] = []
var _actual: int = 0                    ## el viewport que escribió el último paso (su textura es el estado más reciente)
var _acum: float = 0.0
var _origen := Vector2.ZERO             ## esquina (x, z) de la zona en el mundo, siempre en múltiplos de un texel
var _desplaza := Vector2.ZERO
var _cola: Array = []                   ## [Vector4(u, v, fuerza, radio_uv)] por aplicar en el próximo paso
var _render: AguaRender3D = null
var _listo: bool = false
## 23/12/2026: las dos texturas nacen con lo que hubiera en la memoria de la tarjeta (medido: alturas de 65504 y 28 000 texels sin valor). Como cada paso lee el anterior, el agua recién mojada salía
## blanca de espuma medio minuto o para siempre, unas partidas sí y otras no. Estos fotogramas las dejan a cero antes del primer paso; los impulsos esperan en la cola.
const FOTOGRAMAS_LIMPIA: int = 3
var _limpia: int = FOTOGRAMAS_LIMPIA


func _ready() -> void:
	for i in range(2):
		var vp := SubViewport.new()
		vp.size = Vector2i(tam, tam)
		vp.use_hdr_2d = true                                      # RGBA16F: la altura va con signo
		vp.transparent_bg = false
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)
		var rect := ColorRect.new()
		rect.size = Vector2(tam, tam)
		var sh := Shader.new()
		sh.code = CODIGO
		var m := ShaderMaterial.new()
		m.shader = sh
		rect.material = m
		vp.add_child(rect)
		_vp.append(vp)
		_mat.append(m)
	_listo = true
	_origen = _origen_para(_punto_objetivo())


## Enchufa el dibujo del agua: cada fotograma se le pasa la textura de las ondas y dónde está la zona.
func conectar(render: AguaRender3D) -> void:
	_render = render


## La textura del estado más reciente (R = altura). AguaRender3D saca de ella la pendiente.
func textura() -> Texture2D:
	return _vp[_actual].get_texture() if _listo else null


## Esquina (x, z) de la zona en el mundo y su lado: lo que AguaRender3D necesita para colocar la textura.
func origen() -> Vector2:
	return _origen


## ECO EN CPU (3/12/2026, flotación tomada de IWS): la onda vive en la GPU y leerla de vuelta cuesta. Para que lo que flota
## se mezca cuando pasa una onda, cada impulso deja aquí un «eco»: un anillo que se abre a la velocidad de la onda y se apaga
## al mismo ritmo que ella (sale de `velocidad2`, `amortiguacion`, `lado`, `tam` y `pasos_por_segundo`). No es la ecuación
## de ondas (no rebota ni lo corta la orilla), solo su frente: una cresta y detrás un valle. Lo lee `altura_eco` (Flotador3D).
const ECO_VIDA_S: float = 4.0            ## s que dura un eco
const ECO_MAX: int = 32                  ## ecos a la vez (los más viejos se tiran)
const ECO_VALLE: float = 0.7             ## hondura del valle que va detrás de la cresta (fracción de la cresta)
## La última AguaOndas3D lista (la del nivel). Flotador3D la usa para levantar ondas al caer al agua.
static var actual: AguaOndas3D = null
static var _ecos: Array = []             ## [pos (Vector3), fuerza, radio, segundo de nacer (`_reloj`), velocidad u/s, apagado 1/s]
## 7/12: el reloj de los ecos es el del JUEGO (lo avanza `_process` de la `actual`), no el de la pared: antes, con el libro abierto (pausa), en cámara
## lenta o con --fixed-fps, el eco seguía su camino aunque el agua estuviera parada, y la onda «llegaba» antes o después de lo que se ve.
static var _reloj: float = 0.0


func _enter_tree() -> void:
	actual = self


func _exit_tree() -> void:
	if actual == self:
		actual = null


## Altura (u) que el eco de las ondas recientes levanta en `pos` ahora. 0 lejos de todo impulso.
static func altura_eco(pos: Vector3) -> float:
	var ahora: float = _reloj
	var h: float = 0.0
	for e in _ecos:
		var edad: float = ahora - float(e[3])
		if edad < 0.0 or edad > ECO_VIDA_S:
			continue
		var r: float = Vector2(pos.x - (e[0] as Vector3).x, pos.z - (e[0] as Vector3).z).length()
		var radio: float = float(e[2])
		var w: float = maxf(radio * 0.5, 0.25)
		var x: float = r - float(e[4]) * edad                       # > 0: aún no ha llegado; < 0: ya pasó
		var amp: float = float(e[1]) * exp(-float(e[5]) * edad) * sqrt(radio / maxf(r, radio))   # se reparte en un anillo cada vez más grande
		h += amp * (exp(-(x / w) * (x / w)) - ECO_VALLE * exp(-pow((x + 1.6 * w) / w, 2.0)))
	return h


## ESTELA EN V (3/12/2026, Pablo: «un rastro en V continuo en vez de un anillo en cada paso»). Lo que se mueve por el agua llama a
## `estela(id, pos, vel)` cada fotograma; aquí se guardan sus últimas posiciones (una cada ESTELA_CADA_S, hasta ESTELA_PUNTOS) con
## su edad y su rumbo, y cada fotograma se pasan al dibujo del agua (uniformes estela_* de agua_estela.gdshaderinc), que dibuja
## los dos brazos de la V. Caben 2 estelas a la vez: manda la `prioridad` (la jugadora 1, lo que flota 0) y luego la más reciente.
## Además, cada ESTELA_ONDA_CADA_U u recorridas suelta una onda pequeña (la superficie se riza detrás, no solo se pinta).
const ESTELA_CADA_S: float = 0.13
const ESTELA_PUNTOS: int = 7             ## guardados; el shader recibe además el punto de ahora (8 por estela)
const ESTELA_VIDA_S: float = 1.0         ## lo mismo que `estela_vida` del shader (se le pasa)
const ESTELA_VEL_MIN: float = 0.6        ## u/s: más despacio no hay estela (el paso suelta su anillo de siempre)
const ESTELA_ONDA_CADA_U: float = 0.45
const ESTELA_ONDA_FUERZA: float = 0.02
var _estelas: Dictionary = {}            ## id -> {"pts": [[x, z, segundo, rumbo]…], "pos": Vector3, "rumbo": float, "t": segundo de la última llamada, "prioridad": int, "recorrido": float}
var _estela_enviada: bool = false


## Lo que se mueve por el agua lo llama cada fotograma con su posición y su velocidad (u/s). Por debajo de ESTELA_VEL_MIN no deja rastro.
func estela(id: int, pos: Vector3, vel: Vector3, prioridad: int = 0) -> void:
	var vh := Vector2(vel.x, vel.z)
	if vh.length() < ESTELA_VEL_MIN:
		return
	var ahora: float = Time.get_ticks_msec() / 1000.0
	var e: Dictionary = _estelas.get(id, {})
	if e.is_empty():
		e = {"pts": [], "pos": pos, "rumbo": 0.0, "t": ahora, "prioridad": prioridad, "recorrido": 0.0}
		_estelas[id] = e
	var rumbo: float = vh.angle()
	e["recorrido"] = float(e["recorrido"]) + Vector2(pos.x - (e["pos"] as Vector3).x, pos.z - (e["pos"] as Vector3).z).length()
	e["pos"] = pos
	e["rumbo"] = rumbo
	e["t"] = ahora
	e["prioridad"] = prioridad
	var pts: Array = e["pts"]
	if pts.is_empty() or ahora - float(pts[0][2]) >= ESTELA_CADA_S:
		pts.push_front([pos.x, pos.z, ahora, rumbo])
		if pts.size() > ESTELA_PUNTOS:
			pts.pop_back()
	if float(e["recorrido"]) >= ESTELA_ONDA_CADA_U:
		e["recorrido"] = 0.0
		var atras: Vector3 = pos - Vector3(cos(rumbo), 0.0, sin(rumbo)) * 0.3
		impulso(atras, ESTELA_ONDA_FUERZA, 0.4)


## Los uniformes de la estela para el dibujo del agua (también los usan las pruebas): {"pts": Array de 16 Vector4, "cuantos": Vector2i}.
func datos_estela() -> Dictionary:
	var ahora: float = Time.get_ticks_msec() / 1000.0
	for id in _estelas.keys():
		var e: Dictionary = _estelas[id]
		var pts: Array = (e["pts"] as Array).filter(func(p): return ahora - float(p[2]) < ESTELA_VIDA_S)
		e["pts"] = pts
		if pts.is_empty():
			_estelas.erase(id)
	var ids: Array = _estelas.keys()
	ids.sort_custom(_antes_estela)
	var arr: Array = []
	arr.resize(16)
	arr.fill(Vector4.ZERO)
	var cuantos := Vector2i.ZERO
	for k in range(mini(ids.size(), 2)):
		var e: Dictionary = _estelas[ids[k]]
		var lista: Array = []
		if ahora - float(e["t"]) < 0.1:                   # aún se mueve: el vértice de la V va pegado a ella
			lista.append(Vector4((e["pos"] as Vector3).x, (e["pos"] as Vector3).z, 0.0, float(e["rumbo"])))
		for p in e["pts"]:
			if lista.size() >= 8:
				break
			lista.append(Vector4(float(p[0]), float(p[1]), ahora - float(p[2]), float(p[3])))
		for i in range(lista.size()):
			arr[k * 8 + i] = lista[i]
		cuantos[k] = lista.size()
	return {"pts": arr, "cuantos": cuantos}


func _antes_estela(a, b) -> bool:
	var ea: Dictionary = _estelas[a]
	var eb: Dictionary = _estelas[b]
	if int(ea["prioridad"]) != int(eb["prioridad"]):
		return int(ea["prioridad"]) > int(eb["prioridad"])
	return float(ea["t"]) > float(eb["t"])


func _enviar_estela() -> void:
	if _render == null:
		return
	if _estelas.is_empty():
		if _estela_enviada:
			_render.ajustar("estela_cuantos", Vector2i.ZERO)
			_estela_enviada = false
		return
	var d: Dictionary = datos_estela()
	_render.ajustar("estela_pts", d["pts"])
	_render.ajustar("estela_cuantos", d["cuantos"])
	_render.ajustar("estela_vida", ESTELA_VIDA_S)
	_estela_enviada = true


## Levanta una onda en `pos` (mundo). `fuerza` = altura en el centro (u), `radio` = alcance (u). Se aplica en el siguiente paso.
func impulso(pos: Vector3, fuerza: float, radio: float) -> void:
	var ahora: float = _reloj
	_ecos = _ecos.filter(func(e): return ahora - float(e[3]) <= ECO_VIDA_S)
	if _ecos.size() >= ECO_MAX:
		_ecos.pop_front()
	var c: float = sqrt(velocidad2) * (lado / float(tam)) * pasos_por_segundo
	var apaga: float = -log(clampf(amortiguacion, 0.5, 0.99999)) * pasos_por_segundo
	_ecos.append([pos, fuerza, radio, ahora, c, apaga])
	var uv := Vector2((pos.x - _origen.x) / lado, (pos.z - _origen.y) / lado)
	if uv.x < -0.1 or uv.y < -0.1 or uv.x > 1.1 or uv.y > 1.1:
		return                                                    # fuera de la zona: no se ve
	if _cola.size() >= 64:
		_cola.pop_front()
	_cola.append(Vector4(uv.x, uv.y, fuerza, radio / lado))


func _process(delta: float) -> void:
	if actual == self:
		_reloj += delta                  # 7/12: el reloj de los ecos (aunque no haya GPU para la onda: el eco vive en CPU)
	if not _listo:
		return
	# La zona sigue al objetivo en saltos de un texel entero (así las ondas no «tiemblan»).
	var o: Vector2 = _origen_para(_punto_objetivo())
	var texel: float = lado / float(tam)
	var salto: Vector2 = (o - _origen) / texel
	if absf(salto.x) >= 1.0 or absf(salto.y) >= 1.0:
		_desplaza += Vector2(roundf(salto.x), roundf(salto.y)) / float(tam)
		_origen += Vector2(roundf(salto.x), roundf(salto.y)) * texel
	if _limpia > 0:
		_limpia -= 1
		for i in 2:
			_mat[i].set_shader_parameter("borra", 1.0 if _limpia > 0 else 0.0)
			if _limpia > 0:
				_vp[i].render_target_update_mode = SubViewport.UPDATE_ONCE
		if _limpia > 0:
			return
	_acum += delta
	var n: int = mini(int(_acum * pasos_por_segundo), 4)          # nunca más de 4 pasos por fotograma (evita la espiral)
	_acum = minf(_acum, 4.0 / pasos_por_segundo)
	if n > 0:
		_acum -= float(n) / pasos_por_segundo
	for k in range(n):
		_paso()
	if _render != null:
		_render.fuente_ondas(textura(), _origen, lado, fuerza_dibujo)
	_enviar_estela()


func _paso() -> void:
	var dst: int = 1 - _actual
	var src: int = _actual
	var m: ShaderMaterial = _mat[dst]
	m.set_shader_parameter("estado", _vp[src].get_texture())
	m.set_shader_parameter("desplaza", _desplaza)
	m.set_shader_parameter("c2", velocidad2)
	m.set_shader_parameter("amort", amortiguacion)
	var arr: Array = []
	var n: int = mini(_cola.size(), MAX_IMPULSOS)
	for i in range(MAX_IMPULSOS):
		arr.append(_cola[i] if i < n else Vector4(0, 0, 0, 0.001))
	m.set_shader_parameter("imp", arr)
	m.set_shader_parameter("n_imp", n)
	_cola = _cola.slice(n)
	var sim: AguaSim3D = _render.sim if _render != null else null
	var datos: Texture2D = _render.textura_datos() if _render != null else null
	if sim != null and datos != null:
		m.set_shader_parameter("mascara", datos)
		m.set_shader_parameter("mascara_rect", Vector4(0.0, 0.0, float(sim.w) * sim.l, float(sim.h) * sim.l))
		m.set_shader_parameter("zona", Vector3(_origen.x, _origen.y, lado))
		m.set_shader_parameter("mascara_activa", 1.0)
	_desplaza = Vector2.ZERO                                      # el desplazamiento se aplica una sola vez
	_vp[dst].render_target_update_mode = SubViewport.UPDATE_ONCE
	_actual = dst


## El punto del mundo en el que se centra la zona.
func _punto_objetivo() -> Vector3:
	if objetivo == null:
		return global_position
	if objetivo is Camera3D:
		var cam := objetivo as Camera3D
		var d: Vector3 = -cam.global_transform.basis.z
		if absf(d.y) > 0.0001:
			var t: float = (nivel_y - cam.global_position.y) / d.y
			if t > 0.0:
				return cam.global_position + d * t
	return objetivo.global_position


## Esquina de la zona para un centro dado, redondeada a texels.
func _origen_para(centro: Vector3) -> Vector2:
	var texel: float = lado / float(tam)
	return Vector2(roundf((centro.x - lado * 0.5) / texel), roundf((centro.z - lado * 0.5) / texel)) * texel
