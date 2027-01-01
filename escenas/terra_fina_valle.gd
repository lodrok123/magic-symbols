extends "res://presentacion/camara_perspectiva_3d.gd"
## TERRA FINA, EL VALLE DE GIAMONIOS (31/12/2026): la zona exterior de la maqueta de Codex (titán, templo, plaza, río con dos puentes, casas,
## terrazas y corredores altos) andando con la jugadora y la cámara A. Escena: escenas/PrototipoTerraFinaValle.tscn
## (tools\probar_terrafina_valle.cmd).
##
##   · lo que se ve  = arte/terra_fina_pueblo/valle_{aldea,naturaleza,titan,horizonte}.scn (herramientas/terra_fina_codex/exportar_valle.py);
##   · lo pisable    = la rejilla que el exportador mide con la cápsula de la maqueta (valle_suelo.res): de ella salen las alturas
##                     (`Terreno3D.perfil_relieve`), las barreras (`Terreno3D.jambas`) y el mapa de letras TerraFinaValle.txt;
##   · lo que tapa a Mid se abre alrededor de ella (terra_fina_recorte.gd);
##   · el titán se ve desde los miradores y al cruzar el río por primera vez (terra_fina_mirador.gd): la cámara A no lo enseña;
##   · al sureste se baja a la Mourindade (TerraFinaPlaza).
##
## El río es solo imagen: no es agua del juego.

const CARPETA := "res://arte/terra_fina_pueblo/"
const PARTES: Array[String] = ["aldea", "naturaleza", "titan", "horizonte"]
## La misma escala que la ciudad: 1/2,2, uniforme en los tres ejes.
const ESCALA := 1.0 / 2.2
const Comun := preload("res://escenas/terra_fina_comun.gd")
const Recorte := preload("res://escenas/terra_fina_recorte.gd")
const Mirador := preload("res://escenas/terra_fina_mirador.gd")
## Aquí el suelo no es llano: no se recorta nada que mire hacia arriba a la altura de sus pies (su pecho menos 0,8) ± 0,5 u.
const REGLA_SUELO := "bool tf_suelo = tf_arriba > 0.6 && abs(tf_y - (oc_jugador.y - 0.8)) < 0.5;"
## Entrada sur del valle (maqueta).
const INICIO_MAQUETA := Vector2(4.0, 17.8)
## La casa-cantera «Descenso a la Mourindade»: se entra por el hueco de su puerta; al salir se aparece delante, mirando al sur.
const LLEGADA_CIUDAD := Vector2(19.0, 15.0)
const PUERTA_X := 19.0
const PUERTA_Z := Vector2(12.0, 12.9)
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

## Sin el horizonte ni el titán (para medir qué cuestan).
@export var con_lejos: bool = true
## Terra Fina es de antes del Canouro: sin el Brazal en la mochila no hay Brazal en el antebrazo ni guardia.
var pide_brazal := true
## En el pueblo no se lanzan hechizos.
var sin_hechizos := true

var origen := Vector3.ZERO          ## dónde cae el (0, 0, 0) de la maqueta
var recorte: Recorte
var miradores: Node
var _raiz_tf: Node3D
var _llega_de_la_ciudad := false
var _cielo: Sky
# La rejilla medida.
var _rej_x0 := 0.0
var _rej_z0 := 0.0
var _rej_paso := 0.25
var _rej_ancho := 0
var _rej_fondo := 0
var _rej_minima := 0.0
var _rej_alturas := PackedFloat32Array()    ## NADA donde no se pisa
var _rej_llenas := PackedFloat32Array()     ## lo mismo, con el nodo pisable más próximo donde no se pisa (para interpolar)
const NADA := -1000.0


func _ready() -> void:
	Comun.dar_de_alta()
	_llega_de_la_ciudad = Niveles.entrada_pendiente == "ciudad"
	if _llega_de_la_ciudad:
		Comun.sin_resumen()
	_leer_suelo()
	super._ready()
	_ocultar_dibujo_del_juego()
	_montar_maqueta()
	Terreno3D.perfil_relieve = _relieve
	_cerrar()
	_montar_luces()
	_montar_puerta()
	_colocar_jugadora(INICIO_MAQUETA)
	miradores = Mirador.new()
	miradores.nivel_raiz = self
	add_child(miradores)
	_hud_oculto = true


func _exit_tree() -> void:
	Terreno3D.perfil_relieve = Callable()
	Terreno3D.jambas.clear()
	super._exit_tree()


func _process(delta: float) -> void:
	super._process(delta)
	if recorte != null and _jugador != null and (miradores == null or not (miradores.camara as Camera3D).current):
		recorte.abrir(get_viewport().get_camera_3d(), _jugador.position + Vector3(0.0, 0.8, 0.0))
	# El viaje ya ha puesto a la jugadora en el centro de la casilla de la entrada: se lleva delante de la puerta, con la pantalla en negro.
	if _llega_de_la_ciudad and Niveles.entrada_pendiente == "" and _jugador != null:
		_llega_de_la_ciudad = false
		_montar_ambiente()      # el viaje acaba de reponer la luz de la zona
		var p := suelo_maqueta(LLEGADA_CIUDAD.x, LLEGADA_CIUDAD.y)
		Comun.llegar(self, p, Vector3(0.0, 0.0, 1.0))
		_pies_suave = p
		_camara_salto = true


## Coordenadas de la maqueta → punto del mundo del juego.
func de_maqueta(p: Vector3) -> Vector3:
	return origen + p * ESCALA


## (x, z) de la maqueta → punto a ras del suelo del juego (sin el relieve).
func punto_maqueta(x: float, z: float) -> Vector3:
	return Vector3(origen.x + x * ESCALA, ALTO, origen.z + z * ESCALA)


## (x, z) de la maqueta → donde van los pies.
func suelo_maqueta(x: float, z: float) -> Vector3:
	var p := punto_maqueta(x, z)
	p.y += _relieve(p)
	return p


## Punto del mundo → (x, z) de la maqueta.
func en_maqueta(p: Vector3) -> Vector2:
	return Vector2((p.x - origen.x) / ESCALA, (p.z - origen.z) / ESCALA)


## La jugadora (Jugador3D, con su figura en `pj`); `_jugador`, de la maqueta, es solo la figura.
func jugadora() -> Node3D:
	return _cp_lanz.jugador as Node3D if _cp_lanz != null else null


func cerrar_recorte() -> void:
	if recorte != null:
		recorte.cerrar()


func _leer_suelo() -> void:
	var r: Resource = load(CARPETA + "valle_suelo.res")
	_rej_x0 = r.get_meta("x0")
	_rej_z0 = r.get_meta("z0")
	_rej_paso = r.get_meta("paso")
	_rej_ancho = r.get_meta("ancho")
	_rej_fondo = r.get_meta("fondo")
	_rej_minima = r.get_meta("minima")
	_rej_alturas = r.get_meta("alturas")
	var o: Vector2 = r.get_meta("origen")
	# Lo más bajo que se pisa queda a ras del suelo del juego: el juego no deja pasar a una casilla cuyo suelo esté más alto que los pies.
	origen = Vector3(o.x, ALTO - _rej_minima * ESCALA, o.y)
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


## Altura que pisa la jugadora sobre el suelo del juego (u): interpolada entre los cuatro nodos.
func _relieve(p: Vector3) -> float:
	var fx := clampf(((p.x - origen.x) / ESCALA - _rej_x0) / _rej_paso, 0.0, _rej_ancho - 1.001)
	var fz := clampf(((p.z - origen.z) / ESCALA - _rej_z0) / _rej_paso, 0.0, _rej_fondo - 1.001)
	var i := int(fx)
	var j := int(fz)
	var k := j * _rej_ancho + i
	var arriba := lerpf(_rej_llenas[k], _rej_llenas[k + 1], fx - i)
	var abajo := lerpf(_rej_llenas[k + _rej_ancho], _rej_llenas[k + _rej_ancho + 1], fx - i)
	return (lerpf(arriba, abajo, fz - j) - _rej_minima) * ESCALA


## La maqueta del juego dibuja suelo, muros y adornos a partir de las letras: aquí todo eso lo pone la maqueta de Codex.
func _ocultar_dibujo_del_juego() -> void:
	_props.visible = false
	for hijo in get_children():
		_ocultar_si_es_del_juego(hijo)
	child_entered_tree.connect(_ocultar_si_es_del_juego, CONNECT_DEFERRED)


func _ocultar_si_es_del_juego(hijo: Node) -> void:
	var nombre := String(hijo.name)
	if hijo is MultiMeshInstance3D or (hijo is Node3D and (nombre == "Precipicio" or nombre == "Hierba" or nombre.begins_with("Bordes"))):
		(hijo as Node3D).visible = false


func _montar_maqueta() -> void:
	_raiz_tf = Node3D.new()
	_raiz_tf.name = "Valle"
	_raiz_tf.position = origen
	_raiz_tf.scale = Vector3.ONE * ESCALA
	add_child(_raiz_tf)
	for parte in PARTES:
		if not con_lejos and (parte == "titan" or parte == "horizonte"):
			continue
		_raiz_tf.add_child((load(CARPETA + "valle_" + parte + ".scn") as PackedScene).instantiate())
	_aligerar_sombras()
	recorte = Recorte.new(REGLA_SUELO)
	recorte.anadir(_raiz_tf)
	for ap: AnimationPlayer in _raiz_tf.find_children("*", "AnimationPlayer", true, false):
		for clip in ap.get_animation_list():
			if "idle" in clip.to_lower():
				ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				ap.play(clip)
				break


## El sol pinta otra vez en su mapa de sombras todo lo que proyecta, y las matas, flores y piedras sueltas suman millones de triángulos.
## Siguen dibujándose igual; solo dejan de proyectar sombra.
func _aligerar_sombras() -> void:
	for mm: MultiMeshInstance3D in _raiz_tf.find_children("*", "MultiMeshInstance3D", true, false):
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
func _cerrar() -> void:
	Terreno3D.jambas.clear()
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
	for v: Node in _raiz_tf.find_children("Vecino_*", "Node3D", true, false):
		var p := (v as Node3D).position
		Comun.barrera(punto_maqueta(p.x, p.z), punto_maqueta(p.x, p.z), RADIO_VECINO * ESCALA - Terreno3D.MARGEN_HUELLA)


func _junto_a_suelo(i: int, j: int) -> bool:
	for dj in range(-FILAS_BARRERA, FILAS_BARRERA + 1):
		for di in range(-FILAS_BARRERA, FILAS_BARRERA + 1):
			if altura_nodo(i + di, j + dj) > NADA:
				return true
	return false


## La bajada a la ciudad: se entra andando hasta el hueco de la puerta (o con E).
func _montar_puerta() -> void:
	var puerta := Comun.Puerta.new()
	puerta.name = "PuertaCiudad"
	puerta.nivel_raiz = self
	puerta.salida = "a_ciudad"
	puerta.dentro = func(p: Vector3) -> bool:
		var m := en_maqueta(p)
		return absf(m.x - PUERTA_X) < 0.6 and m.y > PUERTA_Z.x and m.y < PUERTA_Z.y
	add_child(puerta)


## Día claro: el cielo de nubes de la maqueta, ambiente azulado, sol cálido con sombras y una niebla leve para las montañas.
func _montar_ambiente() -> void:
	if _cielo == null:
		var sombreador := Shader.new()
		sombreador.code = CIELO
		var material := ShaderMaterial.new()
		material.shader = sombreador
		_cielo = Sky.new()
		_cielo.sky_material = material
		_cielo.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = _cielo
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = COLOR_AMBIENTE
	_env.ambient_light_energy = ENERGIA_AMBIENTE
	_env.fog_enabled = true
	_env.fog_light_color = COLOR_NIEBLA
	_env.fog_density = DENSIDAD_NIEBLA
	_env.fog_sky_affect = 0.0
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = EXPOSICION
	_sol.rotation_degrees = Vector3(-41.0, 43.0, 0.0)
	_sol.light_color = COLOR_SOL
	_sol.light_energy = ENERGIA_SOL
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = SOMBRA_HASTA


func _montar_luces() -> void:
	_montar_ambiente()
	for luz: OmniLight3D in _raiz_tf.find_children("*", "OmniLight3D", true, false):
		# El alcance de una luz no se escala con la raíz: se pasa a mano.
		luz.omni_range *= ESCALA
		luz.light_energy *= 0.5
		luz.light_specular = 0.1


func _colocar_jugadora(p: Vector2) -> void:
	if _jugador == null:
		return
	_jugador.position = suelo_maqueta(p.x, p.y)
	_pies_suave = _jugador.position
	_camara_salto = true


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
