# Lanzador3D, capa 2 de 10: clases internas (Receta3D, Burbuja, MuroFuego, ZonaV2, SolidezV2, BarreraFuego...).
extends "res://magia/lanzador/lanzador_datos.gd"

var _barrera_activa: Burbuja = null

## 13/11 (T9): ya NO hereda de `SpellRecipe` (la receta 2D de `spellcaster.gd`). Se retiró con el camino «Campo» (`_una_ola`, `_crear_campo`) y `_sincronizar`: nadie leía ya sus campos antiguos
## (`travels`, `spread`, `blocks`, `height`, `copies`, `bounces`, `pulse`, `lifetime`…). Lo que sigue en pie es el adaptador: contadores + calidad → `Hechizo`.
class Receta3D extends RefCounted:
	## R3 (17/10): la receta V2 es la ÚNICA. Desaparecen `antigua`, el interruptor `V2`, `GLIFOS_GEO` y las siete ramas con nombre de
	## GeometriaHechizo: los contadores van directos a `Hechizo.construir` y `geo()` sale del `Hechizo`.

	## Glifos aparcados (17/10): se pueden dibujar sin romper nada, pero aún no hacen nada. La receta los apunta en `ignorados` y el
	## Lanzador avisa «Aún sin uso».
	const APARCADOS: PackedStringArray = ["atraccion", "espejo", "amplificar"]       # 30/10 (H5): «retardo» ya hace algo

	## Glifos que la v2 no conoce (los aparcados y cualquier otro): no rompen la receta, se anotan aquí.
	var ignorados: PackedStringArray = PackedStringArray()

	## Cuántas veces se dibujó cada glifo V2 (un multiconjunto: el orden de dibujo no cuenta).
	var contadores: Dictionary = {}

	## C2 (6/11/2026): el ORDEN de dibujo (un nombre V2 por glifo conocido). `contadores` sigue siendo el multiconjunto de siempre (coste, recarga, números); el orden solo lo lee
	## `Hechizo._aplicar_orden` para los pares con significado (`Hechizo.ORDEN_PARES`).
	var orden: Array[String] = []

	## Segundos de recarga de la página (el mayor de sus glifos, más `STACK_COOLDOWN` por cada repetido): `Sigils.cooldown_v2`.
	var cooldown: float = 0.0

	## Calidad del trazo, de 0 (justo aceptado) a 1 (limpio). La pone quien lanza.
	var calidad: float = 1.0

	## El parámetro (la dirección del sector de la receta 2D) se conserva porque muchos sitios escriben `Receta3D.new(Vector2.RIGHT)`; no se lee.
	func _init(_sector: Vector2 = Vector2.RIGHT) -> void:
		pass

	## Un glifo suma a su contador y la recarga sale de la tabla. `levitacion` (ᛏ) vale como `altura` (Sigils.ALIAS_V2): ya no tiene significado propio.
	func apply(sigil_name: String) -> void:
		_h = null                                          # H1: el Hechizo cacheado ya no vale
		pagina = null
		var nombre: String = Sigils.glifo_v2(sigil_name)
		if Sigils.GLIFOS.has(nombre):
			contadores[nombre] = int(contadores.get(nombre, 0)) + 1
			orden.append(nombre)
			cooldown = Sigils.cooldown_v2(contadores)
		else:
			ignorados.append(sigil_name)

	## H1 (29/10, PLAN_SISTEMA_HECHIZOS): `Receta3D` es un ADAPTADOR «contadores + calidad → Hechizo». Guarda UN `Hechizo` (`_h`) y coste, nº de glifos, tamaño, geometría y forma salen de él: no hay
	## cálculo paralelo. Se rehace solo si cambian los contadores (`apply` lo invalida), la calidad o la runa que se pide. Sin runa pedida aún se construye `Hechizo.construir(null, ...)`;
	## en cuanto se pide `hechizo(rune)`, `geo()` y `forma()` leen el CON elemento (el `haz` y el `nombre` dependen de `estado_materia`: un sólido con ᛁ no es un haz). Coste, nº de glifos y recarga no dependen de la runa.
	var _h: Hechizo = null
	var _h_clave: String = ""
	var _h_runa: int = 0                                   ## id de instancia de la runa con la que se construyó `_h` (0 = sin elemento)

	func _clave() -> String:
		return "%s|%.4f|%s" % [str(contadores), calidad, str(orden)]      # C2: el mismo multiconjunto en otro orden puede dar otro hechizo (ráfaga, latido)

	## El `Hechizo` cacheado para ESTA runa (lo construye si no está). No lo toques: `hechizo()` devuelve una copia.
	func _cacheado(rune: RuneData, permitir_cinematico: bool = false) -> Hechizo:
		var id_runa: int = rune.get_instance_id() if rune != null else 0
		if _h != null and _h_clave == _clave() and _h_runa == id_runa:
			return _h
		var h: Hechizo = Hechizo.construir(rune, contadores, calidad, permitir_cinematico, orden)
		if h == null:
			return null                                    # runa cinemática sin permiso (ver Hechizo.construir)
		h.ignorados.append_array(ignorados)
		_h = h
		_h_clave = _clave()
		_h_runa = id_runa
		return _h

	## El cacheado que haya (con o sin elemento) mientras sirvan los contadores y la calidad; si no hay ninguno, el sin elemento.
	func _actual() -> Hechizo:
		if _h != null and _h_clave == _clave():
			return _h
		return _cacheado(null)

	## HC2: el `Hechizo` que sale de esta receta con un elemento (los glifos dibujados, la calidad del trazo y lo que la receta no conoce, anotado en `ignorados`). Es una COPIA del cacheado:
	## quien lo recibe (el lanzador, los laboratorios) puede tocarlo sin ensuciar la receta. Pedirlo dos veces con la misma runa no construye dos veces.
	func hechizo(rune: RuneData, permitir_cinematico: bool = false) -> Hechizo:
		var h: Hechizo = _cacheado(rune, permitir_cinematico)
		return h.copiar() if h != null else null

	## 29/10 (DANO_Y_TINTA): glifos de la receta que el juego conoce (los aparcados e ignorados no cuentan). De aquí sale la potencia.
	func n_glifos() -> int:
		return _actual().n_glifos

	## H3: glifos que suman al daño (sin ᛁ ni ᛏ).
	func n_glifos_dano() -> int:
		return _actual().n_glifos_dano

	## MS-1065: el hechizo de la PÁGINA cuando no es el que sale solo de los contadores (el toque básico, que pone su tinta en `Hechizo.como_toque`). Lo apunta `receta_de_ficha`; null en las recetas montadas a mano.
	var pagina: Hechizo = null

	## Coste en tinta ANTES de la rebaja del pigmento: el de `Hechizo.coste_tinta` (`Dano.tinta`), o el de `pagina` si la hay: es el que se cobra al lanzar.
	func coste_tinta() -> float:
		return pagina.coste_tinta if pagina != null else _actual().coste_tinta

	## Tamaño relativo (la esfera base vale 1; ver Sigils.coste_v2). Ya NO es lo que cuesta en tinta: lo usan el laboratorio y las pruebas.
	func tamano_relativo() -> float:
		var g: Dictionary = geo()
		return Sigils.coste_v2(g, g["props"])

	## La geometría de esta receta: la del `Hechizo` (`Hechizo.geo()`: {x, y, z, props, x_glifos, z_glifos, nombre, viaja, y_tope, valida, aviso}). Devuelve una copia nueva cada vez.
	func geo() -> Dictionary:
		return _actual().geo()

	## Nombre DERIVADO de las medidas (x_mano · alto · abajo): lo único que se usa para elegir cast point y animación (LAB_CASTPOINT.md).
	## Ya no es una forma con nombre en la lógica: sale de qué eje domina y de si viaja.
	func forma() -> String:
		return String(geo()["nombre"])

	## PUENTE TEMPORAL: Vfx3D y el clip de lanzar de Pj3D (Pipeline) solo conocen las formas de siempre. Cada nombre derivado se traduce al
	## clip más parecido que ya existe hasta que el Pipeline adopte x_mano/alto/abajo (ver diario, entrada de R3):
	##   x_mano -> proyectil (mano al frente) · alto -> columna (manos arriba) · abajo -> corro (golpe al suelo).
	func forma_vfx() -> String:
		match forma():
			"alto":
				return "columna"
			"abajo":
				return "corro"
		return "proyectil"


## =====================================================================================================
##  Burbuja: la esfera de la barrera (Fase 12) que sigue a la jugadora y revienta al primer impacto
## =====================================================================================================

## 13/11 (T9): lo único que queda de la antigua clase `Campo` (muros, corros, ondas y columnas que se movían y golpeaban punto a punto): ese camino se retiró y la burbuja se quedó como MECANISMO
## sin receta que la lance (R3, 17/10: «barrera» ya es la propiedad `solidez` de un volumen, `SolidezV2`), a la espera de que Pablo decida qué glifo la devuelve. Se levanta con `Lanzador3D.levantar_burbuja`.
class Burbuja extends Node3D:
	var lanz: Lanzador3D = null
	var rune: RuneData = null
	var elemento: String = ""
	var vida: float = 1.0
	var sigue: Node3D = null         ## a quién sigue (la jugadora)
	var visual: Node3D = null        ## la cúpula de Vfx3D, que se mueve con el jugador (6.3)
	var visual_rel: Vector3 = Vector3.ZERO
	var punto: Vector3 = Vector3.ZERO    ## el centro cuando no hay nadie a quien seguir (y el último que tuvo)
	var reventada: bool = false      ## ya ha reventado (ya no para nada, y solo se va a liberar al final del fotograma)
	var reaccion: String = ""        ## qué reacción hubo al reventar («vapor», «charco», «absorbe» o «»): para las pruebas y el diario
	var _t: float = 0.0
	var _t_vigia: float = 0.0        ## s hasta volver a mirar el mundo (fuego y electricidad) alrededor de la burbuja

	## Se emite al reventar la burbuja: con qué elemento ("" = golpe/flecha normal), dónde y qué reacción hubo.
	signal revento(recibido: String, punto: Vector3, reaccion: String)

	## El centro de la esfera: el jugador + ALTO_BURBUJA (o el punto fijo si no hay jugador al que seguir).
	func centro() -> Vector3:
		if sigue != null and is_instance_valid(sigue):
			return sigue.position + Vector3(0.0, Lanzador3D.ALTO_BURBUJA, 0.0)
		return punto

	## ¿Está `p` dentro de la esfera? (solo una burbuja viva, que no haya reventado, contiene algo).
	func contiene(p: Vector3) -> bool:
		return not reventada and p.distance_to(centro()) <= Lanzador3D.RADIO_BURBUJA

	## El punto de la esfera que mira hacia `desde` (a la altura del centro): donde se dibuja y se calcula lo que impactó.
	func punto_hacia(desde: Vector3) -> Vector3:
		var c: Vector3 = centro()
		var d := Vector3(desde.x - c.x, 0.0, desde.z - c.z)
		if d.length() < 0.01:
			d = Vector3(0.0, 0.0, 1.0)
		return c + d.normalized() * Lanzador3D.RADIO_BURBUJA

	## REVIENTA al primer impacto. `recibido` es el elemento de lo que la tocó ("" = golpe o flecha normal) y `punto` dónde.
	##   · salpicadura de SU elemento por la fachada (`Mundo3D.avisar_impacto`: la maqueta decide qué pinta y suena);
	##   · la REACCIÓN entre los dos elementos (Lanzador3D.REACCIONES_BURBUJA) como una AccionElemental en el punto;
	##   · regla del 8/10 intacta: si hubo atacante, la burbuja le devuelve SU elemento (sin daño: el golpe ya lo ha parado ella).
	## Devuelve true si ha reventado ahora; false si ya había reventado (el segundo impacto no la encuentra).
	func reventar(recibido: String, impacto: Vector3, atacante: Combate3D = null) -> bool:
		if reventada:
			return false
		reventada = true
		SonidoPersistencia3D.retirar(self, true)
		if Mundo3D.actual != null:
			Mundo3D.actual.avisar_impacto(impacto, elemento, Lanzador3D.RADIO_BURBUJA)
		reaccion = Lanzador3D.reaccion_burbuja(elemento, recibido, impacto)
		if atacante != null:
			lanz.aplicar_elemento(atacante, elemento)
		Combate3D.flotante(lanz.mundo, centro() + Vector3(0.0, 1.5, 0.0), "¡Revienta!", Color(0.6, 0.9, 1.0))
		PlayLog.event("barrera_revienta", {"elemento": elemento, "recibido": recibido, "reaccion": reaccion,
			"punto": [snappedf(impacto.x, 0.1), snappedf(impacto.z, 0.1)]})
		revento.emit(recibido, impacto, reaccion)
		queue_free()
		return true

	## Lo que ya arde o lleva corriente DENTRO de la esfera (o pegado a ella) la revienta sin que nadie la golpee: fuego (los objetos
	## `flammable3d` encendidos y las barreras de fuego «B») y agua electrificada (`EmisorRayo3D.electrificada`, casillas que toca la esfera).
	## Se mira cada 0,1 s: son decenas de objetos, no hace falta en cada fotograma de física.
	func _vigilar_mundo() -> void:
		var c0: Vector3 = centro()
		var r: float = Lanzador3D.RADIO_BURBUJA
		for n in get_tree().get_nodes_in_group("emisor_rayo"):
			if not is_instance_valid(n):
				continue
			for ce in (n.get("electrificada") as Array):
				var centro_c: Vector3 = Terreno3D.centro_de(ce as Vector2i)
				var m: float = Terreno3D.casilla * 0.5
				# distancia del centro de la esfera al cuadrado de la casilla (en planta): la esfera la toca si es ≤ radio
				var dx: float = maxf(absf(c0.x - centro_c.x) - m, 0.0)
				var dz: float = maxf(absf(c0.z - centro_c.z) - m, 0.0)
				if dx * dx + dz * dz <= r * r:
					reventar("rayo", Vector3(clampf(c0.x, centro_c.x - m, centro_c.x + m), c0.y, clampf(c0.z, centro_c.z - m, centro_c.z + m)))
					return
		for n in get_tree().get_nodes_in_group("flammable3d"):
			if is_instance_valid(n) and bool(n.get("is_lit")):
				var pn: Vector3 = (n as Node3D).global_position
				if Vector2(pn.x - c0.x, pn.z - c0.z).length() <= r + 0.4:
					reventar("fuego", Vector3(pn.x, c0.y, pn.z))
					return
		for h in lanz.mundo.get_children():
			if h is Lanzador3D.BarreraFuego and not (h as Lanzador3D.BarreraFuego).apagada:
				var ph: Vector3 = (h as Node3D).global_position
				if Vector2(ph.x - c0.x, ph.z - c0.z).length() <= r + Terreno3D.casilla * 0.5:
					reventar("fuego", Vector3(ph.x, c0.y, ph.z))
					return

	## Un golpe o una flecha de un enemigo contra la burbuja (lo llama Jugador3D.recibir_dano): la burbuja revienta con él y el daño no
	## llega. Devuelve true si lo ha parado. `_cantidad`: ya no cuenta, la burbuja para UN impacto sea del tamaño que sea (antes había un escudo de 60 puntos).
	func absorber(_cantidad: float, desde: Vector3) -> bool:
		if reventada:
			return false
		return reventar("", punto_hacia(desde), lanz.atacante_en(desde))

	func _exit_tree() -> void:
		if visual != null and is_instance_valid(visual):
			visual.queue_free()               # la cúpula desaparece cuando se rompe o caduca la burbuja

	func _physics_process(delta: float) -> void:
		_t += delta
		if visual != null and is_instance_valid(visual) and sigue != null and is_instance_valid(sigue):
			visual.position = sigue.position + visual_rel
		if _t >= vida:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()                    # sin tocarla, la burbuja se desvanece: NO revienta (ni salpica ni reacciona)
			return
		if reventada:
			return
		punto = centro()
		_t_vigia -= delta
		if _t_vigia <= 0.0:
			_t_vigia = 0.1
			_vigilar_mundo()


## =====================================================================================================
##  Barrera de fuego (letra B del plano): se apaga con agua o frío, como en el 2D
## =====================================================================================================

## Franja del muro de fuego fijo. El aviso, el brote y la retirada comparten reloj con FuegoToy.
class MuroFuego:
	const AVISO := 0.34
	const BROTE := 0.36
	const FINAL := 0.8
	var centro: Vector3
	var normal: Vector3
	var largo: float
	var fondo: float
	var alto: float

	static func aplica(h: Hechizo) -> bool:
		return h.elemento == "fuego" and h.muro_geo and not h.viaja and h.solidez <= 0.0 and h.crece <= 0.0 and maxf(h.semieje_x, h.semieje_z) >= 2.0 * minf(h.semieje_x, h.semieje_z) - 0.0001

	func _init(h: Hechizo, pie: Vector3, direccion: Vector3) -> void:
		var cas := Terreno3D.casilla
		normal = Vector3(direccion.x, 0, direccion.z).normalized()
		if normal.is_zero_approx():
			normal = Vector3.RIGHT
		centro = pie + normal * maxf(GeometriaV2.adelanto(h.geo()), 0.0) * cas
		# 27/12/2026 (MS-1021): un muro en un punto va centrado en la casilla apuntada (la de sus casillas), no en el punto exacto ni adelantado
		var en_punto: bool = GeometriaV2.es_muro_en_punto(h.geo())
		if en_punto:
			centro = Terreno3D.centro_de(Terreno3D.celda_de(pie), pie.y)
		if h.semieje_z > h.semieje_x:
			normal = normal.cross(Vector3.UP)
		elif GeometriaV2.MURO_A_REJILLA and GeometriaV2.ancho_muro_casillas(h.semieje_x) % 2 == 0:
			# 20/12/2026: un muro de ancho PAR se planta entre sus dos casillas centrales (las de `_celdas_muro_rejilla`, hacia el lado más cercano), no centrado en quien lanza.
			var c0: Vector2i = Terreno3D.celda_de(pie)
			var fwd: Vector2i = Vector2i(int(signf(normal.x)), 0) if absf(normal.x) >= absf(normal.z) else Vector2i(0, int(signf(normal.z)))
			var lat: Vector2i = Vector2i(-fwd.y, fwd.x)
			var lado: int = GeometriaV2.lado_par_muro(Vector2(pie.x, pie.z) / cas, c0, lat)
			var cf: Vector2i = c0 + fwd * maxi(1, roundi(GeometriaV2.adelanto(h.geo())))
			if en_punto:
				cf = c0                                    # 27/12/2026 (MS-1021): antes lo adelantaba una casilla
			lado = GeometriaV2.lado_libre_muro(Vector2(pie.x, pie.z) / cas, c0, lat, cf, GeometriaV2.ancho_muro_casillas(h.semieje_x))      # 28/12: si ahí hay pared, hacia el lado libre
			centro = Terreno3D.centro_de(cf, pie.y) + Vector3(lat.x, 0.0, lat.y) * (0.5 * lado * cas)
			normal = Vector3(fwd.x, 0.0, fwd.y)
		largo = maxf(h.semieje_x, h.semieje_z) * cas
		fondo = minf(h.semieje_x, h.semieje_z) * cas + 0.04  # ondulación del borde de la llama
		alto = h.semieje_y * cas

	# Frente del shader fuego_lelu: la sección empieza a contar al levantar ~un tercio de su altura.
	func alcance(edad: float, restante: float) -> float:
		var abre := 1.35 * (edad - AVISO) / BROTE - 0.13
		var queda := 1.13 - 1.35 * (1.0 - restante / FINAL)
		return largo * clampf(minf(abre, queda), 0.0, 1.0)

	func toca(p: Vector3, radio: float, tramo: float, altura: float = 0.0) -> bool:
		if tramo <= 0.0 or p.y > centro.y + alto or p.y + altura < centro.y - 0.10:
			return false
		var q := p - centro
		var dx := maxf(absf(q.dot(normal.cross(Vector3.UP))) - tramo, 0.0)
		var dz := maxf(absf(q.dot(normal)) - fondo, 0.0)
		return dx * dx + dz * dz <= radio * radio

## Zona de una receta V2 con pulsos (plasma, gas, campo): vive `vida` s y cada `intervalo` llama al pulso de su estado (HechizoVivo.pulsar).
class ZonaV2 extends Node3D:
	var lanz: Lanzador3D = null
	var rune: RuneData = null
	var elemento: String = ""
	var dir: Vector3 = Vector3.FORWARD
	var origen: Vector3 = Vector3.ZERO
	var celdas: Dictionary = {}          ## Vector2i -> true
	var vida: float = 1.0
	var muro: MuroFuego
	var tramo := 0.0
	var _siguiente: Dictionary = {}
	var _marcas: Dictionary = {}

	func toca_muro(p: Vector3, radio: float = 0.0, altura: float = 0.0) -> bool:
		return muro.toca(p, radio, tramo, altura) if muro != null else celdas.has(Terreno3D.celda_de(p))

	func _actualizar_muro() -> void:
		tramo = muro.alcance(edad, vida)
		if tramo <= 0.0 or not is_instance_valid(lanz):
			return
		for c in _marcas.keys():
			var p := Terreno3D.centro_de(c, muro.centro.y)
			if toca_muro(p, Terreno3D.casilla * 0.5):
				lanz.marcar_celda(elemento, c)
				_marcas.erase(c)
		# La entrada de un cuerpo no debe esperar al siguiente pulso de daño.
		HechizoVivo.pulso_plasma(lanz, self, true)

	var metodo_pulso: String = ""
	var intervalo: float = 0.25          ## s entre pulsos (el `intervalo` del Hechizo)
	var dano_periodico: float = 0.0      ## puntos/s del pulso de plasma (el `dano_periodico` del Hechizo)
	var tocados: Dictionary = {}         ## instance_id -> true: a quién ya le llegó el golpe entero
	var llama: Dictionary = {}           ## 27/12 R1: la cuenta del tope de la llama (la de su lanzamiento, `HechizoVivo.Linaje.llama`)
	var _acum: float = 0.0
	var edad: float = 0.0                ## 6/11 (B7): s que lleva abierta (la gracia del fuego amigo cuenta desde aquí)
	var avisada_jugadora: bool = false   ## 6/11 (B7): ya salió el «¡Te quemas!» de esta zona (solo la primera vez)
	var sin_dano_propio: bool = false    ## 27/11 (experimental: muro por geometría): la zona de un muro `muro_geo` de la jugadora no la hiere a ella (sí a enemigos y objetos)
	var ajena: bool = false              ## 13/11: la dejó un lanzamiento ajeno (una trampa de pared, `Linaje.ajeno`): no es fuego amigo de la jugadora (B7)

	func pulso() -> void:
		if metodo_pulso != "" and lanz != null and is_instance_valid(lanz):
			HechizoVivo.pulsar(metodo_pulso, lanz, self)

	## Avanza `delta` s (público: las pruebas lo llaman a mano).
	func avanzar(delta: float) -> void:
		vida -= delta
		edad += delta
		if muro != null:
			_actualizar_muro()
		_acum += delta
		while _acum >= intervalo and vida > 0.0:
			_acum -= intervalo
			pulso()
		if vida <= 0.0:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()

	func _physics_process(delta: float) -> void:
		avanzar(delta)

## SOLIDEZ V2 (R3): lo que la propiedad `solidez` pone ENCIMA de cualquier estado. Un grupo de casillas que bloquea proyectiles (los del
## jugador por `Lanzador3D._barrera_en`, los ajenos por `solidez_para`) y aguanta `aguante` de daño antes de romperse. Dura `vida` s.
## `refleja`: el volumen tiene rebote y no se desplaza, así que DEVUELVE los proyectiles en vez de pararlos.
class SolidezV2 extends Node3D:
	var celdas: Dictionary = {}          ## Vector2i -> true
	var niveles: int = 1
	var vida: float = 1.0
	var aguante: float = 30.0
	var refleja: bool = false
	var normal_flecha: Vector3 = Vector3.ZERO  ## cara del muro de viento que desvía flechas físicas
	var elemento: String = ""
	var linaje: Object = null            ## el lanzamiento (HechizoVivo.Linaje) que la levantó: sus propios proyectiles no chocan con ella (null = de nadie: la ven todos)

	## ¿Está este punto dentro de alguna casilla del volumen?
	func contiene(p: Vector3) -> bool:
		return celdas.has(Lanzador3D.celda_de(p))

	## ¿Para un proyectil que vuela a `n` niveles sobre el suelo? Nunca en la casilla `propia` (la de quien lanza: no se bloquea a sí mismo).
	func bloquea_a(p: Vector3, n: int, propia: Vector2i) -> bool:
		var c: Vector2i = Lanzador3D.celda_de(p)
		return c != propia and celdas.has(c) and n < niveles and not retraida()

	## C2: latido de «barrera + pulso» (`Hechizo.late`). La barrera bloquea la primera mitad de cada `periodo_late` y se retrae la segunda (empieza bloqueando: nace entera).
	var late: bool = false
	var periodo_late: float = 0.6
	var edad: float = 0.0

	func retraida() -> bool:
		return late and periodo_late > 0.0 and fmod(edad, periodo_late * 2.0) >= periodo_late

	## Recibe un golpe de `dano`. Devuelve true si lo ha aguantado; al agotarse el aguante, el volumen se deshace.
	func golpe(dano: float) -> bool:
		aguante -= dano
		if aguante <= 0.0:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()
		return true

	## Avanza `delta` s (público: las pruebas lo llaman a mano).
	func avanzar(delta: float) -> void:
		vida -= delta
		edad += delta
		if vida <= 0.0:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()

	func _physics_process(delta: float) -> void:
		avanzar(delta)

class BarreraFuego extends Area3D:
	var mundo: Node3D = null
	var celda: Vector2i = Vector2i.ZERO
	var llama: Node3D = null
	var luz: Node3D = null
	var apagada: bool = false

	func nivel_altura() -> int:
		return 1

	func _ready() -> void:
		add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)       # 13/11: el agua de una barrera/volumen que la cubre la apaga (no es Reactivo3D: el contacto no la veía)

	func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if apagada or rune_data == null:
			return
		var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
		if not (Materia.moja(m) or Materia.enfria(m)):
			return
		apagar_ahora()
		# El agua salpica: también apaga las casillas de fuego pegadas (así el hueco cabe, y no hay que acertar fila a fila).
		for h in mundo.get_children():
			if h is BarreraFuego and not (h as BarreraFuego).apagada:
				var d: Vector2i = (h as BarreraFuego).celda - celda
				if absi(d.x) + absi(d.y) == 1:
					(h as BarreraFuego).apagar_ahora()

	func apagar_ahora() -> void:
		if apagada:
			return
		apagada = true
		var fx: Variant = mundo.get("_fx")
		if fx != null:
			if llama != null:
				fx.apagar(llama)
			fx.vapor(Lanzador3D.centro_de(celda, Terreno3D.alto_suelo + 0.3))
		if luz != null and is_instance_valid(luz):
			luz.queue_free()
		Lanzador3D.liberar_celda(celda)
		collision_layer = 0
		PlayLog.event("barrera_fuego_apagada", {"celda": [celda.x, celda.y]})
		Combate3D.flotante(mundo, Lanzador3D.centro_de(celda, Terreno3D.alto_suelo + 1.2), "¡Apagada!", Color(0.5, 0.8, 1.0))
