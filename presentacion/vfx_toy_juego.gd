class_name VfxToyJuego
extends Node

## EL FUEGO, EL AGUA, EL HIELO, EL RAYO, EL MAGMA, EL VIENTO Y LA TIERRA OFICIALES EN EL JUEGO (A1, 2/11/2026; hielo y rayo, B1, 2/11/2026: HieloToy / RayoToy; 6/11: MagmaToy / VientoToy / TierraToy, ≤ 1 luz por hechizo: la llevan el rayo y la bola de magma, o el FuegoToy hijo de un volumen de magma; viento y tierra, ninguna).
## Selector: ProjectSettings `magic_symbols/vfx_procedural` (false por defecto). Con true, los elementos de la lista (fuego, agua, rayo, magma, viento y tierra de serie) de los hechizos (HechizoVivo) se dibujan con `FuegoToy` / `AguaToy` / `RayoToy` / `MagmaToy` / `VientoToy` / `TierraToy`
## (`desde_hechizo(h)`: figura, semiejes y vuelo salen del Hechizo, sin tocar nada a mano por hechizo) en lugar de `VfxElemento3D` (que con el ajuste a true se calla para esos elementos; «magma» se pregunta con su nombre, no con el de su pieza padre)
## y de la forma en la mano de `ConjuroVfx3D` (que tampoco la dibuja: la carga la hace el toy). Con false este nodo no hace nada: el juego dibuja lo de siempre. Los demás elementos no cambian.
## «La lógica decide, el VFX representa»: este nodo solo ESCUCHA y nunca toca la lógica. Lo que escucha:
##   · `Lanzador3D.conjuro_fase("forma")`  →  `empezar_carga` (brillo y chispas en la mano; datos del Hechizo en `Lanzador3D.conjuro_actual`);  «runa» → se cancela lo que quedara.
##   · `Lanzador3D.lanzado` (el disparo ya salió)  →  lo que siga en la mano se apaga (ni lo tomó un proyectil ni lo estalló un haz: p. ej. todo lo de Suelo).
##   · `child_entered_tree` (un HechizoVivo con `velocidad` > 0)  →  PROYECTIL: `soltar` la bola de la mano (o un toy nuevo con `desde_hechizo`) y sigue su posición, su dirección y su tamaño (`crece`).
##   · `HechizoVivo.terminado(causa, pos, normal, material)`  →  `finalizar`: golpe / muro / suelo = `impactar_en` con la normal; alcance / tiempo / frenado = `terminar_sin_choque`; retorno = `cancelar_carga`.
##   · `HechizoVivo.rebotado(pos, normal)`  →  `rebotar`.
##   · `Lanzador3D.hechizo_v2` (lo que NO viaja como proyectil: bola quieta, muro, pilar, barrera, haz)  →  un toy por copia, que vive `vida_total` (lo que dice la lógica) y al acabar se apaga.
## Presupuesto: ≤ 1 luz por hechizo (el fuego de las copias sobrantes la apaga; el agua no tiene) y `MAX_VIVOS` toys a la vez.
## Uso:   VfxToyJuego.conectar(lanzador, mundo)

const AJUSTE: String = "magic_symbols/vfx_procedural"
const HazAdornosToy = preload("res://presentacion/vfx/toy/haz_adornos_toy.gd")      ## 25/11: boquilla y punta del haz de fuego y de agua (lo que el gas no dibuja)
const AJUSTE_ELEMENTOS: String = "magic_symbols/vfx_procedural_elementos"
const ELEMENTOS_DEFECTO: String = "fuego,agua,hielo,rayo,magma,viento,tierra"      ## 6/11: magma, viento y tierra se encienden de serie; 19/11: y el HIELO (Pablo aprueba todo el VFX de hielo: «aceptados todos»)
const ELEMENTOS: PackedStringArray = ["fuego", "agua", "hielo", "rayo", "magma", "viento", "tierra"]      ## los que SABE dibujar el toy (cuáles lo hacen de verdad: `usa_toy`)
const MAX_VIVOS: int = 12
const VIDA_MIN: float = 1.0
const VIDA_MAX: float = 25.0                  ## = VfxElemento3D.VIDA_MAX (el límite global persiste + permanencia)
const SITIOS_MAX: int = 4                     ## copias de un volumen que se dibujan (como VfxElemento3D)
const CARGA_MIN_S: float = 0.3
const CARGA_PERDIDA_S: float = 6.0            ## si el disparo no llega (jugadora muerta), la carga de la mano se retira sola
const CARGA_RADIO_MAX: float = 0.45           ## la bola de la mano de lo que NO es un proyectil no crece hasta el tamaño del muro: este tope (m)
## 7/12 (Pablo: «integra la carga del fuego mientras apuntas»): la carga del lab de VFX (G: brillo y chispas que se aglutinan en la mano, se llena en 1,2 s y luego RESPIRA mientras se
## sostiene) empieza al ENTRAR en el modo de apuntar (`Lanzador3D.modo_cambiado`), no al soltar. Al soltar, el conjuro (runa → voluta → forma) sigue con la MISMA carga y el disparo la suelta
## con su «pop». Cancelar el apuntado la encoge y la apaga. Solo los elementos de la lista; los demás cargan como antes (desde la fase «forma»).
## 7/12 (Pablo: «sí, agua y tierra»): los tres elementos de la demo.
static var CARGA_AL_APUNTAR: PackedStringArray = ["fuego", "agua", "tierra"]
const CARGA_APUNTAR_S: float = 1.2            ## s REALES hasta llenarse (= DURACION_CARGA_LAB del lab); el apuntado va a cámara lenta y se compensa
const CARGA_APUNTAR_ESPERA_S: float = 0.3     ## s reales tras salir del apuntado: si no empezó el conjuro ni salió un proyectil, se apaga (cancelado o rechazado)
const ALTO_BOLA_QUIETA_MIN: float = 0.3
const MAX_AGUA_ELECTRICA: int = 24            ## casillas de suelo electrificado que se dibujan a la vez (cada una, un EstadoRayoToy SUPERFICIE)
const T_ENTIDAD_ELECTRICA: float = 1.2        ## s que dura el estado electrificado dibujado en una entidad tras cada descarga (renovable)
const TIERRA_MURO_FONDO_MIN: float = 0.2      ## semifondo mínimo (m) con que se dibuja el muro de tierra de una casilla de fondo
const TIERRA_PILAR_EXTENSION: float = 1.7    ## 422: cuánto sobresale el PILAR del TierraToy respecto a su semieje (roca central ×1,5 + las cuatro de alrededor a ×1,15): para que un pilar de una casilla la cubra justa

## Cuántos toys ha creado de cada elemento y el último (las pruebas y la captura lo leen).
var creados: Dictionary = {"fuego": 0, "agua": 0, "hielo": 0, "rayo": 0, "magma": 0, "viento": 0, "tierra": 0}
var ultimo: Node3D = null
var cargas: int = 0                           ## cargas en la mano empezadas

var _mundo: Node3D = null
var _lanzador: Object = null
var _ultimo_hv: WeakRef = null
var _vivos: int = 0
var _carga: Node3D = null
var _carga_el: String = ""
var _carga_apuntando: bool = false            ## 7/12: la carga es la del apuntado y aún no se ha soltado (sigue a la mano, sin reloj de pérdida)
var _carga_heredada: bool = false             ## 7/12: la carga viene del apuntado y el conjuro ya empezó: la fase «forma» no la rehace
var cargas_al_apuntar: int = 0                ## 7/12: cargas empezadas al apuntar (pruebas)
var cargas_estalladas: int = 0                ## 7/12: cargas de fuego soltadas con destello en la boca de un haz (pruebas)
var _sigue: Array = []                        ## [{toy: WeakRef, hv: WeakRef | null, ruta: Array, t: float}]
var _con_luz: Dictionary = {}                 ## lanzamientos (Linaje) que ya tienen un toy con luz: las copias de ᚠ no suman luces
var _columnas: Array = []                     ## R4: [{toy: WeakRef, ini: ms, nace, t0, t}]: los pilares que crecen de abajo arriba (se escala su Y con el crecimiento lógico)
var _agua_electrica: Dictionary = {}          ## ESTADO ELECTRIFICADO del suelo: casilla (Vector2i) → EstadoRayoToy SUPERFICIE (se quita cuando el estado del suelo caduca: reloj oficial, 2 s)
var electrocutados: int = 0                   ## cuántos estados electrificados de entidad ha dibujado (pruebas)
var _orbes_vivos: Array = []                  ## R3: [{toy: WeakRef, hv: WeakRef, i: int}]: un toy BOLA por orbe, que sigue `HechizoVivo.orbes[i]`
var _tierra_solida: Array = []                ## 422: [{toy: WeakRef, celdas: Array[Vector2i]}]: los TierraToy que cubren bloques reales; se hunden cuando el Lanzador deshace su tierra (`tierra_deshecha`)


## ¿Está encendido el selector? (se lee en cada evento: se puede cambiar en marcha desde una prueba o el lab.)
static func activo() -> bool:
	return bool(ProjectSettings.get_setting(AJUSTE, false))


## ¿Dibuja el toy este elemento? (VfxElemento3D y ConjuroVfx3D lo preguntan para callarse.)
static func usa_toy(elemento: String) -> bool:
	return ELEMENTOS.has(elemento) and activo() and elementos_activos().has(elemento)


static func usa_cast_propio(elemento: String) -> bool:
	const RayoTrazos = preload("res://presentacion/vfx/toy/rayo_trazos.gd")
	return ((elemento == "rayo" and RayoTrazos.prueba_reeboo)
		or (elemento == "viento" and VientoToy.prueba_corrientes)) and usa_toy(elemento)


static func aura_viento(obj: Node, duracion: float, levita: bool = false) -> void:
	const AuraViento = preload("res://presentacion/vfx/toy/viento_aura.gd")
	if not VientoToy.prueba_corrientes or not usa_toy("viento") or not obj is Node3D or not obj.is_inside_tree():
		return
	var aura := obj.get_node_or_null("AuraViento") as AuraViento
	if aura == null:
		var ancla := obj as Node3D
		if obj is Limo3D and is_instance_valid(obj.cuerpo):
			ancla = obj.cuerpo
		elif obj is Combate3D or obj is Jugador3D:
			var modelo := obj.get("pj") as Node3D
			if is_instance_valid(modelo):
				ancla = modelo
		aura = AuraViento.new()
		aura.name = "AuraViento"
		aura.ancla = ancla
		aura.dimensiones = _dimensiones(ancla)
		aura.desfase_y = -aura.dimensiones.x * 0.5 if obj is RigidBody3D else 0.0
		aura.top_level = true
		obj.add_child(aura)
	aura.renovar(duracion, levita)


## 6/11 (entrada 422, Pablo): con el toy de tierra encendido, el TierraToy es la ÚNICA representación de la tierra temporal del Lanzador: ni la caja/vestido del `BloqueTierra`
## (lo calla `Lanzador3D.construir_tierra`) ni la terraza de la maqueta en esa casilla (lo pregunta `PruebaTest2._vigilar_alturas` aquí).
## Los bloques de hielo también llevan su remate: el faldón de suelo les ponía caras naranjas y una tapa de hierba/piedra.
static func oculta_terraza(c: Vector2i) -> bool:
	if usa_toy("tierra") and Terreno3D.alturas_temporales.has(c):
		return true
	var altura: int = Terreno3D.altura_en(c)
	if altura <= 0 or int(Terreno3D.permanentes.get(c, 0)) >= altura:
		return false                         # una terraza fija sigue teniendo su borde de terreno
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol != null:
		for bloque in arbol.get_nodes_in_group("bloque_hielo"):
			if bloque is Node3D and not bloque.is_queued_for_deletion() and Terreno3D.celda_de(bloque.global_position) == c:
				return true
	return false


## Los elementos que dibuja el toy: `magic_symbols/vfx_procedural_elementos` (lista separada por comas; los siete por defecto desde el 19/11, cuando Pablo aprobó el hielo; antes el hielo iba con el dibujo de antes).
## ÚNICO criterio del juego: VfxToyJuego, VfxElemento3D y ConjuroVfx3D preguntan aquí.
static func elementos_activos() -> PackedStringArray:
	var r: PackedStringArray = []
	for e in String(ProjectSettings.get_setting(AJUSTE_ELEMENTOS, ELEMENTOS_DEFECTO)).split(",", false):
		r.append(e.strip_edges().to_lower())
	return r


static func conectar(lanzador: Object, mundo: Node3D) -> VfxToyJuego:
	if mundo == null:
		return null
	var v := VfxToyJuego.new()
	v.name = "VfxToyJuego"
	v._mundo = mundo
	v._lanzador = lanzador
	mundo.add_child(v)
	if lanzador != null and lanzador.has_signal("conjuro_fase"):
		lanzador.connect("conjuro_fase", v._al_fase)
	if lanzador != null and lanzador.has_signal("hechizo_v2"):
		lanzador.connect("hechizo_v2", v._en_hechizo)
	if lanzador != null and lanzador.has_signal("tierra_deshecha"):
		lanzador.connect("tierra_deshecha", v._al_tierra_deshecha)
	if lanzador != null and lanzador.has_signal("plataforma_tierra_lanzada"):
		lanzador.connect("plataforma_tierra_lanzada", v._retirar_carga)
	if lanzador != null and lanzador.has_signal("lanzado"):
		lanzador.connect("lanzado", v._al_lanzado)
	if lanzador != null and lanzador.has_signal("modo_cambiado"):
		lanzador.connect("modo_cambiado", v._al_modo)
	if lanzador is Node:
		(lanzador as Node).child_entered_tree.connect(v._en_nodo)
	v._enganchar_estados()
	if activo():
		v._sujetar_recursos()
	if mundo.is_inside_tree() and not mundo.get_tree().node_added.is_connected(v._al_nodo_nuevo):
		mundo.get_tree().node_added.connect(v._al_nodo_nuevo)
	return v


## 16/12/2026 · EL TIRÓN AL IMPACTAR (playtest del prototipo de Terra Fina: «revisa un pequeño tirón que ocurre cuando impacta la flecha de fuego»). Medido con
## herramientas/medir_tiron_flecha_fuego.gd (con ventana): CADA flecha compilaba ~12 pipelines al lanzar, 8 con el polvo de tinta y 8 con el impacto
## (ImpactoFuegoToy: StandardMaterial3D, ShaderMaterial y luz nuevos), 40–70 ms con fotogramas de 17. `_sujetar_recursos` solo cubre las figuras de los toys.
## Aquí, de CUALQUIER nodo que entra en el árbol, se guarda UN material por «firma» (el shader de un ShaderMaterial; los interruptores y texturas presentes de un
## material estándar o de partículas, que es lo que decide su shader generado): Godot ya no libera ese shader al morir el efecto y el siguiente no recompila.
## Memoria acotada: una entrada por firma distinta (decenas), no por efecto. Estático: dura la sesión.
static var _por_firma: Dictionary = {}           ## firma → Material sujeto
static var SUJETAR_AL_VUELO: bool = true

func _al_nodo_nuevo(n: Node) -> void:
	if not SUJETAR_AL_VUELO or not (n is GeometryInstance3D):
		return
	_mirar_nodo.call_deferred(n)                        # al final del fotograma: muchos efectos ponen el material DESPUÉS de add_child


func _mirar_nodo(n_v: Variant) -> void:
	if not is_instance_valid(n_v) or not (n_v is GeometryInstance3D):
		return                                          # ya liberado (efecto de un fotograma) o reutilizado
	var n: Node = n_v
	var mats: Array = []
	var g: GeometryInstance3D = n as GeometryInstance3D
	mats.append(g.material_override)
	mats.append(g.material_overlay)
	var mallas: Array = []
	if n is MeshInstance3D:
		mallas.append((n as MeshInstance3D).mesh)
		for s in (n as MeshInstance3D).get_surface_override_material_count():
			mats.append((n as MeshInstance3D).get_surface_override_material(s))
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		mallas.append((n as MultiMeshInstance3D).multimesh.mesh)
	elif n is GPUParticles3D:
		mats.append((n as GPUParticles3D).process_material)
		for p in (n as GPUParticles3D).draw_passes:
			mallas.append((n as GPUParticles3D).get_draw_pass_mesh(p))
	for m in mallas:
		if m is Mesh:
			for s in (m as Mesh).get_surface_count():
				mats.append((m as Mesh).surface_get_material(s))
	for m in mats:
		if m is Material:
			var f: String = _firma(m as Material)
			if f != "" and not _por_firma.has(f):
				_por_firma[f] = m


static func _firma(m: Material) -> String:
	if m is ShaderMaterial:
		var sh: Shader = (m as ShaderMaterial).shader
		if sh == null:
			return ""
		return "S:" + (sh.resource_path if sh.resource_path != "" else _huella_codigo(sh))
	if not (m is BaseMaterial3D or m is ParticleProcessMaterial):
		return ""
	var partes: PackedStringArray = PackedStringArray([m.get_class()])
	for p in m.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		match int(p["type"]):
			TYPE_BOOL, TYPE_INT:
				partes.append(str(m.get(p["name"])))
			TYPE_OBJECT:
				partes.append("1" if m.get(p["name"]) != null else "0")
	return "|".join(partes)


## 22/12/2026: la huella del código de un shader hecho en el juego (sin archivo). Con el id de instancia de antes, los shaders que cada nivel crea de nuevo (suelo, agua,
## hierba…) entraban otra vez en cada carga y no salían nunca: 418 por cada ida y vuelta entre dos niveles (herramientas/medir_fugas.gd). Se calcula una vez por shader.
static func _huella_codigo(sh: Shader) -> String:
	if not sh.has_meta(&"huella_codigo"):
		sh.set_meta(&"huella_codigo", sh.code.md5_text())
	return String(sh.get_meta(&"huella_codigo"))


## 16/12/2026 · TIRONES AL LANZAR (Pablo: «hay pequeños tirones de vez en cuando»). Cada toy carga sus shaders y texturas con `load()` y crea sus
## materiales de partículas y estándar. Cuando se libera el ÚLTIMO toy que los usaba, Godot los saca de la caché, y el siguiente toy los vuelve a leer
## y a COMPILAR: 30–145 ms en un fotograma, en CADA lanzamiento (entrar a apuntar ya crea la carga de la mano). Medido con
## herramientas/perfil_toy_construir.gd: montar la bola de fuego, 32 ms; con sus materiales sujetos, 0,8 ms. Aquí se monta una vez cada figura de cada
## elemento al conectar (detrás del velo de carga del nivel), se guardan sus MATERIALES (que sujetan shaders y texturas) y se liberan los nodos:
## no queda ningún toy en la escena ni cuenta en `creados`. Es estático: se hace una vez por sesión, no en cada nivel.
static var _sujetos: Array = []
static var _sujetos_de: Dictionary = {}          ## elemento -> true (ya sujetos)


func _sujetar_recursos() -> void:
	if _mundo == null or not _mundo.is_inside_tree():
		return
	var raiz := Node3D.new()
	raiz.name = "SujetarRecursosToy"
	raiz.visible = false
	_mundo.add_child(raiz)
	var t0: int = Time.get_ticks_msec()
	for el in ELEMENTOS:
		if _sujetos_de.has(el) or not usa_toy(el):
			continue
		_sujetos_de[el] = true
		for fig in range(6 if el in ["tierra", "hielo"] else 5):         # BOLA, MURO, PILAR, BARRERA, HAZ (y SUELO en tierra y hielo)
			var t: Node3D = _instancia(el)
			t.call("definir", fig, 0.5, 0.5, 0.5, false)                  # antes de entrar al árbol: construye esa figura una sola vez
			raiz.add_child(t)
			_recoger_materiales(t, _sujetos)
	# 16/12 (el tirón al impactar): también el impacto de fuego (sus tres variantes) y el polvo de tinta del cierre del libro, que crean sus materiales en cada uso.
	if not _sujetos_de.has("_impacto"):
		_sujetos_de["_impacto"] = true
		for v in ImpactoFuegoToy.Variante.values():
			var imp := ImpactoFuegoToy.crear(v, Vector3.UP, 0.5)
			imp.de_proyectil = true
			raiz.add_child(imp)
			_recoger_materiales(imp, _sujetos)
		TintaConjuro3D.polvo(raiz, Vector3.ZERO)
		_recoger_materiales(raiz, _sujetos)
	raiz.free()
	PlayLog.event("toy_recursos_sujetos", {"materiales": _sujetos.size(), "ms": Time.get_ticks_msec() - t0})


static func _recoger_materiales(raiz: Node, dest: Array) -> void:
	for n in raiz.find_children("*", "", true, false):
		var mallas: Array = []
		if n is GeometryInstance3D:
			dest.append((n as GeometryInstance3D).material_override)
			dest.append((n as GeometryInstance3D).material_overlay)
		if n is MeshInstance3D:
			mallas.append((n as MeshInstance3D).mesh)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			mallas.append((n as MultiMeshInstance3D).multimesh.mesh)
		elif n is GPUParticles3D:
			dest.append((n as GPUParticles3D).process_material)
			for p in (n as GPUParticles3D).draw_passes:
				mallas.append((n as GPUParticles3D).get_draw_pass_mesh(p))
		for m in mallas:
			if m is Mesh:
				for s in (m as Mesh).get_surface_count():
					dest.append((m as Mesh).surface_get_material(s))
	while dest.has(null):
		dest.erase(null)


func vivos() -> int:
	return _vivos


# ------------------------------------------------------------------ estado electrificado (5/11) ------------------------------------------------------------------

## El ESTADO ELECTRIFICADO no es un hechizo: lo ESCUCHA de la lógica. Dos avisos: `Terreno3D.estados.cambio(c, «electrificada», si)` (el suelo, con el reloj oficial) y `Mundo3D.reaccion(«electrocutado», punto, nodo)` (una entidad
## a la que le llega una descarga). Solo dibuja si el rayo es del toy (`usa_toy("rayo")`).
func _enganchar_estados() -> void:
	if Terreno3D.estados != null and not Terreno3D.estados.cambio.is_connected(_al_estado_suelo):
		Terreno3D.estados.cambio.connect(_al_estado_suelo)
	var m: Object = Mundo3D.actual
	if m != null and m.has_signal("reaccion") and not m.is_connected("reaccion", _al_reaccion):
		m.connect("reaccion", _al_reaccion)


## Casillas de suelo electrificadas que se dibujan ahora (pruebas).
func agua_electrica() -> Dictionary:
	return _agua_electrica


func _al_estado_suelo(c: Vector2i, estado: String, si: bool) -> void:
	if estado != EstadosSuelo3D.ELECTRIFICADA:
		return
	if not si:
		if _agua_electrica.has(c):
			var viejo: EstadoRayoToy = _agua_electrica[c] as EstadoRayoToy
			_agua_electrica.erase(c)
			if viejo != null and is_instance_valid(viejo):
				viejo.apagar()
		return
	if _agua_electrica.has(c) or not usa_toy("rayo") or _mundo == null or not is_instance_valid(_mundo) or _agua_electrica.size() >= MAX_AGUA_ELECTRICA:
		return
	var e: EstadoRayoToy = EstadoRayoToy.para_superficie(Terreno3D.casilla * 0.92, Terreno3D.casilla * 0.92)
	_mundo.add_child(e)
	var y: float = 0.0
	if Terreno3D.hay_mundo():
		y = Terreno3D.superficie_agua(c) if Terreno3D.es_agua(c) else Terreno3D.y_pies(c)
	e.global_position = Terreno3D.centro_de(c, y)
	_agua_electrica[c] = e


func _al_reaccion(nombre: String, _punto: Vector3, nodo: Node) -> void:
	if nombre != "electrocutado" or not usa_toy("rayo") or not (nodo is Node3D) or not is_instance_valid(nodo):
		return
	var cuerpo: Node3D = nodo as Node3D
	var previo: EstadoRayoToy = cuerpo.get_node_or_null("EstadoElectrificado") as EstadoRayoToy
	if previo != null:
		previo.renovar(T_ENTIDAD_ELECTRICA)
		return
	var dim: Vector2 = _dimensiones(cuerpo)
	var e: EstadoRayoToy = EstadoRayoToy.para_entidad(dim.x, dim.y, T_ENTIDAD_ELECTRICA)
	e.name = "EstadoElectrificado"
	cuerpo.add_child(e)
	electrocutados += 1


## (alto, radio) en metros de lo que hay colgado de `n`: la unión de sus mallas visibles (sin escala de mundo); sin mallas, 1,0 × 0,4.
static func _dimensiones(n: Node3D) -> Vector2:
	var union: AABB = AABB()
	var primero: bool = true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var ab: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
		union = ab if primero else union.merge(ab)
		primero = false
	if primero:
		return Vector2(1.0, 0.4)
	var esc: float = n.global_transform.basis.get_scale().y
	return Vector2(clampf(union.size.y * esc, 0.5, 3.0), clampf(maxf(union.size.x, union.size.z) * 0.5 * esc, 0.2, 1.2))


func _nuevo(elemento: String) -> Node3D:
	var t: Node3D = _instancia(elemento)
	creados[elemento] = int(creados[elemento]) + 1
	ultimo = t
	return t


## El toy de `elemento`, sin colgar ni contar (lo usan `_nuevo` y `_sujetar_recursos`).
static func _instancia(elemento: String) -> Node3D:
	var t: Node3D = null
	match elemento:
		"agua":
			t = AguaToy.new()
		"hielo":
			t = HieloToy.new()
		"rayo":
			t = RayoToy.new()
		"magma":
			t = MagmaToy.new()
		"viento":
			t = VientoToy.new()
		"tierra":
			t = TierraToy.new()
			t.set("normal_arriba", TierraToy.NORMAL_ARRIBA_JUEGO)     # 12/11: con el sol casi vertical del juego las púas se veían oscuras contra la hierba (en el lab, no)
		_:
			t = FuegoToy.new()
	t.set("casilla", Terreno3D.casilla)
	return t


func _colgar(t: Node3D) -> void:
	_mundo.add_child(t)
	_vivos += 1
	t.tree_exited.connect(_menos_uno)


func _menos_uno() -> void:
	_vivos = maxi(_vivos - 1, 0)


# ------------------------------------------------------------------ carga en la mano ------------------------------------------------------------------

func _al_fase(fase: String, elemento: String, posicion: Vector3) -> void:
	match fase:
		"runa":
			if _carga_apuntando and is_instance_valid(_carga) and _carga_el == elemento:
				# 7/12: el conjuro empieza con la carga del apuntado: se queda (ahora con su reloj de pérdida, por si el disparo no llega)
				_carga_apuntando = false
				_carga_heredada = true
				_mundo.get_tree().create_timer(CARGA_PERDIDA_S, false).timeout.connect(_carga_perdida.bind(weakref(_carga)))
				return
			_retirar_carga()                       # lo que quedara de un conjuro anterior que no llegó a disparar
		"voluta":
			if _carga_heredada and is_instance_valid(_carga) and _carga_el == elemento:
				return
			if usa_cast_propio(elemento) and _lanzador != null and _lanzador.has_method("_pos_cast_point"):
				_empezar_carga(elemento, _lanzador.call("_pos_cast_point") as Vector3)
		"forma":
			if (usa_cast_propio(elemento) or _carga_heredada) and is_instance_valid(_carga) and _carga_el == elemento:
				return
			if usa_toy(elemento):
				_empezar_carga(elemento, posicion)


## Radio (m) de la bola de la mano para un hechizo: la misma que saldrá volando si es un proyectil; si no, con tope (no crece hasta el tamaño del muro).
static func _radio_carga(h: Hechizo) -> float:
	if h == null:
		return 0.3
	if h.proyectil:
		var e := FuegoToy.semiejes_visuales_vuelo(h)
		return maxf(e.x, e.z) * Terreno3D.casilla
	return clampf(maxf(h.semieje_x, h.semieje_z) * Terreno3D.casilla, 0.15, CARGA_RADIO_MAX)


## El proyectil de fuego concentra las chispas sin los aros genéricos de mano y libro.
static func carga_solo_chispas(h: Hechizo) -> bool:
	return h != null and h.elemento == "fuego" and h.proyectil and not h.haz and usa_toy("fuego")


static func _cargar_en_mano(t: Node3D, h: Hechizo, dur: float) -> void:
	var r := _radio_carga(h)
	if t is FuegoToy and carga_solo_chispas(h):
		(t as FuegoToy).empezar_carga(dur, r, true)
	else:
		t.call("empezar_carga", dur, r)


# 7/12: entra / sale el modo de apuntar del Lanzador3D.
func _al_modo(apuntando: bool) -> void:
	if apuntando:
		_empezar_carga_apuntando()
	elif _carga_apuntando and is_instance_valid(_carga) and _mundo != null and _mundo.is_inside_tree():
		# Al soltar, el conjuro empieza en este mismo fotograma (fase «runa»); si en CARGA_APUNTAR_ESPERA_S no empezó ni se llevó la bola un proyectil, era cancelar.
		_mundo.get_tree().create_timer(CARGA_APUNTAR_ESPERA_S, true, false, true).timeout.connect(_apuntado_sin_lanzar.bind(weakref(_carga)))


func _apuntado_sin_lanzar(ref: WeakRef) -> void:
	var t: Node3D = ref.get_ref() as Node3D
	if t != null and t == _carga and _carga_apuntando:
		_retirar_carga()


## La carga del lab (brillo y chispas que se aglutinan, se llena y respira) desde que se entra a apuntar con un elemento de CARGA_AL_APUNTAR.
func _empezar_carga_apuntando() -> void:
	if _lanzador == null or not "_preparado" in _lanzador:
		return
	var prep: Variant = _lanzador.get("_preparado")
	if not prep is Dictionary or (prep as Dictionary).is_empty():
		return
	var rune: RuneData = (prep as Dictionary).get("rune") as RuneData
	var receta: Object = (prep as Dictionary).get("receta") as Object
	if rune == null or receta == null:
		return
	var elemento: String = Objetos.elemento_de(rune)
	if not CARGA_AL_APUNTAR.has(elemento) or not usa_toy(elemento) or usa_cast_propio(elemento):
		return
	_retirar_carga()
	if _vivos >= MAX_VIVOS or _mundo == null or not is_instance_valid(_mundo):
		return
	var h: Hechizo = receta.call("hechizo", rune) as Hechizo if receta.has_method("hechizo") else null
	var t: Node3D = _nuevo(elemento)
	_colgar(t)
	t.global_position = _pos_mano_lanzador()
	_cargar_en_mano(t, h, CARGA_APUNTAR_S * maxf(Engine.time_scale, 0.05))      # el apuntado va a cámara lenta: se llena en CARGA_APUNTAR_S reales
	_carga = t
	_carga_el = elemento
	_carga_apuntando = true
	cargas += 1
	cargas_al_apuntar += 1


func _pos_mano_lanzador() -> Vector3:
	if _lanzador != null and _lanzador.has_method("_pos_mano"):
		return _lanzador.call("_pos_mano") as Vector3
	return Vector3.ZERO


func _empezar_carga(elemento: String, pos: Vector3) -> void:
	_retirar_carga()
	if _vivos >= MAX_VIVOS or _mundo == null or not is_instance_valid(_mundo):
		return
	var datos: Dictionary = {}
	if _lanzador != null and "conjuro_actual" in _lanzador:
		datos = _lanzador.get("conjuro_actual") as Dictionary
	var h: Hechizo = datos.get("hechizo") as Hechizo
	var carga_s: float = float(datos.get("carga", 0.0))
	var t_forma: float = 0.2
	if _lanzador != null and _lanzador.has_method("tiempos_conjuro"):
		t_forma = float((_lanzador.call("tiempos_conjuro", elemento) as Array)[2])
	var dur: float = maxf(t_forma + carga_s, CARGA_MIN_S)
	var t: Node3D = _nuevo(elemento)
	_colgar(t)
	t.global_position = pos
	_cargar_en_mano(t, h, dur)
	_carga = t
	_carga_el = elemento
	cargas += 1
	_mundo.get_tree().create_timer(CARGA_PERDIDA_S + dur, false).timeout.connect(_carga_perdida.bind(weakref(t)))


func _carga_perdida(ref: WeakRef) -> void:
	var t: Node3D = ref.get_ref() as Node3D
	if t != null and is_instance_valid(t) and t == _carga:
		_retirar_carga()


## 31/12/2026 (MS-1143) · REGLA GENERAL: cuando el disparo ha salido, la carga de la mano no sobrevive. Lo que no la toma (`_proyectil`, la bola imantada) ni la retira (el haz, la losa sola)
## se apaga aquí: lo que se planta con Suelo dejaba la bola en la mano hasta `CARGA_PERDIDA_S`. Sale de `lanzado` (fin de `_disparar`) y no de la fase «disparo», que va ANTES de crear
## el hechizo; y se aplaza, porque el proyectil toma la bola en diferido y esa llamada ya está en la cola. Solo apaga LA carga de este disparo, no una que empiece después.
func _al_lanzado(_elemento: String, _forma: String, _n: int) -> void:
	if _carga != null and is_instance_valid(_carga):
		_carga_perdida.call_deferred(weakref(_carga))


## Se encoge y se apaga lo que haya en la mano (el hechizo no salió o no es un proyectil: lo que nace lo dibuja otro toy).
func _retirar_carga() -> void:
	if _carga != null and is_instance_valid(_carga):
		_carga.call("cancelar_carga")
	_carga = null
	_carga_el = ""
	_carga_apuntando = false
	_carga_heredada = false


## 7/12 (Pablo, vídeo del lab): al nacer un haz de FUEGO la carga de la mano no se encoge sin más: se suelta en la boca del haz con el mismo destello
## que la bola al salir (FuegoToy.estallar_carga), y de ahí sale el chorro. Los demás elementos (o una carga de otro elemento) se retiran como siempre.
func _estallar_carga_haz(elemento: String, boca: Vector3, r_boca: float) -> void:
	if elemento == "fuego" and _carga != null and is_instance_valid(_carga) and _carga_el == elemento and _carga.has_method("estallar_carga"):
		var t: Node3D = _carga
		_carga = null
		_retirar_carga()
		t.global_position = boca
		t.call("estallar_carga", r_boca)
		cargas_estalladas += 1
		return
	_retirar_carga()


func _tomar_carga(elemento: String) -> Node3D:
	if _carga != null and is_instance_valid(_carga) and _carga_el == elemento:
		var t: Node3D = _carga
		_carga = null
		_carga_el = ""
		_carga_apuntando = false
		_carga_heredada = false
		return t
	return null


# ------------------------------------------------------------------ proyectil ------------------------------------------------------------------

func _en_nodo(n: Node) -> void:
	if not (n is HechizoVivo):
		return
	var hv := n as HechizoVivo
	_ultimo_hv = weakref(hv)
	if hv.h == null or not usa_toy(String(hv.elemento)):
		return
	if hv.h.proyectil and not hv.h.haz:      # 3/11 (R1): el volumen sólido que viaja lo dibuja `hechizo_v2` (un MURO que recorre su ruta), no la bola de un proyectil
		_proyectil.call_deferred(weakref(hv))      # `v` y la posición se fijan en `_iniciar_proyectil`, después de añadirse


func _proyectil(ref: WeakRef) -> void:
	var hv: HechizoVivo = ref.get_ref() as HechizoVivo
	if hv == null or not is_instance_valid(hv) or not hv.is_inside_tree() or hv.h == null or _mundo == null:
		return
	var el: String = String(hv.elemento)
	var d: Vector3 = hv.v.normalized() if hv.v.length() > 0.01 else Vector3.RIGHT
	var t: Node3D = _tomar_carga(el)
	if t != null:
		t.global_position = hv.global_position
		t.call("soltar", d)                        # la MISMA bola de la mano (pop, cola, estelas)
	else:
		if _vivos >= MAX_VIVOS:
			return
		t = _nuevo(el)
		t.call("desde_hechizo", hv.h)
		_colgar(t)
		t.global_position = hv.global_position
		_orientar(t, d)
		t.call("lanzar", -1.0)
	var lin: int = hv.linaje.get_instance_id() if hv.linaje != null else 0
	if _con_luz.has(lin):
		_sin_luz(t)                                # presupuesto: una sola luz por hechizo (las copias de ᚠ salen del mismo lanzamiento)
	else:
		if _con_luz.size() > 64:
			_con_luz.clear()
		_con_luz[lin] = true
	_sigue.append({"toy": weakref(t), "hv": weakref(hv), "ruta": [], "t": 0.0})
	hv.terminado.connect(_al_terminar.bind(weakref(t)), CONNECT_ONE_SHOT)
	if hv.h.rebotes > 0 and hv.elemento in preload("res://presentacion/vfx/impactos_demo_b.gd").ELEMENTOS:
		hv.set_meta("rebote_elemental_b", true)
	hv.rebotado.connect(_al_rebotar.bind(weakref(t), weakref(hv)))
	hv.tree_exiting.connect(_hv_se_va.bind(weakref(t)), CONNECT_ONE_SHOT)


func _orientar(t: Node3D, d: Vector3) -> void:
	if d.length() < 0.001 or not t.is_inside_tree():
		return
	var n: Vector3 = d.normalized()
	t.look_at(t.global_position + n, Vector3.UP if absf(n.y) < 0.99 else Vector3.FORWARD)


## La lógica ha parado el proyectil: el toy hace lo que toca según la causa (con la normal y la posición que da la lógica).
func _al_terminar(causa: String, pos: Vector3, normal: Vector3, _material: String, ref: WeakRef) -> void:
	var t: Node3D = ref.get_ref() as Node3D
	if t == null or not is_instance_valid(t) or not t.is_inside_tree():
		return
	t.global_position = pos
	t.set_meta("finalizado", true)                 # el toy ya sabe cómo acabar (impacto, encogerse, cancelar): `_hv_se_va` no lo corta
	t.call("finalizar", causa, pos, normal)
	_quitar_seguido(t)


func _al_rebotar(pos: Vector3, normal: Vector3, ref: WeakRef, origen: WeakRef) -> void:
	var t: Node3D = ref.get_ref() as Node3D
	if t != null and is_instance_valid(t) and t.is_inside_tree():
		var hv := origen.get_ref() as HechizoVivo
		var especial := hv != null and hv.h != null and hv.h.rebotes > 0 and hv.elemento in preload("res://presentacion/vfx/impactos_demo_b.gd").ELEMENTOS
		if especial:
			t.set_meta("rebote_elemental_b", true)
		t.call("rebotar", pos, normal)
		if especial:
			t.remove_meta("rebote_elemental_b")
			preload("res://presentacion/vfx/impactos_demo_b.gd").emitir(_mundo, hv.elemento, pos, normal, preload("res://presentacion/vfx/impactos_demo_b.gd").Tipo.REBOTE, hv.v)
		_orientar_tras_rebote(t)


func _orientar_tras_rebote(t: Node3D) -> void:
	for s in _sigue:
		if (s["toy"] as WeakRef).get_ref() == t and (s["hv"] as WeakRef) != null:
			var hv: HechizoVivo = (s["hv"] as WeakRef).get_ref() as HechizoVivo
			if hv != null and is_instance_valid(hv):
				_orientar(t, hv.v)


## El HechizoVivo desaparece sin haber dicho `terminado` (cambio de nivel, lo libera una prueba): el toy se apaga donde esté.
func _hv_se_va(ref: WeakRef) -> void:
	var t: Node3D = ref.get_ref() as Node3D
	if t != null and is_instance_valid(t):
		_quitar_seguido(t)
		if t.is_inside_tree() and not t.has_meta("finalizado"):
			t.call("morir")


func _quitar_seguido(t: Node3D) -> void:
	_sigue = _sigue.filter(func(s: Dictionary) -> bool: return (s["toy"] as WeakRef).get_ref() != t)


func _process(delta: float) -> void:
	if _carga != null and is_instance_valid(_carga) and _carga_apuntando:
		_carga.global_position = _pos_mano_lanzador()      # 7/12: apuntando aún no hay cast point (el de `_cast_point` es del lanzamiento anterior): la mano
	elif _carga != null and is_instance_valid(_carga) and _lanzador != null and _lanzador.has_method("_pos_cast_point"):
		_carga.global_position = _lanzador.call("_pos_cast_point") as Vector3      # sigue a la mano mientras carga
	var quedan: Array = []
	for s in _sigue:
		var t: Node3D = (s["toy"] as WeakRef).get_ref() as Node3D
		if t == null or not is_instance_valid(t) or not t.is_inside_tree():
			continue
		var hv: HechizoVivo = null
		if s["hv"] != null:
			hv = (s["hv"] as WeakRef).get_ref() as HechizoVivo
		if hv != null and is_instance_valid(hv):
			if hv.activo:
				t.global_position = hv.global_position
				_orientar(t, hv.v)
				if hv._radio_u < hv._radio_pleno_u and hv._radio_pleno_u > 0.0:
					t.scale = Vector3.ONE * clampf(hv._radio_u / hv._radio_pleno_u, 0.05, 1.0)      # `crece`: nace pequeño y llega a su tamaño en vuelo
				else:
					t.scale = Vector3.ONE
			quedan.append(s)
		elif (s["ruta"] as Array).size() > 1:
			s["t"] = float(s["t"]) + delta
			if _recorrer(t, s["ruta"] as Array, float(s["t"])):
				quedan.append(s)
	_sigue = quedan
	_seguir_orbes()
	_crecer_columnas()


## R3: cada bola sigue a su orbe; al apagarse el orbe (acabó la órbita o salió disparado) se deshace.
func _seguir_orbes() -> void:
	var quedan: Array = []
	for s in _orbes_vivos:
		var t: Node3D = (s["toy"] as WeakRef).get_ref() as Node3D
		if t == null or not is_instance_valid(t) or not t.is_inside_tree():
			continue
		var hv: HechizoVivo = (s["hv"] as WeakRef).get_ref() as HechizoVivo
		var vivo: bool = false
		var lanzado: bool = false
		if hv != null and is_instance_valid(hv) and int(s["i"]) < hv.orbes.size():
			var o: Dictionary = hv.orbes[int(s["i"])]
			lanzado = bool(o.get("lanzado", false))
			if bool(o["activo"]):
				vivo = true
				var a: float = float(o["ang"])
				t.global_position = o["p"] as Vector3
				_orientar(t, Vector3(-sin(a), 0.0, cos(a)))
		if vivo:
			quedan.append(s)
		elif lanzado:
			t.call("morir")                              # el orbe salió disparado: esta bola se apaga y el proyectil nuevo lo dibuja su propio toy
		else:
			t.call("terminar_sin_choque")
	_orbes_vivos = quedan


## R4: el pilar nace a `nace` de su altura y sube hasta la entera en el tiempo que dice la lógica (`tiempo_crecimiento`): se escala su Y (el dibujo del pilar no anima el crecimiento vertical por sí solo).
func _crecer_columnas() -> void:
	var quedan: Array = []
	for c in _columnas:
		var t: Node3D = (c["toy"] as WeakRef).get_ref() as Node3D
		if t == null or not is_instance_valid(t) or not t.is_inside_tree():
			continue
		var seg: float = float(Time.get_ticks_msec() - int(c["ini"])) / 1000.0 - float(c["t0"])
		var total: float = float(c["t"])
		var f: float = 1.0 if total <= 0.0 else clampf(seg / total, 0.0, 1.0)
		t.scale.y = lerpf(float(c["nace"]), 1.0, f)
		if f < 1.0:
			quedan.append(c)
	_columnas = quedan


## Un volumen que viaja (`viaja` sin velocidad): el toy va de punto en punto de los eventos de tiempo. Devuelve false al llegar al último.
func _recorrer(t: Node3D, ruta: Array, tiempo: float) -> bool:
	var ult: Dictionary = ruta[ruta.size() - 1] as Dictionary
	var es_bola: bool = int(t.get("figura")) == 0       # 3/11: solo una bola se orienta a lo largo del camino; un muro conserva su orientación (también en la vuelta)
	if tiempo >= float(ult["t"]):
		t.global_position = ult["p"] as Vector3
		if es_bola:
			t.call("finalizar", "alcance")
		else:
			t.call("morir")
		return false
	for i in range(ruta.size() - 1):
		var a: Dictionary = ruta[i] as Dictionary
		var b: Dictionary = ruta[i + 1] as Dictionary
		if tiempo <= float(b["t"]):
			var u: float = clampf((tiempo - float(a["t"])) / maxf(float(b["t"]) - float(a["t"]), 0.001), 0.0, 1.0)
			t.global_position = (a["p"] as Vector3).lerp(b["p"] as Vector3, u)
			if es_bola:
				_orientar(t, (b["p"] as Vector3) - (a["p"] as Vector3))
			return true
	return true


# ------------------------------------------------------------------ lo que no viaja como proyectil ------------------------------------------------------------------

func _en_hechizo(_estado: String, elemento: String, g: Dictionary, origen: Vector3, dir: Vector3, _props: Dictionary) -> void:
	if not usa_toy(elemento) or _mundo == null or not is_instance_valid(_mundo):
		return
	var hv: HechizoVivo = _ultimo_hv.get_ref() as HechizoVivo if _ultimo_hv != null else null
	if hv == null or not is_instance_valid(hv) or hv.h == null:
		return                                     # sin el Hechizo no hay figura (la señal no lo trae): se queda sin dibujo, no se inventa
	if g.has("haz"):
		var r_boca: float = clampf(Hechizo.HAZ_ANCHO * Terreno3D.casilla * 0.5 * HazGas.escala_de(hv.h) * FuegoToy.HAZ_ABRE, 0.2, 0.5)      # el radio del chorro (FuegoToy._haz), con tope
		if int((g["haz"] as Dictionary).get("tramo", 0)) == 0:      # 28/12: un tramo doblado no vuelve a soltar la carga de la mano
			_estallar_carga_haz(elemento, (g["haz"] as Dictionary).get("desde", origen) as Vector3, r_boca)
	# Lo demás NO toca la mano (31/12): la carga de su disparo ya se apagó con `lanzado` (`_al_lanzado`), y lo que nace tarde (la bola imantada del toque) apagaba la del conjuro siguiente.
	if _vivos >= MAX_VIVOS:
		return
	var vida: float = clampf(maxf(float(g.get("vida_total", 0.0)), float(g.get("persiste", 0.0))), VIDA_MIN, VIDA_MAX)
	var suelo: float = float(g.get("suelo", origen.y))
	var d: Vector3 = Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.01 else Vector3.RIGHT
	if g.has("haz"):
		if hv.h.haz and elemento in preload("res://presentacion/vfx/impactos_demo_b.gd").ELEMENTOS:
			preload("res://presentacion/vfx/impactos_demo_b.gd").haz(_mundo, elemento, g["haz"], not hv._haz_estado.is_empty())
		_haz(elemento, hv.h, g["haz"] as Dictionary, suelo, float(g.get("vida_total", Hechizo.HAZ_DURA_S)), origen)
		return
	if g.has("orbita"):
		_orbes(elemento, hv, g["orbita"] as Dictionary)       # 3/11 (R3): ᛃ + ᚠ sin flecha: un toy BOLA por orbe, siguiendo su posición
		return
	if g.has("estalla"):
		vida = clampf(float((g["estalla"] as Dictionary)["t"]), VIDA_MIN, VIDA_MAX)      # 3/11 (R5): la bola de agua que crece estalla cuando dice la lógica
	if Lanzador3D.MuroFuego.aplica(hv.h):
		var total := 0
		for ev in g.get("eventos", []):
			if total >= SITIOS_MAX:
				break
			var pos2: Vector2 = ev["pos"]
			var dir2: Vector2 = ev["dir"]
			var orientacion := Vector3(dir2.x, 0, dir2.y).normalized()
			var muro := Lanzador3D.MuroFuego.new(hv.h, Vector3(pos2.x, suelo, pos2.y), orientacion)
			var crear := _muro_fijo.bind(hv.h, muro.centro, orientacion, float(g["vida_total"]), total > 0)
			if float(ev["t"]) > 0.0:
				get_tree().create_timer(float(ev["t"]), false).timeout.connect(crear)
			else:
				crear.call()
			total += 1
		return
	var sitios: Array = []
	var ruta: Array = []
	for e in (g.get("eventos", []) as Array):
		var p2: Variant = (e as Dictionary).get("pos", Vector2(origen.x, origen.z))
		var pie: Vector3 = Vector3(origen.x, suelo, origen.z)
		if p2 is Vector2:
			pie = Vector3((p2 as Vector2).x, suelo, (p2 as Vector2).y)
		ruta.append({"t": float((e as Dictionary).get("t", 0.0)), "p": pie})
		var repetido: bool = false
		for s in sitios:
			if (s as Vector3).distance_to(pie) < 0.2:
				repetido = true
		if not repetido and sitios.size() < SITIOS_MAX:
			sitios.append(pie)
	if sitios.is_empty():
		sitios.append(Vector3(origen.x, suelo, origen.z))
	if bool(g.get("viaja", false)) and ruta.size() > 1:
		_volumen_que_viaja(elemento, hv.h, g, suelo, d)
		return
	if elemento == "tierra" and _estado == "solido" and int(g.get("niveles", 0)) > 0 and not (g.get("celdas", []) as Array).is_empty() and not g.has("estalla"):
		_tierra_sobre_celdas(hv.h, g, sitios, d, vida)      # 422: el toy cubre el sólido real (casillas × niveles), no la cresta del fuego
		return
	# 16/11 (rastro del agua): la lógica pone el CENTRO del volumen `GeometriaV2.adelanto(g)` casillas por delante de quien lanza (el muro de agua nace una casilla delante, `celdas` y el agua
	# que se vierte salen de ahí), pero este camino lo colocaba en el pie del evento SIN el adelanto (`_volumen_que_viaja` y `_tierra_sobre_celdas` sí lo cuentan): el dibujo quedaba a ≈ 4 casillas
	# (9 m) del agua que de verdad moja. Medido en PruebaBosque: toy en el pie del jugador, suelo mojado centrado 4 casillas al frente.
	var adelanto_u: float = maxf(Lanzador3D.GeometriaV2.adelanto(hv.h.geo()), 0.0) * Terreno3D.casilla
	var primero: bool = true
	for pie in sitios:
		var pie_c: Vector3 = (pie as Vector3) + d * adelanto_u
		var t: Node3D = _volumen(elemento, hv.h, pie_c, d, vida, _huella(g, pie_c, d))
		if t != null and not primero:
			_sin_luz(t)                            # presupuesto: una sola luz por hechizo
		if t != null and g.has("estalla"):
			t.set_meta("estalla_m", float((g["estalla"] as Dictionary)["radio"]) * Terreno3D.casilla)      # R5: el radio del daño en área que dice la lógica
		if t != null and g.has("columna"):
			var col: Dictionary = g["columna"] as Dictionary
			_columnas.append({"toy": weakref(t), "ini": Time.get_ticks_msec(), "nace": float(col["nace"]), "t0": float(col["t0"]), "t": float(col["t"])})      # R4: crece de abajo arriba
		primero = false


## La HUELLA que la lógica moja alrededor del centro de un volumen (16/11): x = semiancho de sus casillas (el radio, para el pilar);
## y = hasta dónde llegan las casillas por delante del centro. El AguaToy la usa para que la lámina que corre por el suelo al morir cubra más o menos lo que queda mojado.
func _huella(g: Dictionary, centro: Vector3, d: Vector3) -> Vector2:
	var celdas: Array = g.get("celdas", []) as Array
	if celdas.is_empty():
		return Vector2.ZERO
	var cas: float = Terreno3D.casilla
	var lado: Vector2 = Vector2(-d.z, d.x)
	var semi: float = 0.0
	var delante: float = 0.0
	for c in celdas:
		var p: Vector3 = Terreno3D.centro_de(c as Vector2i, 0.0) - centro
		semi = maxf(semi, absf(Vector2(p.x, p.z).dot(lado)) + cas * 0.5)
		delante = maxf(delante, Vector2(p.x, p.z).dot(Vector2(d.x, d.z)) + cas * 0.5)
	# El suelo que moja la simulación llega ≈ 2 casillas del centro (medido 16/11 tras recortar el agua del hechizo: pilar 5×5, muro 5-6 × 5): la lámina del toy llega al mismo sitio
	return Vector2(maxf(semi + cas * 0.6, cas * 1.75), maxf(delante + cas * 0.6, cas * 2.0))


func _muro_fijo(h: Hechizo, centro: Vector3, d: Vector3, vida: float, sin_luz: bool) -> void:
	var t := _volumen("fuego", h, centro, d, vida)
	if sin_luz and t != null:
		_sin_luz(t)


func _volumen(elemento: String, h: Hechizo, pie: Vector3, d: Vector3, vida: float, huella: Vector2 = Vector2.ZERO) -> Node3D:
	if _vivos >= MAX_VIVOS:
		return null
	var t: Node3D = _nuevo(elemento)
	if huella != Vector2.ZERO:
		t.set_meta("huella", huella)                  # antes de colgarlo: el toy construye sus mallas al entrar en el árbol
	t.call("desde_hechizo", h)
	_colgar(t)
	var pos: Vector3 = pie
	if int(t.get("figura")) == 0:                  # BOLA quieta: su centro a media altura sobre el suelo (no enterrada)
		pos.y += maxf(float(t.get("semieje_y")), ALTO_BOLA_QUIETA_MIN)
	t.global_position = pos
	t.look_at(pos + d, Vector3.UP)                 # el X del muro queda de lado al tiro
	t.rotate_y(float(FuegoToy.describir(h, Terreno3D.casilla)["giro_y"]))
	if Lanzador3D.MuroFuego.aplica(h):
		t.call("lanzar", vida)   # el repliegue ocurre dentro de la vida de la zona
	else:
		t.call("lanzar", -1.0)
		_expira_en(t, vida)
	return t


## 6/11 (entrada 422, Pablo): la TIERRA SÓLIDA (lo que `Lanzador3D.construir_tierra` levanta por casilla) la representa SOLO el TierraToy, así que cada toy se dimensiona a las casillas
## reales de su copia (las de `g.celdas` más cercanas a su sitio): ancho = casillas de lado × `Terreno3D.casilla`, fondo = casillas a lo largo del tiro × casilla (un muro: UNA casilla),
## alto = niveles × `Terreno3D.ALTO_NIVEL` (la tapa del sólido), y se asienta sobre el suelo real bajo esas casillas (`Terreno3D.y_pies` antes de levantarlas). La figura: MURO si es
## alargado (girado si lo largo va a lo largo del tiro, como `FuegoToy.describir`), PILAR si es una casilla con ≥ 2 niveles, BARRERA si es cuadrado de ≥ 2 casillas (corona: el centro
## queda sin rocas), MURO de una casilla si no. El `definir` se hace aquí, no en el toy. Se hunde cuando el Lanzador deshace el bloque (`tierra_deshecha`); la expiración de siempre queda de red.
func _tierra_sobre_celdas(h: Hechizo, g: Dictionary, sitios: Array, d: Vector3, vida: float) -> void:
	var cas: float = Terreno3D.casilla
	var perp: Vector3 = Vector3(-d.z, 0.0, d.x)
	var grupos: Array = []
	for _s in sitios:
		grupos.append([])
	for c in (g["celdas"] as Array):
		var cc: Vector2i = c
		var p: Vector3 = Terreno3D.centro_de(cc, 0.0)
		var mejor: int = 0
		var dist: float = INF
		for i in sitios.size():
			var s: Vector3 = sitios[i]
			var dd: float = Vector2(p.x - s.x, p.z - s.z).length_squared()
			if dd < dist:
				dist = dd
				mejor = i
		(grupos[mejor] as Array).append(cc)
	var primero: bool = true
	for i in sitios.size():
		var celdas: Array = grupos[i]
		if celdas.is_empty() or _vivos >= MAX_VIVOS:
			continue
		var s: Vector3 = sitios[i]
		var lx_min: float = INF
		var lx_max: float = -INF
		var lz_min: float = INF
		var lz_max: float = -INF
		var y_suelo: float = INF
		for c in celdas:
			var p: Vector3 = Terreno3D.centro_de(c as Vector2i, 0.0)
			var rel: Vector3 = Vector3(p.x - s.x, 0.0, p.z - s.z)
			lx_min = minf(lx_min, rel.dot(perp))
			lx_max = maxf(lx_max, rel.dot(perp))
			lz_min = minf(lz_min, rel.dot(d))
			lz_max = maxf(lz_max, rel.dot(d))
			# el suelo REAL bajo la casilla: sin la tierra temporal que ya hubiera (un segundo muro en el mismo sitio no se apila: el Lanzador renueva el que hay)
			y_suelo = minf(y_suelo, (Terreno3D.y_pies(c as Vector2i) - float(Terreno3D.alturas_temporales.get(c, 0)) * Terreno3D.ALTO_NIVEL) if Terreno3D.hay_mundo() else s.y)
		var ancho_cas: int = int(round((lx_max - lx_min) / cas)) + 1
		var fondo_cas: int = int(round((lz_max - lz_min) / cas)) + 1
		var niveles: int = int(g["niveles"])
		var alto: float = float(niveles) * Terreno3D.ALTO_NIVEL
		var centro: Vector3 = s + perp * ((lx_min + lx_max) * 0.5) + d * ((lz_min + lz_max) * 0.5)
		centro.y = y_suelo if y_suelo != INF else s.y
		var fig: int = FuegoToy.Figura.MURO
		var giro: float = 0.0
		var sx: float = float(ancho_cas) * cas * 0.5
		var sz: float = float(fondo_cas) * cas * 0.5
		if ancho_cas == fondo_cas:
			if ancho_cas == 1 and niveles >= 2:
				fig = FuegoToy.Figura.PILAR
				sx = cas * 0.5 / TIERRA_PILAR_EXTENSION
				sz = sx
			elif ancho_cas >= 2:
				fig = FuegoToy.Figura.BARRERA
		elif fondo_cas > ancho_cas:
			giro = PI * 0.5                            # el muro se alarga por su X: lo largo va a lo largo del tiro
			sx = float(fondo_cas) * cas * 0.5
			sz = float(ancho_cas) * cas * 0.5
		# 28/11 (Pablo: «el muro sale tumbado; en comparativa vfx el muro salía bien»): el MURO de una casilla de fondo se dibujaba con las rocas estiradas a TODA la casilla (2,3 u de fondo
		# por ~0,7 de ancho y 1 de alto: troncos tumbados a lo largo del tiro). El fondo del DIBUJO es el fino del hechizo, el mismo que usa el lab (`FuegoToy.describir`: 0,23 u de semieje);
		# el ancho y el alto siguen siendo los de las casillas y los niveles reales. La lógica (la casilla que ocupa el bloque) no cambia.
		if fig == FuegoToy.Figura.MURO and sz <= cas * 0.5 + 0.01:
			sz = minf(sz, maxf(float(FuegoToy.describir(h, cas)["z"]), TIERRA_MURO_FONDO_MIN))
		var t: Node3D = _nuevo("tierra")
		t.call("desde_hechizo", h)
		t.call("definir", fig, sx, alto, sz, false)
		_colgar(t)
		t.global_position = centro
		t.look_at(centro + d, Vector3.UP)
		t.rotate_y(giro)
		t.call("lanzar", -1.0)
		_expira_en(t, vida)
		if not primero:
			_sin_luz(t)
		primero = false
		if g.has("columna"):
			var col: Dictionary = g["columna"] as Dictionary
			_columnas.append({"toy": weakref(t), "ini": Time.get_ticks_msec(), "nace": float(col["nace"]), "t0": float(col["t0"]), "t": float(col["t"])})      # R4: crece de abajo arriba
		_tierra_solida.append({"toy": weakref(t), "celdas": celdas.duplicate()})


## 422: el Lanzador deshizo la tierra de `c`: el toy que la cubría se hunde ahora (su máquina `hunde`), no cuando le toque por vida.
func _al_tierra_deshecha(c: Vector2i) -> void:
	var quedan: Array = []
	for e in _tierra_solida:
		var t: Node3D = (e["toy"] as WeakRef).get_ref() as Node3D
		if t == null or not is_instance_valid(t) or not t.is_inside_tree():
			continue
		if (e["celdas"] as Array).has(c):
			t.call("morir")
			continue
		quedan.append(e)
	_tierra_solida = quedan


## 3/11 (R1/R2): el volumen que VIAJA (el muro de ᛜ + ᛇ, y su vuelta con ᛃ): un toy por copia (como mucho SITIOS_MAX) que recorre los eventos de tiempo de la lógica, en el CENTRO del volumen (la posición del evento más su
## adelanto) y con la orientación de siempre (el muro mira donde se lanzó, también en la vuelta). Una bola (lo que viaja sin solidez) además se orienta a lo largo del camino y sale a media altura.
func _volumen_que_viaja(elemento: String, h: Hechizo, g: Dictionary, suelo: float, d: Vector3) -> void:
	var adelanto_u: float = Lanzador3D.GeometriaV2.adelanto(h.geo()) * Terreno3D.casilla
	var por_copia: Dictionary = {}
	for e in (g.get("eventos", []) as Array):
		var ed: Dictionary = e
		var p2: Vector2 = ed.get("pos", Vector2.ZERO)
		var de2: Vector2 = ed.get("dir", Vector2(d.x, d.z))
		var de3: Vector3 = Vector3(de2.x, 0.0, de2.y)
		de3 = de3.normalized() if de3.length() > 0.01 else d
		var lista: Array = por_copia.get(int(ed.get("copia", 0)), [])
		lista.append({"t": float(ed.get("t", 0.0)), "p": Vector3(p2.x, suelo, p2.y) + de3 * adelanto_u})
		por_copia[int(ed.get("copia", 0))] = lista
	var primero: bool = true
	var n_toys: int = 0
	for copia in por_copia:
		var ruta: Array = por_copia[copia]
		if _vivos >= MAX_VIVOS or ruta.size() < 2 or n_toys >= SITIOS_MAX:
			continue
		n_toys += 1
		var t: Node3D = _nuevo(elemento)
		t.call("desde_hechizo", h)
		_colgar(t)
		var es_bola: bool = int(t.get("figura")) == 0
		var alto: float = maxf(float(t.get("semieje_y")), ALTO_BOLA_QUIETA_MIN) if es_bola else 0.0
		var q: Array = []
		for r in ruta:
			q.append({"t": float((r as Dictionary)["t"]), "p": ((r as Dictionary)["p"] as Vector3) + Vector3(0.0, alto, 0.0)})
		t.global_position = (q[0] as Dictionary)["p"] as Vector3
		if es_bola:
			_orientar(t, ((q[q.size() - 1] as Dictionary)["p"] as Vector3) - ((q[0] as Dictionary)["p"] as Vector3))
		else:
			t.look_at(t.global_position + d, Vector3.UP)
			t.rotate_y(float(FuegoToy.describir(h, Terreno3D.casilla)["giro_y"]))
		t.call("lanzar", -1.0)
		if not primero:
			_sin_luz(t)                                # presupuesto: una sola luz por hechizo
		primero = false
		_sigue.append({"toy": weakref(t), "hv": null, "ruta": q, "t": 0.0})


## 3/11 (R3): los orbes de ᛃ + ᚠ sin flecha: UN toy BOLA por orbe (la misma bola que un proyectil, con cola) que sigue la posición que calcula la lógica (`HechizoVivo.orbes[i]["p"]`). Cuando la lógica apaga el orbe
## (acaba la órbita) se deshace; si el orbe salió disparado contra un enemigo (ᚨ), esa bola se apaga y el proyectil que nace lo dibuja el camino de siempre. Solo la primera lleva luz.
func _orbes(elemento: String, hv: HechizoVivo, o: Dictionary) -> void:
	var r: float = float(o.get("radio_orbe", 0.3))
	for i in range(int(o.get("n", 0))):
		if _vivos >= MAX_VIVOS:
			return
		var t: Node3D = _nuevo(elemento)
		t.call("desde_hechizo", hv.h)
		t.call("definir", FuegoToy.Figura.BOLA, r, r, r, true)
		_colgar(t)
		var p0: Vector3 = (hv.orbes[i] as Dictionary)["p"] as Vector3
		t.global_position = p0
		t.call("lanzar", -1.0)
		if i > 0:
			_sin_luz(t)
		_orbes_vivos.append({"toy": weakref(t), "hv": weakref(hv), "i": i})


## 28/11 (la Coca): el MISMO haz que dibuja un hechizo de la jugadora, pedido desde fuera (un enemigo que escupe): de `desde` (la boca) a `hasta`, con el eje a la altura de `desde` sobre `suelo`.
## Solo dibuja; el daño lo pone quien lo pide. Devuelve el toy (o null si no se dibuja con toys ese elemento o no caben más).
## `choques`: dónde choca según quien lo pide, con el formato de `HechizoVivo._haz_choques` ([{punto, normal, tipo «muro» | «enemigo» | «objeto»}]): el agua se abre ahí (salpicadura del toy, tope del gas).
## `cuerpos`: nodos que el gas trata como obstáculo sólido solo en este haz (la jugadora): el agua los rodea de verdad, no los atraviesa.
func haz_suelto(elemento: String, h: Hechizo, desde: Vector3, hasta: Vector3, suelo: float, vida: float, choques: Array = [], cuerpos: Array = []) -> Node3D:
	if h == null or not activo() or not usa_toy(elemento) or _mundo == null or not is_instance_valid(_mundo) or _vivos >= MAX_VIVOS:
		return null
	var antes: int = int(creados[elemento])
	var largo: float = Vector3(hasta.x - desde.x, 0.0, hasta.z - desde.z).length()
	h.set_meta(META_VIDA_EXACTA, true)
	_haz(elemento, h, {"desde": desde, "hasta": hasta, "largo": largo, "choques": choques, "cuerpos_solidos": cuerpos}, suelo, vida, desde)
	return ultimo if int(creados[elemento]) > antes else null


## Un haz (ᛁ): del cast point a la punta que calculó la lógica; su largo es el recorrido real (se para en un muro), la altura de su eje la de la mano.
func _haz(elemento: String, h: Hechizo, hz: Dictionary, suelo: float, vida: float, origen: Vector3) -> void:
	if _vivos >= MAX_VIVOS:
		return
	var desde: Vector3 = hz["desde"] as Vector3
	var hasta: Vector3 = hz["hasta"] as Vector3
	var t: Node3D = _nuevo(elemento)
	t.call("desde_hechizo", h)
	# Integración 10/11: el haz de TIERRA nace a los pies (origen) con su alto fijo (REF_HAZ); el resto, de la mano. Los choques (9/11) se pasan a TODOS los toys que los
	# tengan, medidos desde el mismo punto donde se coloca el toy.
	var tierra: TierraToy = t as TierraToy
	var inicio: Vector3 = origen if tierra != null else desde
	var alto: float = TierraToy.REF_HAZ.y if tierra != null else maxf(desde.y - suelo, 0.4)
	# 12/11 (tamaño de los haces): el grosor y el choque × k (HazGas.escala_de: 0,5 con una ᛁ .. 1 con MAX_GLIFOS glifos). El largo es el de la lógica.
	var k: float = HazGas.escala_de(h)
	if "escala_haz" in t:
		t.set("escala_haz", k)
	var al: Vector3 = Vector3(hasta.x - inicio.x, 0.0, hasta.z - inicio.z)
	var largo := maxf(al.length(), 0.3)  # desde la boca real del toy hasta la punta en planta
	var chq: Array = _choques_locales(hz.get("choques", []) as Array, inicio, al)
	var hielo: HieloToy = t as HieloToy
	if hielo != null:
		_hielo_impacto(hielo, chq, largo)        # 19/11 (opción 19b): antes de construir el haz; solo el dibujo, la lógica no cambia
	t.call("definir", FuegoToy.Figura.HAZ, largo * 0.5, alto, Hechizo.HAZ_ANCHO * Terreno3D.casilla * 0.5 * k, false)
	if "choques" in t:
		t.set("choques", chq)       # 9/11: la salpicadura y la luz del suelo se dibujan donde la lógica dice que choca
	_colgar(t)
	t.global_position = Vector3(inicio.x, suelo, inicio.z)
	if al.length() > 0.01:
		t.look_at(t.global_position + al, Vector3.UP)
	if tierra != null:
		tierra.anclar_linea_al_suelo(func(pie: Vector3) -> float:
			var celda: Vector2i = Terreno3D.celda_de(pie)
			return Terreno3D.y_pies(celda) if Terreno3D.en_mapa(celda) else suelo)
	t.call("lanzar", -1.0)
	_ritmo_nacer(t, float(h.get_meta(META_RITMO_NACER, 1.0)))
	# 7/11: la vida del haz (HAZ_DURA_S 0,9 s) puede ser MENOR que su «nacer» (el haz de tierra con 14 púas tarda 0,94 s en brotar): el hundimiento empezaba antes de que salieran las últimas y nunca
	# se veían todas arriba. El dibujo aguanta al menos lo que tarda en nacer + una pausa; la lógica (daño, casillas) sigue con su HAZ_DURA_S.
	var ap_n: AnimationPlayer = t.get_node_or_null("Anim") as AnimationPlayer
	if ap_n != null and ap_n.has_animation("nacer") and not bool(h.get_meta(META_VIDA_EXACTA, false)):
		vida = maxf(vida, ap_n.get_animation("nacer").length / maxf(ap_n.speed_scale, 0.05) + 0.45)
	_expira_en(t, maxf(vida, 0.3))
	if elemento == "fuego" and _haz_con_gas(h, hz, suelo, vida):
		HazGasJuego.solo_luz(t)              # el gas dibuja el chorro y la masa; del FuegoToy quedan la luz del suelo y la del hechizo
		HazAdornosToy.poner(t.get_parent(), hz, elemento, vida, suelo, origen)      # 25/11: fogonazo y lenguas en la mano, chispas y llamas donde choca (lo que el gas no tiene)
	elif elemento == "agua" and t is AguaToy and _haz_con_gas(h, hz, suelo, vida, "agua"):
		HazGasJuego.ocultar_toy(t)           # 10/11: el gas en modo agua dibuja el chorro, la lámina y las gotas; el AguaToy sigue vivo pero no se ve
		HazAdornosToy.poner(t.get_parent(), hz, elemento, vida, suelo, origen)      # 25/11: rocío y vaho en la mano, salpicadura y espuma donde choca
	elif elemento == "agua" and t is AguaToy:
		# Sin gas disponible, el cono del toy también debe alcanzar al
		# enemigo durante el retroceso. Anclar la boca a la mano.
		for ch in hz.get("choques", []):
			if ch.has("cuerpo_id") and ch.get("corte", false):
				if ap_n != null and ap_n.has_animation("nacer"):
					ap_n.speed_scale = maxf(ap_n.speed_scale, ap_n.get_animation("nacer").length / 0.12)
				var seguir := t.create_tween()
				seguir.tween_method(_agua_sobre_cuerpo.bind(t, ch.cuerpo_id, desde, al.normalized(), largo, alto), 0.0, 1.0, vida)
				break
	elif elemento == "viento" and _haz_con_gas(h, hz, suelo, vida, "viento"):
		HazGasJuego.ocultar_toy(t)           # 11/11: el gas en modo viento dibuja la hélice de bruma, el polvo y las hojas (ajuste vfx_haz_gas_viento, encendido de serie desde el 11/11)
	elif elemento == "rayo" and _haz_con_gas(h, hz, suelo, vida, "rayo"):
		HazGasJuego.solo_luces(t)            # 11/11: el gas en modo rayo dibuja el trazo, los arcos y el halo; del RayoToy queda la luz (ajuste vfx_haz_gas_rayo, encendido de serie desde el 11/11)


## 9/11 (Pablo, prototipo A llevado al juego): el haz de FUEGO se dibuja con la simulación de gas toon (HazGasJuego) contra los sólidos reales, si hay RenderingDevice
## (Forward+ / Mobile), el ajuste `magic_symbols/vfx_haz_gas` está encendido (lo está de serie) y no se ha llegado al tope de instancias. Si no, false: el FuegoToy HAZ de siempre.
## 10/11: el de AGUA igual, con el gas en modo agua y su propio ajuste `magic_symbols/vfx_haz_gas_agua`; si no, el AguaToy HAZ de siempre. El tope es de los dos juntos.
## Solo dibuja: lo que hace el haz (daño, alcance, ticks, choques) lo sigue decidiendo HechizoVivo.
var gas: HazGasJuego = null


static func _agua_sobre_cuerpo(_t: float, toy: AguaToy, id: int, mano: Vector3, dir: Vector3, largo: float, alto: float) -> void:
	var ob := instance_from_id(id) as Combate3D
	if not is_instance_valid(ob) or not ob.is_inside_tree() or ob.muerto or not is_instance_valid(toy):
		return
	var ch := {}
	HechizoVivo._ajustar_contacto_haz(ch, ob, mano, dir)
	if not ch.has("punto"):
		return
	var a: Vector3 = ch.punto - mano
	var d := a.dot(dir)
	if d < 0.2 or d > largo + 1.35 or absf(a.dot(dir.cross(Vector3.UP))) > 0.45:
		return
	var cel := Terreno3D.celda_de(ch.punto)
	if not Terreno3D.en_mapa(cel) or Terreno3D.celda_solida(cel, 0):
		return
	var base := Basis.looking_at(a.normalized(), Vector3.UP)
	base.z *= a.length() / largo
	toy.global_transform = Transform3D(base, mano - base.y * alto)


func _haz_con_gas(h: Hechizo, hz: Dictionary, suelo: float, vida: float, elemento: String = "fuego") -> bool:
	if not HazGasJuego.disponible(elemento):
		return false
	if gas == null or not is_instance_valid(gas):
		gas = HazGasJuego.conectar(_mundo)
	return gas.haz(h, hz, suelo, vida, elemento) != null


## Radio (m) que se da a un enemigo u objeto atravesado por el haz de hielo: la corona crece alrededor de su pie, fuera de este radio.
const HIELO_RADIO_IMPACTO: float = 0.35


## 19/11 (opción 19b): dónde dibuja su impacto el haz de HIELO, a partir de los mismos choques locales que fuego, agua y rayo. Devuelve {tope, impacto, radio}:
## un TOPE (muro, casilla sólida, barrera) corta el dibujo (`HazChoque.largo_corte`) y la corona crece en él; sin tope, el primer ENEMIGO u OBJETO atravesado pone la corona a su pie y el haz
## se dibuja entero (la lógica lo atraviesa); sin choques, la corona en la punta. -1 = no aplica.
static func hielo_impacto_de(choques: Array, largo: float) -> Dictionary:
	if not FuegoToy.haz_ideas:
		return {"tope": -1.0, "impacto": -1.0, "radio": 0.0}
	var corte: float = HazChoque.largo_corte(choques, largo)
	if corte < largo - 0.0001:
		# 21/11: si lo que corta el haz es un ENEMIGO (choque con `corte`, ver HechizoVivo.HAZ_CORTA_EN_ENEMIGO) y no un muro, la corona crece a su pie en vez de contra un tope
		var d_corte: float = INF
		var es_enemigo: bool = false
		for ch in choques:
			if ch is Dictionary and (ch as Dictionary).has("d") and String((ch as Dictionary).get("tipo", "muro")) == "muro" and float((ch as Dictionary)["d"]) < d_corte:
				d_corte = float((ch as Dictionary)["d"])
				es_enemigo = bool((ch as Dictionary).get("corte", false))
		if es_enemigo:
			return {"tope": -1.0, "impacto": maxf(minf(d_corte, largo), 0.1), "radio": HIELO_RADIO_IMPACTO}
		return {"tope": corte, "impacto": -1.0, "radio": 0.0}
	var primero: float = -1.0
	for ch in choques:
		if not (ch is Dictionary and (ch as Dictionary).has("d")):
			continue
		var tipo: String = String((ch as Dictionary).get("tipo", "muro"))
		if tipo != "enemigo" and tipo != "objeto":
			continue
		var d: float = float((ch as Dictionary)["d"])
		if primero < 0.0 or d < primero:
			primero = d
	if primero > 0.0:
		return {"tope": -1.0, "impacto": minf(primero, largo), "radio": HIELO_RADIO_IMPACTO}
	return {"tope": -1.0, "impacto": -1.0, "radio": 0.0}


static func _hielo_impacto(t: HieloToy, choques: Array, largo: float) -> void:
	var r: Dictionary = hielo_impacto_de(choques, largo)
	t.haz_tope = float(r["tope"])
	t.haz_tope_radio = 0.0
	t.haz_impacto = float(r["impacto"])
	t.haz_impacto_radio = float(r["radio"])


## Los choques del haz (mundo: punto y normal) en el espacio del toy, que mira a -Z desde la mano (`al` = hacia dónde va el haz): [{d: m a lo largo, x: m a un lado, n: normal local}].
## Se descartan los que quedan detrás de la mano o más allá del largo (no son del haz).
static func _choques_locales(choques: Array, desde: Vector3, al: Vector3) -> Array:
	var res: Array = []
	if al.length() < 0.01:
		return res
	var fwd: Vector3 = al.normalized()
	var der: Vector3 = fwd.cross(Vector3.UP).normalized()           # el +X local del toy tras look_at
	var largo: float = al.length()
	for ch in choques:
		var p: Vector3 = (ch as Dictionary)["punto"] as Vector3
		var n: Vector3 = (ch as Dictionary)["normal"] as Vector3
		var d: float = (p - desde).dot(fwd)
		if d < 0.1 or d > largo + 0.3:
			continue
		res.append({"d": d, "x": (p - desde).dot(der), "n": Vector3(n.dot(der), n.y, -n.dot(fwd)), "tipo": String((ch as Dictionary).get("tipo", "muro")), "corte": bool((ch as Dictionary).get("corte", false))})
	return res


## 5/11 (Pablo, el dragón de pared: «desacelera las llamas un 30 % para que crezcan menos rápido»): quien lanza el hechizo puede marcarlo con la meta `ritmo_nacer_vfx` (× la velocidad de «nacer»;
## 0,7 = un 30 % más lento). Solo el crecimiento: al acabar «nacer» el toy vuelve a ritmo 1 (su «morir» dura lo de siempre). Sin la meta no cambia nada.
const META_RITMO_NACER: StringName = &"ritmo_nacer_vfx"
## 25/11 (el dragón de pared: «que coincida el apagar el haz con que el fuego para»): con esta meta a true, el haz vive EXACTAMENTE la vida que dice la lógica
## (`Hechizo.HAZ_DURA_S` + `permanencia`), sin el mínimo de «nacer + 0,45 s»: el dragón acorta su último haz para que acabe cuando calla. Sin la meta no cambia nada.
const META_VIDA_EXACTA: StringName = &"vida_exacta_vfx"


func _ritmo_nacer(t: Node3D, ritmo: float) -> void:
	if absf(ritmo - 1.0) < 0.001:
		return
	var ap: AnimationPlayer = t.get_node_or_null("Anim") as AnimationPlayer
	if ap == null or not ap.has_animation("nacer"):
		return
	ap.speed_scale = maxf(ritmo, 0.05)
	var ref: WeakRef = weakref(ap)
	_mundo.get_tree().create_timer(ap.get_animation("nacer").length / ap.speed_scale, false).timeout.connect(func() -> void:
		var a: AnimationPlayer = ref.get_ref() as AnimationPlayer
		if a != null and is_instance_valid(a):
			a.speed_scale = 1.0)


func _sin_luz(t: Node3D) -> void:
	var l: OmniLight3D = t.find_child("Luz", true, false) as OmniLight3D
	if l != null:
		l.visible = false
		l.light_energy = 0.0
		t.set("luz", 0.0)


# ------------------------------------------------------------------ expiración ------------------------------------------------------------------

func _expira_en(t: Node3D, vida: float) -> void:
	_mundo.get_tree().create_timer(vida, false).timeout.connect(_expirar.bind(weakref(t)))


## Se acabó la vida que dijo la lógica: una zona esférica se apaga (el agua, que explota en área, lo hace; el fuego se deshace), lo demás hace su «morir».
func _expirar(ref: WeakRef) -> void:
	var t: Node3D = ref.get_ref() as Node3D
	if t == null or not is_instance_valid(t) or not t.is_inside_tree():
		return
	if int(t.get("figura")) == 0:
		if t.get("area_al_impactar") == true:      # sin lista de clases; FuegoToy no tiene la propiedad (get = null)
			if t.has_meta("estalla_m"):
				t.call("impactar_en", t.global_position, Vector3.UP, float(t.get_meta("estalla_m")))      # R5: con el radio de la lógica
			else:
				t.call("impactar_en", t.global_position, Vector3.UP)
		else:
			t.call("terminar_sin_choque")
	else:
		t.call("morir")
