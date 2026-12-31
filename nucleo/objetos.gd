class_name Objetos
extends RefCounted

## CATÁLOGO DE OBJETOS Y REACCIONES DEL MUNDO.
##
## Un objeto es solo datos: nombre, descripción, color de su icono y forma de dibujarlo.
## Los ingredientes se consiguen haciendo REACCIONAR un objeto del mundo con un elemento
## (electrificar una seta, quemar una flor...). La tabla REACCIONES dice qué sale de cada
## cruce; no hay sistema de cocina, solo el objeto en la mochila para usarlo en recetas.

## DESDE F0 (29/10, PLAN_BASE_DATOS) NADA DE ESTO SE ESCRIBE AQUÍ: `DATOS`, `PLANTAS`, `MINERALES`, `CLAVE`, `CURAN` y `CONSUMIBLES` se GENERAN al cargar
## el script desde las tablas de `res://nucleo/datos/` (las lee `BD`), para que los 30 y pico sitios que los leen hoy sigan funcionando sin cambiar.
## Si quieres un objeto nuevo, una planta nueva o un consumible nuevo, es una fila en `objetos.tsv` / `fuentes.tsv`, no una línea de GDScript.
##
## Cada entrada de `DATOS` conserva las claves de siempre: `nombre`, `desc`, `color` (Color), `forma` (la de `dibujar`: "frasco", "seta", "flor", "raiz", "cristal",
## "moneda", "tonico", "tarro", "infusion"...), `calidad` (solo si no es común), `usos` (frases del panel «Usos conocidos» del Inventario; sin ellas el panel dice que aún
## no se le conoce ninguno) y `efecto` (los números de un consumible; los lee `Consumibles`, ÚNICO sitio donde viven). Y gana las de la tabla: `categoria` (la de
## §2.1 del plan: hongo, planta, raiz, mineral, animal, botin, consumible, pigmento, clave, ropa, glifo), `etiquetas`, `potencia`, `pila`, `uso`, `modelo` y `zona`.
static var DATOS: Dictionary = {}

## --- Calidades (PLAN_PULSO_RESONANTE §7): común gris/blanco · raro azul claro (27/12) · épico morado · legendario dorado ---
## El ORDEN de `CALIDADES` es la escala de rareza (CofrePuzle.dar_botin elige por él el color del aviso).
## `color` pinta el borde del aviso al cogerlo y el aro del icono; `aviso_s` es lo que dura el aviso en pantalla.
const CALIDAD_COMUN: String = "comun"
const CALIDAD_RARO: String = "raro"
const CALIDAD_EPICO: String = "epico"
const CALIDAD_LEGENDARIO: String = "legendario"
const CALIDADES: Dictionary = {
	"comun": {"nombre": "Común", "color": Color(0.85, 0.87, 0.9), "aviso_s": 1.4},
	"raro": {"nombre": "Raro", "color": Color(0.30, 0.68, 1.0), "aviso_s": 2.2},
	"epico": {"nombre": "Épico", "color": Color(0.7, 0.4, 1.0), "aviso_s": 3.0},
	"legendario": {"nombre": "Legendario", "color": Color(1.0, 0.82, 0.3), "aviso_s": 4.5},
}

## Dónde sale cada mineral de un reactivo (gancho de la fase 3 del pulso). Se genera de `fuentes.tsv` (filas golpe/romper/tabla de un objeto de categoría
## mineral cuyo `de` es una veta, un cristal o un jarrón; la primera fila de cada `de` manda).
## reactivo del mundo -> {via: lo que le hace falta (elemento lanzado, "golpe" o "romper"), golpes: cuántos, da: el material}
static var MINERALES: Dictionary = {}

## Plantas del mundo (las que se ven en el suelo antes de reaccionar). Se genera de `fuentes.tsv`: la base es la fila `recoger` de la planta y la tabla son sus
## filas `reaccion` SIN condición (las que dependen de un estado del mundo, como el alga cargada de la charca electrificada, esperan a su fase).
## base: objeto original · tabla: etiqueta del elemento -> objeto resultante
static var PLANTAS: Dictionary = {}

## Las piezas de `fuentes.tsv` que son plantas (las demás `de` son enemigos, cofres, reactivos...). Las cuatro de siempre y las tres de la Cueva que llegan con F0.
const PIEZAS_PLANTA: PackedStringArray = ["seta", "seta_resonante", "flor", "raiz", "alga", "musgo", "helecho_cueva", "seta_palida", "lavanda", "bayas", "helecho", "flor_silvestre", "nenufar", "espadana", "tronco_resina", "ramas", "bejin", "brote_chispa", "cristal_escarcha"]   # 7/12: cinco recogibles con E sin viento/rayo/hielo (resina, corteza, esporas, brote de chispa, cristal de escarcha) · 3/12: nenúfar y espadaña del pantano · resonante: segundo paso autorizado, filas existentes de fuentes.tsv
## Pila por hueco de un objeto que no está en la tabla (lo de siempre: `Estado.PILA_MAX`).
const PILA_DEFECTO: int = 9

const ETIQUETAS: Array = ["rayo", "fuego", "hielo", "agua", "viento", "tierra"]
## Elementos que nacen de una pareja de sellos (`CombosSellos`) y no se dibujan: `elemento_de` los reconoce antes que a sus padres.
const DERIVADOS: Array = ["magma", "naturaleza"]

## --- Categorías de la bolsa (Fase 14.3) ---
## La bolsa ordena SIEMPRE por categoría: primero los componentes (ingredientes), luego las pociones, al final los objetos clave (llaves
## y cosas de misión). Dentro de cada una, por nombre. Sale de la columna `categoria` de la tabla (ver `categoria`).
const CATEGORIAS: Array = ["componentes", "pociones", "clave"]
## Los objetos de categoría «clave» de la tabla (llaves y cosas de misión; la ropa y los glifos también van a la pestaña clave pero no están aquí).
static var CLAVE: PackedStringArray = PackedStringArray()
## Objetos que curan (la bolsa les pone un corazón rojo, como Echoes of Wisdom): los que llevan `cura` o `tasa` en su `efecto`.
static var CURAN: PackedStringArray = PackedStringArray()
## Los consumibles del HUD, en el orden en que R los recorre (los de `uso = equipar`). Q usa el equipado (ver `Consumibles`). Van en la categoría de pociones.
## Primero los que el juego ya tenía (`estado = hay`, en el orden de la tabla: poción, tónico, bálsamo, infusión) y luego los nuevos, para que R no cambie de orden.
static var CONSUMIBLES: PackedStringArray = PackedStringArray()
## 10/11 (docs/PROPUESTA_CONSUMIBLES.md §8): los objetos que se LANZAN (`uso = lanzar`), en el orden de la tabla. No están en CONSUMIBLES (R no los recorre):
## van a la rueda de lanzables (`Estado.rueda`) y la G lanza el elegido (`Lanzables`). En la bolsa van con las pociones.
static var LANZABLES: PackedStringArray = PackedStringArray()


## Se ejecuta una vez, al cargar el script: rellena DATOS, PLANTAS, MINERALES, CLAVE, CURAN y CONSUMIBLES desde `BD`.
static func _static_init() -> void:
	_construir()


static func _construir() -> void:
	DATOS = {}
	var clave: PackedStringArray = PackedStringArray()
	var curan: PackedStringArray = PackedStringArray()
	var consumibles_hay: PackedStringArray = PackedStringArray()
	var consumibles_nuevos: PackedStringArray = PackedStringArray()
	var lanzables: PackedStringArray = PackedStringArray()
	var objs: Dictionary = BD.objetos()
	for id in objs:
		var o: Dictionary = objs[id]
		var d: Dictionary = {"nombre": o["nombre"], "desc": o["desc"], "color": o["color"], "forma": o["forma"]}
		if String(o["calidad"]) != "" and String(o["calidad"]) != CALIDAD_COMUN:
			d["calidad"] = o["calidad"]
		if not (o["usos"] as Array).is_empty():
			d["usos"] = o["usos"]
		if not (o["efecto"] as Dictionary).is_empty():
			d["efecto"] = o["efecto"]
		for k in ["categoria", "etiquetas", "potencia", "pila", "uso", "modelo", "zona"]:
			d[k] = o[k]
		DATOS[id] = d
		if String(o["categoria"]) == "clave":
			clave.append(id)
		var ef: Dictionary = o["efecto"]
		if ef.has("cura") or ef.has("tasa"):
			curan.append(id)
		if String(o["uso"]) == "lanzar":
			lanzables.append(id)
		if String(o["uso"]) == "equipar":
			if String(o["estado"]) == "hay":
				consumibles_hay.append(id)
			else:
				consumibles_nuevos.append(id)
	CLAVE = clave
	CURAN = curan
	CONSUMIBLES = consumibles_hay + consumibles_nuevos
	LANZABLES = lanzables
	_construir_plantas()
	_construir_minerales()


static func _construir_plantas() -> void:
	PLANTAS = {}
	for pieza in PIEZAS_PLANTA:
		PLANTAS[pieza] = {"base": pieza, "tabla": {}}
	var con_base: Dictionary = {}
	for f in BD.fuentes():
		var de: String = String(f["de"])
		if not PLANTAS.has(de):
			continue
		var planta: Dictionary = PLANTAS[de]
		if String(f["fuente"]) == "recoger":
			if not con_base.has(de):
				con_base[de] = true
				planta["base"] = String(f["objeto"])
		elif String(f["fuente"]) == "reaccion" and String(f["condicion"]) == "" and ETIQUETAS.has(String(f["via"])):
			(planta["tabla"] as Dictionary)[String(f["via"])] = String(f["objeto"])


static func _construir_minerales() -> void:
	MINERALES = {}
	for f in BD.fuentes():
		var de: String = String(f["de"])
		if not ["veta", "cristal_resonante", "jarron"].has(de) or MINERALES.has(de):
			continue
		if not ["golpe", "romper", "tabla"].has(String(f["fuente"])) or String(BD.objeto(String(f["objeto"])).get("categoria", "")) != "mineral":
			continue
		var via: String = String(f["via"])
		var m: Dictionary = {"da": String(f["objeto"])}
		if via.begins_with("golpes:"):
			m["via"] = "golpe"
			m["golpes"] = via.substr(7).to_int()
		elif via == "romper":
			m["via"] = "romper"
			m["golpes"] = 1
		elif ETIQUETAS.has(via):
			m["via"] = via
			m["golpes"] = 1
		else:
			continue
		MINERALES[de] = {"via": m["via"], "golpes": m["golpes"], "da": m["da"]}


static func existe(id: String) -> bool:
	return DATOS.has(id)


static func nombre(id: String) -> String:
	return String(DATOS.get(id, {}).get("nombre", id))


static func color(id: String) -> Color:
	return DATOS.get(id, {}).get("color", Color.WHITE)


## Calidad de un objeto: común si no dice otra cosa (o si dice una que no existe).
static func calidad(id: String) -> String:
	var c: String = String(DATOS.get(id, {}).get("calidad", CALIDAD_COMUN))
	return c if CALIDADES.has(c) else CALIDAD_COMUN


static func color_calidad(id: String) -> Color:
	return (CALIDADES[calidad(id)] as Dictionary)["color"]



## El material que da un reactivo con esa vía (ver MINERALES), o "" si no da nada.
static func mineral_de(reactivo: String, via: String) -> String:
	var m: Dictionary = MINERALES.get(reactivo, {})
	return String(m.get("da", "")) if String(m.get("via", "")) == via else ""


## La categoría de la BOLSA (componentes / pociones / clave), agrupando la de la tabla como dice PLAN_BASE_DATOS §2.1:
## consumible + pigmento → pociones; clave + ropa + glifo → clave; todo lo demás (hongos, plantas, raíces, minerales, animales, botín) → componentes.
static func categoria(id: String) -> String:
	match categoria_bd(id):
		"consumible", "pigmento", "lanzable":
			return "pociones"
		"clave", "ropa", "glifo", "mejora":
			return "clave"
	return "componentes"


## La categoría fina de la tabla (hongo, planta, raiz, mineral, animal, botin, consumible, pigmento, clave, ropa, glifo); "" si el objeto no existe.
static func categoria_bd(id: String) -> String:
	return String((DATOS.get(id, {}) as Dictionary).get("categoria", ""))


## 2/12 (revisión de interfaz, tanda 2 «la bolsa»): los objetos clave de verdad (llaves, cosas de misión y glifos: categorías `clave` y `glifo` de la tabla)
## cuelgan del CORDEL de la bolsa, con su silueta mientras no los tienes, y NO ocupan hueco (como las piezas de mejora): una llave siempre cabe.
static func va_al_cordel(id: String) -> bool:
	return ["clave", "glifo"].has(categoria_bd(id))


## Los objetos del cordel en el orden de la tabla.
static func cordel() -> Array:
	var r: Array = []
	for id in DATOS.keys():
		if va_al_cordel(String(id)):
			r.append(String(id))
	return r


## Cuántas unidades caben en un hueco de la mochila (columna `pila`); 9 si el objeto no está en la tabla.
static func pila(id: String) -> int:
	return maxi(1, int((DATOS.get(id, {}) as Dictionary).get("pila", PILA_DEFECTO)))


## Las etiquetas que aporta a una receta (`vital`, `calor`...); [] si no tiene.
static func etiquetas(id: String) -> Array:
	return (DATOS.get(id, {}) as Dictionary).get("etiquetas", [])


## Cuánto aporta cada etiqueta (1–5); 0 si no aporta nada.
static func potencia(id: String) -> int:
	return int((DATOS.get(id, {}) as Dictionary).get("potencia", 0))


static func cura(id: String) -> bool:
	return CURAN.has(id)


static func es_ingrediente(id: String) -> bool:
	return id != "oro" and not CONSUMIBLES.has(id)


static func es_consumible(id: String) -> bool:
	return CONSUMIBLES.has(id)


static func es_lanzable(id: String) -> bool:
	return LANZABLES.has(id)


## 11/11: ¿es una PIEZA DE MEJORA (`uso = pieza`: trozo de corazón, frasco vacío, engarce, hoja de grimorio)? No ocupa hueco en la mochila y, al juntar las que pide
## su efecto (`piezas`), sube la mejora (`mejora`): ver `Estado._pieza_al_coger`.
static func es_pieza(id: String) -> bool:
	return String((DATOS.get(id, {}) as Dictionary).get("uso", "")) == "pieza"


## «Usos conocidos» de un objeto (frases para el panel de detalle del Inventario); vacío si aún no se le conoce ninguno.
static func usos(id: String) -> Array:
	return (DATOS.get(id, {}) as Dictionary).get("usos", [])


## Los números del efecto de un consumible ({} si no tiene): `Consumibles` los lee de aquí.
static func efecto(id: String) -> Dictionary:
	return (DATOS.get(id, {}) as Dictionary).get("efecto", {})


## B4 (2/11): el texto de `TextosObjetos` (1-2 frases verdaderas); si falta, la columna `desc` de la tabla.
static func descripcion(id: String) -> String:
	var t: String = TextosObjetos.descripcion(id)
	return t if t != "" else String((DATOS.get(id, {}) as Dictionary).get("desc", ""))


## Qué elemento (nombre de sello) lleva una runa, mirando sus etiquetas.
static func elemento_de(rune_data: RuneData) -> String:
	if rune_data == null:
		return ""
	# 6/11/2026 (libro avanzado): un derivado de pareja de sellos (magma, naturaleza) lleva las etiquetas de sus dos padres («fuego, tierra»); sin esta mirada previa
	# el bucle de abajo devolvería el primero que encuentre (fuego) y el hechizo de magma saldría como fuego. No se añaden a ETIQUETAS: esa lista también
	# indexa las tablas de plantas (PLANTAS, reacciones) y un id nuevo ahí rompería sus pruebas.
	for d in DERIVADOS:
		if rune_data.tags.has(d):
			return d
	for e in ETIQUETAS:
		if rune_data.tags.has(e):
			return e
	if rune_data.tags.has("electrico"):
		return "rayo"
	if rune_data.tags.has("calor"):
		return "fuego"
	if rune_data.tags.has("frio"):
		return "hielo"
	return ""


## ICONOS DE LA LÁMINA DE INVENTARIO (5/11): `res://arte/iconos/<id>.png`, 256×256 con fondo transparente (los recorta `herramientas/recortar_lamina_iconos.py`).
## Si el objeto tiene ese PNG, `dibujar` lo pone en vez del dibujo en código (y la bolsa, el aviso, el HUD y el panel de detalle pasan todos por `dibujar`).
const RUTA_ICONOS: String = "res://arte/iconos/"
const LADOS_ICONO: Array = [32, 64, 128, 256]       ## tamaños de caché: se reduce el PNG una vez al tamaño más cercano por encima (un 256 a 25 px sin reducir se ve con dientes)
const ESCALA_ICONO: float = 2.4                      ## lado dibujado = radio × esto (como el arte de la bolsa: size.x × 0.62 con radio size.x × 0.26)
static var _iconos: Dictionary = {}


## ¿Tiene el objeto su PNG de icono en `arte/iconos/`?
static func tiene_icono(id: String) -> bool:
	return id != "" and ResourceLoader.exists(RUTA_ICONOS + id + ".png")


## El icono del objeto reducido al tamaño de caché que cubre `lado` px (o null si no tiene PNG). Una sola reducción por tamaño.
static func icono(id: String, lado: float = 256.0) -> Texture2D:
	var cubo: int = 256
	for l in LADOS_ICONO:
		if float(l) >= lado:
			cubo = int(l)
			break
	var clave: String = "%s@%d" % [id, cubo]
	if _iconos.has(clave):
		return _iconos[clave]
	var t: Texture2D = null
	if tiene_icono(id):
		var base: Texture2D = load(RUTA_ICONOS + id + ".png") as Texture2D
		if base != null:
			if cubo >= base.get_width():
				t = base
			else:
				var img: Image = base.get_image()
				if img != null:
					img.resize(cubo, cubo, Image.INTERPOLATE_LANCZOS)
					t = ImageTexture.create_from_image(img)
	_iconos[clave] = t
	return t


## Dibuja el icono de un objeto en `c` con su centro en `p` y radio aproximado `r`.
static func dibujar(c: CanvasItem, id: String, p: Vector2, r: float) -> void:
	var lado_png: float = r * ESCALA_ICONO
	var png: Texture2D = icono(id, lado_png)
	if png != null:
		c.draw_texture_rect(png, Rect2(p - Vector2(lado_png, lado_png) * 0.5, Vector2(lado_png, lado_png)), false)
		if calidad(id) != CALIDAD_COMUN:
			c.draw_arc(p, r * 1.15, 0.0, TAU, 24, color_calidad(id), maxf(1.5, r * 0.14), true)
		return
	var d: Dictionary = DATOS.get(id, {})
	var col: Color = d.get("color", Color.WHITE)
	var oscuro: Color = col.darkened(0.45)
	if id in ["patata", "patata_asada", "carne_jabali", "carne_asada", "zanahoria"] or d.get("categoria") == "comida":
		_alimento(c, id, p, r, col)
		return
	match String(d.get("forma", "cristal")):
		"moneda":
			c.draw_circle(p, r, oscuro)
			c.draw_circle(p, r * 0.8, col)
			c.draw_arc(p, r * 0.5, 0.0, TAU, 14, oscuro, maxf(1.0, r * 0.12))
		"frasco":
			c.draw_circle(p + Vector2(0, r * 0.25), r * 0.8, oscuro)
			c.draw_circle(p + Vector2(0, r * 0.25), r * 0.64, col)
			c.draw_rect(Rect2(p + Vector2(-r * 0.22, -r * 0.95), Vector2(r * 0.44, r * 0.6)), Color(0.8, 0.75, 0.65))
		"tonico":
			# Frasco de cuello alto con tapón y una gota clara dentro (la tinta).
			c.draw_circle(p + Vector2(0, r * 0.25), r * 0.8, oscuro)
			c.draw_circle(p + Vector2(0, r * 0.25), r * 0.64, col)
			c.draw_rect(Rect2(p + Vector2(-r * 0.2, -r * 0.95), Vector2(r * 0.4, r * 0.7)), Color(0.8, 0.75, 0.65))
			c.draw_rect(Rect2(p + Vector2(-r * 0.28, -r * 1.08), Vector2(r * 0.56, r * 0.2)), Color(0.55, 0.38, 0.22))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 0.05), p + Vector2(r * 0.2, r * 0.3), p + Vector2(0, r * 0.5), p + Vector2(-r * 0.2, r * 0.3)]), Color(1, 1, 1, 0.85))
		"tarro":
			# Tarro ancho de bálsamo con tapa de cuero y una cinta.
			c.draw_rect(Rect2(p + Vector2(-r * 0.8, -r * 0.35), Vector2(r * 1.6, r * 1.2)), oscuro)
			c.draw_rect(Rect2(p + Vector2(-r * 0.68, -r * 0.25), Vector2(r * 1.36, r * 1.0)), col)
			c.draw_rect(Rect2(p + Vector2(-r * 0.9, -r * 0.7), Vector2(r * 1.8, r * 0.4)), Color(0.5, 0.32, 0.18))
			c.draw_rect(Rect2(p + Vector2(-r * 0.68, r * 0.1), Vector2(r * 1.36, r * 0.22)), Color(0.55, 0.32, 0.22))
			c.draw_circle(p + Vector2(-r * 0.35, -r * 0.05), r * 0.1, Color(1, 1, 1, 0.7))
		"infusion":
			# Frasco redondo con una ramita de brezo dentro.
			c.draw_circle(p + Vector2(0, r * 0.25), r * 0.8, oscuro)
			c.draw_circle(p + Vector2(0, r * 0.25), r * 0.64, col)
			c.draw_rect(Rect2(p + Vector2(-r * 0.22, -r * 0.95), Vector2(r * 0.44, r * 0.6)), Color(0.8, 0.75, 0.65))
			c.draw_line(p + Vector2(0, r * 0.75), p + Vector2(0, -r * 0.1), Color(0.35, 0.75, 0.4), maxf(1.5, r * 0.14), true)
			for k in range(3):
				var yy: float = r * (0.5 - 0.22 * float(k))
				c.draw_circle(p + Vector2(-r * 0.2, yy), r * 0.1, Color(0.95, 0.8, 1.0))
				c.draw_circle(p + Vector2(r * 0.2, yy - r * 0.1), r * 0.1, Color(0.95, 0.8, 1.0))
		"seta":
			c.draw_rect(Rect2(p + Vector2(-r * 0.2, -r * 0.1), Vector2(r * 0.4, r * 0.8)), Color(0.93, 0.9, 0.82))
			c.draw_circle(p + Vector2(0, -r * 0.1), r * 0.8, oscuro)
			c.draw_circle(p + Vector2(0, -r * 0.15), r * 0.7, col)
			c.draw_circle(p + Vector2(-r * 0.25, -r * 0.3), r * 0.12, Color(1, 1, 1, 0.8))
		"flor":
			for k in range(5):
				var a: float = TAU * float(k) / 5.0
				c.draw_circle(p + Vector2(cos(a), sin(a)) * r * 0.5, r * 0.38, col)
			c.draw_circle(p, r * 0.28, oscuro.lightened(0.3))
		"baya":
			for o in [Vector2(-0.45, 0.2), Vector2(0.4, 0.3), Vector2(0.0, -0.35)]:
				c.draw_circle(p + o * r, r * 0.42, oscuro)
				c.draw_circle(p + o * r, r * 0.34, col)
			c.draw_circle(p + Vector2(-0.1, -0.5) * r, r * 0.1, Color(1, 1, 1, 0.7))
		"hoja":
			for k in range(5):
				var a2: float = -PI * 0.5 + (float(k) - 2.0) * 0.5
				c.draw_line(p + Vector2(0, r * 0.7), p + Vector2(cos(a2), sin(a2)) * r * 0.95, col, maxf(1.5, r * 0.22))
		"piedra":
			var q := PackedVector2Array([p + Vector2(-r * 0.9, r * 0.5), p + Vector2(-r * 0.5, -r * 0.5), p + Vector2(r * 0.3, -r * 0.7), p + Vector2(r * 0.9, r * 0.1), p + Vector2(r * 0.5, r * 0.6)])
			c.draw_colored_polygon(q, col)
			c.draw_polyline(PackedVector2Array([q[0], q[1], q[2], q[3], q[4], q[0]]), oscuro, 1.5)
		"gota":
			gota(c, p, r, col)
		"cuenco":
			cuenco(c, p, r, col)
		"raiz":
			c.draw_line(p + Vector2(-r * 0.7, r * 0.5), p + Vector2(0, -r * 0.3), col, r * 0.4)
			c.draw_line(p + Vector2(0, -r * 0.3), p + Vector2(r * 0.7, -r * 0.7), col, r * 0.3)
			c.draw_line(p + Vector2(-r * 0.1, 0.0), p + Vector2(r * 0.6, r * 0.5), col, r * 0.25)
		_:
			var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.7, 0), p + Vector2(0, r), p + Vector2(-r * 0.7, 0)])
			c.draw_colored_polygon(pts, col)
			c.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), oscuro, 1.5)
	# Aro del color de la calidad (los comunes no llevan): el épico se distingue de un vistazo en la bolsa.
	if calidad(id) != CALIDAD_COMUN:
		c.draw_arc(p, r * 1.15, 0.0, TAU, 24, color_calidad(id), maxf(1.5, r * 0.14), true)


## TINTERO DE ESCRIBA (24/11, lámina de Pablo): un cuenco de piedra clara visto desde arriba, con el hueco más oscuro y una VETA DE TINTA ramificada
## (un arbolito azul) dentro. Lo usan el fragmento de tintero (forma «cuenco») y el contador del inventario (`MenuPestanas.TinteroMenu`).
const PIEDRA_TINTERO: Color = Color("e9dcc0")
static func cuenco(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	c.draw_circle(p, r, PIEDRA_TINTERO.darkened(0.35))
	c.draw_circle(p, r * 0.9, PIEDRA_TINTERO)
	c.draw_circle(p + Vector2(0.0, r * 0.05), r * 0.66, PIEDRA_TINTERO.darkened(0.12))     # el hueco
	cuenco_veta(c, p, r, col)


## La veta de tinta del cuenco: tronco desde abajo y dos pares de ramas.
static func cuenco_veta(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var g: float = maxf(1.2, r * 0.13)
	var base: Vector2 = p + Vector2(0.0, r * 0.5)
	var cruz: Vector2 = p + Vector2(0.0, r * 0.02)
	c.draw_line(base, cruz, col, g, true)
	for s in [-1.0, 1.0]:
		var rama: Vector2 = cruz + Vector2(s * r * 0.38, -r * 0.3)
		c.draw_line(cruz, rama, col, g * 0.85, true)
		c.draw_line(rama, rama + Vector2(s * r * 0.12, -r * 0.16), col, g * 0.6, true)
		c.draw_line(p + Vector2(0.0, r * 0.28), p + Vector2(s * r * 0.3, r * 0.14), col, g * 0.6, true)
	c.draw_line(cruz, cruz + Vector2(0.0, -r * 0.38), col, g * 0.8, true)
	if r >= 6.0:
		c.draw_circle(p + Vector2(-r * 0.42, -r * 0.42), r * 0.1, Color(1, 1, 1, 0.55))     # brillo de la piedra


## Gota de savia de Giamonios (24/11): gota con la punta un poco torcida, una veta de raíz dorada apagada y un brote de dos hojas en la punta (para que no se
## lea como llama ni como corazón). La usan el fragmento de savia (forma «gota») y la marca de los objetos que curan en la bolsa.
static func gota(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = gota_puntos(p, r)
	c.draw_colored_polygon(pts.slice(0, pts.size() - 1), col)       # relleno sin el punto repetido (el contorno sí lo lleva)
	c.draw_polyline(pts, col.darkened(0.45), maxf(1.0, r * 0.08), true)
	if r < 6.0:
		return
	gota_detalle(c, p, r)


## El contorno de la gota (cerrado: el último punto repite el primero). Punta arriba, en p + (0,14r; −0,8r); base en p + (0; r).
static func gota_puntos(p: Vector2, r: float, n: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(n + 1):
		var t: float = TAU * float(k) / float(n)
		var x: float = r * 0.95 * sin(t) * sin(t * 0.5) + r * 0.14 * pow(maxf(0.0, cos(t)), 3.0)
		pts.append(p + Vector2(x, -r * 0.9 * cos(t) + r * 0.1))
	return pts


## La veta dorada, el brillo y el brote de la gota (sin el cuerpo).
static func gota_detalle(c: CanvasItem, p: Vector2, r: float, con_veta: bool = true) -> void:
	if not con_veta:
		gota_brote(c, p, r)
		return
	var veta: Color = Color("d9a55b")                # dorado apagado, nunca amarillo de fuego
	var g: float = maxf(1.0, r * 0.09)
	c.draw_line(p + Vector2(0.0, r * 0.75), p + Vector2(0.0, r * 0.05), veta, g, true)
	c.draw_line(p + Vector2(0.0, r * 0.35), p + Vector2(-r * 0.3, r * 0.05), veta, g * 0.8, true)
	c.draw_line(p + Vector2(0.0, r * 0.2), p + Vector2(r * 0.28, -r * 0.1), veta, g * 0.8, true)
	c.draw_circle(p + Vector2(-r * 0.3, -r * 0.12), r * 0.14, Color(1, 1, 1, 0.5))   # brillo
	gota_brote(c, p, r)


## Las dos hojitas de la punta.
static func gota_brote(c: CanvasItem, p: Vector2, r: float) -> void:
	var punta: Vector2 = p + Vector2(r * 0.14, -r * 0.8)
	var hoja: Color = Color("6ba64d")
	for s in [-1.0, 1.0]:
		var a: Vector2 = punta + Vector2(s * r * 0.36, -r * 0.18)
		var n: Vector2 = Vector2(0.0, -r * 0.1)
		c.draw_colored_polygon(PackedVector2Array([punta, (punta + a) * 0.5 + n, a, (punta + a) * 0.5 - n * 0.3]), hoja)


## Iconos de la cocina portátil, también para los avisos de recogida.
static func _alimento(c: CanvasItem, id: String, p: Vector2, r: float, col: Color) -> void:
	var borde := Color("593427")
	var crema := Color("ffe6af")
	if id == "zanahoria":
		for dx in [-0.15,0.42,0.94]:
			c.draw_line(p+Vector2(0.3,-0.46)*r,p+Vector2(dx,-1.03)*r,Color("77af49"),r*0.23,true)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-0.88,1.04)*r,p+Vector2(-0.14,-0.74)*r,p+Vector2(0.79,-0.12)*r]), col)
		c.draw_circle(p+Vector2(0.29,-0.38)*r,0.54*r,col,true,-1,true)
		c.draw_line(p+Vector2(-0.12,-0.4)*r,p+Vector2(-0.45,0.45)*r,crema,0.1*r,true)
	elif id.begins_with("carne") or id.begins_with("patata"):
		var carne := id.begins_with("carne")
		for i in [0,1,2]:
			var tono: Color = [borde,crema if carne else col.darkened(0.22),col][i]
			for signo in [-1,1]:
				c.draw_circle(p+Vector2(0.36,-0.2)*signo*r,r*(0.83-0.13*i),tono,true,-1,true)
		if carne:
			c.draw_circle(p+Vector2(0.38,-0.16)*r,0.23*r,crema,true,-1,true)
		for a in [-0.6,-0.22,0.16]:
			var q: Vector2 = p+Vector2(a,-a*0.55)*r
			if id.ends_with("asada"):
				c.draw_line(q-Vector2(0.12,0.23)*r,q+Vector2(0.12,0.23)*r,borde,r*0.11,true)
			else:
				c.draw_circle(q,0.07*r,crema,true,-1,true)
	else:
		var bol := PackedVector2Array()
		for i in 25:
			bol.append(p+Vector2(cos(PI*i/24.0)*1.1,sin(PI*i/24.0)*0.98-0.14)*r)
		c.draw_colored_polygon(bol,Color("ad5337"))
		c.draw_polyline(bol,borde,r*0.12,true)
		for i in [0,1]:
			var elipse := PackedVector2Array()
			for k in 32:
				elipse.append(p+Vector2(cos(TAU*k/32.0)*(1.19-0.16*i),sin(TAU*k/32.0)*(0.49-0.14*i)-0.16)*r)
			c.draw_colored_polygon(elipse,crema if i == 0 else col)
		for a in [-0.45,0.0,0.45]:
			c.draw_circle(p+Vector2(a,-0.15+0.12*sin(9*a))*r,r*0.14,crema if a != 0 else Color("57803e"),true,-1,true)
			c.draw_arc(p+Vector2(a,-0.86)*r,0.3*r,2.52,3.98,9,crema,r*0.09,true)
