class_name Rompible3D
extends Area3D

## ROMPIBLE (jarrón y caja; mapas abiertos al estilo EoW, 23/10, docs/PLAN_BOSQUE_EOW.md §8). Un objeto pequeño que tapa su casilla, se ROMPE con cualquier
## golpe y suelta su BOTÍN según la zona donde está (como el `RegionItemDrop` de EoW: el mismo jarrón da algo distinto en el bosque, en las ruinas o en la cueva).
##
## QUÉ LO ROMPE (todo lo que ya existe en el juego, sin tocarlo):
##   · un hechizo cualquiera (`on_spell_hit`: de daño, de agua, de fuego… el contrato del Lanzador3D no distingue «golpe»);
##   · un empujón (`push`: el viento y la atracción llaman a esto antes de `on_spell_hit`);
##   · una explosión (`recibir_explosion`: Barril3D busca el grupo `explosionable`);
##   · un golpe cuerpo a cuerpo de la jugadora: hoy NO existe, pero queda `golpear()` (público) para cuando lo haya.
##
## QUÉ PASA AL ROMPERSE: polvo y sonido, el modelo desaparece, saltan trozos que se quedan en el suelo como RESTOS, se libera la casilla y sale el botín (abajo).
## NO REAPARECE: se apunta una flag `<nivel>.rompible.<id>` (Flags), que sobrevive a cambiar de nivel (la Cueva ↔ el Bosque recargan la escena) y a guardar.
## Con la flag ya puesta nace ROTO: solo los restos, sin polvo ni botín.
##
## BOTÍN (F1 de docs/PLAN_BASE_DATOS.md, 29/10: ya no hay cifras aquí). El botín sale de la TABLA `jarron_<zona>` de `nucleo/datos/botin_tablas.tsv` (`Botin.tabla_de_zona`): la zona la da
## Zonas3D con su `botin=` o su `nombre=` o, si no, el nombre de su luz (bosque, ruinas, cueva…); fuera de toda zona vale la zona de la escena; una zona sin tabla usa `jarron_bosque`.
## `botin=` dice QUÉ se tira:
##   zona     (lo normal) UNA tirada de la tabla de la zona (`Botin.tirar`): casi siempre nada, a veces oro, poción o, en la cueva, esquirla de cristal
##   oro      monedas: una cantidad al azar entre las dos cifras de la fila `oro` de la tabla de la zona (`cantidad=<n>` la fija)
##   pocion   `pocion` en el suelo, la cantidad de la fila `pocion` de la zona (`cantidad=<n>` la fija)
##   <objeto> cualquier id de `Objetos.DATOS` (esquirla_cristal, seta…): 1 unidad (`cantidad=<n>`)
##   nada     un jarrón vacío (sirve de adorno, de gancho de puzle o de sorpresa mala)
## Todo cae al suelo como `BotinObjeto3D` (o la moneda de siempre, el oro) y se coge pasando cerca, con el aviso de calidad de siempre; si la bolsa está llena se queda ahí.
##
## Se coloca desde un mapa con `; pieza <id> jarron|caja <x> <y> [botin=…] [cantidad=<n>] [alto=si] [pequena=si]` (escenas/puzle.gd), o con `preparar` desde código.

signal roto

const ZONA_DEFECTO: String = "bosque"      ## la zona de un jarrón fuera de toda zona (y su tabla `jarron_bosque`)
const BASE_TABLA: String = "jarron"         ## las tablas de botín de un jarrón o una caja son `jarron_<zona>`
const BOTIN_ORO: String = "oro"
const BOTIN_POCION: String = "pocion"
const BOTIN_NADA: String = "nada"
const BOTIN_PERFIL: String = "zona"

## Modelo de cada tipo: pieza normal y pieza alternativa (`alto=si` en el jarrón, `pequena=si` en la caja), y de qué color son los trozos.
const MODELOS: Dictionary = {
	"jarron": {"normal": "jarron", "otra": "jarron_alto", "trozo": Color(0.62, 0.38, 0.24), "alto_hit": 0.9, "alto_otra": 1.3, "restos": "jarron_roto"},
	"caja": {"normal": "caja", "otra": "caja_pequena", "trozo": Color(0.55, 0.40, 0.22), "alto_hit": 0.8, "alto_otra": 0.6},
}
const RADIO_HIT: float = 0.5
const N_TROZOS: int = 8                     ## trozos que saltan y se quedan de restos
const TROZO_MIN: float = 0.07
const TROZO_MAX: float = 0.2
const ALCANCE_TROZOS: float = 0.9           ## u: hasta dónde llegan
const T_TROZOS: float = 0.45                ## s de vuelo
const ALTO_SALTO: float = 0.7               ## u
const TONO_ROMPE: float = 1.6               ## pitch del «derrumbe», más agudo (cerámica, no piedra)
const POLVO_RADIO: float = 0.8
const FLAG_TROZO: String = "rompible"       ## el trozo de en medio de `<nivel>.rompible.<id>`

## Para las pruebas de la tirada: `Botin.tirada_forzada` (ya no hay una propia de los rompibles).

var celda: Vector2i = Vector2i.ZERO
var tipo: String = "jarron"
var botin: String = BOTIN_ORO
var cantidad: int = 0                       ## 0 = la de la zona
var alternativo: bool = false               ## alto=si / pequena=si
var modelo_forzado: String = ""             ## 8/11: `modelo=anfora_asas_a|b` en un jarron: el mismo rompible (botin, trozos, cogerlo) con ESA pieza en vez de `jarron`
var nivel: String = ""
var roto_ya: bool = false
var soltado: Array = []                     ## lo que soltó al romperse: [{"que": "oro"|id, "n": int}] (las pruebas lo leen)
var zona: String = ""                       ## la zona donde se rompió (la que decidió el botín)
var tabla_usada: String = ""                ## la tabla de botín que se usó (`jarron_cueva`…)
var botin_efectivo: String = ""             ## lo que tocó de verdad (con `botin=zona`, lo primero que salió de la tirada; "nada" si no salió nada)
var _mundo: Node = null
var _modelo: Node3D = null
var _restos: Node3D = null
var contenido: String = ""                  ## 6/12: jarrón CARGADO (`contenido=resina|agua|baba|humo`, ver JarronCargado): al romperse suelta su efecto, una vez, donde rompe. "" = jarrón de siempre
var causa: String = "golpe"                 ## 6/12: por qué se rompe: «golpe» (hechizo, empujón, explosión), «lanzado» (CargarObjeto3D al caer) o «en_brazos» (se le cae a la jugadora): lo pone quien lo rompe antes de `romper`
var efecto_aplicado: int = 0                ## 6/12: cuántas veces soltó su contenido (0 o 1; las pruebas lo leen)
var efecto_ultimo: Dictionary = {}          ## 6/12: lo que hizo (JarronCargado.romper_en)
var _marca: Node3D = null                   ## 6/12: la marca visible del contenido (provisional)
var en_brazos: bool = false                 ## la jugadora lo lleva (CargarObjeto3D): sin casilla, sin capa, no se rompe con golpes sueltos
## 13/12 (Pablo, revisión de reactivos, caja: «También lo haría reactivo al fuego al ser de madera»): la CAJA (grande y pequeña) ARDE. El fuego la prende
## (CombustionObjeto3D, el fuego de los demás reactivos de madera), quema T_ARDE_CAJA s y se consume: deja tablas carbonizadas y suelta su botín. Cualquier otro
## golpe la rompe como siempre (también mientras arde). Ardiendo no se puede coger. El jarrón no arde.
signal arde
const T_ARDE_CAJA: float = 2.6
var ardiendo: bool = false
var quemada: bool = false               ## se consumió ardiendo (no la rompió un golpe)
var _arde_t: float = 0.0
var _combustion: Node3D = null
var _sin_celda: bool = false               ## su casilla ya no la bloquea el: no hay que liberarla al romperse


## `p_mundo` = la maqueta (da el modelo con su escala de `Pieza3D.MEDIDA` y la zona de la casilla).
func preparar(p_celda: Vector2i, p_tipo: String, p_botin: String, p_cantidad: int, p_alternativo: bool, p_nivel: String, p_mundo: Node = null) -> void:
	celda = p_celda
	tipo = p_tipo if MODELOS.has(p_tipo) else "jarron"
	botin = p_botin
	cantidad = maxi(p_cantidad, 0)
	alternativo = p_alternativo
	nivel = p_nivel
	_mundo = p_mundo
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	var alto: float = _alto()
	cil.radius = RADIO_HIT
	cil.height = alto
	forma.shape = cil
	forma.position = Vector3(0.0, alto * 0.5, 0.0)
	add_child(forma)
	add_to_group("rompible")
	add_to_group("explosionable")
	add_to_group(HechizoVivo.GRUPO_TOCABLE)   # 21/12: el toque y el muro quieto también lo alcanzan
	if tipo == "caja":
		add_to_group(preload("res://mundo/quimica_entorno_3d.gd").GRUPO)      # 22/12: prende con el fuego de al lado (`recibir_fuego`)
	add_to_group("cogible")                 # 4/11: se puede coger y lanzar (CargarObjeto3D.COGIBLES[tipo])
	set_meta("cogible", tipo)
	if nivel != "" and Flags.i().tiene(flag()):
		_nacer_roto()
		return
	Terreno3D.bloquear_celda(celda)
	_poner_modelo()
	if contenido != "" and not JarronCargado.valido(contenido):
		contenido = ""                          # un contenido que no existe no hace nada
	if contenido != "" and JarronCargado.ACTIVO:
		_marca = JarronCargado.poner_marca(self, contenido, _alto())


## La palabra de la pista de proximidad para este rompible: «resina» si va cargado, "" si no (CargarObjeto3D: «Coger (resina)»).
func nombre_contenido() -> String:
	return JarronCargado.nombre_de(contenido) if (contenido != "" and JarronCargado.ACTIVO) else ""


## Nombre de la flag que recuerda que se rompió: `<nivel>.rompible.<id>`, en minúsculas y con «_» donde no valga otra cosa.
static func flag_de(p_nivel: String, id: String) -> String:
	return "%s.%s.%s" % [_limpio(p_nivel), FLAG_TROZO, _limpio(id)]


static func _limpio(t: String) -> String:
	var r: String = ""
	for ch in t.to_lower():
		r += ch if ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_") else "_"
	return r if r != "" else "x"


func flag() -> String:
	return flag_de(nivel, String(name))


func _alto() -> float:
	var m: Dictionary = MODELOS[tipo]
	return float(m["alto_otra"] if alternativo else m["alto_hit"])


func _id_modelo() -> String:
	if modelo_forzado != "":
		return modelo_forzado
	var m: Dictionary = MODELOS[tipo]
	return String(m["otra"] if alternativo else m["normal"])


## El modelo de la pieza (la maqueta lo escala a su medida), o una caja del color de los trozos si no hay ninguno.
func _poner_modelo() -> void:
	var id: String = _id_modelo()
	var n: Node3D = null
	if _mundo != null and is_instance_valid(_mundo) and _mundo.has_method("_pieza"):
		n = _mundo.call("_pieza", id) as Node3D
	if n == null and ResourceLoader.exists("res://arte/piezas/%s.tscn" % id):
		n = (load("res://arte/piezas/%s.tscn" % id) as PackedScene).instantiate() as Node3D
	if n == null:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.7, _alto(), 0.7)
		m.mesh = b
		m.position = Vector3(0.0, _alto() * 0.5, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = MODELOS[tipo]["trozo"]
		m.material_override = mat
		var raiz := Node3D.new()
		raiz.add_child(m)
		n = raiz
	n.name = "modelo"
	add_child(n)
	_modelo = n


## --- Contrato con los hechizos: cualquier golpe lo rompe ---

## 13/11 (tarea 11): no mira el elemento ni el tipo del golpe (cualquier hechizo lo rompe), así que no hay propiedad que leer; solo acepta el 3.er argumento del contrato.
func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	# 21/12: el TOQUE va con cuidado. Un jarrón no se rompe con él: se llena (o se vacía, si lo que lleva y lo que recibe se anulan). La flecha, el haz y el muro lo rompen, como siempre.
	if _es_toque_de_jarron(rune_data, _hechizo):
		match reaccion_a(rune_data, _hechizo):
			"llena_brasas", "llena_agua":
				llenar(String(JarronCargado.LLENA[_via(rune_data, _hechizo)]))
				return
			"apaga", "vapor":
				vaciar()
				return
			"":
				return
	if tipo == "caja" and not ardiendo and Materia.via(Materia.de(_hechizo if _hechizo != null else rune_data)) == "fuego" and prender_fuego():
		return
	if _apaga(rune_data, _hechizo):
		apagar_fuego()
		return
	romper()


## 22/12 (química, `agua_apaga_piezas`): el agua o el frío apagan la caja que arde; queda chamuscada, entera, y puede volver a prender. Antes la rompían.
func _apaga(rune_data: RuneData, hechizo: Hechizo) -> bool:
	return ardiendo and _via(rune_data, hechizo) in ["agua", "hielo"] and preload("res://mundo/quimica_entorno_3d.gd").vale("agua_apaga_piezas")


func esta_ardiendo() -> bool:
	return ardiendo and not roto_ya


func apagar_fuego() -> bool:
	if not esta_ardiendo() or not preload("res://mundo/quimica_entorno_3d.gd").vale("agua_apaga_piezas"):
		return false
	ardiendo = false
	_arde_t = 0.0
	if _combustion != null:
		_combustion.apagar()
	Sfx.play(self, "agua")
	Mundo3D.avisar_reaccion(Mundo3D.R_APAGADO_AGUA, global_position + Vector3(0.0, 0.5, 0.0), self)
	return true


## 22/12 · Química del entorno: la caja prende con el fuego de al lado (hierba, arbusto, gas). El jarrón no: es barro.
func recibir_fuego(desde: Vector3, _causa: String) -> bool:
	if tipo != "caja":
		return false
	var antes: Vector3 = Lanzador3D.ultimo_impacto
	Lanzador3D.ultimo_impacto = desde
	var prendio: bool = prender_fuego()
	Lanzador3D.ultimo_impacto = antes
	return prendio


## 13/12: la caja prende. false si no puede arder (ya rota, en brazos, ya ardiendo o sin modelo que quemar): quien llama la rompe como antes.
func prender_fuego() -> bool:
	if tipo != "caja" or roto_ya or en_brazos or ardiendo or _modelo == null or not is_inside_tree():
		return false
	if _combustion == null:
		_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
		add_child(_combustion)
		_combustion.escala_llamas = 1.25 if not alternativo else 0.95
		_combustion.cantidad_focos = 7
		_combustion.copiar_materiales = true
		_combustion.montar(_modelo, false, true)
	if _combustion.puntos.is_empty():
		return false
	ardiendo = true
	_arde_t = T_ARDE_CAJA
	_combustion.prender(Lanzador3D.ultimo_impacto if Lanzador3D.ultimo_impacto.is_finite() else _combustion.punto_frontal())
	Mundo3D.avisar_reaccion(Mundo3D.R_PRENDIDO, global_position, self)
	Sfx.play(self, "fuego")
	arde.emit()
	set_process(true)
	return true


func _process(delta: float) -> void:
	if not ardiendo:
		set_process(false)
		return
	_arde_t -= delta
	if _combustion != null:
		_combustion.actualizar(1.0 - maxf(_arde_t, 0.0) / T_ARDE_CAJA)
	if _arde_t <= 0.0:
		quemada = true
		romper()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> bool:
	return reaccion_a(rune_data, _hechizo) != ""


## 21/12: qué le haría este hechizo, con el nombre que enseña la previsión. "" = nada (lo atraviesa).
func reaccion_a(rune_data: RuneData, hechizo: Hechizo = null) -> String:
	if rune_data == null or roto_ya:
		return ""
	if _es_toque_de_jarron(rune_data, hechizo):
		return JarronCargado.toque(contenido, _via(rune_data, hechizo))
	if tipo == "caja" and not ardiendo and _via(rune_data, hechizo) == "fuego":
		return "arde"
	if _apaga(rune_data, hechizo):
		return "apaga"
	return "rompe"


func _via(rune_data: RuneData, hechizo: Hechizo) -> String:
	return Materia.via(Materia.de(hechizo if hechizo != null else rune_data))


func _es_toque_de_jarron(rune_data: RuneData, hechizo: Hechizo) -> bool:
	return tipo == "jarron" and JarronCargado.ACTIVO and Lanzador3D.gesto_del_golpe(hechizo) == "toque" and JarronCargado.LLENA.has(_via(rune_data, hechizo))


## 21/12: el jarrón pasa a llevar `que` (brasas o agua): marca visible, pista «Coger (brasas)» y su efecto cuando se rompa.
func llenar(que: String) -> void:
	if roto_ya or tipo != "jarron" or JarronCargado.fila_de(que).is_empty():
		return
	_quitar_marca()
	contenido = que
	_marca = JarronCargado.poner_marca(self, contenido, _alto())
	Sfx.play(self, "agua" if que == "agua" else "fuego")
	PlayLog.event("variante_forma", {"objeto": "jarron", "gesto": "toque", "efecto": "llena_%s" % que})


## 21/12: el agua apaga las brasas y las brasas evaporan el agua: queda vacío y entero.
func vaciar() -> void:
	PlayLog.event("variante_forma", {"objeto": "jarron", "gesto": "toque", "efecto": "vacia_%s" % contenido})
	_quitar_marca()
	contenido = ""
	Sfx.play(self, "agua")
	if get_parent() is Node3D and is_inside_tree():
		VfxPuzle3D.vapor(get_parent() as Node3D, position + Vector3(0.0, _alto(), 0.0), 0.8)


func _quitar_marca() -> void:
	if _marca != null and is_instance_valid(_marca):
		remove_child(_marca)
		_marca.queue_free()
	_marca = null


## 21/12 («el haz calienta»): sostener el haz de fuego sobre la caja que arde la consume antes.
const CALOR_CAJA: float = 1.5
func calentar(segundos: float, elemento: String) -> void:
	if ardiendo and elemento == "fuego":
		_arde_t -= segundos * CALOR_CAJA


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


## El viento y la atracción empujan antes de golpear: un empujón basta.
func push(_direccion: Vector3, _fuerza: float) -> void:
	romper()


## Barril3D: una explosión al alcance lo rompe.
func recibir_explosion(_punto: Vector3) -> void:
	romper()


## Golpe cuerpo a cuerpo de la jugadora (hoy no hay: se llamará desde su ataque cuando exista) y atajo de las pruebas.
func golpear(_desde: Vector3 = Vector3.ZERO) -> void:
	romper()


## Un daño cualquiera (la misma firma que Combate3D.receive_damage): también lo rompe.
func receive_damage(_cantidad: float = 1.0) -> void:
	romper()


## --- Cogerlo y lanzarlo (4/11, CargarObjeto3D; docs/RECOGER_LANZAR_2026-11-04.md) ---
## El nodo entero viaja con la jugadora (su `global_position` la pone ella mientras lo lleva o lo lanza). Mientras tanto no tapa su casilla, no recibe golpes y nada lo rompe por su cuenta.

## La jugadora lo levanta: libera su casilla y deja de ser golpeable. false si ya estaba roto o en brazos.
func al_coger() -> bool:
	if roto_ya or en_brazos or ardiendo:
		return false
	en_brazos = true
	_sin_celda = true
	collision_layer = 0
	remove_from_group("explosionable")
	Terreno3D.liberar_celda(celda)
	return true


const Cuestas = preload("res://mundo/cuestas_3d.gd")


## Lo deja ENTERO en `punto` (suelo): ocupa la casilla de ese punto como cualquier rompible. La flag de roto no cambia (si el nivel se recarga vuelve a su sitio de origen).
func al_soltar(punto: Vector3) -> void:
	if roto_ya or not en_brazos:
		return
	en_brazos = false
	_sin_celda = false
	celda = Terreno3D.celda_de(punto)
	rotation = Vector3.ZERO
	position = Terreno3D.centro_de(celda, Cuestas.y_centro(celda))      # 22/12: en una rampa, sobre el suelo inclinado
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group("explosionable")
	Terreno3D.bloquear_celda(celda)


## Se rompe en `punto` (cayó o chocó): el botín sale de la tabla de la zona de ESA casilla. Sin esto, `romper()` no hace nada mientras está en brazos.
func romper_lanzado(punto: Vector3) -> void:
	if roto_ya or not en_brazos:
		return
	en_brazos = false
	rotation = Vector3.ZERO
	global_position = punto
	celda = Terreno3D.celda_de(punto)
	romper()


## --- Romperse ---

func romper() -> void:
	if roto_ya or en_brazos:
		return
	roto_ya = true
	collision_layer = 0                      # el nodo se queda (los puzles lo consultan), pero ya no se golpea
	remove_from_group("explosionable")
	if not _sin_celda:
		Terreno3D.liberar_celda(celda)
	if nivel != "":
		Flags.i().poner(flag())
	zona = zona_de(_mundo, celda)
	Sfx.play(self, "derrumbe", TONO_ROMPE)
	if _modelo != null:
		_modelo.visible = false
	var punto: Vector3 = global_position if is_inside_tree() else position
	var padre: Node3D = get_parent() as Node3D
	var estaba_ardiendo: bool = ardiendo
	ardiendo = false
	if estaba_ardiendo and _combustion != null:
		_combustion.consumir()               # 13/12: deja las tablas carbonizadas y la cola de humo
		Mundo3D.avisar_reaccion(Mundo3D.R_CONSUMIDO, punto, self)
	if padre != null and not quemada:
		VfxPuzle3D.polvo(padre, punto + Vector3(0.0, 0.2, 0.0), POLVO_RADIO)
	if not quemada:
		_trozos(true)
	_soltar_botin(punto)
	# `zona_botin` y no `zona`: el campo `zona` de TODO evento es donde está la jugadora (PlayLog.zona), y aquí ese dato pisaría el suyo.
	PlayLog.event("rompible_roto", {"id": String(name), "tipo": tipo, "zona_botin": zona, "botin": botin_efectivo, "soltado": soltado})
	if _marca != null:
		_marca.visible = false
	# 6/12: jarrón cargado. `roto_ya` ya está puesto y el nodo ya no está en brazos: nada de lo que el efecto toque puede volver a romperlo (se aplica UNA vez).
	if contenido != "" and JarronCargado.ACTIVO and efecto_aplicado == 0 and is_inside_tree():
		efecto_aplicado = 1
		efecto_ultimo = JarronCargado.romper_en(get_tree(), contenido, punto, _jugador(), causa)
	roto.emit()


## Nace ya roto (la flag está puesta): solo restos, sin efectos ni botín.
func _nacer_roto() -> void:
	roto_ya = true
	collision_layer = 0
	remove_from_group("explosionable")
	_trozos(false)


# ---------------------------------------------------------------------------------------------------------------------
#  Restos
# ---------------------------------------------------------------------------------------------------------------------

## Trozos del color del tipo: saltan en parábola (si `volar`) y se quedan en el suelo. Si hay una pieza `<id>_roto` en el decorado se podría usar aquí; hoy no la hay.
func _trozos(volar: bool) -> void:
	_restos = Node3D.new()
	_restos.name = "restos"
	add_child(_restos)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d%d" % [String(name), celda.x, celda.y])      # los mismos restos cada vez que nace roto
	if _fragmentos_blender(volar,rng):
		return
	var color: Color = MODELOS[tipo]["trozo"]
	# 24/10 (tercera tanda): los restos del jarrón son una pieza (`jarron_roto`: la base y los cascos en el suelo), además de los trozos que saltan. Cuelga de este nodo y no de `_restos`
	# (`n_restos` cuenta solo los trozos). Un tipo sin pieza de restos (la caja) sigue como siempre.
	var id_restos: String = String((MODELOS[tipo] as Dictionary).get("restos", ""))
	if id_restos != "":
		var pieza: Node3D = null
		if _mundo != null and is_instance_valid(_mundo) and _mundo.has_method("_pieza"):
			pieza = _mundo.call("_pieza", id_restos) as Node3D
		if pieza == null and ResourceLoader.exists("res://arte/piezas/%s.tscn" % id_restos):
			pieza = (load("res://arte/piezas/%s.tscn" % id_restos) as PackedScene).instantiate() as Node3D
		if pieza != null:
			pieza.name = "restos_modelo"
			pieza.rotation.y = float(rng.randi() % 4) * PI * 0.5      # 4/11: múltiplo de 90° (el decorado ya no gira al azar); los trozos que saltan sí van al azar
			add_child(pieza)
	for i in range(N_TROZOS):
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(rng.randf_range(TROZO_MIN, TROZO_MAX), rng.randf_range(TROZO_MIN, TROZO_MAX) * 0.5, rng.randf_range(TROZO_MIN, TROZO_MAX))
		if tipo == "caja": b.size *= Vector3(1.8,0.45,0.6)  # tablas; los cascos exactos quedan para Blender
		t.mesh = b
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color.darkened(rng.randf_range(0.0, 0.3))
		mat.roughness = 0.9
		t.material_override = mat
		var ang: float = rng.randf() * TAU
		var dist: float = rng.randf_range(0.15, ALCANCE_TROZOS)
		var fin := Vector3(cos(ang) * dist, b.size.y * 0.5, sin(ang) * dist)
		t.rotation = Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)
		t.name = "trozo_%d" % i
		_restos.add_child(t)
		if not volar:
			t.position = fin
			continue
		var ini := Vector3(0.0, _alto() * 0.5, 0.0)
		t.position = ini
		var tw: Tween = t.create_tween()
		tw.tween_method(func(k: float) -> void:
			t.position = ini.lerp(fin, k) + Vector3(0.0, ALTO_SALTO * 4.0 * k * (1.0 - k), 0.0),
			0.0, 1.0, T_TROZOS).set_trans(Tween.TRANS_LINEAR)
		tw.parallel().tween_property(t,"rotation",t.rotation+Vector3(1.1,2.0,0.7),T_TROZOS)


## Cuántos trozos hay en el suelo ahora (las pruebas y las capturas).
func _fragmentos_blender(volar: bool, rng: RandomNumberGenerator) -> bool:
	# Los modelos forzados conservan su representación de restos anterior.
	if modelo_forzado != "": return false
	var ruta: String = "res://arte/lostcave/blender_interacciones/caja_fragmentos.glb" if tipo=="caja" else "res://arte/meshy/blender_interacciones/%s_fragmentos.glb" % ("jarron_alto" if alternativo else "jarron")
	if not ResourceLoader.exists(ruta): return false
	var conjunto := (load(ruta) as PackedScene).instantiate() as Node3D
	_restos.add_child(conjunto)
	var caja: AABB = Pieza3D._caja(conjunto,Transform3D.IDENTITY)
	var objetivo: AABB = Pieza3D._caja(_modelo,Transform3D.IDENTITY) if _modelo != null else caja
	if _modelo == null and tipo=="caja" and alternativo:
		objetivo = AABB(caja.position*0.75,caja.size*0.75)
	var factor: float = objetivo.size.y/maxf(caja.size.y,0.001)
	conjunto.scale *= factor
	conjunto.position = objetivo.get_center()-caja.get_center()*factor
	var piezas: Array[Node] = conjunto.find_children("*","MeshInstance3D",true,false)
	for p: MeshInstance3D in piezas:
		p.reparent(_restos,true)
		var ini: Vector3 = p.position
		var giro_ini: Vector3 = p.rotation
		var giro_fin := Vector3(rng.randf_range(-PI,PI),rng.randf()*TAU,rng.randf_range(-PI,PI))
		var ang: float = rng.randf()*TAU
		var dist: float = rng.randf_range(0.2,ALCANCE_TROZOS)
		var base := Transform3D(Basis.from_euler(giro_fin).scaled(p.scale),Vector3.ZERO)
		var altura: float = -(base*p.mesh.get_aabb()).position.y
		var fin := Vector3(cos(ang)*dist,altura+0.008,sin(ang)*dist)
		if not volar:
			p.rotation=giro_fin; p.position=fin
			continue
		var tw := p.create_tween()
		tw.tween_method(func(k: float) -> void:
			p.position=ini.lerp(fin,k)+Vector3.UP*ALTO_SALTO*4.0*k*(1.0-k)
			p.rotation=giro_ini.lerp(giro_fin,k),0.0,1.0,T_TROZOS)
	conjunto.free()
	return true


func n_restos() -> int:
	return _restos.get_child_count() if _restos != null else 0


# ---------------------------------------------------------------------------------------------------------------------
#  Botín por zona
# ---------------------------------------------------------------------------------------------------------------------

## La zona que manda en una casilla: la de `Zonas3D` (su `nombre=` o el de su luz), o la `zona_luz` de la escena, o `ZONA_DEFECTO`.
static func zona_de(mundo: Node, c: Vector2i) -> String:
	if mundo != null and is_instance_valid(mundo):
		var z: Node = mundo.get_node_or_null("Zonas3D")
		if z != null and z.has_method("nombre_en"):
			return String(z.call("nombre_en", c))
		var luz: Variant = mundo.get("zona_luz")
		if luz != null and String(luz) != "":
			return String(luz)
	return ZONA_DEFECTO


## ¿Es un valor válido de `botin=`? (oro, pocion, nada, zona o un objeto de Objetos.DATOS).
static func botin_valido(t: String) -> bool:
	return t == BOTIN_ORO or t == BOTIN_POCION or t == BOTIN_NADA or t == BOTIN_PERFIL or Objetos.existe(t)


func _soltar_botin(punto: Vector3) -> void:
	soltado = []
	var luz_zona: String = ""
	var zn: Node = _mundo.get_node_or_null("Zonas3D") if _mundo != null and is_instance_valid(_mundo) else null
	if zn != null and zn.has_method("luz_en"):
		luz_zona = String(zn.call("luz_en", celda))
	var perfil_zona: String = String(zn.call("botin_en", celda)) if zn != null and zn.has_method("botin_en") else ""
	tabla_usada = Botin.tabla_de_zona(BASE_TABLA, zona, luz_zona, perfil_zona)
	var raiz: Node3D = (_mundo as Node3D) if _mundo is Node3D else (get_parent() as Node3D)
	var lista: Array = []
	match botin:
		BOTIN_NADA:
			pass
		BOTIN_PERFIL:
			lista = Botin.tirar(tabla_usada)
		BOTIN_ORO:
			var n: int = cantidad if cantidad > 0 else Botin.entre(Botin.rango(tabla_usada, BOTIN_ORO))
			lista.append({"que": BOTIN_ORO, "n": n})
		BOTIN_POCION:
			var n2: int = cantidad if cantidad > 0 else maxi(Botin.rango(tabla_usada, BOTIN_POCION).x, 1)
			lista.append({"que": BOTIN_POCION, "n": n2})
		_:
			lista.append({"que": botin, "n": maxi(cantidad, 1)})
	botin_efectivo = String((lista[0] as Dictionary)["que"]) if not lista.is_empty() else BOTIN_NADA
	soltado = lista
	Botin.soltar(raiz, punto, lista)


func _jugador() -> Jugador3D:
	if not is_inside_tree():
		return null
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	return (lanz.get("jugador") as Jugador3D) if lanz != null and lanz.get("jugador") is Jugador3D else null
