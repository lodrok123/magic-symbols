extends RefCounted
## CATÁLOGO DE PUZLES del generador de mapas (17/11/2026). Cada puzle es un `.txt` de `herramientas/generador_mapas/catalogo/`, escrito
## con el mismo idioma que los mapas del juego, pero con las casillas contadas desde la esquina de la plantilla (0,0 arriba a la izquierda):
##
##   ; catalogo <id>                 nombre corto (el del archivo)
##   ; titulo <texto>                lo que se lee en la herramienta
##   ; tipo premio | paso | salida | combate   premio: al resolverlo aparece algo dentro de la sala · paso: el puzle ES la barrera (se cruza al
##                                   resolverlo; su agua cuenta como cruzable) · salida: al resolverlo emite una señal que se puede
##                                   enlazar a una puerta o un puente del mapa (pincel «enlazar»)
##                                   · combate (30/11): SALA DE COMBATE, una plantilla más del catálogo (se pide en la pestaña «Puzles», en las tablas de los generadores de niveles y con el
##                                   parámetro `puzles_combate`; el reparto automático `puzles` NO las reparte). Se comporta como `premio` (su cofre aparece, o se abre, al limpiar la sala) y
##                                   el generador las cuenta aparte (`stats.tipos_sala`: puzle · combate · campamento · jefe). Sin `; tipo` vale «premio»: todo lo que no es combate es «puzle».
##                                   LO QUE PUEDE LLEVAR UNA SALA DE COMBATE (todo con las piezas que el juego ya tiene, nada nuevo en el formato):
##                                     · enemigos goblin por LETRA en el plano: `W` guerrero, `A` arquero (suelo con esa letra; el generador los cuenta como enemigos);
##                                     · enemigos por PIEZA: `; pieza <id> limo|chaman|gatopedro|mouro|golem|asesino x y [elemento=…]` (se cuentan igual y se dibujan con su icono; el `asesino` (1/12) es un Combate3D que el vigía cuenta, pero va casi invisible: lo revela el fuego o la luz);
##                                       · el JABALÍ: `; pieza <id> verraco x y mira=s barda=piedra|madera`. OJO: no es un Combate3D, así que un VIGÍA NO lo cuenta: su sala no lleva vigía y la flag de limpieza
##                                         la pone una regla `; puzle <r> cuando=<id>.derrotado hace=flag.poner($NIVEL.$ID.limpio)` (ver `jabali_barda_piedra`);
##                                     · un VIGÍA: `; pieza vg vigia x y de=x0,y0..x1,y1 flag=$NIVEL.$ID.limpio [puesto=si]` (cuenta a los enemigos que NACEN dentro de `de` y pone la flag cuando han
##                                       caído todos; `puesto=si`: sus arqueros no persiguen). La sala con vigía no deja sacar de ella a sus enemigos al moverlos a mano;
##                                     · un CERROJO (opcional): `; pieza cj cerrojo x y celdas=x,y sala=x0,y0..x1,y1 hasta=$NIVEL.$ID.limpio` + `; puzle abre cuando=vg.todos_derrotados hace=cj.abrir`
##                                       (se cierra al pisar `sala`, se abre al limpiar); la puerta tiene que ser un pasillo de dos casillas entre paredes (la prueba del generador no admite paredes «de punta»);
##                                     · el PREMIO: un cofre `aparece_si=flag.$NIVEL.$ID.limpio` (aparece al limpiar) o `abre_si=flag.$NIVEL.$ID.limpio` (a la vista, sellado hasta limpiar);
##                                     · `; resuelto vg.todos_derrotados` (para enlazar otro cofre con el pincel «enlazar»), `; necesita` (lo mínimo para ganar) y `; bioma` si el enemigo es de un bioma.
##                                   Para el comprobador (`comprobar_puzles_agua.gd`): los pasos `vida`, `derrota todos` y `no_abre` (ver ese archivo).
##   ; pide <elementos>              qué necesita la jugadora (solo informativo)
##   ; necesita <runas>              (24/11) lo que tiene que tener la jugadora para RESOLVERLO, en runas del libro: sellos (fuego, agua, tierra…)
##                                   y glifos (flecha, linea, barrera, raido…) unidos con «+»; varias maneras, separadas con «|».
##                                   Ej.: `fuego+flecha | agua+flecha`. Sin esta línea (o `necesita -`), no pide ninguna runa (se resuelve empujando).
##                                   El generador solo reparte solo las que se pueden resolver con las runas elegidas (kit o casillas).
##   ; validacion <estado>           (24/11) cómo va su PLAYTEST: pendiente (sin jugar) · ajustes (jugado, hay que cambiar algo) · aceptado (Pablo lo da
##                                   por bueno: vale para mapas oficiales) · rechazado. Sin la línea, pendiente. Con «Solo puzles aceptados» (pestaña
##                                   Mapa) el generador solo reparte los aceptados. Lo decide Pablo (hoja maestra, pestaña Puzzles, filas `cat_<id>`).
##   ; nota_playtest <texto>         (24/11) lo que dijo Pablo al jugarlo (qué ajustar). Puede haber varias líneas.
##   ; activa <pieza>.<señal>        solo `salida`: la señal que cuenta como «resuelto»
##   ; resuelto <pieza>.<señal>      (24/11) la señal que cuenta como «resuelto» para enlazar un COFRE al puzle (pincel «enlazar»: el
##                                   cofre aparece al resolverlo). Sin ella vale la de `activa`; sin ninguna, el puzle no se puede enlazar
##   ; barrera si                    solo `salida`: el generador puede elegirla él solo como activador de una barrera (puerta o puente).
##                                   Sin esto la plantilla solo se pone a mano o con «Puzles del catálogo».
##   ; cofre_salida x y              (24/11) solo `salida` con paredes propias: casilla de SUELO de la plantilla (coordenadas locales) donde va el
##                                   cofre común que lo premia en los niveles de playtest, a la vista al resolverlo. Sin ella, junto a la pieza que
##                                   da la señal o, si no cabe, fuera de las paredes (el suelo de dentro es del puzle)
##   ; estira x                      la plantilla es una franja: cada fila se repite hasta el ancho de la sala. Una letra por fila: se repite entera.
##                                   23/11: con varias letras («ccc»), las n-1 primeras son la CABEZA fija (pegada a la izquierda) y la ÚLTIMA se repite hasta
##                                   el ancho de la sala (se ignoran los espacios del final). Una sala más estrecha que la fila más larga no sirve.
##   ; ancho_min <n>                 solo con `estira x`: ancho mínimo de la sala (para que los comodines `$XC` y `$X1` no choquen con la cabeza)
##   ; prueba anchos 5 8 12          (26/11) solo para el COMPROBADOR AUTOMÁTICO (`herramientas/comprobar_puzles_agua.gd`, que documenta el formato entero): los anchos de sala a los que probar
##                                   la plantilla (solo con `estira x`; el generador los fuerza con el parámetro `ancho_puzle`).
##   ; prueba mapa ancho=70 alto=60 sala_min=4  parámetros del mapa generado donde se prueba (para plantillas grandes que no caben en el mapa por defecto).
##   ; prueba solucion A: golpe fuego cuerda | espera puente tendido | max 6
##                                   una prueba jugada con hechizos reales: golpes, esperas hasta una condición, tope de tiempo. También `prueba nada: …` con `nunca … | durante <s>`.
##                                   26/11: más pasos (todos documentados en `comprobar_puzles_agua.gd`): `cruza x:y a x:y sin_dano|con_dano` (anda de verdad y mide la vida), `empuja <pieza> n|e|s|o [veces]`
##                                   y `abre <cofre> [desde x:y]` (E de verdad). Toda plantilla nueva lleva una solución que RESUELVE y una prueba `nada` que no resuelve sin hacer nada.
##   ; cueva pieza …               una línea que solo se escribe si el estilo del mapa es «cueva» (el brasero con el modelo de la Cueva)
##   ; bioma ruinas [cueva …]      (27/11) los ESTILOS del mapa (`estilo` del generador: cueva | bosque | pantano | ruinas) donde el REPARTO AUTOMÁTICO puede poner la plantilla. Sin la línea, vale en todos
##                                   (las 41 de antes). Solo filtra el reparto automático (`puzles` > 0): a mano (pestaña «Puzles» o `; puzles` del mapa) se puede poner en cualquier estilo.
##   ; mixta si | no | auto        (7/12, salas mixtas: ESCALA_MAPAS_Y_ARENAS §6.3) si la plantilla de puzle puede llevar una GUARDIA ligera (parámetro `guardia_puzles` del mapa: 1-2 enemigos
##                                   cuerpo a cuerpo del bioma, a 2 casillas o más de toda pieza, marca y puerta; el puzle nunca se abre matándolos). `no`: nunca. `si`: siempre que haya sitio, aunque
##                                   lleve piezas de las que se excluyen solas. Sin la línea (`auto`): sí, salvo que lleve un barril, una trampa (`trampa_dragon`, `trampa_flechas`), una vagoneta,
##                                   una cuerda, una tinaja frágil, un mecanismo (prensa, mazo) o algo con tiempo (`dura=`, `fuga`, un id con «reloj»), o que la sala deje menos de 12 casillas libres.
##                                   Los PULSADORES no excluyen: ningún enemigo pisa una placa (`Pulsador3D` solo cuenta a la jugadora y a lo del grupo `peso`, que no son enemigos). Las plantillas
##                                   `; tipo combate` ya son mixtas y no llevan guardia.
##   ; solo_mano si                (27/11) el reparto automático NUNCA la elige (las salas «muestrario» de piezas, que solo tienen sentido en los niveles de revisión de assets)
##   <filas del plano>               # pared · . suelo · ~ agua · c cauce del juego (suelo ocupado, SIN icono «?» por casilla; la vista lo pinta azul) ·
##                                   espacio = no tocar · cualquier otra letra = suelo con esa letra del juego (y un icono «?» en la vista)
##   ; pieza … / ; puzle …           como en un mapa. Los ids son locales (al colocar se les pone delante `cat<n>_`). Las casillas de la plantilla (x y de la pieza y las listas de
##                                   `celdas`, `de`, `sala`, `en`, `camino`, `canal`, `bloque`, `ruta` y `enlaces`) se trasladan a donde cae la plantilla.
##                                   26/11: una `trampa_dragon` o `trampa_flechas` (no `exenta=si`) va sobre una `#` de la plantilla (la cabeza metida en el muro); cualquier otra pieza, sobre suelo.
##                                   Cuidado con los ids: el generador cambia por `cat<n>_<id>` todo valor que sea EXACTAMENTE el id de otra pieza de la plantilla, así que un id no puede llamarse como el valor de una
##                                   clave (`agua`, `fuego`, `s`, `e`, `n`, `o`, `si`, `no`…).
##
## Comodines en las líneas: `$NIVEL` (el nivel en minúsculas), `$ID` (`cat<n>`, para flags: `$NIVEL.$ID.hecho`), `$X1` y `$Y1`
## (última columna y fila de la plantilla ya estirada), `$XC` (la columna central de la plantilla ya estirada, `(ancho-1)/2` entero; 23/11) y `$MODELO` (`modelo=cueva` si el estilo del mapa es «cueva»; si no, nada). Añadir un puzle = añadir un archivo; no hay que tocar código.
##
## 3/12 · FASE 2 DEL GENERADOR (docs/ANALISIS_GENERADOR_2026-12-02.md, «el recorrido lo dibuja Pablo»). Directivas nuevas, todas opcionales:
##   ; tipo lugar                    LUGAR ÚNICO del guion (la cárcel, el portón…): NO se reparte solo nunca (ni cuenta para el barajado del reparto automático), no se repite
##                                   en un nivel y se estampa antes que ningún otro puzle. Se pone con un nodo `lugar` de la receta o a mano en una sala (`; puzles`).
##   ; entrada s [o e n]             lados por los que se ENTRA a la plantilla (desde la sala anterior del recorrido). Sin la línea, «s» (la fila de abajo es la antesala).
##   ; bocas s e                     (lugar; y 3/12, puzle A RAS) lados por los que pueden SALIR puertas hacia las salas siguientes (sin la línea, los cuatro). En un
##                                   PUZLE, con el algoritmo «recorrido», además deja la sala del tamaño justo de su plano (sin margen) y no se refleja: las salas de
##                                   puzle de 3 × 3 de las ruinas, con la salida al otro lado de la trampa (ver `_rec_info_nodo`). La puerta se abre junto a
##                                   una casilla de suelo del borde del lugar; elige los lados para no saltarse una reja (una celda no puede tener puerta al pasillo de atrás).
##   ; desde_mapa <Nombre>           (solo lugar) el plano y las líneas salen de `mundo/datos_nivel/mapas/<Nombre>.txt` CADA VEZ QUE SE GENERA (el lugar se sigue editando y
##                                   probando en su propio nivel). Se recorta al rectángulo de todo lo que no es pared (`#`) ni vacío; la `S` de ese mapa es la casilla de
##                                   entrada del lugar (queda como suelo). Se trasladan sus líneas `; pieza`, `; puzle`, `; zona`, `; camara`, `; techo` (recortado al lugar),
##                                   `; boquete`, `; ss`, `; atrezo`, `; muestrario_ss`, `; giro`, `; nombre`, `; marcador` y `; decorado`; los ids de pieza y de regla se
##                                   prefijan como los de cualquier plantilla y las flags `<nivel de origen>.…` pasan a `<nivel>.<prefijo>.…`. `; azar_suelo` (va por filas
##                                   enteras del mapa) y los comentarios no se trasladan.
##   ; recorte x1 y1 x2 y2           (solo con desde_mapa) el rectángulo (casillas del mapa de origen, ambas esquinas incluidas) en vez del automático.
##   ; pide_escena clave=valor …     opciones GLOBALES de la escena que el exportador pone si el mapa lleva el lugar (p. ej. `ruinas_completas=true`), salvo que ya estén.
##   ; llegada x y                   (12/12, solo lugar) LUGAR DE ENTRADA O DE SALIDA DEL NIVEL. Un lugar se puede poner a mano en el claro de inicio o en el de una
##   ; salida_en x y [clave=valor…]  salida (la boca de los túneles, el portón): la sala conserva su papel y el generador pone ahí la llegada (`inicio` o `entrada_<n>`)
##                                   y la salida (`a_salida_<n>`, con las claves de más: `marca=no`…) en vez de elegir él las casillas. Casillas del mapa de origen
##                                   (con `desde_mapa`) o del plano. Sin `; llegada`, se llega por la `S` del lugar. En otra sala cualquiera no hacen nada.
##
## 3/12 · FASE 3 DEL GENERADOR («plantillas que rinden más»). Directivas nuevas, todas opcionales (las plantillas de antes no las llevan y salen igual):
##   ; espejo si | no | auto         si se puede estampar REFLEJADA de este a oeste (solo con `v` >= 2; nunca un lugar). Sin la línea, `auto`: solo si TODAS sus letras,
##                                   piezas y claves están en la tabla de reflejo (`ESPEJO_PIEZAS`, abajo) como seguras. `si` la refleja aunque algo sea «no se sabe»
##                                   (lo que no se sabe reflejar se deja tal cual; lo decide Pablo). `no`, nunca. Ver `espejo_motivos`.
##   ; dificultad 1..5               para los filtros de dificultad del reparto (parámetro `dificultad` y filtro de nodo de la receta). Sin ella: sin dificultad
##                                   (pasa cualquier filtro, salvo que se pida `solo_con_dificultad`).
##   ; peso <decimal>                cuánto la prefiere el reparto estable de v2 (1 sin la línea): peso 2 sale el doble de veces a la larga (ver
##                                   `_plantillas_por_puntuacion` en el generador). 0 o negativo no vale.
##   ; paso <n> <título> | <texto>  (10/12, opcional, hasta tres) un paso de la LÁMINA del puzle (`lamina_puzle.gd`: plano + tres pasos + captura del juego). El generador la ignora.
##
## 11/12/2026 · «EL GLIFO VIAJA POR LA RECETA» (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md, pasos 1 y 2). Dos directivas nuevas, opcionales (las plantillas de antes no
## las llevan y salen igual; una línea `;` con otra palabra sigue siendo un comentario):
##   ; da <glifo>[+<glifo>]          lo que la jugadora CONSIGUE en esta sala (p. ej. el tintero de `lugar_sala_haz`: `; da haz`). Un nodo de la receta que lleva esta plantilla
##                                   hereda el `da`; las salas que solo se alcanzan pasando por él ya cuentan con ese glifo (`analizar_receta`: `runas_en`).
##   ; papel <ensena|practica|combina|examen|respiro> [<glifo>]
##                                   el papel de la sala en el ritmo del nivel (regla de Zelda: se consigue el glifo, se enseña sin presión, se practica, se combina y se examina):
##                                     ensena   el glifo SOLO, sin peligro ni enemigos; una vez que se tiene, la solución es obvia.
##                                     practica el mismo glifo en una situación nueva.
##                                     combina  el glifo con otro elemento o runa.
##                                     examen   el glifo bajo presión (combate, tiempo) o su uso más difícil.
##                                     respiro  sin presión de puzle (tesoro, vista, descanso); no lleva glifo.
##                                   El glifo, si no se dice, es la primera runa que no es un elemento de la primera manera de `; necesita` (`glifo_de_papel`).
##                                   Un nodo de receta de filtro con `papel` solo coge plantillas con ese papel (y ese glifo).
## Y `; entrada` (fase 2) ahora también cuenta fuera de «recorrido» (con v2): la plantilla que la declara solo se reparte sola en una sala con una puerta por
## alguno de esos lados (reflejada: e↔o). `analizar_texto` comprueba un texto sin guardarlo; `guardar` lo valida, hace copia y recarga.

const CARPETA: String = "res://herramientas/generador_mapas/catalogo/"
const DIR_MAPAS: String = "res://mundo/datos_nivel/mapas/"
const TIPOS: Array[String] = ["premio", "paso", "salida", "combate", "lugar"]
## 11/12: los papeles de una sala en el ritmo del nivel (`; papel`, ver arriba).
const PAPELES: Array[String] = ["ensena", "practica", "combina", "examen", "respiro"]
## 11/12: «glifos» que no son runas del libro pero que una sala puede dar y un papel puede nombrar: la GUARDIA del Brazal (clic derecho o C). Ninguna plantilla la pone en `; necesita`: un
## papel de glifo `guardia` se filtra SOLO por papel y glifo (las runas que de verdad pide la plantilla, p. ej. fuego+flecha, se miran aparte como siempre).
const GLIFOS_EXTRA: Array[String] = ["guardia"]


## 11/12: ¿es `g` algo que se puede dar o nombrar en `; da` y `; papel`? (una runa del libro o un glifo extra).
static func es_runa(g: String) -> bool:
	return GestureLibrary.ELEMENTS.has(g) or GestureLibrary.SIGILS.has(g) or GLIFOS_EXTRA.has(g)
## 3/12: las líneas `;` de un mapa que se trasladan con un lugar `desde_mapa` (ver `resolver_lugar`).
const LINEAS_LUGAR: Array[String] = ["pieza", "puzle", "zona", "camara", "techo", "boquete", "ss", "atrezo", "muestrario_ss", "giro", "nombre", "marcador", "decorado", "muros_ruina", "rampa", "desnivel"]
## Las que se reconocen pero NO se pueden trasladar (se cuentan en `no_trasladadas`).
const LINEAS_LUGAR_NO: Array[String] = ["azar_suelo", "generador", "plano", "retoques", "enlaces", "puzles", "movidos", "anadidos", "apariciones"]
const VALIDACIONES: Array[String] = ["pendiente", "ajustes", "aceptado", "rechazado"]
## Cómo se ve cada estado en la herramienta.
const MARCA_VALIDACION: Dictionary = {"pendiente": "○", "ajustes": "✎", "aceptado": "✔", "rechazado": "✖"}


static func aceptado(e: Dictionary) -> bool:
	return String(e.get("validacion", "pendiente")) == "aceptado"


## 27/11: ¿puede el reparto AUTOMÁTICO poner la plantilla en un mapa de este estilo? Sin `; bioma` vale en todos; `; solo_mano si` no se reparte nunca solo.
static func vale_en_estilo(e: Dictionary, estilo: String) -> bool:
	if bool(e.get("solo_mano", false)):
		return false
	var b: Array = e.get("bioma", [])
	return b.is_empty() or b.has(estilo)

## 30/11: ¿es una SALA DE COMBATE (`; tipo combate`)? Todo lo demás (premio, paso, salida) es «puzle».
static func es_combate(e: Dictionary) -> bool:
	return String(e.get("tipo", "premio")) == "combate"


## 3/12: ¿es un LUGAR ÚNICO (`; tipo lugar`)? No se reparte solo nunca.
static func es_lugar(e: Dictionary) -> bool:
	return String(e.get("tipo", "premio")) == "lugar"


## 3/12: los lados por los que se entra a la plantilla (`; entrada`), en letras n|e|s|o. Sin la línea, ["s"].
static func entradas(e: Dictionary) -> Array:
	var l: Array = e.get("entrada", [])
	return ["s"] if l.is_empty() else l.duplicate()


## 3/12 · El lugar `e` listo para estamparse: con `; desde_mapa`, lee AHORA el mapa de origen (así lleva siempre su versión actual) y devuelve una copia de `e` con
##   filas / ancho / alto     el plano recortado (sin el anillo de pared de alrededor, que en el mapa generado son las paredes de su sala), la `S` ya como suelo;
##   lineas                   las líneas trasladables, EN COORDENADAS DEL MAPA DE ORIGEN (quien estampa suma `sitio - origen`);
##   origen                   la casilla del mapa de origen que cae en la esquina (0, 0) del plano recortado;
##   marco                    el rectángulo recortado más su anillo de pared, en coordenadas del mapa de origen (todo lo trasladado tiene que caer dentro);
##   entrada_c                la casilla de la `S` en coordenadas del plano recortado ((-1, -1) si no hay);
##   fuente                   el nombre del mapa de origen en minúsculas (para cambiar sus flags); no_trasladadas: las líneas que se dejan fuera; error: "" si todo bien.
## Sin `desde_mapa` (plano escrito en la plantilla): las mismas claves, con origen (0, 0) y la `S` del plano, si la hay, como entrada.
static func resolver_lugar(e: Dictionary) -> Dictionary:
	var r: Dictionary = e.duplicate(true)
	r["error"] = ""
	r["no_trasladadas"] = []
	r["fuente"] = ""
	var nombre: String = String(e.get("desde_mapa", ""))
	var filas: Array = []
	var lineas: Array = []
	if nombre == "":
		filas = (e["filas"] as Array).duplicate()
		lineas = (e["lineas"] as Array).duplicate()
		r["origen"] = Vector2i.ZERO
	else:
		var ruta: String = DIR_MAPAS + nombre + ".txt"
		if not FileAccess.file_exists(ruta):
			r["error"] = "el mapa de origen %s no existe." % ruta
			return r
		r["fuente"] = nombre.to_lower()
		var todas: Array = []
		var plano: Array = []
		for linea in FileAccess.get_file_as_string(ruta).split("\n"):
			var l: String = String(linea).replace("\r", "")
			if l.strip_edges() == "":
				continue
			if l.begins_with(";"):
				todas.append(l)
			else:
				plano.append(l)
		var caja: Rect2i = Rect2i()
		var rec: Array = e.get("recorte", [])
		if rec.size() == 4:
			caja = Rect2i(mini(int(rec[0]), int(rec[2])), mini(int(rec[1]), int(rec[3])), absi(int(rec[2]) - int(rec[0])) + 1, absi(int(rec[3]) - int(rec[1])) + 1)
		else:
			var hay: bool = false
			for y in range(plano.size()):
				for x in range(String(plano[y]).length()):
					var ch: String = String(plano[y])[x]
					if ch != "#" and ch != " ":
						caja = caja.expand(Vector2i(x, y)) if hay else Rect2i(x, y, 0, 0)
						hay = true
			if not hay:
				r["error"] = "el mapa de origen %s no tiene suelo." % ruta
				return r
			caja.size += Vector2i.ONE
		for y in range(caja.position.y, caja.end.y):
			var f: String = String(plano[y]) if y >= 0 and y < plano.size() else ""
			var fila: String = ""
			for x in range(caja.position.x, caja.end.x):
				fila += f[x] if x >= 0 and x < f.length() else "#"
			filas.append(fila)
		r["origen"] = caja.position
		var marco: Rect2i = caja.grow(1)
		for l in todas:
			var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
			if t.is_empty():
				continue
			if LINEAS_LUGAR.has(t[0]):
				if rec.size() == 4:
					# 12/12: con `; recorte` (un trozo de un mapa mayor: la cabaña del guardabosques), las piezas de fuera del trozo no se trasladan y la zona se
					# encoge al trozo. Sin `; recorte` todo sigue igual (el recorte automático ya abarca todo el suelo del mapa).
					if t[0] == "pieza" and t.size() >= 5 and t[3].is_valid_int() and t[4].is_valid_int() and not caja.has_point(Vector2i(t[3].to_int(), t[4].to_int())):
						(r["no_trasladadas"] as Array).append(String(l))
						continue
					if t[0] == "zona" and t.size() >= 2 and t[1].contains(".."):
						var esq: PackedStringArray = t[1].split("..")
						var a: PackedStringArray = esq[0].split(",")
						var b: PackedStringArray = esq[1].split(",")
						if a.size() == 2 and b.size() == 2:
							t[1] = "%d,%d..%d,%d" % [clampi(a[0].to_int(), caja.position.x, caja.end.x - 1), clampi(a[1].to_int(), caja.position.y, caja.end.y - 1),
								clampi(b[0].to_int(), caja.position.x, caja.end.x - 1), clampi(b[1].to_int(), caja.position.y, caja.end.y - 1)]
				lineas.append("; " + " ".join(t))
			elif LINEAS_LUGAR_NO.has(t[0]):
				(r["no_trasladadas"] as Array).append(String(l))
		r["marco_origen"] = marco
	# La S: entrada del lugar, y suelo (el mapa generado tiene su propia S).
	r["entrada_c"] = Vector2i(-1, -1)
	var ancho: int = 0
	for y in range(filas.size()):
		var f2: String = String(filas[y])
		var i_s: int = f2.find("S")
		if i_s >= 0:
			r["entrada_c"] = Vector2i(i_s, y)
			filas[y] = f2.replace("S", ".")
		ancho = maxi(ancho, String(filas[y]).length())
	for y in range(filas.size()):
		filas[y] = String(filas[y]) + " ".repeat(ancho - String(filas[y]).length())
	r["filas"] = filas
	r["lineas"] = lineas
	r["lineas_cueva"] = []
	r["ancho"] = ancho
	r["alto"] = filas.size()
	r["marco"] = r.get("marco_origen", Rect2i(-1, -1, ancho + 2, filas.size() + 2))
	if ancho == 0 or filas.is_empty():
		r["error"] = "el lugar no tiene plano."
		return r
	# 12/12: `; llegada` y `; salida_en`, de casillas del mapa de origen a casillas del plano recortado. Tienen que caer en suelo del lugar.
	for clave in [["llegada", "llegada_c"], ["salida_en", "salida_c"]]:
		r[clave[1]] = Vector2i(-1, -1)
		var xy: Array = e.get(clave[0], [])
		if xy.size() != 2:
			continue
		var c: Vector2i = Vector2i(int(xy[0]), int(xy[1])) - (r["origen"] as Vector2i)
		if c.x < 0 or c.y < 0 or c.y >= filas.size() or c.x >= ancho or "# ~".contains(String(filas[c.y])[c.x]):
			r["error"] = "`; %s %d %d` no cae en suelo del lugar." % [clave[0], int(xy[0]), int(xy[1])]
			return r
		r[clave[1]] = c
	return r


## 30/11: cuántas salas de cada tipo hay en `puestos` (sala → id del catálogo, el `puzles` del mapa generado): {puzle, combate, campamento, jefe}. El campamento y las salas del
## jefe no son del catálogo: se les pasa su id (`campamento_id`) y los ids de jefe (`jefes`).
static func contar_tipos(puestos: Dictionary, campamento_id: String = "campamento", jefes: Array = []) -> Dictionary:
	var res: Dictionary = {"puzle": 0, "combate": 0, "campamento": 0, "jefe": 0}
	var cat: Dictionary = todos()
	for sid in puestos:
		var id: String = String(puestos[sid])
		if id == campamento_id:
			res["campamento"] = int(res["campamento"]) + 1
		elif jefes.has(id):
			res["jefe"] = int(res["jefe"]) + 1
		elif cat.has(id) and es_combate(cat[id]):
			res["combate"] = int(res["combate"]) + 1
		else:
			res["puzle"] = int(res["puzle"]) + 1
	return res


static var _cache: Dictionary = {}
## 3/12: la carpeta de donde se lee y donde `guardar` escribe, y la de las copias. Son variables (no constantes) solo para que la prueba pueda trabajar en
## una carpeta temporal sin tocar el catálogo de verdad; nadie más las cambia.
static var carpeta: String = CARPETA
static var dir_copias: String = "res://output/copias_plantillas/"


static func todos() -> Dictionary:
	if _cache.is_empty():
		_cache = _leer()
		_facetas_cache = {}
	return _cache


static func recargar() -> void:
	_cache = _leer()
	_facetas_cache = {}                         # 3/12: las facetas se deducen otra vez del catálogo recién leído


static func _leer() -> Dictionary:
	var res: Dictionary = {}
	var archivos: PackedStringArray = DirAccess.get_files_at(carpeta)
	archivos.sort()
	for f in archivos:
		if not f.ends_with(".txt"):
			continue
		var e: Dictionary = leer_texto(FileAccess.get_file_as_string(carpeta + f), f.get_basename())
		e["archivo"] = carpeta + f                   # 3/12: de dónde sale (`texto_de`, `guardar`): el id de `; catalogo` puede no ser el nombre del archivo
		res[String(e["id"])] = e
	return res


static func leer_texto(texto: String, id_defecto: String = "") -> Dictionary:
	var e: Dictionary = {"id": id_defecto, "titulo": id_defecto, "tipo": "premio", "pide": "", "activa": "", "resuelto": "", "estira": "", "ancho_min": 0, "barrera": false, "filas": [], "lineas": [], "lineas_cueva": [], "ancho": 0, "alto": 0,
		"necesita": [], "validacion": "pendiente", "notas": [], "cofre_salida": Vector2i(-1, -1), "anchos": [], "pruebas": [], "mapa": {}, "bioma": [], "solo_mano": false, "mixta": "auto",
		"entrada": [], "bocas": [], "desde_mapa": "", "recorte": [], "pide_escena": {},       # 3/12: las de la fase 2 (ver arriba)
		"llegada": [], "salida_en": [], "salida_extra": "",                                  # 12/12: lugar de entrada o de salida del nivel (ver arriba)
		"espejo": "auto", "dificultad": 0, "peso": 1.0,                                       # 3/12: las de la fase 3 (0 = sin dificultad)
		"pasos": [],                                                                          # 10/12: `; paso <n> <título> | <texto>` de la lámina (ver `lamina_puzle.gd`)
		"da": [], "papel": "", "papel_glifo": ""}                                             # 11/12: `; da` y `; papel` (glifo que viaja por la receta y papel de la sala)
	for linea in texto.split("\n"):
		var l: String = String(linea).replace("\r", "")
		if l.strip_edges() == "":
			continue
		if l.begins_with(";"):
			var t: String = l.substr(1).strip_edges()
			var p: PackedStringArray = t.split(" ", false)
			if p.is_empty():
				continue
			var resto: String = t.substr(p[0].length()).strip_edges()
			match p[0]:
				"catalogo":
					e["id"] = resto
				"titulo":
					e["titulo"] = resto
				"tipo":
					e["tipo"] = resto if TIPOS.has(resto) else "premio"
				"pide":
					e["pide"] = resto
				"necesita":
					e["necesita"] = leer_necesita(resto)
				"validacion":
					e["validacion"] = resto if VALIDACIONES.has(resto) else "pendiente"
				"bioma":
					for b in resto.split(" ", false):
						(e["bioma"] as Array).append(String(b))
				"solo_mano":
					e["solo_mano"] = resto == "si"
				"mixta":
					e["mixta"] = resto if ["si", "no", "auto"].has(resto) else "auto"
				"nota_playtest":
					(e["notas"] as Array).append(resto)
				"activa":
					e["activa"] = resto
				"resuelto":
					e["resuelto"] = resto
				"cofre_salida":
					if p.size() >= 3:
						e["cofre_salida"] = Vector2i(p[1].to_int(), p[2].to_int())
				"estira":
					e["estira"] = resto
				"ancho_min":
					e["ancho_min"] = resto.to_int()
				"barrera":
					e["barrera"] = resto == "si"
				"prueba":
					# Líneas del comprobador (`herramientas/comprobar_puzles_agua.gd`): el generador no las usa.
					if resto.begins_with("anchos"):
						for n in resto.substr(6).strip_edges().split(" ", false):
							(e["anchos"] as Array).append(n.to_int())
					elif resto.begins_with("mapa "):
						for kv in resto.substr(5).split(" ", false):
							var par: PackedStringArray = kv.split("=", true, 1)
							if par.size() == 2:
								(e["mapa"] as Dictionary)[par[0]] = par[1].to_int() if par[1].is_valid_int() else (par[1].to_float() if par[1].is_valid_float() else par[1])
					else:
						(e["pruebas"] as Array).append(resto)
				"cueva":
					if resto.begins_with("pieza ") or resto.begins_with("puzle "):
						(e["lineas_cueva"] as Array).append("; " + resto)
				"entrada", "bocas":
					# 3/12: lados n|e|s|o (los que no lo son se ignoran)
					for lado in resto.split(" ", false):
						if ["n", "e", "s", "o"].has(String(lado)) and not (e[p[0]] as Array).has(String(lado)):
							(e[p[0]] as Array).append(String(lado))
				"espejo":
					e["espejo"] = resto if ["si", "no", "auto"].has(resto) else "auto"
				"dificultad":
					# 3/12: 1..5; lo demás se queda sin dificultad (`analizar_texto` lo dice como error)
					e["dificultad"] = resto.to_int() if resto.is_valid_int() and resto.to_int() >= 1 and resto.to_int() <= 5 else 0
				"peso":
					e["peso"] = resto.to_float() if resto.is_valid_float() and resto.to_float() > 0.0 else 1.0
				"paso":
					# 10/12: un paso de la lámina del puzle (`herramientas/generador_mapas/lamina_puzle.gd`): `; paso 1 Lava el mural | Dispara agua al centro.` El generador no lo usa.
					var pn: PackedStringArray = resto.split(" ", false)
					if pn.size() >= 2 and pn[0].is_valid_int():
						var cuerpo: String = resto.substr(pn[0].length()).strip_edges()
						var barra: int = cuerpo.find("|")
						(e["pasos"] as Array).append([pn[0].to_int(), (cuerpo.substr(0, barra) if barra >= 0 else cuerpo).strip_edges(), cuerpo.substr(barra + 1).strip_edges() if barra >= 0 else ""])
				"da":
					# 11/12: lo que da la sala (glifos separados por + o espacios); sin repetir
					for g in resto.replace("+", " ").split(" ", false):
						if not (e["da"] as Array).has(String(g)):
							(e["da"] as Array).append(String(g))
				"papel":
					# 11/12: `; papel examen haz` (el glifo es opcional). Un papel que no existe se queda sin papel (`analizar_texto` lo dice como error)
					if p.size() >= 2 and PAPELES.has(p[1]):
						e["papel"] = p[1]
						e["papel_glifo"] = p[2] if p.size() >= 3 else ""
				"desde_mapa":
					e["desde_mapa"] = resto
				"llegada", "salida_en":
					# 12/12: la casilla de llegada y la de la salida de un lugar puesto en el claro de inicio o en el de una salida (ver la cabecera)
					if p.size() >= 3 and p[1].is_valid_int() and p[2].is_valid_int():
						e[p[0]] = [p[1].to_int(), p[2].to_int()]
						if p[0] == "salida_en":
							e["salida_extra"] = " ".join(p.slice(3))
				"recorte":
					if p.size() >= 5:
						e["recorte"] = [p[1].to_int(), p[2].to_int(), p[3].to_int(), p[4].to_int()]
				"pide_escena":
					for kv in resto.split(" ", false):
						var par_e: PackedStringArray = String(kv).split("=", true, 1)
						if par_e.size() == 2:
							(e["pide_escena"] as Dictionary)[par_e[0]] = par_e[1]
				"pieza", "puzle":
					(e["lineas"] as Array).append("; " + t)
				"muros_ruina":
					# 17/12/2026 (b1_antorcha_oculta): `; muros_ruina x0 y0 x1 y1` en una PLANTILLA de puzle (antes solo la llevaban los lugares): los `#` de ese
					# rectángulo salen como muros rectos de ruina (`prueba_test2._en_muros_ruina`). El generador lo traslada (y refleja) al estampar.
					var mr: PackedStringArray = resto.split(" ", false)
					if mr.size() >= 4:
						if not e.has("muros_ruina"):
							e["muros_ruina"] = []
						(e["muros_ruina"] as Array).append([mr[0].to_int(), mr[1].to_int(), mr[2].to_int(), mr[3].to_int(), mr.has("cierra")])
				"rampa", "desnivel":
					# 22/12/2026 (cuestas): `; rampa x0 y0 x1 y1 <n|s|e|o>` y `; desnivel x0 y0 x1 y1 [n]` de la plantilla (`mundo/cuestas_3d.gd`). El generador las traslada y las refleja.
					var rl: PackedStringArray = resto.split(" ", false)
					if rl.size() >= 4:
						if not e.has("relieve"):
							e["relieve"] = []
						(e["relieve"] as Array).append([p[0], rl[0].to_int(), rl[1].to_int(), rl[2].to_int(), rl[3].to_int(), " ".join(rl.slice(4))])
			continue
		(e["filas"] as Array).append(l)
	var ancho: int = 0
	for f in e["filas"]:
		ancho = maxi(ancho, String(f).length())
	for i in range((e["filas"] as Array).size()):
		e["filas"][i] = String(e["filas"][i]) + " ".repeat(ancho - String(e["filas"][i]).length())
	e["ancho"] = ancho
	e["alto"] = (e["filas"] as Array).size()
	if String(e["resuelto"]) == "" and String(e["activa"]).contains("."):
		e["resuelto"] = e["activa"]                  # un activador está resuelto cuando da su señal
	(e["pasos"] as Array).sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for i in range((e["pasos"] as Array).size()):
		e["pasos"][i] = [e["pasos"][i][1], e["pasos"][i][2]]          # [título, texto] (el número solo ordena)
	e["espejo_motivos"] = espejo_motivos(e)          # 3/12: por qué NO se puede reflejar en `auto` ([] = se puede); se calcula una vez al leer
	return e


## «fuego+flecha | agua+flecha» → [["fuego", "flecha"], ["agua", "flecha"]]. «-» o vacío → [] (no pide nada).
static func leer_necesita(texto: String) -> Array:
	var res: Array = []
	if texto.strip_edges() == "" or texto.strip_edges() == "-":
		return res
	for alt in texto.split("|", false):
		var una: Array = []
		for r in String(alt).split("+", false):
			var t: String = String(r).strip_edges()
			if t != "":
				una.append(t)
		if not una.is_empty():
			res.append(una)
	return res


## ¿Se puede resolver la plantilla `e` con estas runas (sellos y glifos que tiene la jugadora)? Basta una de sus maneras.
static func se_puede(e: Dictionary, runas: Array) -> bool:
	var nec: Array = e.get("necesita", [])
	if nec.is_empty():
		return true
	# 10/12/2026: `linea` se partió en `haz` y `muro`. Compatibilidad: quien tiene `linea` en su lista de runas tiene las dos, y una plantilla que aún pide `linea` pide las dos.
	var tiene: Array = runas
	if runas.has("linea"):
		tiene = runas + ["haz", "muro"]
	for una in nec:
		var vale: bool = true
		for r in una:
			var rr: String = String(r)
			if (rr == "linea" and not (tiene.has("haz") and tiene.has("muro"))) or (rr != "linea" and not tiene.has(rr)):
				vale = false
				break
		if vale:
			return true
	return false


## 11/12: el glifo al que se refiere el papel de la plantilla: el que dice `; papel <papel> <glifo>` o, sin él, la primera runa que no es un elemento de la primera manera
## de `; necesita` ("" si no pide ninguna, o si el papel es `respiro`: ese no lleva glifo).
static func glifo_de_papel(e: Dictionary) -> String:
	if String(e.get("papel", "")) == "respiro":
		return ""
	if String(e.get("papel_glifo", "")) != "":
		return String(e["papel_glifo"])
	var nec: Array = e.get("necesita", [])
	if not nec.is_empty():
		for r in nec[0]:
			if not GestureLibrary.ELEMENTS.has(String(r)):
				return String(r)
	return ""


## Lo que pide, dicho para leerlo: «fuego + flecha, o agua + flecha». "" si no pide ninguna runa.
static func necesita_dicho(e: Dictionary) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for una in e.get("necesita", []):
		partes.append(" + ".join(PackedStringArray(una)))
	return ", o ".join(partes)


# =====================================================================================================================
#  3/12 · Fase 3: ESPEJO ESTE-OESTE de una plantilla (docs/ANALISIS_GENERADOR_2026-12-02.md, 3.5 y fase 3). Solo el espejo de izquierda a derecha: la
#  cámara es fija y la pared sur va recortada, así que una sala GIRADA no se lee igual; reflejada este-oeste, sí.
# =====================================================================================================================

## LA TABLA DE REFLEJO. Revisada el 3/12 en el código del juego (escenas/puzle.gd: `_crear`, `CLAVES`, `ACCIONES`; y la clase de cada pieza en objetos/ y
## enemigos/). Por tipo de pieza, cómo se refleja cada clave al pasar la plantilla de izquierda a derecha (x → ancho-1-x; la x de la pieza, siempre):
##   nada     no depende de la orientación (números, flags, ids, elementos, materiales; modelos que el juego orienta solo o que no tienen lado)
##   celdas   lista de casillas que es un CONJUNTO (al juego no le importa el orden): cada casilla se refleja; un rango x0,y0..x1,y1 (un rectángulo:
##            `Puzle3D._lista_celdas`) se reescribe con las esquinas ordenadas (el mismo rectángulo)
##   orden    lista de casillas cuyo ORDEN cuenta: cada casilla se refleja y un rango de VARIAS columnas se escribe casilla a casilla en el orden en que
##            lo leía el juego (fila a fila, de izquierda a derecha), porque reflejado ese orden se invertiría. Un rango de una sola columna se queda en rango.
##   dir      una dirección n|e|s|o: e ↔ o (n y s no cambian)
##   angulo   grados de giro en Y (`rotation.y`): g → -g
##   expr     una condición (`aparece_si=`, `cuando=`, `si=`…): solo cambia un `casilla(x,y)` (como la traducción de coordenadas del generador)
##   no       NO SE SABE reflejarla con seguridad: en `auto` la plantilla no se refleja (con `; espejo si`, se deja tal cual)
## Un tipo o una clave que no está en la tabla cuenta como «no». Por qué cada caso dudoso:
##   · prisma (todo el tipo): `PrismaPulso3D.girar` gira SIEMPRE en sentido horario (ORDEN n→e→s→o). Reflejada, la solución pediría girar al revés: cambian los
##     golpes que hacen falta (y las `; prueba`). Se puede reflejar a mano con `; espejo si` si Pablo lo da por bueno.
##   · muestrario (todo el tipo): su x,y es la ESQUINA de arriba a la izquierda de una rejilla de `ancho` × `alto` donde coloca modelos en filas; no es una pieza de una casilla.
##   · cofre.reto_en: el generador no traslada esas casillas (no está en su lista de claves con coordenadas): ya hoy no valdría en una plantilla.
##   · vagoneta sin `sentido` y pared_hueca sin `mira`: el juego elige el primer lado libre en un orden fijo (n, e, s, o / s, e, n, o), que no es simétrico
##     (ver ESPEJO_DEFECTOS). Con la clave escrita, sí se reflejan.
##   · El agua (manantial, cuenca, compuerta, nivel, molino): la simulación (mundo/agua_sim_3d.gd `_paso`) calcula el caudal de cada casilla a sus 4 vecinas a la
##     vez, sin barrido de izquierda a derecha, así que es simétrica; el único sentido escrito es el ORDEN del cauce de un manantial (la rampa baja de la primera
##     casilla a la última: `Mundo3D.abrir_cauce`), que se conserva («orden»). El molino mide el caudal en valor absoluto (`absf(_w_agua)`): girar al revés da
##     igual. `vertical` (compuerta, molino) es un EJE, no un sentido: no cambia.
##   · puente.celdas es «orden»: el sentido de cada tramo sale de una casilla a la siguiente (`PuenteRaices3D._direccion`).
const ESPEJO_PIEZAS: Dictionary = {
	"aguja": {"a": "dir", "b": "dir", "tronco": "dir"},
	"ascensor": {"plato": "celdas", "pide": "nada", "niveles": "nada", "cornisa": "celdas", "vel": "nada"},       # 20/12: ascensor de contrapeso
	"atril": {"pagina": "nada", "permite": "nada", "auto": "nada", "sala": "celdas", "hasta": "nada"},       # 5/12: atril de préstamo (objetos/atril_prestamo_3d.gd)
	"balsa": {"carga": "nada", "ruta": "orden", "cofre": "nada", "calado": "nada", "vel": "nada", "roca": "nada"},
	"puente_tablas": {"celdas": "orden", "margen": "nada"},
	"viga_baja": {"limite": "nada", "eje": "nada"},
	"vado": {"limite": "nada"},
	"bancal": {"flag": "nada", "modelo": "nada", "dir": "dir"},
	"barril": {"tam": "nada"},
	"tinaja_fragil": {"vierte": "dir", "volumen": "nada", "modelo": "nada"},
	"bloque": {"material": "nada"},
	"brasero": {"rele": "nada", "espera": "nada", "dura": "nada", "luz": "nada", "modelo": "nada", "por_hierba": "nada", "encendido": "nada", "ruta": "orden", "vel": "nada", "sombra": "dir", "figuras": "orden", "molde": "orden", "flag": "nada"},
	"caja": {"botin": "nada", "cantidad": "nada", "pequena": "nada", "celdas": "orden"},
	"cerrojo": {"celdas": "celdas", "sala": "celdas", "hasta": "nada"},
	"chaman": {"quieto": "nada"},
	"druida": {"quieto": "nada"},
	"cofre": {"aparece_si": "expr", "abierto": "nada", "modelo": "nada", "abre_si": "expr", "glifo": "nada", "sello": "nada", "da": "nada", "gasta": "nada", "reto": "nada", "reto_en": "no", "fragil": "nada"},
	"columna": {"golpes": "nada", "cae": "dir", "puente": "nada", "largo": "nada", "flag": "nada", "jefe": "nada", "sima": "nada"},
	# Las rutas mantienen su orden al reflejarse; las referencias a mámoas son ids, no coordenadas.
	"compana": {"animas": "nada", "camino": "orden"},
	"compuerta": {"minimo": "nada", "demora": "nada", "memoria": "nada", "abierta": "nada", "abre_con": "nada", "cierra_con": "nada", "estrecha": "nada", "vertical": "nada", "modelo": "nada", "caudal": "nada", "tarda": "nada"},
	"contador": {"de": "celdas", "minimo": "nada", "modelo": "nada"},
	"cristal": {"cada": "nada", "alcance": "nada"},
	"cuenca": {"celdas": "celdas", "nivel": "nada", "fijo": "nada", "fondo": "nada", "bordes": "nada", "estable": "nada", "tau": "nada", "lleno_si": "expr", "lleno": "nada"},
	"cuerda": {"sostiene": "nada", "tendida": "celdas"},
	"estatuas": {"celdas": "orden", "secuencia": "nada", "flag": "nada"},
	"gatopedro": {},
	"geoda": {"flag": "nada", "escala": "nada", "cerca": "nada"},
	"goblin_escudo": {"quieto": "nada"},
	"goblin": {"quieto": "nada", "ardiendo": "nada"},       # 8/12: goblin guerrero plano (puzle.gd); `ardiendo=si` nace ardiendo
	"goblin_coraza": {"quieto": "nada", "coraza": "nada"},
	"golem": {"quieto": "nada"},
	"hondero": {"quieto": "nada", "puestos": "celdas"},      # 29/12: su cobertura es la casilla de debajo: al reflejar este-oeste sigue debajo
	"asesino": {"quieto": "nada"},
	"loberno": {"quieto": "nada"},
	"jarron": {"botin": "nada", "cantidad": "nada", "alto": "nada", "celdas": "orden", "modelo": "nada", "contenido": "nada"},       # 6/12: `contenido=resina|agua|baba|humo` (objetos/jarron_cargado.gd)
	"lava": {"celdas": "celdas", "vuelve": "nada"},
	"limo": {"elemento": "nada", "grande": "nada", "coraza": "nada"},
	"mamoa": {"agrietada": "nada", "tapada": "nada"},
	"manantial": {"caudal": "nada", "volumen": "nada", "rampa": "nada", "inicia": "nada", "celdas": "orden", "sin_piedra": "nada", "bloque": "celdas", "terraza": "nada", "pilares": "nada", "espuma": "nada"},
	"mecanismo": {"tipo": "nada", "dir": "dir", "cada": "nada", "desfase": "nada", "largo": "nada", "dura": "nada"},
	"molino": {"umbral": "nada", "vertical": "nada", "hechizo": "nada", "atasco": "nada", "vapor": "nada", "cuenco": "dir"},
	"mouro": {"mamoa": "nada", "quieto": "nada"},
	"muestrario": {"_tipo": "no"},
	"mural": {"de": "orden", "flag": "nada"},
	"muro": {"golpes": "nada", "termica": "nada", "calor": "nada", "modelo": "nada", "flag": "nada"},
	"nivel": {"objetivo": "nada", "banda": "nada", "invertido": "nada"},
	"mazo_colgado": {"arde": "nada"},
	"pared_hueca": {"flag": "nada", "mira": "dir"},
	"prisma": {"_tipo": "no"},
	"rostro": {"_tipo": "no"},       # 10/12: el rostro de Giamonios solo vale en la pared norte (objetos/rostro_giamonios_3d.gd)
	"vena": {"_tipo": "no"},         # 10/12: la vena y el tintero de la sala de la vena recta (objetos/vena_savia_3d.gd, tintero_savia_3d.gd): solo de oeste a este
	"tintero": {"_tipo": "no"},
	"puente": {"celdas": "orden", "estilo": "nada", "tendido_si": "expr", "dir": "dir", "arde": "nada", "reaviva": "nada", "cuerda_a": "nada", "cuerda_b": "nada"},
	"puerta": {"modelo": "nada", "giro": "angulo", "llave": "nada", "gasta": "nada", "abierto": "nada", "flag": "nada", "atasca": "nada", "resuelve": "nada"},
	"logica": {"modo": "nada", "entradas": "expr", "minimo": "nada", "memoria": "nada", "flag": "nada", "dura": "nada", "demora": "nada"},       # 16/12: Logica3D (sin cuerpo; sus entradas se reflejan como un si=)
	"pulsador": {"goblins": "nada", "eco": "nada", "salida": "nada", "modo": "nada", "rearme": "nada", "modelo": "nada", "peso": "nada", "bandeja": "celdas", "pista": "nada", "pisada": "nada"},
	"receptor": {"elemento": "nada", "flag": "nada", "rearme": "nada"},
	"respiradero": {"cada": "nada", "vida": "nada", "radio": "nada", "crece": "nada", "dir": "dir", "desfase": "nada", "agua": "nada", "quema": "nada", "arde": "nada"},
	"roca_empujable": {"tam": "nada", "variante": "nada", "forma": "nada"},
	"secuencia": {"de": "orden", "flag": "nada"},
	"seto": {"mojable": "nada"},
	"trampa_dragon": {"mira": "dir", "ciclo": "nada", "desfase": "nada", "alcance": "nada", "elemento": "nada", "agua": "nada", "cerca": "nada"},
	"trampa_flechas": {"mira": "dir", "cada": "nada", "desfase": "nada", "alcance": "nada", "vel": "nada", "elemento": "nada", "agua": "nada", "cerca": "nada", "exenta": "nada"},
	"vagoneta": {"rieles": "celdas", "sentido": "dir"},
	"verraco": {"mira": "dir", "vida": "nada", "barda": "nada"},
	"jabali_madera": {"mira": "dir", "vida": "nada", "barda": "nada"}, "jabali_piedra": {"mira": "dir", "vida": "nada", "barda": "nada"},      # 18/12: variantes del verraco (Puzle3D.VARIANTE_CLAVES)
	"veta": {"celdas": "celdas", "enlaces": "celdas", "aturde": "nada", "mineral": "nada"},
	"vigia": {"de": "celdas", "flag": "nada", "relevo": "nada", "puesto": "nada", "carga": "nada", "debil": "nada", "resiste": "nada"},
}
## 29/12: cómo se reflejan las claves de un `decorado` en una plantilla que dice `; espejo si` (las salas de enemigos). A propósito NO está en ESPEJO_PIEZAS: así el `auto`
## sigue sin reflejar las plantillas con decorado y los mapas ya generados no cambian. `dx` y `giro` cambian de signo.
const ESPEJO_DECORADO: Dictionary = {"modelo": "nada", "giro": "angulo", "escala": "nada", "dx": "angulo", "dy": "nada", "dz": "nada", "bajo": "nada", "pretil": "nada", "solido": "nada"}
## Por qué un tipo o una clave es «no» (lo que sale en `espejo_motivos`).
const ESPEJO_MOTIVOS: Dictionary = {
	"prisma": "el prisma gira siempre en sentido horario: reflejado, la solución pide otros golpes",
	"muestrario": "el muestrario coloca modelos en una rejilla desde su esquina de arriba a la izquierda",
	"rostro": "el rostro de Giamonios solo está hecho para la pared del norte",
	"vena": "la vena de savia solo está mirada de oeste a este, con la cámara al norte",
	"tintero": "el tintero va al final de la vena, que solo está mirada de oeste a este",
	"cofre.reto_en": "el generador no traslada las casillas de `reto_en`",
}
## Claves de dirección cuyo valor POR DEFECTO (sin escribirla) no es simétrico. Con "e" u "o": reflejada se escribe la contraria explícita. Con "": el juego
## elige un lado en un orden fijo, que no es simétrico → «no se sabe» si falta.
const ESPEJO_DEFECTOS: Dictionary = {
	"mecanismo": {"dir": "e"},             # trampa_mecanica_ruinas.gd: sin dir, hacia el este
	"aguja": {"b": "e"},                   # aguja_3d.gd: a = n y b = e por defecto; sin tronco, el opuesto de a (simétrico)
	"vagoneta": {"sentido": ""},           # vagoneta_3d.gd `_sentido_libre`: primer lado con vía en el orden n, e, s, o
	"pared_hueca": {"mira": ""},           # pared_hueca_pulso_3d.gd: primer vecino que no es roca en el orden s, e, n, o
}
## Las claves de una línea `; puzle` (escenas/puzle.gd `_leer_regla`): todas condiciones o acciones. Ninguna acción de ACCIONES lleva una dirección o una casilla
## como argumento (son segundos, caudales y volúmenes), así que solo cambia un `casilla(x,y)`.
const ESPEJO_REGLAS: Dictionary = {"cuando": "expr", "si": "expr", "hace": "expr", "y": "expr"}
## Letras del plano que se pueden reflejar tal cual (no tienen lado): pared, suelo, agua, cauce, vacío, brasero, goblins, seto, vado/roca, suelos del bosque.
## Las demás (p. ej. los trozos de canal `-` y `L` del juego, que sí tienen forma) cuentan como «no se sabe».
const ESPEJO_LETRAS: String = "#.~c TWAzRgvb,_"


## 3/12: los lados n|e|s|o de `l`, reflejados este-oeste (e ↔ o).
static func lado_reflejado(l: String) -> String:
	return "o" if l == "e" else ("e" if l == "o" else l)


static func lados_reflejados(lados: Array) -> Array:
	var res: Array = []
	for l in lados:
		res.append(lado_reflejado(String(l)))
	return res


## 3/12: ¿por qué NO se puede reflejar sola (`; espejo auto`)? [] = se puede. Mira cada letra del plano, cada pieza y cada clave contra la tabla de arriba.
## (No mira la directiva `; espejo`: eso lo hace `se_puede_reflejar`.)
static func espejo_motivos(e: Dictionary) -> Array:
	var mot: Dictionary = {}
	if es_lugar(e):
		return ["es un lugar único (sus líneas de atrezo y su mapa de origen no se reflejan)"]
	for f in e.get("filas", []):
		for i in range(String(f).length()):
			var ch: String = String(f)[i]
			if not ESPEJO_LETRAS.contains(ch):
				mot["letra «%s» del plano: no se sabe reflejar" % ch] = true
	for l in (e.get("lineas", []) as Array) + (e.get("lineas_cueva", []) as Array):
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() < 2:
			continue
		if t[0] == "puzle":
			for i in range(2, t.size()):
				var kv_r: PackedStringArray = t[i].split("=", true, 1)
				if kv_r.size() == 2 and not ESPEJO_REGLAS.has(kv_r[0]):
					mot["regla con la clave «%s»: no se sabe reflejar" % kv_r[0]] = true
			continue
		if t[0] != "pieza" or t.size() < 5:
			continue
		var tipo: String = t[2]
		if not ESPEJO_PIEZAS.has(tipo):
			mot["pieza «%s»: no está en la tabla de reflejo" % tipo] = true
			continue
		var tabla: Dictionary = ESPEJO_PIEZAS[tipo]
		if String(tabla.get("_tipo", "")) == "no":
			mot["pieza «%s»: %s" % [tipo, String(ESPEJO_MOTIVOS.get(tipo, "no se sabe reflejar"))]] = true
			continue
		var puestas: Dictionary = {}
		for i in range(5, t.size()):
			var kv: PackedStringArray = t[i].split("=", true, 1)
			if kv.size() != 2:
				continue                                 # `$MODELO` sin sustituir, o una palabra suelta: no lleva coordenadas
			puestas[kv[0]] = true
			var modo: String = String(tabla.get(kv[0], "no"))
			if modo == "no":
				mot["%s.%s: %s" % [tipo, kv[0], String(ESPEJO_MOTIVOS.get(tipo + "." + kv[0], "no está en la tabla de reflejo"))]] = true
		var defs: Dictionary = ESPEJO_DEFECTOS.get(tipo, {})
		for k in defs:
			if not puestas.has(k) and String(defs[k]) == "":
				mot["%s sin «%s»: el juego elige el lado en un orden que no es simétrico" % [tipo, k]] = true
	return mot.keys()


## 3/12: ¿se puede estampar reflejada? `; espejo no` → no; `si` → sí (aunque algo sea «no se sabe»); `auto` → solo sin motivos. Un lugar, nunca.
static func se_puede_reflejar(e: Dictionary) -> bool:
	if es_lugar(e):
		return false
	match String(e.get("espejo", "auto")):
		"si":
			return true
		"no":
			return false
	var mot: Variant = e.get("espejo_motivos")
	return (mot as Array).is_empty() if mot is Array else espejo_motivos(e).is_empty()


## 3/12: una línea `; pieza` / `; puzle` de la plantilla REFLEJADA, con las casillas aún en coordenadas de la plantilla (`tw` = su ancho, ya estirada) y los
## comodines ya sustituidos (así `$XC` y `$X1` se reflejan con su valor de verdad). Sigue ESPEJO_PIEZAS; lo que es «no» se deja como está.
static func reflejar_linea(l: String, tw: int) -> String:
	var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
	if t.size() < 2 or (t[0] != "pieza" and t[0] != "puzle"):
		return l
	var es_pieza: bool = t[0] == "pieza" and t.size() >= 5
	var tabla: Dictionary = {}
	if es_pieza:
		tabla = ESPEJO_DECORADO if t[2] == "decorado" else ESPEJO_PIEZAS.get(t[2], {})
		if t[3].is_valid_int():
			t[3] = str(tw - 1 - t[3].to_int())
	elif t[0] == "puzle":
		tabla = ESPEJO_REGLAS
	var puestas: Dictionary = {}
	for i in range(5 if es_pieza else 2, t.size()):
		var kv: PackedStringArray = t[i].split("=", true, 1)
		if kv.size() != 2:
			continue
		puestas[kv[0]] = true
		var v: String = kv[1]
		match String(tabla.get(kv[0], "no")):
			"celdas":
				v = _reflejar_celdas(v, tw, false)
			"orden":
				v = _reflejar_celdas(v, tw, true)
			"dir":
				v = lado_reflejado(v)
			"angulo":
				if v.is_valid_float():
					var g: float = -v.to_float()
					v = str(int(g)) if is_equal_approx(g, roundf(g)) else str(g)
					if v == "-0":
						v = "0"
			"expr":
				v = _reflejar_casillas_expr(v, tw)
		t[i] = kv[0] + "=" + v
	if es_pieza:
		var defs: Dictionary = ESPEJO_DEFECTOS.get(t[2], {})
		for k in defs:
			if not puestas.has(k) and (String(defs[k]) == "e" or String(defs[k]) == "o"):
				t.append("%s=%s" % [k, lado_reflejado(String(defs[k]))])     # el defecto no es simétrico: reflejada se escribe el contrario
	return "; " + " ".join(t)


## «x,y+x0,y0..x1,y1+…» reflejado. `orden`: un rango de varias columnas se escribe casilla a casilla en el orden del juego (fila a fila, de izquierda a derecha
## antes de reflejar). Lo que no son dos enteros (un comodín que quedara) se deja igual.
static func _reflejar_celdas(v: String, tw: int, orden: bool) -> String:
	var trozos: PackedStringArray = PackedStringArray()
	for trozo in v.split("+", false):
		var ext: PackedStringArray = String(trozo).split("..")
		var a: Variant = _punto_txt(ext[0])
		var b: Variant = a if ext.size() == 1 else (_punto_txt(ext[1]) if ext.size() == 2 else null)
		if a == null or b == null:
			trozos.append(String(trozo))
			continue
		var pa: Vector2i = a
		var pb: Vector2i = b
		if ext.size() == 1:
			trozos.append("%d,%d" % [tw - 1 - pa.x, pa.y])
		elif pa.x == pb.x or not orden:
			var x0: int = mini(tw - 1 - pa.x, tw - 1 - pb.x)
			var x1: int = maxi(tw - 1 - pa.x, tw - 1 - pb.x)
			if pa.x == pb.x and orden:
				trozos.append("%d,%d..%d,%d" % [tw - 1 - pa.x, pa.y, tw - 1 - pb.x, pb.y])     # una columna: el orden (de arriba abajo) no cambia
			else:
				trozos.append("%d,%d..%d,%d" % [x0, mini(pa.y, pb.y), x1, maxi(pa.y, pb.y)])
		else:
			for y in range(mini(pa.y, pb.y), maxi(pa.y, pb.y) + 1):
				for x in range(mini(pa.x, pb.x), maxi(pa.x, pb.x) + 1):
					trozos.append("%d,%d" % [tw - 1 - x, y])
	return "+".join(trozos)


static func _punto_txt(t: String) -> Variant:
	var xy: PackedStringArray = t.split(",")
	if xy.size() != 2 or not xy[0].strip_edges().is_valid_int() or not xy[1].strip_edges().is_valid_int():
		return null
	return Vector2i(xy[0].to_int(), xy[1].to_int())


static func _reflejar_casillas_expr(v: String, tw: int) -> String:
	var er: RegEx = RegEx.create_from_string("casilla\\((\\d+),(\\d+)\\)")
	var res: String = ""
	var desde: int = 0
	for m in er.search_all(v):
		res += v.substr(desde, m.get_start() - desde) + "casilla(%d,%d)" % [tw - 1 - m.get_string(1).to_int(), m.get_string(2).to_int()]
		desde = m.get_end()
	return res + v.substr(desde)


# =====================================================================================================================
#  3/12 · Fase 3: editar una plantilla desde la herramienta (`texto_de`, `analizar_texto`, `guardar`)
# =====================================================================================================================

## 5/12/2026 · REGLA R1 (Pablo): VENTAJA DE ESCENARIO. Todo combate lleva en su sala al menos un elemento que la jugadora puede usar a su favor, de doble filo y opcional (nunca la
## única salida). Esta tabla dice, por bioma, qué cuenta como ventaja: `piezas` (el tipo de `; pieza <id> <tipo> …`), `letras` (en el plano, dentro de la sala: `z` seto seco, `v` hierba
## alta que arde, `~` agua) y `colocar`: las piezas SENCILLAS (sin claves obligatorias) que el generador puede añadir solo a una sala de relleno (etapa 7, parámetro `ventaja_escenario`).
## 22/12: también cuenta la SIMA (`_`) en cualquier bioma: desde el 19/12 un enemigo empujado al vacío cae y muere. El agua y la sima cuentan aunque estén en el BORDE de la sala (pegadas a la zona
## de su vigía): se tira a los enemigos a ellas, no se pisan.
## Además cuenta como ventaja una COLUMNA o pilar: una `#` dentro de la sala con suelo a los dos lados (cobertura contra arqueros; lo sólido contra el jabalí).
## `analizar_texto` da ERROR a una plantilla `; tipo combate` sin ninguna (ver `ventajas_de_plantilla`). Sin `; bioma` en la plantilla vale la unión de todos.
const VENTAJAS_DE_ESCENARIO: Dictionary = {
	"bosque": {"piezas": ["barril", "brasero", "jarron", "caja"], "letras": "zv~", "colocar": ["barril", "jarron"]},
	"cueva": {"piezas": ["barril", "brasero", "jarron", "caja", "geoda", "estalagmita"], "letras": "~", "colocar": ["barril", "jarron"]},
	"pantano": {"piezas": ["barril", "brasero", "jarron", "caja"], "letras": "v~", "colocar": ["barril", "jarron"]},
	"ruinas": {"piezas": ["barril", "brasero", "jarron", "caja", "trampa_dragon", "trampa_flechas"], "letras": "z", "colocar": ["barril", "jarron"]},
}


## Las ventajas de escenario que lleva el TEXTO de una plantilla (R1): lista de nombres legibles, vacía si no lleva ninguna. Mira las piezas (también las `; cueva pieza`), las letras
## del plano dentro de la sala y las columnas. La «sala» es la `de=` de su vigía o, sin vigía, el rectángulo de las filas con suelo a los dos lados del plano.
static func ventajas_de_plantilla(texto: String) -> Array:
	var bio: Array = []
	var filas: Array = []
	var tipos_pieza: Array = []
	var de: Rect2i = Rect2i()
	var re_de: RegEx = RegEx.new()
	re_de.compile("de=(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	for l0 in texto.split("\n"):
		var l: String = String(l0).replace("\r", "")
		if not l.begins_with(";"):
			if l.strip_edges() != "":
				filas.append(l)
			continue
		var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
		if t.size() >= 2 and t[0] == "bioma":
			for k in range(1, t.size()):
				bio.append(t[k])
		var base: int = 1 if (t.size() >= 4 and t[0] == "cueva" and t[1] == "pieza") else 0
		if t.size() >= base + 3 and t[base] == "pieza":
			tipos_pieza.append(String(t[base + 2]))
			if t[base + 2] == "vigia":
				var m: RegExMatch = re_de.search(l)
				if m != null:
					de = Rect2i(int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)) - int(m.get_string(1)) + 1, int(m.get_string(4)) - int(m.get_string(2)) + 1)
	if bio.is_empty():
		bio = VENTAJAS_DE_ESCENARIO.keys()
	var piezas_ok: Array = []
	var letras_ok: String = ""
	for b in bio:
		if VENTAJAS_DE_ESCENARIO.has(b):
			piezas_ok.append_array(VENTAJAS_DE_ESCENARIO[b]["piezas"])
			letras_ok += String(VENTAJAS_DE_ESCENARIO[b]["letras"])
	var res: Array = []
	for tp in tipos_pieza:
		if piezas_ok.has(tp) and not res.has(tp):
			res.append(tp)
	# La sala: la del vigía, o las filas que son suelo en la 3.ª columna y en la antepenúltima (la convención: 2 de pared a cada lado).
	if de.size == Vector2i.ZERO and not filas.is_empty():
		var ancho: int = 0
		for f in filas:
			ancho = maxi(ancho, String(f).length())
		var y0: int = -1
		var y1: int = -1
		for y in range(filas.size()):
			var f: String = String(filas[y])
			if f.length() >= 5 and f[2] != "#" and f[2] != " " and f[f.length() - 3] != "#" and f[f.length() - 3] != " ":
				y0 = y if y0 < 0 else y0
				y1 = y
		if y0 >= 0:
			de = Rect2i(2, y0, ancho - 4, y1 - y0 + 1)
	for y in range(de.position.y, de.end.y):
		if y >= filas.size():
			break
		var f2: String = String(filas[y])
		for x in range(de.position.x, mini(de.end.x, f2.length())):
			var ch: String = f2[x]
			if ch != "#" and letras_ok.contains(ch):
				var nom: String = {"z": "seto (z)", "v": "hierba alta (v)", "~": "agua (~)"}.get(ch, ch)
				if not res.has(nom):
					res.append(nom)
			elif ch == "_":
				if not res.has("sima (_)"):
					res.append("sima (_)")
			elif ch == "#":
				var izq: bool = _hay_suelo_en(filas, x, y, -1, 0, de)
				var der: bool = _hay_suelo_en(filas, x, y, 1, 0, de)
				var arr: bool = _hay_suelo_en(filas, x, y, 0, -1, de)
				var aba: bool = _hay_suelo_en(filas, x, y, 0, 1, de)
				if (izq and der) or (arr and aba):
					if not res.has("columna"):
						res.append("columna")
	# 22/12: el agua honda o la sima pegadas a la sala (la fila de fuera de la zona del vigía) también sirven: ahí se empuja a los enemigos.
	for y in range(de.position.y - 1, de.end.y + 1):
		for x in range(de.position.x - 1, de.end.x + 1):
			if de.has_point(Vector2i(x, y)) or y < 0 or y >= filas.size() or x < 0 or x >= String(filas[y]).length():
				continue
			var borde: String = String(filas[y])[x]
			var nombre: String = "sima (_)" if borde == "_" else ("agua (~)" if borde == "~" and letras_ok.contains("~") else "")
			if nombre != "" and not res.has(nombre):
				res.append(nombre)
	return res


## ¿Hay suelo (algo que no es `#` ni espacio) al recorrer el plano desde (x, y) en (dx, dy) sin salirse de `sala`? Salta las `#` seguidas (una columna de 2 × 2 tiene dos).
static func _hay_suelo_en(filas: Array, x: int, y: int, dx: int, dy: int, sala: Rect2i) -> bool:
	var cx: int = x + dx
	var cy: int = y + dy
	while sala.has_point(Vector2i(cx, cy)) and cy < filas.size() and cx < String(filas[cy]).length():
		var ch: String = String(filas[cy])[cx]
		if ch != "#":
			return ch != " "
		cx += dx
		cy += dy
	return false


## Las directivas que se reconocen (las de arriba). Las líneas `;` que empiezan por otra palabra son comentarios; solo se avisa de las que PARECEN una directiva mal
## escrita (ver `_parece_directiva`). `alternativa`, `fuente` y `diseno` son notas que usan muchas plantillas.
const DIRECTIVAS: Array[String] = ["catalogo", "titulo", "tipo", "pide", "necesita", "validacion", "nota_playtest", "activa", "resuelto", "barrera", "cofre_salida",
	"estira", "ancho_min", "prueba", "cueva", "bioma", "solo_mano", "mixta", "entrada", "bocas", "desde_mapa", "recorte", "pide_escena", "pieza", "puzle", "espejo", "dificultad", "peso", "paso", "llegada", "salida_en", "da", "papel", "muros_ruina", "rampa", "desnivel"]
const NOTAS_CONOCIDAS: Array[String] = ["alternativa", "fuente", "diseno", "nota"]
## Letras del plano a las que el juego da un sentido (las demás valen, pero quedan como «suelo con esa letra» y la vista les pone un «?»).
const LETRAS_CONOCIDAS: String = "#.~c TWAzRgvb,uieSGMm-LUtxV_"      # 16/12: `_` = sima (vacío)
const ESTILOS: Array[String] = ["cueva", "bosque", "pantano", "ruinas"]


## El `.txt` de la plantilla `id` tal cual ("" si no existe).
static func texto_de(id: String) -> String:
	var ruta: String = String(todos().get(id, {}).get("archivo", carpeta + id + ".txt"))
	return FileAccess.get_file_as_string(ruta) if FileAccess.file_exists(ruta) else ""


## Lo mismo que `leer_texto`, desde un texto en memoria, y además lo que está mal: `errores` y `avisos` (PackedStringArray, «línea N: …») y `hallazgos`
## ([{linea, gravedad: "ERROR" | "AVISO", texto}]). ERROR = el generador o el juego no la pueden usar así (`guardar` no escribe); AVISO = vale, pero conviene mirarlo.
## Comprueba: símbolos del plano, filas de ancho desigual, piezas fuera del plano o sobre pared/vacío, valores de las directivas, directivas que parecen mal
## escritas, runas de `; necesita`, y cada línea `; pieza`/`; puzle` con el lector del propio juego (`Puzle3D.parsear`: tipo y claves, valores, ids repetidos,
## reglas que citan una pieza que no existe…), con los comodines sustituidos por valores de ejemplo.
static func analizar_texto(texto: String) -> Dictionary:
	var e: Dictionary = leer_texto(texto, "")
	var hall: Array = []
	var lineas: PackedStringArray = texto.split("\n")
	var filas_n: Array = []                       # [n de línea, fila]
	var piezas: Array = []                        # [n, PackedStringArray]
	var cueva_n: Dictionary = {}
	for i in range(lineas.size()):
		var n: int = i + 1
		var l: String = String(lineas[i]).replace("\r", "")
		if l.strip_edges() == "":
			continue
		if not l.begins_with(";"):
			filas_n.append([n, l])
			if l.contains("\t"):
				_hallazgo(hall, n, "ERROR", "la fila del plano lleva un tabulador (usa espacios: el espacio es «no tocar»)")
			continue
		var t: String = l.substr(1).strip_edges()
		var p: PackedStringArray = t.split(" ", false)
		if p.is_empty():
			continue
		var resto: String = t.substr(p[0].length()).strip_edges()
		match p[0]:
			"tipo":
				if not TIPOS.has(resto):
					_hallazgo(hall, n, "ERROR", "`; tipo %s` no existe (valen: %s)" % [resto, ", ".join(PackedStringArray(TIPOS))])
			"validacion":
				if not VALIDACIONES.has(resto):
					_hallazgo(hall, n, "ERROR", "`; validacion %s` no existe (valen: %s)" % [resto, ", ".join(PackedStringArray(VALIDACIONES))])
			"espejo", "mixta":
				if not ["si", "no", "auto"].has(resto):
					_hallazgo(hall, n, "ERROR", "`; %s %s`: vale si, no o auto" % [p[0], resto])
			"dificultad":
				if not resto.is_valid_int() or resto.to_int() < 1 or resto.to_int() > 5:
					_hallazgo(hall, n, "ERROR", "`; dificultad %s`: tiene que ser un entero del 1 al 5" % resto)
			"peso":
				if not resto.is_valid_float() or resto.to_float() <= 0.0:
					_hallazgo(hall, n, "ERROR", "`; peso %s`: tiene que ser un número mayor que 0" % resto)
			"da":
				# 11/12: glifos del libro (o sellos) separados por +
				if resto == "":
					_hallazgo(hall, n, "ERROR", "`; da` sin glifo (p. ej. `; da haz`)")
				for g in resto.replace("+", " ").split(" ", false):
					if not es_runa(String(g)):
						_hallazgo(hall, n, "ERROR", "`; da`: «%s» no es una runa del libro (sellos: %s; glifos: %s; extra: %s)" % [g, ", ".join(GestureLibrary.ELEMENTS), ", ".join(GestureLibrary.SIGILS), ", ".join(PackedStringArray(GLIFOS_EXTRA))])
			"papel":
				if p.size() < 2 or not PAPELES.has(p[1]):
					_hallazgo(hall, n, "ERROR", "`; papel %s` no existe (valen: %s)" % [resto, ", ".join(PackedStringArray(PAPELES))])
				elif p.size() >= 3 and not es_runa(p[2]):
					_hallazgo(hall, n, "ERROR", "`; papel %s %s`: «%s» no es una runa del libro" % [p[1], p[2], p[2]])
			"entrada", "bocas":
				if resto == "":
					_hallazgo(hall, n, "ERROR", "`; %s` sin lados (n, e, s, o)" % p[0])
				for lado in resto.split(" ", false):
					if not ["n", "e", "s", "o"].has(String(lado)):
						_hallazgo(hall, n, "ERROR", "`; %s`: «%s» no es un lado (n, e, s, o)" % [p[0], lado])
			"cofre_salida":
				if p.size() < 3 or not p[1].is_valid_int() or not p[2].is_valid_int():
					_hallazgo(hall, n, "ERROR", "`; cofre_salida` tiene que ser dos enteros (x y)")
			"llegada", "salida_en":
				if p.size() < 3 or not p[1].is_valid_int() or not p[2].is_valid_int():
					_hallazgo(hall, n, "ERROR", "`; %s` tiene que empezar por dos enteros (x y)" % p[0])
				elif String(e["tipo"]) != "lugar":
					_hallazgo(hall, n, "AVISO", "`; %s` solo cuenta en un lugar (`; tipo lugar`)" % p[0])
			"estira":
				if resto != "x":
					_hallazgo(hall, n, "ERROR", "`; estira %s`: solo existe `; estira x`" % resto)
			"ancho_min":
				if not resto.is_valid_int() or resto.to_int() < 0:
					_hallazgo(hall, n, "ERROR", "`; ancho_min %s`: tiene que ser un entero" % resto)
			"barrera", "solo_mano":
				if resto != "si" and resto != "no":
					_hallazgo(hall, n, "ERROR", "`; %s %s`: vale si o no" % [p[0], resto])
			"bioma":
				for b in resto.split(" ", false):
					if not ESTILOS.has(String(b)):
						_hallazgo(hall, n, "ERROR", "`; bioma`: «%s» no es un estilo (valen: %s)" % [b, ", ".join(PackedStringArray(ESTILOS))])
			"necesita":
				for alt in leer_necesita(resto):
					for r in alt:
						if String(r) == "-":
							_hallazgo(hall, n, "ERROR", "`; necesita`: «-» solo significa «nada» como línea entera (`; necesita -`); dentro de una alternativa (`- | …`) se lee como una runa llamada «-» que nadie tiene, así que esa manera no cuenta")
						elif not (GestureLibrary.ELEMENTS.has(String(r)) or GestureLibrary.SIGILS.has(String(r))):
							_hallazgo(hall, n, "ERROR", "`; necesita`: «%s» no es una runa del libro (sellos: %s; glifos: %s)" % [r, ", ".join(GestureLibrary.ELEMENTS), ", ".join(GestureLibrary.SIGILS)])
			"pieza":
				piezas.append([n, p])
			"cueva":
				if p.size() >= 2 and p[1] == "pieza":
					piezas.append([n, p.slice(1)])
					cueva_n[n] = true
			_:
				if not DIRECTIVAS.has(p[0]) and not NOTAS_CONOCIDAS.has(p[0]):
					var parecida: String = _parece_directiva(p[0])
					if parecida != "":
						_hallazgo(hall, n, "AVISO", "directiva desconocida «%s»%s (si es un comentario, no pasa nada)" % [p[0], "" if parecida == "?" else " (¿«%s»?)" % parecida])
	# --- El plano ---
	var desde_mapa: bool = String(e["desde_mapa"]) != ""
	if filas_n.is_empty() and not desde_mapa:
		_hallazgo(hall, 0, "ERROR", "la plantilla no tiene plano (ninguna fila que no empiece por «;»)")
	var estira: bool = String(e["estira"]) == "x"
	var ancho0: int = -1
	for fn in filas_n:
		var fila: String = String(fn[1])
		for i in range(fila.length()):
			if not LETRAS_CONOCIDAS.contains(fila[i]) and fila[i] != "\t":
				_hallazgo(hall, int(fn[0]), "AVISO", "símbolo desconocido «%s» en la columna %d: el juego no le da sentido (queda suelo con esa letra)" % [fila[i], i])
			elif fila[i] == "S":
				_hallazgo(hall, int(fn[0]), "AVISO", "una «S» (inicio del mapa) en una plantilla: el mapa ya pone su inicio")
		var largo: int = fila.rstrip(" ").length() if estira else fila.length()
		if ancho0 < 0:
			ancho0 = largo
		elif largo != ancho0 and not estira:
			_hallazgo(hall, int(fn[0]), "AVISO", "fila de ancho desigual (%d y la primera %d): lo que falta se rellena con espacios («no tocar»)" % [largo, ancho0])
	# El ancho con que se prueban las piezas: el de la plantilla; estirada, el mínimo que admite.
	var tw: int = ancho_de_prueba(e)
	var th: int = int(e["alto"])
	var filas_t: Array = _filas_estiradas(e, tw)
	# --- Las piezas sobre el plano ---
	for pn in piezas:
		var n2: int = int(pn[0])
		var t2: PackedStringArray = _con_comodines(" ".join(pn[1]), tw, th, cueva_n.has(n2)).split(" ", false)
		if t2.size() < 5 or not t2[3].is_valid_int() or not t2[4].is_valid_int() or filas_t.is_empty():
			continue                                     # (el lector del juego, abajo, dice si la casilla no son dos enteros)
		var c: Vector2i = Vector2i(t2[3].to_int(), t2[4].to_int())
		var trampa: bool = (t2[2] == "trampa_dragon" or t2[2] == "trampa_flechas") and not " ".join(t2).contains("exenta=si")
		if c.x < 0 or c.y < 0 or c.x >= tw or c.y >= th:
			_hallazgo(hall, n2, "ERROR", "la pieza «%s» (%d, %d) cae fuera del plano (%d × %d)" % [t2[1], c.x, c.y, tw, th])
			continue
		var ch: String = String(filas_t[c.y])[c.x]
		if ch == "#" and not trampa:
			_hallazgo(hall, n2, "ERROR", "la pieza «%s» (%d, %d) cae sobre una pared «#» (el generador no la estampa)" % [t2[1], c.x, c.y])
		elif trampa and ch != "#":
			_hallazgo(hall, n2, "ERROR", "la trampa de pared «%s» (%d, %d) tiene que ir metida en una «#» (o llevar exenta=si)" % [t2[1], c.x, c.y])
		elif ch == " ":
			_hallazgo(hall, n2, "AVISO", "la pieza «%s» (%d, %d) cae en un hueco «no tocar» del plano: lo que haya ahí depende de la sala" % [t2[1], c.x, c.y])
	var cs: Vector2i = e["cofre_salida"]
	if cs.x >= 0 and not filas_t.is_empty():
		if cs.x >= tw or cs.y >= th or cs.y < 0:
			_hallazgo(hall, _linea_de(lineas, "cofre_salida"), "ERROR", "`; cofre_salida %d %d` cae fuera del plano" % [cs.x, cs.y])
		elif String(filas_t[cs.y])[cs.x] == "#" or String(filas_t[cs.y])[cs.x] == " ":
			_hallazgo(hall, _linea_de(lineas, "cofre_salida"), "ERROR", "`; cofre_salida %d %d` no cae en suelo" % [cs.x, cs.y])
	# --- Las líneas `; pieza` y `; puzle`, con el lector del juego (mismas líneas: los números de línea cuadran) ---
	var normal: PackedStringArray = PackedStringArray()
	var con_cueva: PackedStringArray = PackedStringArray()
	for i in range(lineas.size()):
		var l2: String = String(lineas[i]).replace("\r", "")
		var t3: PackedStringArray = l2.substr(1).strip_edges().split(" ", false) if l2.begins_with(";") else PackedStringArray()
		var es_normal: bool = not t3.is_empty() and (t3[0] == "pieza" or t3[0] == "puzle")
		var es_cueva: bool = t3.size() >= 2 and t3[0] == "cueva" and (t3[1] == "pieza" or t3[1] == "puzle")
		normal.append(_con_comodines(l2, tw, th, false) if es_normal else "")
		con_cueva.append(_con_comodines(l2, tw, th, true) if es_normal else ("; " + _con_comodines(" ".join(t3.slice(1)), tw, th, true) if es_cueva else ""))
	var vistos: Dictionary = {}
	for av in (Puzle3D.parsear("\n".join(normal))["avisos"] as Array):
		vistos[String(av)] = true
		_hallazgo(hall, _n_de_aviso(String(av)), "ERROR", "el juego no la acepta: " + _sin_linea(String(av)))
	for av in (Puzle3D.parsear("\n".join(con_cueva))["avisos"] as Array):
		if not vistos.has(String(av)) and cueva_n.has(_n_de_aviso(String(av))):
			_hallazgo(hall, _n_de_aviso(String(av)), "ERROR", "(estilo cueva) el juego no la acepta: " + _sin_linea(String(av)))
	# --- Coherencia ---
	if String(e["tipo"]) == "salida" and not String(e["activa"]).contains("."):
		_hallazgo(hall, _linea_de(lineas, "tipo"), "AVISO", "`; tipo salida` sin `; activa <pieza>.<señal>`: no se puede enlazar a ninguna barrera")
	if es_combate(e) and ventajas_de_plantilla(texto).is_empty():
		_hallazgo(hall, _linea_de(lineas, "tipo"), "ERROR", "R1 (ventaja de escenario): una sala de combate necesita al menos un elemento que la jugadora pueda usar a su favor (barril, brasero, jarrón, caja, setos `z`, hierba alta `v`, agua `~`, una columna…; ver VENTAJAS_DE_ESCENARIO)")
	if es_lugar(e) and String(e["espejo"]) == "si":
		_hallazgo(hall, _linea_de(lineas, "espejo"), "AVISO", "un lugar no se refleja nunca: `; espejo si` no hace nada")
	hall.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["linea"]) < int(b["linea"]))
	var errores: PackedStringArray = PackedStringArray()
	var avisos: PackedStringArray = PackedStringArray()
	for h in hall:
		var txt: String = "línea %d: %s" % [int(h["linea"]), String(h["texto"])] if int(h["linea"]) > 0 else String(h["texto"])
		if String(h["gravedad"]) == "ERROR":
			errores.append(txt)
		else:
			avisos.append(txt)
	e["errores"] = errores
	e["avisos"] = avisos
	e["hallazgos"] = hall
	return e


## El ancho con que se comprueba la plantilla: el suyo; una franja (`estira x`), el primero de `; prueba anchos` o, sin él, el de una sala corriente
## (ANCHO_FRANJA), y nunca menos de lo que pide (`ancho_min`, la fila más larga).
const ANCHO_FRANJA: int = 7
static func ancho_de_prueba(e: Dictionary) -> int:
	if String(e["estira"]) != "x":
		return int(e["ancho"])
	var tw: int = int(e["ancho_min"])
	for f in e["filas"]:
		tw = maxi(tw, String(f).rstrip(" ").length())
	var anchos: Array = e.get("anchos", [])
	return maxi(tw, int(anchos[0]) if not anchos.is_empty() else ANCHO_FRANJA)


static func _hallazgo(hall: Array, n: int, gravedad: String, texto: String) -> void:
	hall.append({"linea": n, "gravedad": gravedad, "texto": texto})


## El plano de `e` a `tw` columnas, como lo estampa el generador (`estira x`: la cabeza y la última letra repetida). Para comprobar casillas.
static func _filas_estiradas(e: Dictionary, tw: int) -> Array:
	var filas: Array = (e["filas"] as Array).duplicate()
	if String(e["estira"]) != "x":
		return filas
	for i in range(filas.size()):
		var fi: String = String(filas[i]).rstrip(" ")
		if fi == "":
			fi = " "
		filas[i] = fi.substr(0, fi.length() - 1) + fi.substr(fi.length() - 1, 1).repeat(maxi(1, tw - fi.length() + 1))
	return filas


## Los comodines con valores de ejemplo (los mismos que pondría el generador en un nivel «nivel», instancia `cat1`, con la plantilla a `tw` × `th`).
static func _con_comodines(l: String, tw: int, th: int, cueva: bool) -> String:
	return l.replace("$NIVEL", "nivel").replace("$ID", "cat1").replace("$XC-1", str(int((tw - 1) * 0.5) - 1)).replace("$XC+1", str(int((tw - 1) * 0.5) + 1)).replace("$XC", str(int((tw - 1) * 0.5))).replace("$X1", str(tw - 1)).replace("$Y1", str(th - 1)).replace("$MODELO", "modelo=cueva" if cueva else "")


static func _n_de_aviso(av: String) -> int:
	if av.begins_with("línea "):
		var resto: String = av.substr(6)
		return resto.substr(0, resto.find(":")).to_int()
	return 0


static func _sin_linea(av: String) -> String:
	return av.substr(av.find(":") + 1).strip_edges() if av.begins_with("línea ") else av


static func _linea_de(lineas: PackedStringArray, directiva: String) -> int:
	for i in range(lineas.size()):
		var t: PackedStringArray = String(lineas[i]).substr(1).strip_edges().split(" ", false) if String(lineas[i]).begins_with(";") else PackedStringArray()
		if not t.is_empty() and t[0] == directiva:
			return i + 1
	return 0


## ¿La primera palabra de un comentario parece una directiva mal escrita? Devuelve la directiva parecida, "?" si tiene pinta de directiva sin parecerse a
## ninguna (minúsculas con «_»), o "" si es un comentario normal («; La placa…», «; una vez…»).
static func _parece_directiva(w: String) -> String:
	var re: RegEx = RegEx.create_from_string("^[a-z_]+$")
	if re.search(w) == null:
		return ""
	for d in DIRECTIVAS:
		if w.length() >= 3 and d.length() >= 4 and _distancia(w, d) <= 1:
			return d
	return "?" if w.contains("_") else ""


static func _distancia(a: String, b: String) -> int:
	var prev: Array = range(b.length() + 1)
	for i in range(1, a.length() + 1):
		var cur: Array = [i]
		for j in range(1, b.length() + 1):
			cur.append(mini(mini(int(prev[j]) + 1, int(cur[j - 1]) + 1), int(prev[j - 1]) + (0 if a[i - 1] == b[j - 1] else 1)))
		prev = cur
	return int(prev[b.length()])


## Guarda `texto` como la plantilla `id`. "" si se ha guardado; si no, por qué (y no se ha escrito nada): el primer error de `analizar_texto`, un id que no vale
## o un `; catalogo` que dice otro id. Antes de escribir, copia la versión anterior en `dir_copias` (<id>_<fecha>.txt). Después recarga el catálogo.
static func guardar(id: String, texto: String) -> String:
	var re: RegEx = RegEx.create_from_string("^[A-Za-z0-9_]+$")
	if re.search(id) == null:
		return "el id «%s» no vale: solo letras sin acentos, cifras y «_» (es el nombre del archivo)." % id
	var a: Dictionary = analizar_texto(texto)
	if not (a["errores"] as PackedStringArray).is_empty():
		return String(a["errores"][0])
	var dice: String = ""
	for linea in texto.split("\n"):
		var l: String = String(linea).replace("\r", "")
		if l.begins_with("; catalogo ") or l.begins_with(";catalogo "):
			dice = l.substr(l.find("catalogo") + 8).strip_edges()
	if dice != "" and dice != id:
		return "el texto dice `; catalogo %s` y se quiere guardar como «%s»: tienen que ser el mismo." % [dice, id]
	var ruta: String = String(todos().get(id, {}).get("archivo", carpeta + id + ".txt"))
	if FileAccess.file_exists(ruta):
		DirAccess.make_dir_recursive_absolute(dir_copias)
		var sello: String = Time.get_datetime_string_from_system(false, false).replace("-", "").replace(":", "").replace("T", "_")
		var copia: String = dir_copias + "%s_%s.txt" % [id, sello]
		var k: int = 1
		while FileAccess.file_exists(copia):
			k += 1
			copia = dir_copias + "%s_%s_%d.txt" % [id, sello, k]
		var fc: FileAccess = FileAccess.open(copia, FileAccess.WRITE)
		if fc == null:
			return "no se ha podido hacer la copia de la versión anterior en %s: no se guarda." % copia
		fc.store_string(FileAccess.get_file_as_string(ruta))
		fc.close()
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return "no se ha podido escribir %s." % ruta
	f.store_string(texto)
	f.close()
	recargar()
	return ""


# =====================================================================================================================
#  3/12 · FACETAS PARA FILTRAR (docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md, paso 5: «ningún filtro escala si las plantillas no traen los datos por los que
#  filtrar»). Se DEDUCEN de cada plantilla al cargar el catálogo (la primera vez que se piden; `recargar` las vuelve a deducir) y NO se escriben en los .txt.
#  `facetas(e)` → {
#     tamano: [ancho, alto]            el plano de la plantilla (un lugar `desde_mapa`, el de su recorte en el mapa de origen; una franja `estira x`, su ancho de serie)
#     elementos: [sello…]              los sellos (GestureLibrary.ELEMENTS) que pide `; necesita` en cualquiera de sus maneras; «ninguno» si alguna manera no pide
#                                      ningún sello (o no hay `; necesita`, o es «-»). Los glifos (flecha, línea…) no son elementos.
#     familia: [familia…]              por los tipos de pieza, las letras del plano y algunas claves (FAMILIAS_POR_PIEZA / _POR_LETRA / _POR_CLAVE); «otra» si nada
#     bioma: [estilo…]                 de `; bioma`; «sin indicar» sin la línea (entonces el reparto la pone en cualquier estilo)
#     dificultad: «1»…«5»              de `; dificultad`; «sin indicar» sin la línea
#     validacion, tipo: texto          como en la plantilla (`tipo`: premio, paso, salida, combate, lugar)
#     solo_mano, lugar: «si» | «no»
#  }
#  `valores_de_faceta(nombre)` → {valor: nº de plantillas}. Una plantilla sin dato cuenta como «sin indicar» (nunca desaparece de un filtro). En las facetas de UN
#  valor (tamano, dificultad, validacion, tipo, solo_mano, lugar) la suma es el total de plantillas; en las de VARIOS (elementos, familia, bioma) cada plantilla
#  cuenta en todos los suyos, así que suma lo mismo o más.
# =====================================================================================================================

const FACETAS: Array[String] = ["tamano", "elementos", "familia", "bioma", "dificultad", "validacion", "tipo", "solo_mano", "lugar"]
const FACETAS_DE_VARIOS: Array[String] = ["elementos", "familia", "bioma"]
const SIN_INDICAR: String = "sin indicar"
## Tipo de pieza (`; pieza <id> <tipo>`, escenas/puzle.gd) → familia. Una plantilla tiene todas las familias de sus piezas. El cofre, el decorado y lo que no
## está aquí no dan familia (casi todas llevan cofre: no distingue nada).
const FAMILIAS_POR_PIEZA: Dictionary = {
	"brasero": "braseros", "contador": "braseros",
	"cuenca": "agua/cauce", "manantial": "agua/cauce", "nivel": "agua/cauce", "compuerta": "agua/cauce", "balsa": "agua/cauce", "molino": "agua/cauce",
	"tinaja": "agua/cauce", "tinaja_fragil": "agua/cauce", "condensador": "agua/cauce", "liquidos": "agua/cauce",
	"vagoneta": "vagonetas", "aguja": "vagonetas",
	"roca_empujable": "empuje/bloques", "bloque": "empuje/bloques",
	"pulsador": "placas",
	"puerta": "puertas/rejas",
	"atril": "enemigos/combate",       # 5/12: el atril de préstamo solo sale en salas de combate (no es ventaja de escenario: R1 no lo cuenta)
	"vigia": "enemigos/combate", "cerrojo": "enemigos/combate", "limo": "enemigos/combate", "chaman": "enemigos/combate", "druida": "enemigos/combate", "golem": "enemigos/combate",
	"mouro": "enemigos/combate", "gatopedro": "enemigos/combate", "verraco": "enemigos/combate", "asesino": "enemigos/combate", "loberno": "enemigos/combate", "goblin_escudo": "enemigos/combate",
	"goblin": "enemigos/combate", "hondero": "enemigos/combate", "goblin_coraza": "enemigos/combate", "compana": "enemigos/combate", "elemental_jefe": "enemigos/combate", "dragon_jefe": "enemigos/combate", "coca": "enemigos/combate",
	"trampa_dragon": "trampas", "trampa_flechas": "trampas", "mecanismo": "trampas", "respiradero": "trampas", "nube_veneno": "trampas",
	"cristal": "cristales/receptores", "receptor": "cristales/receptores", "prisma": "cristales/receptores", "veta": "cristales/receptores",
	"geoda": "cristales/receptores", "emisor": "cristales/receptores", "estatuas": "cristales/receptores", "nexo": "cristales/receptores",
	"seto": "raíces/naturaleza", "bancal": "raíces/naturaleza", "arbol": "raíces/naturaleza", "colmena": "raíces/naturaleza", "nido": "raíces/naturaleza",
	"lava": "lava",
	"puente": "puentes/cuerdas", "cuerda": "puentes/cuerdas",
	"ascensor": "puentes/cuerdas",   # 20/12: ascensor de contrapeso (objetos/plataforma_contrapeso_3d.gd)
	"colgante": "puentes/cuerdas",   # 10/12: pesos colgantes (objetos/peso_colgante_3d.gd): cesta, cubo, contrapeso, balanza colgados de una cuerda
	"muro": "muros rompibles", "pared_hueca": "muros rompibles", "columna": "muros rompibles", "estalagmita": "muros rompibles",
	"barril": "barriles", "barril_almacen": "barriles",
	"secuencia": "secuencias", "mural": "secuencias",
	"muestrario": "muestrario",
}
## Letra del plano → familia (las letras de suelo —`g`, `R`, `,`, `v`, `b`— no dan familia: `R` es losa o basalto, con lava o sin ella).
const FAMILIAS_POR_LETRA: Dictionary = {"T": "braseros", "c": "agua/cauce", "~": "agua/cauce", "W": "enemigos/combate", "A": "enemigos/combate", "z": "raíces/naturaleza"}
## `clave=valor` de una pieza → familia (lo que el tipo solo no dice: un bloque de hielo).
const FAMILIAS_POR_CLAVE: Dictionary = {"material=hielo": "hielo"}

static var _facetas_cache: Dictionary = {}


## Las facetas deducidas de una plantilla del catálogo (ver la cabecera de esta sección). Con caché por id para las del catálogo cargado.
static func facetas(e: Dictionary) -> Dictionary:
	var id: String = String(e.get("id", ""))
	if _facetas_cache.has(id) and is_same(todos().get(id), e):
		return _facetas_cache[id]
	var res: Dictionary = _deducir_facetas(e)
	if is_same(todos().get(id), e):
		_facetas_cache[id] = res
	return res


static func _deducir_facetas(e: Dictionary) -> Dictionary:
	var filas: Array = e.get("filas", [])
	var lineas: Array = (e.get("lineas", []) as Array) + (e.get("lineas_cueva", []) as Array)
	var tam: Array = [int(e.get("ancho", 0)), int(e.get("alto", 0))]
	if es_lugar(e) and String(e.get("desde_mapa", "")) != "":
		var r: Dictionary = resolver_lugar(e)           # el plano y las líneas del lugar salen de su mapa de origen
		if String(r.get("error", "")) == "":
			filas = r.get("filas", filas)
			lineas = r.get("lineas", lineas)
			tam = [int(r.get("ancho", 0)), int(r.get("alto", 0))]
			if tam[0] == 0 and not filas.is_empty():
				tam = [String(filas[0]).length(), filas.size()]
	# Elementos: los sellos de cada manera de resolverla.
	var elementos: Array = []
	var nec: Array = e.get("necesita", [])
	if nec.is_empty():
		elementos.append("ninguno")
	for una in nec:
		var con_sello: bool = false
		for runa in una:
			if GestureLibrary.ELEMENTS.has(String(runa)):
				con_sello = true
				if not elementos.has(String(runa)):
					elementos.append(String(runa))
		if not con_sello and not elementos.has("ninguno"):
			elementos.append("ninguno")
	# Familia: piezas, letras del plano y claves.
	var familia: Array = []
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "pieza":
			var f: String = String(FAMILIAS_POR_PIEZA.get(t[2], ""))
			if f != "" and not familia.has(f):
				familia.append(f)
			for k in range(5, t.size()):
				var fk: String = String(FAMILIAS_POR_CLAVE.get(t[k], ""))
				if fk != "" and not familia.has(fk):
					familia.append(fk)
	for fila in filas:
		for ch in String(fila):
			var fl: String = String(FAMILIAS_POR_LETRA.get(ch, ""))
			if fl != "" and not familia.has(fl):
				familia.append(fl)
	if familia.is_empty():
		familia.append("otra")
	var bioma: Array = (e.get("bioma", []) as Array).duplicate()
	if bioma.is_empty():
		bioma.append(SIN_INDICAR)
	var dif: int = int(e.get("dificultad", 0))
	return {"tamano": tam, "elementos": elementos, "familia": familia, "bioma": bioma, "dificultad": str(dif) if dif >= 1 and dif <= 5 else SIN_INDICAR,
		"validacion": String(e.get("validacion", "pendiente")), "tipo": String(e.get("tipo", "premio")), "solo_mano": "si" if bool(e.get("solo_mano", false)) else "no",
		"lugar": "si" if es_lugar(e) else "no"}


## El valor (o valores) de una faceta como claves de recuento: el tamaño, «ancho×alto»; las de varios valores, cada uno.
static func _valores_de(fc: Dictionary, nombre: String) -> Array:
	var v: Variant = fc.get(nombre, SIN_INDICAR)
	if nombre == "tamano":
		return ["%d×%d" % [int(v[0]), int(v[1])]]
	if v is Array:
		return (v as Array).duplicate() if not (v as Array).is_empty() else [SIN_INDICAR]
	return [String(v)]


## Cuántas plantillas del catálogo hay con cada valor de la faceta `nombre` ({valor: n}), para que la biblioteca enseñe «Fuego · 23». Las que no tienen el dato
## salen en «sin indicar» (así el filtro «solo con dificultad» enseña cuántas se quedarían fuera antes de vaciar la lista). {} si la faceta no existe.
static func valores_de_faceta(nombre: String) -> Dictionary:
	var res: Dictionary = {}
	if not FACETAS.has(nombre):
		return res
	var cat: Dictionary = todos()
	var ids: Array = cat.keys()
	ids.sort()
	for id in ids:
		for v in _valores_de(facetas(cat[id]), nombre):
			res[v] = int(res.get(v, 0)) + 1
	return res


## ¿Pasa la plantilla un filtro de facetas? `filtro` = {faceta: [valores aceptados]} (una faceta vacía o ausente no filtra; entre facetas, todas; dentro de una,
## cualquiera). Para la biblioteca de la interfaz.
static func pasa_facetas(e: Dictionary, filtro: Dictionary) -> bool:
	var fc: Dictionary = facetas(e)
	for nombre in filtro:
		var aceptados: Array = filtro[nombre] if filtro[nombre] is Array else [filtro[nombre]]
		if aceptados.is_empty():
			continue
		var alguno: bool = false
		for v in _valores_de(fc, String(nombre)):
			alguno = alguno or aceptados.has(v)
		if not alguno:
			return false
	return true
