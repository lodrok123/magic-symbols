class_name JarronCargado
extends RefCounted

## JARRONES CARGADOS (6/12/2026): un `Rompible3D` con `contenido=<resina|agua|baba|humo>` guarda algo dentro y lo suelta, UNA vez, en el punto donde se rompe y por la causa que sea:
##   · lanzado por la jugadora (`CargarObjeto3D`, al caer o chocar)                              → causa «lanzado»
##   · golpeado donde está (un hechizo, un empujón, una explosión, otro jarrón que revienta al lado) → causa «golpe»
##   · se le cae de los brazos porque la golpean (o muere con él encima): estalla a sus pies          → causa «en_brazos» (el riesgo de cargarlo)
## Un jarrón que nace roto (su flag ya estaba puesta) no hace nada. Sin `contenido`, el jarrón es el de siempre, byte a byte.
##
## QUÉ HACE CADA CONTENIDO (reutiliza lo que ya existe, no inventa reglas):
##   resina → el mismo efecto que el lanzable `bomba_resina` (`Lanzables.aplicar`: prende la casilla y hace su daño)
##   baba   → el de `tarro_baba` (la casilla y sus cuatro vecinas, pegajosas)
##   humo   → el de `bomba_humo` (los enemigos cerca pierden de vista a la jugadora)
##   agua   → el derrame SIN daño de la tinaja frágil (`tinaja_fragil_3d.gd`: sus funciones estáticas), centrado en la casilla donde rompe; rompe la costra de brasa, ablanda el barro…
## Sin los consumibles gastados: es un efecto del escenario, no sale de la bolsa.

const Tinaja = preload("res://objetos/tinaja_fragil_3d.gd")
const HumoToy = preload("res://presentacion/vfx/toy/humo_toy.gd")

## Interruptor de todo lo de los jarrones cargados. Apagado, un jarrón con `contenido` se rompe como uno vacío (sin efecto ni marca).
static var ACTIVO: bool = true

## Una fila por contenido: `nombre` = cómo se dice en la pista («Coger (resina)») · `color` = el de la marca del jarrón y del rótulo · `objeto` = el consumible lanzable cuyo efecto copia (en el agua no hay: es el derrame).
## Los colores salen del color de cada objeto en `objetos.tsv` (resina #D9772B, humo #9A9A94, baba #7FBF4F) y del agua del mundo.
static var CONTENIDOS: Dictionary = {
	"resina": {"nombre": "resina", "color": Color(0.851, 0.467, 0.169), "objeto": "bomba_resina"},
	"agua": {"nombre": "agua", "color": Color(0.30, 0.78, 0.95), "objeto": ""},
	"baba": {"nombre": "baba", "color": Color(0.498, 0.749, 0.310), "objeto": "tarro_baba"},
	"humo": {"nombre": "humo", "color": Color(0.604, 0.604, 0.580), "objeto": "bomba_humo"},
}

## 21/12 (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md, «el toque llena, la flecha rompe»): lo que solo se consigue JUGANDO, tocando un jarrón vacío con el sello de fuego. No es un
## `contenido=` de mapa (por eso no está en CONTENIDOS). Al romperse prende su casilla y lo que haya en ella, sin daño propio (la bomba de resina sí hace daño).
const BRASAS: String = "brasas"
const FILA_BRASAS: Dictionary = {"nombre": "brasas", "color": Color(1.0, 0.30, 0.06), "objeto": ""}
## Qué deja dentro el toque de cada elemento en un jarrón VACÍO.
const LLENA: Dictionary = {"fuego": BRASAS, "agua": "agua"}

# La marca visible (25/12/2026, Pablo: que cada mecanismo se entienda por su física): lo que hay DENTRO se ve en la boca. Agua = agua de verdad; brasas = ascuas; resina = su película;
# lo demás va tapado con un paño atado. No toca el modelo del jarrón (nada se estira). El aro y la bola de antes quedan de respaldo si falta la tapa.
const TAPA_PANO: String = "res://arte/gondemunde/go_tapa_pano.glb"
const TAPA_BOCA: float = 0.54                 ## u: la boca para la que está modelado el paño
const ASCUAS: String = "res://arte/gondemunde/go_brasas_a.glb"
const ASCUAS_ANCHO: float = 2.5               ## u: lo que mide de lado el lecho de brasas del modelo
const ASCUAS_CENTRO: Vector3 = Vector3(-0.176, 0.0, -0.082)
static var MARCA_ALTO_K: float = 0.96        ## altura de la marca de resina sobre la base, como fracción del alto del jarrón (`Rompible3D._alto`)
static var MARCA_RESINA_K: float = 1.08      ## radio de la película de resina respecto al borde de la boca
static var MARCA_RADIO_ARO: float = 0.27     ## u: radio medio del aro de respaldo
static var MARCA_GROSOR_ARO: float = 0.045   ## u: grosor del aro de respaldo
static var MARCA_RADIO_TAPON: float = 0.11   ## u: radio del tapón de respaldo
static var AGUA_BAJO_BORDE: float = 0.035    ## u: cuánto queda el agua (y las ascuas) bajo el borde
static var TINTE_PANO: float = 0.45          ## cuánto tiñe el paño el color del contenido (0 = paño limpio)


static func valido(contenido: String) -> bool:
	return CONTENIDOS.has(contenido)


## Cómo se dice el contenido en la pista de proximidad («resina»); "" si no es un contenido.
static func nombre_de(contenido: String) -> String:
	return String(fila_de(contenido).get("nombre", ""))


## La fila de un contenido, venga del mapa o del toque ({} si no existe).
static func fila_de(contenido: String) -> Dictionary:
	if contenido == BRASAS:
		return FILA_BRASAS
	return CONTENIDOS.get(contenido, {}) as Dictionary


## Lo que hace un TOQUE de `elemento` a un jarrón con `contenido`: «llena_brasas», «llena_agua», «apaga» (agua sobre brasas), «vapor» (fuego sobre agua), «rompe» (fuego sobre resina:
## revienta) o "" (nada: el humo y la baba van tapados).
static func toque(contenido: String, elemento: String) -> String:
	if not LLENA.has(elemento):
		return "rompe"
	match contenido:
		"":
			return "llena_%s" % String(LLENA[elemento])
		BRASAS:
			return "apaga" if elemento == "agua" else ""
		"agua":
			return "vapor" if elemento == "fuego" else ""
		"resina":
			return "rompe" if elemento == "fuego" else ""
	return ""


## La BOCA real del jarrón, medida en su malla (cada modelo tiene la suya): {centro (en el borde, respecto a `raiz`), dentro (radio interior), fuera (radio exterior)}.
static func boca_de(raiz: Node3D, alto: float) -> Dictionary:
	var puntos := PackedVector3Array()
	var modelo: Node = raiz.get_node_or_null("modelo")
	if modelo != null:
		var mallas: Array = modelo.find_children("*", "MeshInstance3D", true, false)
		if modelo is MeshInstance3D:
			mallas.append(modelo)
		for n in mallas:
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.mesh == null:
				continue
			var t: Transform3D = mi.transform
			var padre: Node = mi.get_parent()
			while padre != raiz and padre is Node3D:
				t = (padre as Node3D).transform * t
				padre = padre.get_parent()
			for i in range(mi.mesh.get_surface_count()):
				var verts: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for v in verts:
					puntos.append(t * v)
	if puntos.is_empty():
		return {"centro": Vector3(0.0, alto * MARCA_ALTO_K, 0.0), "dentro": 0.2, "fuera": 0.28}
	var arriba: float = -INF
	var abajo: float = INF
	for v in puntos:
		arriba = maxf(arriba, v.y)
		abajo = minf(abajo, v.y)
	var borde: float = arriba - (arriba - abajo) * 0.04
	var minimo := Vector2(INF, INF)
	var maximo := Vector2(-INF, -INF)
	for v in puntos:
		if v.y >= borde:
			minimo = minimo.min(Vector2(v.x, v.z))
			maximo = maximo.max(Vector2(v.x, v.z))
	var centro: Vector2 = (minimo + maximo) * 0.5
	var dentro: float = INF
	var fuera: float = 0.0
	for v in puntos:
		if v.y >= borde:
			var r: float = Vector2(v.x, v.z).distance_to(centro)
			dentro = minf(dentro, r)
			fuera = maxf(fuera, r)
	return {"centro": Vector3(centro.x, arriba, centro.y), "dentro": dentro, "fuera": fuera}


## Cuelga del jarrón `raiz` la marca de `contenido` (sin tocar el modelo). Devuelve el nodo.
static func poner_marca(raiz: Node3D, contenido: String, alto: float) -> Node3D:
	var color: Color = fila_de(contenido)["color"]
	var marca := Node3D.new()
	marca.name = "marca_contenido"
	var boca: Dictionary = boca_de(raiz, alto)
	marca.position = boca["centro"]           # 25/12/2026: en la boca de verdad (también la resina, que flotaba un palmo por encima)
	if contenido == "resina":
		# 8/12 (Pablo, 3.ª pasada): la resina es UNA película continua (cúpula en la boca, borde redondeado y chorretones por fuera), con el shader común de
		# sustancia; ya no son un aro y un tapón sueltos. La marca de resina tiene un solo hijo MeshInstance3D, «pelicula».
		var pel := MeshInstance3D.new()
		pel.name = "pelicula"
		pel.mesh = Sustancias.malla_pelicula(float(boca["fuera"]) * MARCA_RESINA_K, 1)
		pel.material_override = Sustancias.resina()
		marca.add_child(pel)
		raiz.add_child(marca)
		return marca
	if contenido == "agua":
		_marca_agua(marca, float(boca["dentro"]))
	elif contenido == BRASAS:
		_marca_brasas(marca, float(boca["dentro"]))
	elif ResourceLoader.exists(TAPA_PANO):
		_marca_pano(marca, float(boca["fuera"]), color)
	else:
		_marca_respaldo(marca, color)
	raiz.add_child(marca)
	return marca


static func _disco(radio: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = radio
	disco.bottom_radius = radio
	disco.height = 0.006
	disco.radial_segments = 32
	disco.rings = 1
	mi.mesh = disco
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## El agua aprobada, quieta y un poco por debajo del borde, con el canto mojado que coge el brillo de las luces.
static func _marca_agua(marca: Node3D, radio: float) -> void:
	var agua := _disco(radio * 1.08, Tinaja.agua_quieta(0.6))
	agua.name = "agua"
	agua.position.y = -AGUA_BAJO_BORDE
	marca.add_child(agua)
	var mojado := StandardMaterial3D.new()
	mojado.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mojado.albedo_color = Color(0.05, 0.08, 0.08, 0.4)
	mojado.roughness = 0.08
	mojado.metallic_specular = 1.0
	var canto := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = radio
	toro.outer_radius = radio + 0.04
	canto.mesh = toro
	canto.material_override = mojado
	canto.scale = Vector3(1.0, 0.4, 1.0)
	canto.name = "canto_mojado"
	marca.add_child(canto)


## Ascuas dentro de la boca y su luz (el jarrón de brasas alumbra: en brazos sirve de farol).
static func _marca_brasas(marca: Node3D, radio: float) -> void:
	var ascuas: Node3D = null
	if ResourceLoader.exists(ASCUAS):
		ascuas = (load(ASCUAS) as PackedScene).instantiate() as Node3D
		var k: float = radio * 2.3 / ASCUAS_ANCHO
		ascuas.scale = Vector3.ONE * k
		ascuas.position = -ASCUAS_CENTRO * k + Vector3(0.0, -AGUA_BAJO_BORDE, 0.0)
		for n in ascuas.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			for j in range(mi.mesh.get_surface_count()):
				var mat: BaseMaterial3D = mi.get_active_material(j) as BaseMaterial3D
				if mat != null and mat.resource_name.begins_with("ascua"):
					var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
					copia.emission_energy_multiplier = mat.emission_energy_multiplier * 1.3
					mi.set_surface_override_material(j, copia)
	else:
		var viva := StandardMaterial3D.new()
		viva.albedo_color = Color(0.9, 0.28, 0.06)
		viva.emission_enabled = true
		viva.emission = Color(0.95, 0.3, 0.06)
		viva.emission_energy_multiplier = 1.2
		ascuas = _disco(radio * 1.08, viva)
		ascuas.position.y = -AGUA_BAJO_BORDE
	ascuas.name = "ascuas"
	marca.add_child(ascuas)
	var luz := OmniLight3D.new()
	luz.name = "luz_brasas"
	luz.light_color = Color(1.0, 0.45, 0.18)
	luz.light_energy = 0.9
	luz.omni_range = 3.6
	luz.shadow_enabled = false
	luz.position = Vector3(0.0, 0.3, 0.0)
	marca.add_child(luz)
	LuzTitila3D.aplicar(luz, 0.6)


## Tapado con un paño atado, teñido un poco del color de lo que guarda. Escala uniforme a la boca.
static func _marca_pano(marca: Node3D, radio: float, color: Color) -> void:
	var tapa: Node3D = (load(TAPA_PANO) as PackedScene).instantiate() as Node3D
	tapa.name = "tapon"
	tapa.scale = Vector3.ONE * (radio * 2.0 / TAPA_BOCA)
	var mallas: Array = tapa.find_children("*", "MeshInstance3D", true, false)
	if tapa is MeshInstance3D:
		mallas.append(tapa)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		for j in range(mi.mesh.get_surface_count()):
			var mat: BaseMaterial3D = mi.get_active_material(j) as BaseMaterial3D
			if mat == null:
				continue
			var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
			copia.albedo_color = mat.albedo_color * Color.WHITE.lerp(color, TINTE_PANO)
			mi.set_surface_override_material(j, copia)
	marca.add_child(tapa)


## Respaldo sin la tapa: el aro y el tapón de primitivas de antes.
static func _marca_respaldo(marca: Node3D, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.5
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.6
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = MARCA_RADIO_ARO - MARCA_GROSOR_ARO
	toro.outer_radius = MARCA_RADIO_ARO + MARCA_GROSOR_ARO
	aro.mesh = toro
	aro.material_override = mat
	aro.name = "aro"
	marca.add_child(aro)
	var tapon := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = MARCA_RADIO_TAPON
	esfera.height = MARCA_RADIO_TAPON * 2.0
	tapon.mesh = esfera
	tapon.material_override = mat
	tapon.position = Vector3(0.0, MARCA_RADIO_TAPON * 0.6, 0.0)
	tapon.name = "tapon"
	marca.add_child(tapon)


## Suelta el contenido en `punto` (suelo). Devuelve {contenido, causa, efecto, enemigos, ...} y apunta el evento «jarron_cargado» en el diario.
## `arbol`: el árbol de la escena · `jugador`: la jugadora (para el humo y la resina) · `causa`: «lanzado», «golpe» o «en_brazos».
static func romper_en(arbol: SceneTree, contenido: String, punto: Vector3, jugador: Node3D, causa: String) -> Dictionary:
	var res: Dictionary = {"contenido": contenido, "causa": causa, "efecto": "", "enemigos": 0}
	if arbol == null or fila_de(contenido).is_empty():
		return res
	Lanzador3D.ultimo_gesto = ""                  # lo que sale del jarrón ya no es el toque o la flecha que lo rompió
	var fila: Dictionary = fila_de(contenido)
	if contenido == BRASAS:
		var lanz_b: Node = arbol.get_first_node_in_group("spellcaster")
		if lanz_b != null and lanz_b.has_method("impacto_filtrado"):
			lanz_b.call("impacto_filtrado", "fuego", punto)
		res["efecto"] = "brasas"
		res["objetos"] = Lanzables._objetos(arbol, "fuego", [Terreno3D.celda_de(punto)], Vector3.ZERO, 1.0)
	elif contenido == "agua":
		var d: Dictionary = derramar(arbol, punto)
		res["efecto"] = "derrame"
		res["enemigos"] = int(d["enemigos"])
		res["celdas"] = int(d["celdas"])
		res["alcanzados"] = int(d["alcanzados"])
	elif contenido == "resina" and preload("res://mundo/quimica_agua_3d.gd").verter_resina(arbol, punto):
		res["efecto"] = "flota"                    # 22/12: sobre el agua la resina no prende la casilla: flota ardiendo y se la lleva la corriente
	else:
		var lanz: Node = arbol.get_first_node_in_group("spellcaster")
		var r: Dictionary = Lanzables.aplicar(arbol, lanz, jugador, String(fila["objeto"]), punto)
		res["efecto"] = String(r.get("efecto", ""))
		res["enemigos"] = int(r.get("enemigos", 0))
		res["objetos"] = int(r.get("objetos", 0))
		res["casillas"] = int(r.get("casillas", 0))
		if contenido == "humo":
			# 13/12 (Pablo, revisión de reactivos: «No sale humo»): `Lanzables.aplicar` solo hace la REGLA (los enemigos pierden de vista a la jugadora); la nube que se
			# ve la ponía el proyectil `Lanzable3D`, y aquí no hay proyectil. Ahora el jarrón saca su nube, del radio y la duración de la bomba de humo.
			var ef: Dictionary = Objetos.efecto(String(fila["objeto"]))
			nube_humo(arbol, punto, float(ef.get("radio", 2.0)) * Terreno3D.casilla, float(ef.get("dura", 4.0)))
			res["nube"] = true
	if contenido == BRASAS or contenido == "resina":
		res["prendidos"] = preload("res://mundo/quimica_entorno_3d.gd").jarron(arbol, punto)
	PlayLog.event("jarron_cargado", {"contenido": contenido, "causa": causa, "enemigos": res["enemigos"]})
	return res


## 13/12: la NUBE DE HUMO que se ve al romperse el jarrón de humo: bocanadas grises de humo toon (el mismo módulo del polvo y el viento) que llenan un disco de
## `radio` u durante `dura` s y luego se deshacen. Solo presentación. Devuelve el nodo (grupo `nube_humo_jarron`; meta `bocanadas` = las emitidas).
## 22/12: `aspecto` cambia los colores (el vapor de la química usa la misma nube, blanca).
static func nube_humo(arbol: SceneTree, punto: Vector3, radio: float, dura: float, aspecto: Dictionary = {}) -> Node3D:
	if arbol == null:
		return null
	var padre: Node = arbol.current_scene if arbol.current_scene != null else arbol.root
	var raiz := Node3D.new()
	raiz.name = "NubeHumoJarron"
	raiz.add_to_group("nube_humo_jarron")
	padre.add_child(raiz)
	raiz.global_position = punto
	var humo: Node3D = HumoToy.new()
	raiz.add_child(humo)
	humo.montar(120, {"mundo": false, "claro": Color(0.84, 0.84, 0.82), "sombra": Color(0.55, 0.55, 0.57), "viejo": Color(0.46, 0.46, 0.48),
		"tam_ini": 0.8, "tam_fin": 2.1, "vida": 2.4, "deriva": Vector3(0.0, 0.22, 0.0), "opacidad": 0.92}.merged(aspecto, true))
	raiz.set_meta("bocanadas", 0)
	var dado := RandomNumberGenerator.new()
	dado.seed = int(absf(punto.x) * 131.0 + absf(punto.z) * 17.0) + 7
	var soltar: Callable = func(n: int, r_max: float) -> void:
		for i in n:
			var ang: float = dado.randf() * TAU
			var r: float = sqrt(dado.randf()) * r_max
			var fuera := Vector3(cos(ang), 0.0, sin(ang))
			humo.emitir(fuera * r + Vector3(0.0, 0.35 + dado.randf() * 0.6, 0.0), fuera * 0.35 + Vector3(0.0, 0.12, 0.0), 0.8 + dado.randf() * 0.4, 0.8 + dado.randf() * 0.5)
		raiz.set_meta("bocanadas", int(raiz.get_meta("bocanadas")) + n)
	soltar.call(10, radio * 0.25)                 # el estallido: sale del jarrón…
	var edad: Array = [0.0]
	var reloj := Timer.new()
	reloj.wait_time = 0.12
	reloj.autostart = true
	raiz.add_child(reloj)
	reloj.timeout.connect(func() -> void:
		edad[0] += 0.12
		if edad[0] < dura:
			soltar.call(4, radio * clampf(0.25 + edad[0] / 0.6, 0.25, 0.85))      # …y se abre hasta casi todo el radio en 0,4 s
		elif edad[0] > dura + 2.8:
			raiz.queue_free())
	return raiz


## El derrame sin daño de la tinaja frágil (mismas funciones y mismos contratos que `TinajaFragil3D.romper`), centrado en la casilla de `punto`.
## Devuelve {celdas, alcanzados (receptores que recibieron el agua), enemigos (de ellos, los de `combate3d`)}.
static func derramar(arbol: SceneTree, punto: Vector3) -> Dictionary:
	var centro: Vector2i = Terreno3D.celda_de(punto)
	var alcanzadas: Array = Tinaja.celdas_del_derrame(centro)
	for c in alcanzadas:
		var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		Mundo3D.aplicar_accion(AccionElemental.nueva("agua", p, 0.0, Tinaja.VOLUMEN / maxf(1, alcanzadas.size())))
	var res: Dictionary = preload("res://mundo/quimica_entorno_3d.gd").mojar(arbol, alcanzadas, punto, Tinaja.AGUA, Tinaja.agua_sin_dano())
	res["celdas"] = alcanzadas.size()
	return res
