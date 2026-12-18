extends RefCounted
## MUROS FINOS DE RUINA CON EL PACK «Stylescape: Ruins» (Fab, 25/11/2026). Con `estilo = "ruinas"` (PruebaTest2), cada casilla `#` que toca
## suelo (también en diagonal) se viste con muros del pack de 0,5 m (0,29 u) que van por el EJE de la casilla, en vez del árbol del bosque.
## La casilla sigue bloqueada entera (igual que antes); solo cambia lo que se ve: el muro ocupa una sexta parte y la sala respira.
## Lo usan los mapas del GENERADOR (estilo «Ruinas») y el laboratorio LabStylescape (tecla 4). Sin `class_name`: se carga con preload.
##
## Cómo decide (`muros(c, es_suelo, es_muro, y)`):
##   · une la casilla con cada vecina `#` (N, S, E, O) que también se viste, pero SOLO si ese tramo tiene suelo a algún lado (si no, dos
##     anillos de muro pegados se cosían con muros cruzados);
##   · recto (solo E+O o solo N+S) = un tramo entero de 4 m (una casilla); si dobla, acaba o se cruza = medios tramos de 2 m y un POSTE
##     en el centro que tapa la junta; una casilla suelta = un poste;
##   · un tramo horizontal que es la pared SUR de una sala o de un pasillo (la que queda entre la cámara y lo de dentro) va BAJO (1,5 m) para
##     no taparlo. Es sala si al norte hay suelo y, a FONDO_SALA_MIN..FONDO_SALA_MAX filas, otro muro que la cierra (que no sea el borde del mapa).
##     25/11 (Pablo: «pon bajos los que tapen»): antes bajaba todo tramo con suelo al norte, y en unas ruinas al aire libre casi todos salían bajos.
##     Ahora un muro con hierba abierta detrás (hasta el borde del mapa) o con un callejón de una fila se queda ALTO.
##     El resto, alto (3 m), con ventanas y desperfectos al azar (estable por casilla).
## Las piezas (arte/stylescape/piezas/ss_*.tscn) las crea herramientas/generar_piezas_stylescape.gd con el material horneado al beige de
## nuestros muros; el musgo de arriba lo pone la maqueta (`musgo_ruina` del shader común). Si el pack no está generado, se salta.
##
## TRAMPAS DE PARED (25/11): una trampa (`trampa_flechas`, `trampa_dragon`) va pegada a la CARA de su casilla `#` (media casilla hacia el suelo), pero
## el muro fino va por el EJE: sin más, la trampa flotaba a 1 u del muro. En esa casilla se pone además un CONTRAFUERTE (`contrafuerte` = hacia dónde
## mira la trampa) que llena desde el muro hasta la cara de la casilla; la trampa queda apoyada en él. Y el tramo de esa casilla es liso (sin ventanas:
## una ventana detrás de la trampa se veía por los lados). 25/11 (Pablo: «integra la base de la trampa en el muro, que parezcan del mismo sitio»): el
## contrafuerte ya no es un pilar (otro dibujo de piedra) sino dos tramos de MURO GRUESO del pack (el mismo ladrillo que el muro fino), uno detrás de otro,
## de una casilla de ancho: la casilla de la trampa se lee como un trozo de muro macizo. Y `integrar_trampa` pasa la piedra de la propia trampa (la losa
## del mascarón o del dragón) al beige de los muros (presentacion/piedra_ruinas.gdshader).

const RUTA: String = "res://arte/stylescape/piezas/"
const S: float = 2.3

## Tramos de 4 m (una casilla) y de 2 m (media), altos y bajos. Nombres de malla del pack: la pieza es "ss_" + nombre en minúsculas.
## 26/11 (Pablo: «pon todos los assets nuevos»): también las saeteras (Loopholes).
const ALTOS_4: Array = ["SM_Wall_04", "SM_Wall_Dmg_02", "SM_Wall_Windows_01", "SM_Wall_Dmg_04", "SM_Wall_Dmg_03", "SM_Wall_04", "SM_Wall_Loopholes_01"]
const ALTOS_2: Array = ["SM_Wall_02", "SM_Wall_Dmg_03_Alt", "SM_Wall_Dmg_04_Alt", "SM_Wall_Windows_Half", "SM_Wall_02", "SM_Wall_Loopholes_Half"]
const BAJOS_4: Array = ["SM_Wall_Half_04"]      ## (SM_Wall_Dmg_02_Half_01 mide 3 m, no una casilla: fuera)
const BAJOS_2: Array = ["SM_Wall_Half_02", "SM_Wall_Dmg_03_Half_01", "SM_Wall_Dmg_04_Half_02"]
const POSTE_ALTO: String = "SM_Wall_01_Corner"
const POSTE_BAJO: String = "SM_Wall_Half_Corner"
const CONTRAFUERTE: String = "SM_Wall_Thick_04"        ## 4 × 1 × 3 m = 2,3 × 0,575 × 1,72 u (alto)
const CONTRAFUERTE_BAJO: String = "SM_Wall_Thick_Half_04"   ## 4 × 1 × 1,5 m (en una pared sur, que va baja)
const CONTRAFUERTE_FONDO: float = 0.575               ## u: dos tramos llenan la media casilla (1,15 u) del eje a la cara
## Todas las mallas que usa (el generador de piezas las crea).
const TODAS: Array = ["SM_Wall_04", "SM_Wall_Dmg_02", "SM_Wall_Windows_01", "SM_Wall_Dmg_04", "SM_Wall_Dmg_03",
	"SM_Wall_02", "SM_Wall_Dmg_03_Alt", "SM_Wall_Dmg_04_Alt", "SM_Wall_Windows_Half",
	"SM_Wall_Half_04", "SM_Wall_Half_02", "SM_Wall_Dmg_03_Half_01", "SM_Wall_Dmg_04_Half_02",
	"SM_Wall_01_Corner", "SM_Wall_Half_Corner", "SM_Wall_Thick_04", "SM_Wall_Thick_Half_04", "SM_Wall_Loopholes_01", "SM_Wall_Loopholes_Half",
	"SM_Pillar_04", "SM_Pillar_03", "SM_Wall_Ledge_Thick_04",
	# 2/12: los muros gruesos (`gruesos`): con cuerpo, como los finos
	"SM_Wall_Thick_02", "SM_Wall_Thick_Dmg_02", "SM_Wall_Thick_Dmg_03", "SM_Wall_Thick_Dmg_03_Alt", "SM_Wall_Thick_Dmg_04", "SM_Wall_Thick_Dmg_04_Alt",
	"SM_Wall_Windows_Thick_01", "SM_Wall_Windows_Half_Thick", "SM_Wall_Loopholes_Thick_01", "SM_Wall_Loopholes_Thick_Half", "SM_Wall_Thick_Half_02",
	"SM_Wall_Thick_Dmg_03_Half_01", "SM_Wall_Thick_Dmg_04_Half_02", "SM_Wall_Corner_Thick_05"] + ADORNOS     ## (las tres últimas: el marco de las trampas, ver contrafuerte_de)
## 26/11: mallas del pack que NO se generan: el plano inclinado y el círculo del muestrario de Unreal (material de rejilla, no son ruina).
const EXCLUIDAS: Array = ["SM_Slope", "SM_Circle_01"]
## 25/11 (Pablo: «pon los assets nuevos, no solo el muro»): adornos del pack, sin cuerpo (no bloquean). Ver `adornos_muro` y `adornos_suelo`.
const HIEDRAS: Array = ["SM_HangingIvy_05", "SM_HangingIvy_06", "SM_HangingIvy_01", "SM_HangingIvy_03", "SM_HangingIvy_02"]
const ESCOMBROS: Array = ["SM_Rubble_01", "SM_Rubble_02", "SM_Stone_01", "SM_Stone_02", "SM_Stone_03", "SM_Stone_01"]
const LOSAS: Array = ["SM_Floor_4x4_TopFace_01", "SM_Floor_4x4_TopFace_02", "SM_Floor_4x4_TopFace_03"]
const CORNISA: String = "SM_Wall_LedgeDetail_04"
## Alto y fondo (u) de cada hiedra (medidos de las piezas): cuelga con su parte de arriba en lo alto del muro.
const DIM_HIEDRA: Dictionary = {"SM_HangingIvy_05": Vector2(1.03, 0.01), "SM_HangingIvy_06": Vector2(0.49, 0.02), "SM_HangingIvy_01": Vector2(0.59, 0.20), "SM_HangingIvy_03": Vector2(0.56, 0.20), "SM_HangingIvy_02": Vector2(1.26, 0.35)}
const ALTO_MURO: float = 1.72        ## u (3 m)
const MEDIO_GRUESO: float = 0.145    ## u: medio grueso del muro fino
const CORNISA_ALTO: float = 0.16
const CORNISA_FONDO: float = 0.09
## Cuántos tramos rectos altos llevan hiedra y cuántos cornisa (1 de cada n), y cuántas casillas de suelo junto a un muro llevan escombros (1 de cada n).
const CADA_HIEDRA: int = 3
const CADA_CORNISA: int = 2
const CADA_ESCOMBRO: int = 4
const CADA_CAJA: int = 9            ## de los escombros, 1 de cada n es una caja de madera
const CAJA: String = "SM_Crate_01"
const ADORNOS: Array = ["SM_HangingIvy_05", "SM_HangingIvy_06", "SM_HangingIvy_01", "SM_HangingIvy_03", "SM_HangingIvy_02", "SM_Rubble_01", "SM_Rubble_02",
	"SM_Stone_01", "SM_Stone_02", "SM_Stone_03", "SM_Floor_4x4_TopFace_01", "SM_Floor_4x4_TopFace_02", "SM_Floor_4x4_TopFace_03",
	"SM_Wall_LedgeDetail_04", "SM_Crate_01"]

## 25/11: franja de sombra de contacto al pie de los muros (la crea el generador de piezas; ver presentacion/sombra_base_ruinas.gdshader).
const SOMBRA_BASE: String = "ss_sombra_base"
const ALTO_SOMBRA: float = 0.03      ## u sobre el suelo (las losas del pack van a 0,015)

const DIRS: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]      ## E, O, S, N
const FONDO_SALA_MIN: int = 2       ## filas de suelo detrás del muro para que sea una sala o pasillo (con 1 es un callejón: el muro sigue alto)
const FONDO_SALA_MAX: int = 12      ## más allá, lo de detrás es campo abierto (el muro sigue alto)
const OCHO: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


static func id_de(malla: String) -> String:
	return "ss_" + malla.to_lower().trim_prefix("sm_")


## ¿Está el pack generado en esta máquina?
static func disponible() -> bool:
	return ResourceLoader.exists(RUTA + id_de("SM_Wall_04") + ".tscn")


## ¿Se viste esta casilla de muro? (toca suelo en alguna de las 8 direcciones)
static func se_viste(c: Vector2i, es_suelo: Callable, es_muro: Callable) -> bool:
	if not es_muro.call(c):
		return false
	for d in OCHO:
		if es_suelo.call(c + d):
			return true
	return false


## Las piezas de la casilla de muro `c`: Array de [id, Transform3D] (origen = base de la pieza, en el centro de la casilla).
## `es_suelo` y `es_muro` son Callable(Vector2i) -> bool; `y` es la altura del suelo (ALTO de la maqueta). `contrafuerte` = hacia dónde mira la
## trampa de pared que va en esta casilla (ZERO = ninguna).
## 17/12/2026 (Pablo, playtest de los puzles de rebote: «que sea más claro dónde puedes disparar y dónde no»): con `sin_huecos` (los muros de un
## `; muros_ruina`, en los que rebota el hechizo) los tramos salen LISOS: sin ventanas, saeteras ni desperfectos, que parecían dejar pasar la llama.
## El paso de la llama lo marca la plantilla con un muro con ventanas (`decorado … modelo=ss_wall_windows_01 bajo=si`).
static func muros(c: Vector2i, es_suelo: Callable, es_muro: Callable, y: float, contrafuerte: Vector2i = Vector2i.ZERO, sin_huecos: bool = false) -> Array:
	var res: Array = []
	if not se_viste(c, es_suelo, es_muro):
		return res
	var une: Array = []        ## por dirección: [une, bajo]
	for d in DIRS:
		var otra: Vector2i = c + d
		var u: bool = se_viste(otra, es_suelo, es_muro) and _tramo_con_suelo(c, d, es_suelo)
		une.append([u, u and _es_bajo(c, d, es_suelo, es_muro)])
	var centro := Vector3((float(c.x) + 0.5) * S, y, (float(c.y) + 0.5) * S)
	var h: int = _hash(c, 1)
	var e: bool = une[0][0]
	var o: bool = une[1][0]
	var s: bool = une[2][0]
	var n: bool = une[3][0]
	if e and o and not s and not n:
		var bajo: bool = une[0][1] or une[1][1]
		var liso: String = "SM_Wall_Half_04" if bajo else "SM_Wall_04"
		res.append([id_de(liso if (contrafuerte != Vector2i.ZERO or sin_huecos) else _de(BAJOS_4 if bajo else ALTOS_4, h)), _xf(centro, 0.0, h)])
		if not bajo and contrafuerte == Vector2i.ZERO:
			res.append_array(_adornos_tramo(c, Vector2i(0, 1) if es_suelo.call(c + Vector2i(0, 1)) else Vector2i(0, -1), centro, h))
	elif s and n and not e and not o:
		res.append([id_de("SM_Wall_04" if (contrafuerte != Vector2i.ZERO or sin_huecos) else _de(ALTOS_4, h)), _xf(centro, 90.0, h)])
		if contrafuerte == Vector2i.ZERO:
			res.append_array(_adornos_tramo(c, Vector2i(1, 0) if es_suelo.call(c + Vector2i(1, 0)) else Vector2i(-1, 0), centro, h))
	else:
		var todos_bajos: bool = true
		for i in range(4):
			if not une[i][0]:
				continue
			var d: Vector2i = DIRS[i]
			var bajo2: bool = une[i][1]
			todos_bajos = todos_bajos and bajo2
			var mitad: Vector3 = centro + Vector3(float(d.x), 0.0, float(d.y)) * S * 0.25
			var tramo2: String = ("SM_Wall_Half_02" if bajo2 else "SM_Wall_02") if sin_huecos else _de(BAJOS_2 if bajo2 else ALTOS_2, h + i * 7)
			res.append([id_de(tramo2), _xf(mitad, 0.0 if d.y == 0 else 90.0, h + i)])
		res.append([id_de(POSTE_BAJO if todos_bajos and res.size() > 0 else POSTE_ALTO), Transform3D(Basis.IDENTITY, centro)])
	if interior:
		# 2/12: corta los tramos bajos (la pared sur) en las ruinas de interior. Antes del contrafuerte: ese no se corta.
		var bajos: Array = [id_de(POSTE_BAJO), id_de("SM_Wall_Half_04")]
		for nombre in BAJOS_4 + BAJOS_2:
			bajos.append(id_de(String(nombre)))
		for p in res:
			if bajos.has(String(p[0])):
				var t: Transform3D = p[1]
				# 2/12 (regla de Pablo: «los assets no los deformes o aplanes; mételos en el suelo o recórtalos»): la pieza baja se HUNDE en el suelo
				# hasta que asome `corte_sur` de su altura (antes se aplastaba en Y y el ladrillo salía chafado).
				t.origin.y -= ALTO_MURO * 0.5 * (1.0 - corte_sur)
				p[1] = t
	if contrafuerte != Vector2i.ZERO:
		res.append_array(contrafuerte_de(c, contrafuerte, y, bool(une[0][1]) or bool(une[1][1])))
	if gruesos:
		# 2/12: los mismos tramos, con las piezas GRUESAS del pack (ver `gruesos`). El poste de las esquinas pasa a ser el machón grueso (el bajo, a media altura).
		var machon: String = id_de(MACHON_GRUESO)
		for p in res:
			var id: String = String(p[0])
			if id == id_de(POSTE_ALTO) or id == id_de(POSTE_BAJO):
				if id == id_de(POSTE_BAJO):
					var tb: Transform3D = p[1]
					tb.origin.y -= ALTO_MURO * 0.5          # el machón entero, hundido media altura (sin aplastarlo)
					p[1] = tb
				p[0] = machon
			elif _ids_gruesos().has(id):
				p[0] = _ids_gruesos()[id]
	res.append_array(sombras_base(c, une, es_suelo, centro, contrafuerte))
	return res


## 2/12/2026 (referencia «Ciudadela de Gondemunde»: «los muros siguen siendo gruesos y robustos […] un aspecto austero, casi monumental»): MUROS GRUESOS.
## Con `gruesos` = true (la maqueta lo pone con `ruinas_muros_gruesos`), cada tramo usa la pieza gruesa equivalente del pack (1 m = 0,575 u de grueso,
## el doble que el fino; mismas longitudes y alturas, medidas una a una) y las esquinas un machón. La casilla sigue bloqueada entera, como siempre.
## Va contra la preferencia de poca masa de muro (28/11): por eso es un interruptor por nivel y no el valor de serie.
static var gruesos: bool = false
const MACHON_GRUESO: String = "SM_Wall_Corner_Thick_05"        ## 0,86 × 1,72 × 0,86 u
const GRUESO: Dictionary = {
	"SM_Wall_04": "SM_Wall_Thick_04", "SM_Wall_Dmg_02": "SM_Wall_Thick_Dmg_02", "SM_Wall_Windows_01": "SM_Wall_Windows_Thick_01", "SM_Wall_Dmg_04": "SM_Wall_Thick_Dmg_04",
	"SM_Wall_Dmg_03": "SM_Wall_Thick_Dmg_03", "SM_Wall_Loopholes_01": "SM_Wall_Loopholes_Thick_01",
	"SM_Wall_02": "SM_Wall_Thick_02", "SM_Wall_Dmg_03_Alt": "SM_Wall_Thick_Dmg_03_Alt", "SM_Wall_Dmg_04_Alt": "SM_Wall_Thick_Dmg_04_Alt",
	"SM_Wall_Windows_Half": "SM_Wall_Windows_Half_Thick", "SM_Wall_Loopholes_Half": "SM_Wall_Loopholes_Thick_Half",
	"SM_Wall_Half_04": "SM_Wall_Thick_Half_04", "SM_Wall_Half_02": "SM_Wall_Thick_Half_02", "SM_Wall_Dmg_03_Half_01": "SM_Wall_Thick_Dmg_03_Half_01",
	"SM_Wall_Dmg_04_Half_02": "SM_Wall_Thick_Dmg_04_Half_02",
}
static var _ids_gruesos_cache: Dictionary = {}
static func _ids_gruesos() -> Dictionary:
	if _ids_gruesos_cache.is_empty():
		for k in GRUESO:
			_ids_gruesos_cache[id_de(String(k))] = id_de(String(GRUESO[k]))
	return _ids_gruesos_cache


## Medio grueso (u) del muro que se dibuja: el fino o el grueso. Lo usan las sombras de la base, la hiedra, las cornisas y los pilares.
static func medio_grueso() -> float:
	return 0.2875 if gruesos else MEDIO_GRUESO


## 25/11 (Pablo: «la base del muro acaba recta; una sombra estrecha y suave pegada a la base»): por cada brazo de muro de la casilla (del centro
## a la vecina con la que une), una franja de sombra a cada costado que da al suelo, pegada a la cara. Del lado de una trampa, en la cara del
## contrafuerte (el borde de la casilla). Array de [id, Transform3D].
static func sombras_base(c: Vector2i, une: Array, es_suelo: Callable, centro: Vector3, contrafuerte: Vector2i = Vector2i.ZERO) -> Array:
	var res: Array = []
	for i in range(4):
		if not une[i][0]:
			continue
		var a: Vector2i = DIRS[i]
		for p in [Vector2i(a.y, a.x), Vector2i(-a.y, -a.x)]:
			if not (es_suelo.call(c + p) or es_suelo.call(c + a + p)):
				continue
			var p3 := Vector3(float(p.x), 0.0, float(p.y))
			var fuera: float = S * 0.5 if p == contrafuerte else medio_grueso()
			var pos: Vector3 = centro + Vector3(float(a.x), 0.0, float(a.y)) * S * 0.25 + p3 * fuera + Vector3(0.0, ALTO_SOMBRA, 0.0)
			res.append([SOMBRA_BASE, Transform3D(Basis(Vector3.UP, atan2(p3.x, p3.z)), pos)])
	return res


## Hiedra colgando y cornisa en la cara de un tramo recto ALTO que da al suelo `lado` (estable por casilla). Array de [id, Transform3D].
static func _adornos_tramo(c: Vector2i, lado: Vector2i, centro: Vector3, h: int) -> Array:
	var res: Array = []
	var n := Vector3(float(lado.x), 0.0, float(lado.y))
	var giro: float = 0.0 if lado.y != 0 else 90.0
	var a_lo_largo := Vector3(1.0, 0.0, 0.0) if lado.y != 0 else Vector3(0.0, 0.0, 1.0)
	var h2: int = _hash(c, 9)
	if h2 % CADA_CORNISA == 0:
		res.append([id_de(CORNISA), Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), centro + n * (medio_grueso() + CORNISA_FONDO * 0.5) + Vector3(0.0, ALTO_MURO - CORNISA_ALTO - 0.04, 0.0))])
	if (h2 >> 2) % CADA_HIEDRA == 0:
		var hiedra: String = String(HIEDRAS[(h2 >> 4) % HIEDRAS.size()])
		var dim: Vector2 = DIM_HIEDRA[hiedra]
		var desliza: float = (float((h2 >> 7) % 61) / 60.0 - 0.5) * 0.9
		var pos: Vector3 = centro + n * (medio_grueso() + CORNISA_FONDO + dim.y * 0.5 + 0.01) + a_lo_largo * desliza + Vector3(0.0, ALTO_MURO - dim.x - 0.02, 0.0)
		res.append([id_de(hiedra), Transform3D(Basis(Vector3.UP, deg_to_rad(giro + (180.0 if lado.y < 0 or lado.x < 0 else 0.0))), pos)])
	return res


## Adornos de una casilla de SUELO del estilo ruinas (`letra` = su letra del mapa): las losas del pack si es «R», y junto a un muro, de vez en cuando,
## escombros, piedras sueltas o una caja, del lado del muro. No bloquean. Array de [id, Transform3D].
static func adornos_suelo(c: Vector2i, letra: String, es_muro: Callable, y: float) -> Array:
	var res: Array = []
	var centro := Vector3((float(c.x) + 0.5) * S, y, (float(c.y) + 0.5) * S)
	var h: int = _hash(c, 13)
	# 25/11: las losas del pack (SM_Floor_4x4_TopFace) en las «R». Se quitaron («no me convence el suelo») y vuelven («prueba con el suelo del pack»):
	# con el suelo del juego, aun teñido, los colores no casaban con el muro; las del pack son de su misma textura. También van bajo los muros
	# de una sala enlosada (`losa_de`, la llama la maqueta), para que el suelo llegue hasta la base del muro.
	if letra == "R":
		res.append(losa_de(c, y))
	var muros_al_lado: Array = []
	for d in DIRS:
		if es_muro.call(c + d):
			muros_al_lado.append(d)
	if muros_al_lado.is_empty() or (h >> 4) % CADA_ESCOMBRO != 0:
		return res
	var d0: Vector2i = muros_al_lado[(h >> 6) % muros_al_lado.size()]
	var hacia := Vector3(float(d0.x), 0.0, float(d0.y))
	var lado := Vector3(-hacia.z, 0.0, hacia.x)
	var cual: String = CAJA if (h >> 8) % CADA_CAJA == 0 else String(ESCOMBROS[(h >> 9) % ESCOMBROS.size()])
	var pos: Vector3 = centro + hacia * (S * 0.5 - 0.55) + lado * ((float((h >> 12) % 41) / 40.0 - 0.5) * 1.2)
	# 2/12 (Pablo: «veo las cajas raras»): los escombros y las piedras giran a cualquier ángulo (son cascotes), pero una CAJA a 34° sobre un enlosado
	# en cuadrícula se leía torcida: las cajas van alineadas con las casillas, con un desvío de pocos grados para que no parezcan clavadas.
	var giro_adorno: float = float((h >> 3) % 360)
	if cual == CAJA:
		giro_adorno = 90.0 * float((h >> 3) % 4) + float((h >> 5) % 13) - 6.0
	res.append([id_de(cual), Transform3D(Basis(Vector3.UP, deg_to_rad(giro_adorno)), pos)])
	if cual != CAJA and (h >> 15) % 2 == 0:
		res.append([id_de("SM_Stone_0%d" % (1 + (h >> 16) % 3)), Transform3D(Basis(Vector3.UP, deg_to_rad(float((h >> 5) % 360))), pos + lado * 0.55 - hacia * 0.25)])
	return res


## Una losa del pack en la casilla `c` (variante y giro estables por casilla). [id, Transform3D].
static func losa_de(c: Vector2i, y: float) -> Array:
	var h: int = _hash(c, 13)
	var centro := Vector3((float(c.x) + 0.5) * S, y + 0.015, (float(c.y) + 0.5) * S)
	return [id_de(String(LOSAS[h % LOSAS.size()])), Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 * float((h >> 2) % 4))), centro)]


## El contrafuerte de una trampa: dos tramos de muro grueso de una casilla de ancho, uno pegado al eje y otro delante, hasta la cara de la casilla
## que da a `d`. Array de [id, Transform3D]. `bajo` = la pared sur (va baja).
## 26/11 (Pablo: «integra las trampas como parte del muro»): y un MARCO del pack, como un nicho tallado en el muro: dos pilares a los lados de la
## trampa (medio metidos en el contrafuerte, medio fuera) y una cornisa gruesa encima que vuela un poco sobre la cara.
const PILAR_TRAMPA: String = "SM_Pillar_04"           ## 0,59 × 0,61 × 1,78 u
const PILAR_TRAMPA_BAJO: String = "SM_Pillar_03"      ## 0,77 × 0,76 × 0,86 u (en una pared sur, baja)
const CORNISA_TRAMPA: String = "SM_Wall_Ledge_Thick_04"   ## 2,3 × 0,75 × 0,16 u
const CORNISA_TRAMPA_FONDO: float = 0.75
const VUELO_CORNISA: float = 0.12                     ## u que la cornisa sale por delante de la cara del contrafuerte
static func contrafuerte_de(c: Vector2i, d: Vector2i, y: float, bajo: bool = false) -> Array:
	var centro := Vector3((float(c.x) + 0.5) * S, y, (float(c.y) + 0.5) * S)
	var giro: float = 0.0 if d.y != 0 else 90.0           # lo largo del tramo, a lo largo del muro
	var id: String = id_de(CONTRAFUERTE_BAJO if bajo else CONTRAFUERTE)
	var hacia := Vector3(float(d.x), 0.0, float(d.y))
	var lado := Vector3(-hacia.z, 0.0, hacia.x)
	var res: Array = []
	for k in [CONTRAFUERTE_FONDO * 0.5, CONTRAFUERTE_FONDO * 1.5]:
		res.append([id, Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), centro + hacia * k)])
	var cara: Vector3 = centro + hacia * (S * 0.5)
	for s in [-1.0, 1.0]:
		res.append([id_de(PILAR_TRAMPA_BAJO if bajo else PILAR_TRAMPA), Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), cara + lado * (S * 0.5 * s))])
	var alto: float = ALTO_MURO * (0.5 if bajo else 1.0)
	res.append([id_de(CORNISA_TRAMPA), Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), cara + hacia * (VUELO_CORNISA - CORNISA_TRAMPA_FONDO * 0.5) + Vector3(0.0, alto, 0.0))])
	return res


## 26/11 (Pablo: «pon en el nivel todos los assets nuevos para ver cómo casan»): el MUESTRARIO, todas las piezas generadas del pack en filas
## dentro del rectángulo de casillas `desde`..`hasta` (ambas incluidas), por orden de nombre (así las familias quedan juntas: arcos, suelos,
## pilares, barandillas, escaleras, muros, muros gruesos, madera…), en filas seguidas. Cada pieza, con su medida real (la caja de su malla).
## (Una fila por familia dejaba media explanada vacía.) Array de [id, Transform3D].
const HUECO_MUESTRARIO: float = 0.8
static func muestrario(desde: Vector2i, hasta: Vector2i, y: float) -> Array:
	var res: Array = []
	var ids: Array = []
	for f in DirAccess.get_files_at(RUTA):
		var nombre: String = f.trim_suffix(".remap")
		if nombre.begins_with("ss_") and nombre.ends_with(".tscn") and nombre != SOMBRA_BASE + ".tscn":
			ids.append(nombre.trim_suffix(".tscn"))
	ids.sort()
	var x0: float = float(desde.x) * S + HUECO_MUESTRARIO
	var x1: float = float(hasta.x + 1) * S - HUECO_MUESTRARIO
	var x: float = x0
	var z: float = float(desde.y) * S + HUECO_MUESTRARIO
	var fondo_fila: float = 0.0
	for id in ids:
		var caja: AABB = _caja_pieza(String(id))
		if x > x0 and x + caja.size.x > x1:
			x = x0
			z += fondo_fila + HUECO_MUESTRARIO
			fondo_fila = 0.0
		var pos := Vector3(x + caja.size.x * 0.5 - (caja.position.x + caja.size.x * 0.5), y, z + caja.size.z * 0.5 - (caja.position.z + caja.size.z * 0.5))
		res.append([id, Transform3D(Basis.IDENTITY, pos)])
		x += caja.size.x + HUECO_MUESTRARIO
		fondo_fila = maxf(fondo_fila, caja.size.z)
	if z + fondo_fila > float(hasta.y + 1) * S:
		push_warning("muestrario del pack: no cabe en las casillas %s..%s (llega a la fila %.1f)" % [desde, hasta, (z + fondo_fila) / S])
	return res


## La caja (en la pieza) de las mallas de una pieza generada: la `caja` que guarda el generador en la raíz (sin instanciar: instanciar y liberar
## 200 piezas llenaba la consola de avisos de material nulo); si no la tiene, instanciándola.
static func _caja_pieza(id: String) -> AABB:
	var ps: PackedScene = load(RUTA + id + ".tscn") as PackedScene
	var st: SceneState = ps.get_state()
	for i in range(st.get_node_property_count(0)):
		if st.get_node_property_name(0, i) == "metadata/caja":
			return st.get_node_property_value(0, i)
	var n: Node = ps.instantiate()
	var caja := AABB()
	var hay: bool = false
	for h in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		caja = b if not hay else caja.merge(b)
		hay = true
	n.free()
	return caja


## --- la piedra de la trampa, como la de los muros ---
const SHADER_PIEDRA = preload("res://presentacion/piedra_ruinas.gdshader")
const TEX_PIEDRA: String = "res://arte/stylescape/texturas/T_WallTrim_NoMoss_D.png"      ## 2/12: la textura ORIGINAL del pack (antes la horneada, `_beige.res`)
static var _color_piedra: Color = Color(0.0, 0.0, 0.0, 0.0)
static var _lum_tex: Dictionary = {}       ## textura -> luminancia media de su piedra (lineal)


## El color medio de la piedra de los muros (el beige horneado del pack), en sRGB.
static func color_piedra() -> Color:
	if _color_piedra.a > 0.0:
		return _color_piedra
	_color_piedra = Color(0.72, 0.63, 0.55)
	if ResourceLoader.exists(TEX_PIEDRA):
		var im: Image = (load(TEX_PIEDRA) as Texture2D).get_image()
		if im != null and not im.is_empty():
			im = im.duplicate()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGB8)
			im.resize(32, 32, Image.INTERPOLATE_BILINEAR)
			var suma := Color(0, 0, 0)
			for yy in range(32):
				for xx in range(32):
					suma += im.get_pixel(xx, yy)
			_color_piedra = Color(suma.r / 1024.0, suma.g / 1024.0, suma.b / 1024.0)
	return _color_piedra


## Luminancia media (lineal) de los píxeles de PIEDRA (poco saturados) de una textura; 0,45 si no se puede leer.
static func _lum_piedra(tex: Texture2D) -> float:
	if tex == null:
		return 0.45
	if _lum_tex.has(tex):
		return _lum_tex[tex]
	var v: float = 0.45
	var im: Image = tex.get_image()
	if im != null and not im.is_empty():
		im = im.duplicate()
		if im.is_compressed():
			im.decompress()
		if not im.is_compressed():
			im.convert(Image.FORMAT_RGB8)
			im.resize(48, 48, Image.INTERPOLATE_BILINEAR)
			var suma: float = 0.0
			var n: int = 0
			for yy in range(48):
				for xx in range(48):
					var p: Color = im.get_pixel(xx, yy).srgb_to_linear()
					var mx: float = maxf(p.r, maxf(p.g, p.b))
					if mx > 0.001 and (mx - minf(p.r, minf(p.g, p.b))) / mx < 0.25:
						suma += p.r * 0.2126 + p.g * 0.7152 + p.b * 0.0722
						n += 1
			if n > 20:
				v = suma / float(n)
	_lum_tex[tex] = v
	return v


## Cambia los materiales de PIEDRA de una trampa de pared (sus StandardMaterial3D con luz, opacos y sin emisión) por el de piedra de ruinas. Lo que
## brilla (ranura, ojos, garganta) o es transparente se queda como está.
static func integrar_trampa(t: Node) -> int:
	var cambiados: int = 0
	var hechos: Dictionary = {}
	for h in t.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var m: Material = mi.get_active_material(s)
			if not (m is StandardMaterial3D):
				continue
			var sm: StandardMaterial3D = m
			if sm.emission_enabled or sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			if not hechos.has(sm):
				var nuevo := ShaderMaterial.new()
				nuevo.shader = SHADER_PIEDRA
				if sm.albedo_texture != null:
					nuevo.set_shader_parameter("tex_albedo", sm.albedo_texture)
				nuevo.set_shader_parameter("color", sm.albedo_color)
				if sm.normal_enabled and sm.normal_texture != null:
					nuevo.set_shader_parameter("tex_normal", sm.normal_texture)
					nuevo.set_shader_parameter("usa_normal", 1.0)
				nuevo.set_shader_parameter("rugosidad", maxf(sm.roughness, 0.6))
				nuevo.set_shader_parameter("piedra", color_piedra())
				# Sin textura (las piezas de primitivas): la referencia es la piedra clara de las trampas, así la oscura (dintel, jambas) sigue más oscura.
				var ref: Color = TrampaPared3D.COLOR_PIEDRA.srgb_to_linear()
				var lum: float = _lum_piedra(sm.albedo_texture) if sm.albedo_texture != null else (ref.r * 0.2126 + ref.g * 0.7152 + ref.b * 0.0722)
				nuevo.set_shader_parameter("lum_ref", lum)
				if sm.albedo_texture == null and ResourceLoader.exists(TEX_PIEDRA):
					# sin textura: el ladrillo de los muros, triplanar (la referencia de luz pasa a ser la del ladrillo)
					nuevo.set_shader_parameter("tex_muro", load(TEX_PIEDRA))
					nuevo.set_shader_parameter("usa_muro", 1.0)
					nuevo.set_shader_parameter("lum_ref", _lum_piedra(load(TEX_PIEDRA)) * 0.5)
				hechos[sm] = nuevo
			if mi.material_override == sm:
				mi.material_override = hechos[sm]          # las piezas de primitivas lo ponen para todo el objeto: manda sobre el de la superficie
			else:
				mi.set_surface_override_material(s, hechos[sm])
			cambiados += 1
	return cambiados


## El tramo de `c` hacia `d` tiene suelo a un lado (en `c` o en la vecina, a cualquiera de los dos costados).
static func _tramo_con_suelo(c: Vector2i, d: Vector2i, es_suelo: Callable) -> bool:
	var lado := Vector2i(d.y, d.x)       # perpendicular
	for p in [c, c + d]:
		if es_suelo.call(p + lado) or es_suelo.call(p - lado):
			return true
	return false


## Tramo horizontal que es la pared SUR de una sala o pasillo (ver la cabecera). Se mira la columna de `c` y la de la vecina: basta una.
static func _es_bajo(c: Vector2i, d: Vector2i, es_suelo: Callable, es_muro: Callable) -> bool:
	if d.y != 0 or corte_sur >= 2.0:      # (2/12: `corte_sur` 2 = sin recorte: la pared sur a su altura normal)
		return false
	if interior:
		# 2/12: en interior no hay «hierba abierta detrás»: todo tramo horizontal con suelo al norte tapa algo de la sala y va cortado.
		return es_suelo.call(c + Vector2i(0, -1)) or es_suelo.call(c + d + Vector2i(0, -1))
	return _cierra_sala(c, es_suelo, es_muro) or _cierra_sala(c + d, es_suelo, es_muro)


## 2/12/2026 (Pablo: «revisa los muros del sur que podrían bloquear la visión; o cortarlos o hacerlos transparentes»): RUINAS DE INTERIOR. La maqueta
## lo pone a `ruinas_interior` antes de vestir los muros. Con la cámara del juego (unos 30° sobre el suelo), un muro de 3 m tapa ~1,3 casillas detrás
## de él y uno bajo de 1,5 m, ~0,65: justo la fila donde se pisa junto a la pared sur. En interior la pared sur se CORTA a `ESCALA_SUR_INTERIOR` de su
## altura baja (como en las mazmorras vistas desde arriba: se ve el canto, no la cara). Los contrafuertes de las trampas de pared no se cortan.
static var interior: bool = false
## Altura de la pared sur cortada, sobre la del muro bajo (1,5 m): 0,35 = unos 0,5 m.
const ESCALA_SUR_INTERIOR: float = 0.35
## 2/12, más tarde (Pablo, ante la pared sur cortada a 0,3 u: «¿tú crees que esto es un muro?»): el corte en uso. De serie, `ESCALA_SUR_INTERIOR`; la maqueta
## lo cambia con `ruinas_corte_pared_sur` (1 = el medio muro del pack entero, 0,86 u, sin aplastar el ladrillo: se lee como un muro bajo y no como un bordillo).
## 2 = SIN RECORTE (Pablo, 2/12: «quita el recorte al muro, deja su altura normal»): la pared sur es un muro entero como los demás (`_es_bajo`).
static var corte_sur: float = ESCALA_SUR_INTERIOR


## ¿Es el muro `c` el fondo sur de un espacio cerrado? Suelo justo al norte y, subiendo por la columna, otro muro a FONDO_SALA_MIN..FONDO_SALA_MAX
## filas que no sea el borde del mapa (el borde: un muro con nada encima, ni suelo ni muro).
static func _cierra_sala(c: Vector2i, es_suelo: Callable, es_muro: Callable) -> bool:
	if not es_suelo.call(c + Vector2i(0, -1)):
		return false
	for k in range(1, FONDO_SALA_MAX + 2):
		var q: Vector2i = c + Vector2i(0, -k)
		if es_muro.call(q):
			var fondo: int = k - 1
			var borde: bool = not es_muro.call(q + Vector2i(0, -1)) and not es_suelo.call(q + Vector2i(0, -1))
			return fondo >= FONDO_SALA_MIN and not borde
		if not es_suelo.call(q):
			return false
	return false


## Las piezas están hechas con lo largo en X; 0 = a lo largo de X, 90 = a lo largo de Z. Media vuelta al azar para variar la cara.
static func _xf(pos: Vector3, giro: float, h: int) -> Transform3D:
	var g: float = giro + (180.0 if (h >> 3) % 2 == 0 else 0.0)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(g)), pos)


static func _de(lista: Array, h: int) -> String:
	return String(lista[absi(h) % lista.size()])


static func _hash(c: Vector2i, sal: int) -> int:
	return absi((c.x * 73856093) ^ (c.y * 19349663) ^ (sal * 83492791))
