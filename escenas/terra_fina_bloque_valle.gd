extends Node
## EL VALLE DE GIAMONIOS COMO BLOQUE: lo que hace falta para colgar el valle de cualquier nivel (escenas/terra_fina_valle.gd, el valle
## suelto, y escenas/terra_fina_unida.gd, Terra Fina entera). No se lanza solo.
##
##   var valle := Valle.new()            # preload de este guion
##   add_child(valle)
##   valle.leer_suelo()                  # la rejilla medida (arte/terra_fina_pueblo/valle_suelo.res)
##   valle.anfitrion = self              # el nivel
##   valle.origen = …                    # dónde cae en el mundo el (0, 0, 0) de la maqueta del valle
##   valle.relieve = _relieve            # la altura que pisa Mid en un punto del mundo (la del nivel)
##   valle.montar_maqueta(true)          # cuelga el nodo «Valle» del anfitrión
##   valle.cerrar()                      # barreras (no vacía `Terreno3D.jambas`: eso lo decide el nivel)
##
## También hace de `nivel_raiz` de los miradores (escenas/terra_fina_mirador.gd) cuando el nivel no lo es: todo lo que piden va en
## coordenadas del valle, y las propiedades de la cámara se leen y escriben en el anfitrión.

const CARPETA := "res://arte/terra_fina_pueblo/"
const PARTES: Array[String] = ["aldea", "naturaleza", "titan", "horizonte"]
const ESCALA := 1.0 / 2.2
const Comun := preload("res://escenas/terra_fina_comun.gd")
const Recorte := preload("res://escenas/terra_fina_recorte.gd")
## Aquí el suelo no es llano: no se recorta nada que mire hacia arriba a la altura de sus pies (su pecho menos 0,8) ± 0,5 u.
const REGLA_SUELO := "bool tf_suelo = tf_arriba > 0.6 && abs(tf_y - (oc_jugador.y - 0.8)) < 0.5;"
## Las barreras: cuántas filas de nodos sin pisar se cierran alrededor de lo pisable y hasta dónde llega cada una desde su nodo (u).
const FILAS_BARRERA := 2
const ALCANCE_BARRERA := 0.082
const RADIO_VECINO := 0.5           ## m de maqueta: a cuánto de un vecino se queda el centro de la jugadora
## Luz del día.
const COLOR_AMBIENTE := Color("c7ddff")
const ENERGIA_AMBIENTE := 0.58
const COLOR_SOL := Color("ffe4bf")
const ENERGIA_SOL := 1.1
const COLOR_NIEBLA := Color("96b5ce")
const DENSIDAD_NIEBLA := 0.0022
const EXPOSICION := 0.85
const SOMBRA_HASTA := 34.0
## Las matas y flores de Meshy (miles de triángulos cada una) no proyectan sombra: de este tamaño para abajo (m de maqueta) y de estos
## triángulos para arriba. Las copas de los árboles (hojas de pocos triángulos) sí.
const SOMBRA_DESDE := 2.0
const SOMBRA_TRIS := 5000
const NADA := -1000.0
## Lo que los miradores leen y escriben de la cámara del nivel.
const DEL_ANFITRION: Array[StringName] = [&"_giro_cam", &"_yaw_vista", &"cp_apunte", &"_pies_suave", &"_camara_salto", &"_camara"]

var anfitrion: Node3D
var origen := Vector3.ZERO          ## dónde cae el (0, 0, 0) de la maqueta
var relieve: Callable               ## p (mundo) -> lo que sube el suelo del juego ahí
var alto := 0.0                     ## la altura del suelo del juego en el nivel (`ALTO`)
var recorte: Recorte
var raiz: Node3D                    ## el nodo «Valle»
var origen_rejilla := Vector2.ZERO  ## (x, z) del mundo que trae la rejilla: donde cae el valle suelto
var minima := 0.0                   ## lo más bajo que se pisa (maqueta)
var _cielo: Sky
# La rejilla medida.
var _rej_x0 := 0.0
var _rej_z0 := 0.0
var _rej_paso := 0.25
var _rej_ancho := 0
var _rej_fondo := 0
var _rej_alturas := PackedFloat32Array()    ## NADA donde no se pisa
var _rej_llenas := PackedFloat32Array()     ## lo mismo, con el nodo pisable más próximo donde no se pisa (para interpolar)


func _get(propiedad: StringName) -> Variant:
	if anfitrion != null and DEL_ANFITRION.has(propiedad):
		return anfitrion.get(propiedad)
	return null


func _set(propiedad: StringName, valor: Variant) -> bool:
	if anfitrion == null or not DEL_ANFITRION.has(propiedad):
		return false
	anfitrion.set(propiedad, valor)
	return true


func leer_suelo() -> void:
	var r: Resource = load(CARPETA + "valle_suelo.res")
	_rej_x0 = r.get_meta("x0")
	_rej_z0 = r.get_meta("z0")
	_rej_paso = r.get_meta("paso")
	_rej_ancho = r.get_meta("ancho")
	_rej_fondo = r.get_meta("fondo")
	minima = r.get_meta("minima")
	_rej_alturas = r.get_meta("alturas")
	origen_rejilla = r.get_meta("origen")
	_rej_llenas = _rej_alturas.duplicate()
	var cola := PackedInt32Array()
	for i in _rej_llenas.size():
		if _rej_llenas[i] > NADA:
			cola.append(i)
	var k := 0
	while k < cola.size():
		var i := cola[k]
		k += 1
		var x := i % _rej_ancho
		for v: int in [i - 1 if x > 0 else -1, i + 1 if x < _rej_ancho - 1 else -1, i - _rej_ancho, i + _rej_ancho]:
			if v >= 0 and v < _rej_llenas.size() and _rej_llenas[v] <= NADA:
				_rej_llenas[v] = _rej_llenas[i]
				cola.append(v)


## Cota pisable (maqueta) en el nodo (i, j); -1000 si no se pisa.
func altura_nodo(i: int, j: int) -> float:
	if i < 0 or j < 0 or i >= _rej_ancho or j >= _rej_fondo:
		return NADA
	return _rej_alturas[j * _rej_ancho + i]


func nodo_xz(i: int, j: int) -> Vector2:
	return Vector2(_rej_x0 + i * _rej_paso, _rej_z0 + j * _rej_paso)


func tamano_rejilla() -> Vector2i:
	return Vector2i(_rej_ancho, _rej_fondo)


## Cota (maqueta) que se pisa en (x, z) de la maqueta: interpolada entre los cuatro nodos.
func altura_maqueta(x: float, z: float) -> float:
	var fx := clampf((x - _rej_x0) / _rej_paso, 0.0, _rej_ancho - 1.001)
	var fz := clampf((z - _rej_z0) / _rej_paso, 0.0, _rej_fondo - 1.001)
	var i := int(fx)
	var j := int(fz)
	var k := j * _rej_ancho + i
	var arriba := lerpf(_rej_llenas[k], _rej_llenas[k + 1], fx - i)
	var abajo := lerpf(_rej_llenas[k + _rej_ancho], _rej_llenas[k + _rej_ancho + 1], fx - i)
	return lerpf(arriba, abajo, fz - j)


## Coordenadas de la maqueta → punto del mundo del juego.
func de_maqueta(p: Vector3) -> Vector3:
	return origen + p * ESCALA


## (x, z) de la maqueta → punto a ras del suelo del juego (sin el relieve).
func punto_maqueta(x: float, z: float) -> Vector3:
	return Vector3(origen.x + x * ESCALA, alto, origen.z + z * ESCALA)


## (x, z) de la maqueta → donde van los pies.
func suelo_maqueta(x: float, z: float) -> Vector3:
	var p := punto_maqueta(x, z)
	p.y += float(relieve.call(p))
	return p


## Punto del mundo → (x, z) de la maqueta.
func en_maqueta(p: Vector3) -> Vector2:
	return Vector2((p.x - origen.x) / ESCALA, (p.z - origen.z) / ESCALA)


func jugadora() -> Node3D:
	var lanzador: Variant = anfitrion.get("_cp_lanz")
	return lanzador.jugador as Node3D if lanzador != null else null


func cerrar_recorte() -> void:
	if recorte != null:
		recorte.cerrar()


## Cuelga la maqueta del anfitrión. `retocar(raiz)` se llama con las escenas ya montadas y antes de preparar sombras y recorte (para
## quitar o añadir geometría).
func montar_maqueta(con_lejos: bool, retocar: Callable = Callable()) -> void:
	raiz = Node3D.new()
	raiz.name = "Valle"
	raiz.position = origen
	raiz.scale = Vector3.ONE * ESCALA
	anfitrion.add_child(raiz)
	for parte in PARTES:
		if not con_lejos and (parte == "titan" or parte == "horizonte"):
			continue
		raiz.add_child((load(CARPETA + "valle_" + parte + ".scn") as PackedScene).instantiate())
	if retocar.is_valid():
		retocar.call(raiz)
	_aligerar_sombras()
	recorte = Recorte.new(REGLA_SUELO)
	recorte.anadir(raiz)
	for ap: AnimationPlayer in raiz.find_children("*", "AnimationPlayer", true, false):
		for clip in ap.get_animation_list():
			if "idle" in clip.to_lower():
				ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				ap.play(clip)
				break


## El sol pinta otra vez en su mapa de sombras todo lo que proyecta, y las matas, flores y piedras sueltas suman millones de triángulos.
## Siguen dibujándose igual; solo dejan de proyectar sombra.
func _aligerar_sombras() -> void:
	for mm: MultiMeshInstance3D in raiz.find_children("*", "MultiMeshInstance3D", true, false):
		var multi := mm.multimesh
		if multi.instance_count == 0 or multi.mesh == null:
			continue
		var triangulos := 0
		var malla := multi.mesh as ArrayMesh
		if malla != null:
			for s in malla.get_surface_count():
				triangulos += malla.surface_get_array_index_len(s) / 3
		var tam := multi.mesh.get_aabb().size * multi.get_instance_transform(0).basis.get_scale().abs()
		if triangulos >= SOMBRA_TRIS and tam[tam.max_axis_index()] <= SOMBRA_DESDE:
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lo que no se pisa se cierra con círculos que solo frenan a la jugadora. La rejilla ya está medida con el centro de Mid, así que el radio
## es negativo: la distancia a la que frena (`radio + MARGEN_HUELLA`) cubre justo los huecos entre nodos.
func cerrar() -> void:
	var radio := ALCANCE_BARRERA - Terreno3D.MARGEN_HUELLA
	for j in _rej_fondo:
		for i in _rej_ancho:
			if _rej_alturas[j * _rej_ancho + i] > NADA or not _junto_a_suelo(i, j):
				continue
			var q := nodo_xz(i, j)
			var p := punto_maqueta(q.x, q.y)
			var circulo := Vector3(p.x, p.z, radio)
			var vistas: Dictionary = {}
			for dx: float in [-ALCANCE_BARRERA, ALCANCE_BARRERA]:
				for dz: float in [-ALCANCE_BARRERA, ALCANCE_BARRERA]:
					var c := Terreno3D.celda_de(p + Vector3(dx, 0.0, dz))
					if vistas.has(c):
						continue
					vistas[c] = true
					if not Terreno3D.jambas.has(c):
						Terreno3D.jambas[c] = []
					(Terreno3D.jambas[c] as Array).append(circulo)
	# Los vecinos de adorno.
	for v: Node in raiz.find_children("Vecino_*", "Node3D", true, false):
		var p := (v as Node3D).position
		Comun.barrera(punto_maqueta(p.x, p.z), punto_maqueta(p.x, p.z), RADIO_VECINO * ESCALA - Terreno3D.MARGEN_HUELLA)


func _junto_a_suelo(i: int, j: int) -> bool:
	for dj in range(-FILAS_BARRERA, FILAS_BARRERA + 1):
		for di in range(-FILAS_BARRERA, FILAS_BARRERA + 1):
			if altura_nodo(i + di, j + dj) > NADA:
				return true
	return false


## Las luces de la maqueta, a la escala del juego.
func ajustar_luces() -> void:
	for luz: OmniLight3D in raiz.find_children("*", "OmniLight3D", true, false):
		# El alcance de una luz no se escala con la raíz: se pasa a mano.
		luz.omni_range *= ESCALA
		luz.light_energy *= 0.5
		luz.light_specular = 0.1


## Día claro: el cielo de nubes de la maqueta, ambiente azulado, sol cálido con sombras y una niebla leve para las montañas.
func poner_ambiente(env: Environment, sol: DirectionalLight3D) -> void:
	if _cielo == null:
		var sombreador := Shader.new()
		sombreador.code = CIELO
		var material := ShaderMaterial.new()
		material.shader = sombreador
		_cielo = Sky.new()
		_cielo.sky_material = material
		_cielo.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = _cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = COLOR_AMBIENTE
	env.ambient_light_energy = ENERGIA_AMBIENTE
	env.fog_enabled = true
	env.fog_light_color = COLOR_NIEBLA
	env.fog_density = DENSIDAD_NIEBLA
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = EXPOSICION
	sol.rotation_degrees = Vector3(-41.0, 43.0, 0.0)
	sol.light_color = COLOR_SOL
	sol.light_energy = ENERGIA_SOL
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = SOMBRA_HASTA


## El cielo de la maqueta (`v_clouds`).
const CIELO := """shader_type sky;
render_mode disable_fog;
float h(vec2 p){vec3 a=fract(vec3(p.xyx)*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
float cloud(vec2 v){float s=0.;float w=.56;for(int j=0;j<6;j++){s+=w*n(v);w*=.51;v=mat2(vec2(1.62,1.22),vec2(-1.22,1.62))*v+.86;}return s;}
void sky(){
	vec3 d=EYEDIR;
	float y=max(.015,d.y);
	vec3 grad=mix(vec3(.944,.815,.634),vec3(.265,.516,.751),smoothstep(.02,.42,y));
	grad=mix(grad,vec3(.079,.247,.514),smoothstep(.36,.88,y));
	vec2 p=d.xz/(y+.096)*vec2(1.63,2.1)+vec2(8.13,5.6);
	float a=cloud(p+n(p*.68)*.58);
	float v=cloud(p+vec2(.079,.17));
	float cover=smoothstep(.528,.657,a);
	vec3 cloud_tone=mix(vec3(.62,.656,.731),vec3(1.,.945,.84),smoothstep(.45,.72,a+(a-v)*.58));
	COLOR=mix(grad,cloud_tone,cover*.91)+vec3(.05,.037,.021)*pow(max(0.,dot(d,normalize(vec3(.48,.45,-.66)))),6.);
	// Por debajo del horizonte (lo que la cámara A ve más allá del borde del valle): bruma, no las nubes estiradas.
	COLOR=mix(COLOR,vec3(.42,.55,.6),smoothstep(.01,-.09,d.y));
	// Los colores son de pantalla (la maqueta iba en compatibilidad): a lineal.
	COLOR=pow(COLOR,vec3(2.2));
}
"""
