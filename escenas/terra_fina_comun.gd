extends RefCounted
## Lo que comparten los niveles de Terra Fina sacados de la maqueta de Codex (escenas/terra_fina_plaza.gd y terra_fina_casa_mid.gd):
## barreras que solo frenan a la jugadora, la lámina de estados del suelo y las puertas entre niveles. No se lanza solo.

const PLAZA := "TerraFinaPlaza"
const CASA := "TerraFinaCasaMid"
const VALLE := "TerraFinaValle"
## Terra Fina entera, andando del valle a la Mourindade (escenas/terra_fina_unida.gd). Al darse de alta se pone también como `PLAZA`.
const UNIDA := "TerraFinaUnida"
const PARTIDAS := "user://partidas_prototipo_terrafina/"


## Alta de los niveles para poder viajar entre ellos sin tocar `Niveles.ESCENAS`. Los prototipos no escriben en la partida de verdad.
## La de `PLAZA` no se pisa si ya la hay: así, al salir de la casa de Mid, se vuelve al nivel que la dio de alta (la plaza suelta o la unida).
static func dar_de_alta() -> void:
	if not Niveles.registro_extra.has(PLAZA):
		Niveles.registrar(PLAZA, "res://escenas/PrototipoTerraFinaPlaza.tscn")
	Niveles.registrar(UNIDA, "res://escenas/PrototipoTerraFinaUnida.tscn")
	Niveles.registrar(CASA, "res://escenas/PrototipoTerraFinaCasaMid.tscn")
	Niveles.registrar(VALLE, "res://escenas/PrototipoTerraFinaValle.tscn")
	if Partida.carpeta == Partida.CARPETA_DEFECTO:
		Partida.carpeta = PARTIDAS


## Entrar y salir de la casa no es «dejar un nivel atrás»: se quita el resumen que saca el viaje. (Lo limpio sería apuntar los dos niveles
## en `Niveles.SUBNIVELES`, que está en un archivo del juego.)
static func sin_resumen() -> void:
	if ResumenNivel.activo != null and is_instance_valid(ResumenNivel.activo):
		ResumenNivel.activo.queue_free()


## Tramo de `pa` a `pb` (mundo) con radio `r`, apuntado en cada casilla a la que llega. Son `Terreno3D.jambas`: los hechizos pasan.
static func barrera(pa: Vector3, pb: Vector3, r: float) -> void:
	var pasos := maxi(1, ceili(pa.distance_to(pb) / 0.25))
	var alcance := r + Terreno3D.MARGEN_HUELLA
	for i in range(pasos + 1):
		var p := pa.lerp(pb, float(i) / float(pasos))
		var circulo := Vector3(p.x, p.z, r)
		var vistas: Dictionary = {}
		for dx: float in [-alcance, alcance]:
			for dz: float in [-alcance, alcance]:
				var c := Terreno3D.celda_de(p + Vector3(dx, 0.0, dz))
				if vistas.has(c):
					continue
				vistas[c] = true
				if not Terreno3D.jambas.has(c):
					Terreno3D.jambas[c] = []
				(Terreno3D.jambas[c] as Array).append(circulo)


## Borra de `Terreno3D.jambas` los círculos cuyo centro (x, z del mundo) cumpla `dentro(Vector2) -> bool`. Abre un paso en una barrera.
static func quitar_barreras(dentro: Callable) -> int:
	var quitados := 0
	for c in Terreno3D.jambas:
		var lista: Array = Terreno3D.jambas[c]
		for i in range(lista.size() - 1, -1, -1):
			var h: Vector3 = lista[i]
			if bool(dentro.call(Vector2(h.x, h.y))):
				lista.remove_at(i)
				quitados += 1
	return quitados


## Lámina transparente sobre el suelo de la maqueta (solo en las casillas R y S) que enseña el estado oficial de cada casilla.
## El nivel le pasa cada fotograma el `estado_juego` del suelo del juego, que aquí no se dibuja.
static func lamina_estados(lado: int, s: float, alto: float, relieve: Callable) -> MeshInstance3D:
	var sombreador := Shader.new()
	sombreador.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D estado_juego : hint_default_black, filter_linear, repeat_disable;
uniform float lado_u;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 ruido=vec2(n(wp.xz*2.3),n(wp.xz*2.3+17.0))-0.5;
	vec4 e=texture(estado_juego,(wp.xz+ruido*0.7)/lado_u);
	float quemado=smoothstep(0.35,0.65,e.r);
	float mojado=smoothstep(0.2,0.55,e.g);
	float helado=smoothstep(0.2,0.55,e.b);
	vec3 c=vec3(0.03,0.06,0.12); float a=mojado*0.62; float rug=mix(0.9,0.06,mojado);
	c=mix(c,vec3(0.02,0.015,0.01),quemado); a=max(a,quemado*(0.65+0.25*n(wp.xz*5.0)));
	c=mix(c,vec3(0.70,0.86,0.95),helado); a=max(a,helado*0.6); rug=mix(rug,0.1,helado);
	ALBEDO=c; ALPHA=a; ROUGHNESS=rug; SPECULAR=0.7;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sombreador
	mat.render_priority = 1
	mat.set_shader_parameter("lado_u", s * float(lado))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TROZOS := 10
	var paso := s / float(TROZOS)
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if Terreno3D.letra_de(c) != "R" and Terreno3D.letra_de(c) != "S":
				continue
			for j in TROZOS:
				for i in TROZOS:
					var esquinas: Array[Vector3] = []
					for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						var p := Vector3(x * s + (i + d.x) * paso, alto, y * s + (j + d.y) * paso)
						p.y += 0.035 + (float(relieve.call(p)) if relieve.is_valid() else 0.0)
						esquinas.append(p)
					for k: int in [0, 1, 2, 0, 2, 3]:
						st.set_normal(Vector3.UP)
						st.add_vertex(esquinas[k])
	var lamina := MeshInstance3D.new()
	lamina.name = "EstadosSobreEmpedrado"
	lamina.mesh = st.commit()
	lamina.material_override = mat
	lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamina


## Tras un viaje: lleva a la jugadora a `p`, mirando hacia `dir`. Hay que mover el Jugador3D y su figura (`pj`), y es también su reaparición.
static func llegar(raiz: Node, p: Vector3, dir: Vector3) -> void:
	var lanzador := raiz.get_tree().get_first_node_in_group("spellcaster")
	if lanzador == null:
		return
	var jugadora := lanzador.get("jugador") as Node3D
	var figura := jugadora.get("pj") as Node3D
	jugadora.position = p
	jugadora.set("puntos_inicio", p)
	jugadora.call("mirar_hacia", dir)
	if figura != null:
		figura.position = p
		figura.call("mirar", dir, 1.0)


## Puerta entre niveles: dispara la pieza `salida` (modo=usar) cuando la jugadora entra en el hueco de la puerta, que es mucho más
## pequeño que la casilla. Nace desarmada: hay que haber estado fuera del hueco. La E de la pieza sigue valiendo.
class Puerta extends Node:
	var nivel_raiz: Node
	var salida: String
	var dentro: Callable          ## p (mundo) -> bool
	var _armada := false

	func _process(_delta: float) -> void:
		var jugadora := nivel_raiz.get("_jugador") as Node3D
		if jugadora == null or Niveles.en_curso:
			return
		if not bool(dentro.call(jugadora.position)):
			_armada = true
			return
		if not _armada:
			return
		var sa := nivel_raiz.find_child(salida, true, false) as SalidaNivel3D
		if sa != null:
			_armada = false
			sa.usar()
