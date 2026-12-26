extends RefCounted
class_name AguaSim3D
## AGUA CON VOLUMEN (Fase 11, 12/10). Lo escribe el Juego; el dibujo es del Pipeline (lee `imagen()` / `textura()`).
##
## Qué es: el agua deja de ser una letra «~» con un plano encima y pasa a ser una CANTIDAD por trocito de suelo que se
## mueve sola: baja por las pendientes, llena los huecos hasta el borde, se nivela, se para contra la tierra y el hielo, y
## sigue la corriente. Modelo de «tuberías virtuales» (O'Brien y Hodgins 1995; Mei, Decaudin y Hu, «Fast Hydraulic Erosion
## Simulation and Visualization on GPU», 2007): cada trocito empuja agua a sus 4 vecinos según la diferencia de ALTURA DE
## SUPERFICIE (suelo + agua), con un poco de inercia. Es lo mínimo que da las tres cosas que pidió Pablo: que llenarse sea de
## verdad, que el agua ocupe su sitio (un hoyo se llena hasta el borde y no más) y que se note como un fluido (sale con
## fuerza, rebosa, se calma).
##
## Por qué este modelo y no partículas (EasyFluidSim) ni el océano por FFT (Godot-RealisticEnvironments):
##   - Partículas: dan salpicaduras bonitas pero no un nivel de agua que el juego pueda preguntar («¿esta casilla es agua?»,
##     «¿cuánta?»). Se quedan para el DIBUJO de chorros y salpicaduras (Pipeline).
##   - FFT/iWave: olas de mar abierto, cómputo en GPU y Godot 4.8. Aquí el agua es poca y está en casillas.
##   - Tuberías: el estado es una rejilla de números (se guarda, se mide y se prueba en headless), conserva el volumen
##     exactamente y es estable con cualquier paso de tiempo gracias al recorte K (no puede salir más agua de la que hay).
##
## Escala: la rejilla del agua es más fina que la de juego: `sub` × `sub` trocitos por casilla de 2,3 u (sub = 3 → 0,77 u).
## El juego sigue preguntando por CASILLAS (`profundidad_casilla`, `es_agua_casilla`); el dibujo usa los trocitos.
##
## Uso (el Lanzador o las reglas del nivel):
##   var agua := AguaSim3D.new()
##   agua.configurar(ancho, alto, 3, 2.3, func(c): return y_del_suelo(c), func(c): return es_pared(c))
##   agua.llenar_casilla(c, y_superficie)       # el río del mapa al arrancar
##   agua.fuente_en(c, 0.6)                      # surtidor: 0,6 u³/s mientras no se quite
##   agua.anadir(pos_mundo, volumen, radio)      # hechizo de agua
##   agua.quitar(pos_mundo, volumen, radio)      # fuego que evapora
##   agua.helar_casilla(c, true)                 # hielo: el agua se queda quieta
##   agua.solidificar_casilla(c, true)           # bloque de tierra: tapa y aparta el agua
##   agua.pared_entre(c, Vector2i(1, 0), true)   # 26/11: pared en la frontera entre dos casillas (un recipiente de verdad); `paredes_casilla` por varios lados
##   agua.limitar_paso(c, 0.8)                   # 26/11: la casilla (una compuerta) deja salir como mucho 0,8 u³/s; `quitar_limite(c)`
##   en _physics_process: agua.paso(delta); for cambio in agua.cambios(): ...   # casillas que pasan a agua / a seco
##
## Unidades: las del mundo (u). Volumen en u³. Caudal en u³/s. Alturas en Y del mundo.

## --- Ajustables ---
const G: float = 9.8                    ## gravedad de las tuberías. Más alta = el agua corre más rápido
const AMORTIGUA: float = 0.74           ## lo que queda del caudal tras 1 s sin empuje (1 = sin rozamiento). Baja → se calma antes
const PASO_FIJO: float = 1.0 / 30.0     ## la simulación avanza en pasos fijos (30 por segundo) aunque los fotogramas no lo sean
const MAX_PASOS: int = 4                ## si un fotograma tarda mucho no se intentan más de estos pasos (evita la espiral)
const PROF_MIN: float = 0.0005          ## por debajo de esto un trocito está seco
const PROF_CHARCO: float = 0.03         ## agua tan fina que el suelo la absorbe (deja la casilla «mojada»)
const RETIENE: float = 0.03             ## lámina que el suelo retiene y no corre (tensión superficial, en pequeño). Sin esto
                                        ## un manantial se extiende en una película de milímetros por todo un llano y el suelo
                                        ## se la bebe entera: el agua no llega a ningún sitio (medido en el laboratorio, 12/10)
const ABSORBE: float = 0.02             ## u por segundo que el suelo se bebe de una lámina fina
const UMBRAL_AGUA: float = 0.25         ## profundidad media (u) a partir de la cual una CASILLA es agua para el juego
const UMBRAL_NADO: float = 0.55         ## y a partir de la cual se nada
const DURA_HIELO: float = EstadosSuelo3D.DURA["helada"]    ## s que dura el hielo de un hechizo si nadie lo funde antes (11.12). C2 (3/11): NO es un valor propio, es el reloj oficial (`EstadosSuelo3D.DURA`)
## 16/11 (Pablo: «ocupa casi todo el mapa, que muera antes; expansión más lenta; las casillas alcanzadas empapadas más tiempo»). AGUA DE HECHIZO = la que echa `HechizoVivo._materia_liquido` en casillas sin manantial
## (`marcar_hechizo`) y todo lo que de ella se escurre a trocitos vecinos (la marca viaja con el agua en `_paso`). Criterio, el más simple y seguro: SOLO esa agua cambia; el agua de los puzles (fuentes, tinajas,
## cauces con nivel fijo, pilas) nunca lleva la marca, y el agua de un hechizo que llena un hueco (más de HZ_PELICULA u de lámina) tampoco se absorbe. La película fina (≤ HZ_PELICULA) se bebe el suelo deprisa
## (ABSORBE_HZ) y la marca se borra al secarse el trocito; mientras fluye lo hace más despacio (HZ_FRENO), para que se vea avanzar y frenar; y el suelo que moja queda empapado SECA_HECHIZO s (no SECA_EN: ese
## lo leen EstadosSuelo3D y las pruebas).
const HZ_PELICULA: float = 0.05         ## u: por debajo de esta lámina el agua de hechizo se absorbe
const ABSORBE_HZ: float = 0.012          ## u/s que bebe el suelo de esa lámina
const HZ_FRENO: float = 0.55            ## factor del empuje del agua de hechizo (1 = como el resto del agua)
const SECA_HECHIZO: float = 20.0        ## s que queda empapado el suelo que mojó un hechizo
const SECA_EN: float = 20.0             ## s que tarda en secarse un trocito desde que se queda sin agua (estado «mojado»)
## --- W0 (19/10, PLAN_TRES_FRENTES §3): lo que el dibujo necesita y la simulación no exponía. NO cambian el agua: solo la describen. ---
const UMBRAL_CAIDA: float = 0.5         ## u de salto de superficie entre un trocito y el vecino al que le corre agua a partir del cual es CASCADA (un nivel de tierra = 1,035 u)
const MAX_RECIPIENTE: int = 20000       ## trocitos que explora `recipiente` antes de darlo por «abierto» (sin fondo: un llano, el mar)
const EVENTO_ENTRA: int = 1             ## entra agua (hechizo de agua, cubo que se vuelca)
const EVENTO_HIELO_ROTO: int = 2        ## un trocito de hielo se suelta (por tiempo o por fuego)
const EVENTO_EVAPORA: int = 3           ## el fuego quita agua
const EVENTO_HIELA: int = 4             ## un hechizo de hielo hiela agua
const VOLUMEN_EVENTO_REF: float = 1.0   ## u³ que dan intensidad 1 a un evento de entrada
const VIDA_EVENTO: float = 1.0          ## s que un evento sin consumir sigue contando (el dibujo debe leerlos antes; después se tiran)

var ancho: int = 0                      ## en casillas
var alto: int = 0
var sub: int = 3                        ## trocitos por lado de casilla
var lado_casilla: float = 2.3
var l: float = 2.3 / 3.0                ## lado de un trocito (u)
var w: int = 0                          ## trocitos de ancho (ancho * sub)
var h: int = 0

var suelo := PackedFloat32Array()       ## Y del suelo por trocito
var prof := PackedFloat32Array()        ## profundidad del agua por trocito (u)
var caudal := PackedFloat32Array()      ## 4 por trocito: 0 izquierda (-x), 1 derecha (+x), 2 arriba (-z), 3 abajo (+z); u³/s
var cerrado := PackedByteArray()        ## 1 = pared o tierra (no hay agua ni pasa)
var helado := PackedByteArray()         ## 1 = hielo (el agua está pero no se mueve). Por TROCITO (11.12)
var hielo_t := PackedFloat32Array()     ## segundos que le quedan al hielo del trocito (al llegar a 0 se suelta solo)
var hielo_ini := PackedFloat32Array()   ## segundos con los que se heló: sirve para saber qué fracción le queda (textura_hielo)
var fijo := PackedFloat32Array()        ## Y de superficie que se mantiene (río que no se vacía); -INF = no
var fuente := PackedFloat32Array()      ## u³/s que entran en el trocito
var absorbido_hz: float = 0.0           ## u³ de agua de HECHIZO que ha bebido el suelo (ABSORBE normal y la de HZ_PELICULA): para las pruebas, el agua echada = la que hay + esta
## --- BALANCE DE VOLUMEN (2/12). Contabilidad de TODO sitio que escribe `prof` fuera del movimiento entre trocitos (que conserva). Acumulados en u³ (float de 64 bits), sumados por paso
## desde variables locales. Se miden con la diferencia de lo ALMACENADO (float32), así que la cuenta es exacta salvo el redondeo de float32 del propio movimiento. NO cambian la simulación.
## Convención: `bal_fuentes`, `bal_fijo`, `bal_anadido`, `bal_restos` y `bal_estable` son variaciones NETAS firmadas (+ crea, − destruye); `bal_quitado` y `bal_absorbido` son lo que SALIÓ (positivo).
## Se leen con `balance()`: presente = referencia + entradas − salidas (descuadre ≈ 0). Ver `reiniciar_balance`.
var bal_fuentes: float = 0.0            ## lo que de verdad entró (o salió) por `fuente` en `_paso`, con el recorte a 0
var bal_anadido: float = 0.0            ## `anadir` y `llenar_casilla` (esta puede restar si baja el nivel)
var bal_quitado: float = 0.0            ## `quitar`
var bal_fijo: float = 0.0               ## neto creado/destruido por niveles fijos (`fijar_nivel`)
var bal_absorbido: float = 0.0          ## TODA la absorción del suelo (normal y de hechizo); `absorbido_hz` es solo la de hechizo y se mantiene aparte
var bal_restos: float = 0.0             ## limpiezas por debajo de PROF_MIN (−) y recorte de negativos (+)
var bal_estable: float = 0.0            ## lo que crea o destruye la mezcla de los vasos estables (debe quedar ≈ 0: solo redondeo de float32)
var _bal_ref: float = 0.0               ## volumen de referencia (`reiniciar_balance`)
var hz := PackedByteArray()             ## 1 = agua de hechizo (ver HZ_PELICULA); por trocito
var mojado := PackedFloat32Array()      ## segundos que le quedan al trocito para secarse (0 = seco); estado «mojado» del suelo
var vecinos := PackedInt32Array()       ## 4 por trocito, el índice del vecino o -1 (borde); se calcula una vez
## 26/11: PAREDES ENTRE TROCITOS. 4 por trocito (mismo índice que `caudal`: 0 −x, 1 +x, 2 −z, 3 +z); 1 = ese borde no deja pasar agua aunque los dos trocitos estén abiertos y a
## distinta altura. Siempre SIMÉTRICO (si i→j está bloqueado, j→i también). Lo escriben `pared_entre` / `paredes_casilla`. Ver su comentario.
var pared_borde := PackedByteArray()

var _acumulado: float = 0.0
var _limites: Dictionary = {}           ## Vector2i -> u³/s: casillas con LÍMITE DE CAUDAL de salida (ver `limitar_paso`)
var _rampas: Array = []                 ## manantiales que suben poco a poco: [{c: Vector2i, v: u³/s ganados por segundo, t: s que faltan}]
var _topes: Dictionary = {}             ## Vector2i -> u³ que le quedan por echar a un manantial FINITO (una tinaja): al llegar a 0 se apaga
var _cerrar_tras_paso: Array[Vector2i] = []   ## manantiales finitos que echan su resto en este paso y se cierran al acabarlo (MS-235)
var _agotadas: Array = []               ## casillas cuyo manantial finito se ha agotado desde la última vez que alguien preguntó
var _x0: int = 0                        ## caja (en trocitos) donde hay agua, fuentes o suelo mojado; vacía si _x1 < _x0
var _x1: int = -1
var _y0: int = 0
var _y1: int = -1
var _trabajo := Rect2i()                 ## la caja (con margen) que recorrió el último paso: allí puede haber cambiado algo
var _era_agua := PackedByteArray()      ## por casilla: 1 si en el último aviso era agua
var _cambios: Array = []                ## [{c: Vector2i, agua: bool}] desde la última llamada a cambios()
var _img: Image = null
## 6/12 (optimización): `imagen()` guarda sus datos y solo rehace la caja de trocitos que ha cambiado desde la última vez (antes recorría la rejilla
## entera 12 veces por segundo: 6–13 ms). Todo lo que escribe `suelo`, `prof` o `caudal` desde DENTRO de esta clase marca su trocito (`_ensuciar`).
## Quien los escriba desde fuera a mano (pruebas, laboratorios) tiene que llamar a `invalidar_imagen()`.
var _img_datos := PackedFloat32Array()
var _img_todo: bool = true              ## la próxima imagen se rehace entera (rejilla nueva o `invalidar_imagen`)
var _sx0: int = 0                       ## caja sucia (en trocitos) desde la última imagen; vacía si _sx1 < _sx0
var _sx1: int = -1
var _sy0: int = 0
var _sy1: int = -1
## 13/12 (tirón del agua en los bosques): además de la caja, el TRAMO sucio de cada fila. Dos fuentes alejadas daban una caja sucia de medio
## mapa (29.000 trocitos para 30 cambiados, en BosqueProto02); por filas se rehace solo lo que rodea a cada una. Vacío si lo > hi.
var _sf_lo := PackedInt32Array()
var _sf_hi := PackedInt32Array()
static var COMPROBAR_IMAGEN: bool = false   ## pruebas: cada `imagen()` se compara con la calculada entera y avisa si difieren
## 6/12 (optimización del paso): por fila, el tramo de trocitos ACTIVOS tras el último paso y el de los que alguien ha tocado desde fuera
## (`_pendiente`). El paso solo recorre esos tramos dentro de su caja. Vacío si lo > hi.
var _act_lo := PackedInt32Array()
var _act_hi := PackedInt32Array()
var _pend_lo := PackedInt32Array()
var _pend_hi := PackedInt32Array()
## 7/12 (MS-221, paso 2): AGUA DORMIDA. Un trocito con agua que lleva DORMIR_PASOS pasos quieto (su superficie a menos de DORMIR_DH de la de
## cada vecino con el que puede intercambiar agua, y casi sin caudal) se DUERME: el paso deja de recorrerlo y su caudal queda a 0. Se despierta
## (`_despertar`) cuando un vecino despierto ve entre los dos una diferencia de nivel mayor que DORMIR_DH, o cuando alguien de fuera toca él o
## a sus vecinos (echar o quitar agua, hielo, tierra, paredes, fuentes, niveles: todo pasa por `_pendiente` o `_ensuciar`). El agua que le entra
## dormido se queda en él (el volumen se conserva igual) y, si sube más de DORMIR_DH, el vecino lo despierta. Esto SÍ cambia los resultados un
## poco frente a antes (el agua deja de nivelarse con diferencias de menos de DORMIR_DH): `DORMIR = false` vuelve exactamente a lo de antes.
## No se duermen: fuentes, hielo, láminas que el suelo se bebe, agua de vasos estables. Los niveles fijos sí.
static var DORMIR: bool = true
const DORMIR_DH: float = 0.001          ## u de diferencia de superficie con un vecino que se tolera dormido (el umbral de agua de una casilla es 0,25 u)
const DORMIR_DV: float = 2.0e-5         ## u de profundidad por paso que puede mover su caudal para contar como quieto
const DORMIR_PASOS: int = 30            ## pasos seguidos quieto antes de dormirse (1 s)
var dormido := PackedByteArray()        ## 1 = trocito dormido
var _quieto := PackedByteArray()        ## pasos seguidos que lleva quieto (hasta DORMIR_PASOS)
var _n_dormidos: int = 0
var _dx0: int = 0                       ## caja de los trocitos que se han dormido (para que la caja de trabajo siga abarcando su agua); vacía si _dx1 < _dx0
var _dx1: int = -1
var _dy0: int = 0
var _dy1: int = -1
var _en_paso: bool = false
var _despiertos := PackedInt32Array()   ## despertados dentro de `_paso`: se meten en la caja y en lo pendiente al final
var _tex: ImageTexture = null
var _hielo_vivo: bool = false           ## ¿hubo hielo desde la última imagen? Si no, textura_hielo no recorre nada
var _hielo_sucias: Dictionary = {}      ## casillas cuyo hielo ha cambiado desde la última llamada a cambios_hielo()
var _hielo_estado := PackedByteArray()  ## por casilla: 1 si en el último aviso estaba helada
var _tex_hielo: ImageTexture = null
var _eventos: Dictionary = {}           ## trocito -> Vector3(tipo, intensidad 0..1, instante): lo último que pasó ahí (uno por trocito: el último gana)
var _t: float = 0.0                     ## segundos de simulación (para la vida de los eventos)
var _img_eventos: Image = null
var _tex_eventos: ImageTexture = null
var _img_eventos_vacia: bool = false
var _tex_caida: ImageTexture = null
var _img_hielo: Image = null
var _estrechos: Dictionary = {}         ## Vector2i -> Array de Vector2i: casillas «estrechas» (canal) y los lados que abren; ver abrir_solo
var _formas: Dictionary = {}            ## Vector2i -> Array de Vector2i: los trocitos (sx, sy) que quedan abiertos en una casilla de forma libre; ver abrir_trocitos
var _suelo_de: Callable
var _pared_de: Callable


## Prepara la rejilla. `suelo_y(c: Vector2i) -> float` da la Y del suelo de una casilla; `pared(c) -> bool` si no deja pasar
## agua (árboles del borde, muros, rocas). Se leen una vez; si cambian, `refrescar_casilla(c)`.
func configurar(p_ancho: int, p_alto: int, p_sub: int, p_lado: float, suelo_y: Callable, pared: Callable) -> void:
	ancho = p_ancho
	alto = p_alto
	sub = maxi(1, p_sub)
	lado_casilla = p_lado
	l = lado_casilla / float(sub)
	w = ancho * sub
	h = alto * sub
	var n: int = w * h
	suelo.resize(n)
	prof.resize(n)
	prof.fill(0.0)
	caudal.resize(n * 4)
	caudal.fill(0.0)
	pared_borde.resize(n * 4)
	pared_borde.fill(0)
	_limites.clear()
	cerrado.resize(n)
	cerrado.fill(0)
	helado.resize(n)
	helado.fill(0)
	hielo_t.resize(n)
	hielo_t.fill(0.0)
	hielo_ini.resize(n)
	hielo_ini.fill(0.0)
	_hielo_estado.resize(ancho * alto)
	_hielo_estado.fill(0)
	_hielo_sucias.clear()
	_hielo_vivo = false
	_estrechos.clear()
	_formas.clear()
	_rampas.clear()
	fijo.resize(n)
	fijo.fill(-INF)
	fuente.resize(n)
	fuente.fill(0.0)
	mojado.resize(n)
	mojado.fill(0.0)
	hz.resize(n)
	hz.fill(0)
	vecinos.resize(n * 4)
	for i in range(n):
		for k in range(4):
			vecinos[i * 4 + k] = _vecino(i % w, i / w, k)
	_x0 = w
	_x1 = -1
	_y0 = h
	_y1 = -1
	_era_agua.resize(ancho * alto)
	_era_agua.fill(0)
	_suelo_de = suelo_y
	_pared_de = pared
	_vasos.clear()
	_vaso_masc.resize(n)
	_pozo_masc.resize(n)
	_pozo_masc.fill(0)
	_vaso_masc.fill(0)
	_vasos_sucios = false
	_img_todo = true
	_sf_lo.resize(h)
	_sf_lo.fill(w)
	_sf_hi.resize(h)
	_sf_hi.fill(-1)
	_act_lo.resize(h)
	_act_lo.fill(w)
	_act_hi.resize(h)
	_act_hi.fill(-1)
	_pend_lo.resize(h)
	_pend_lo.fill(w)
	_pend_hi.resize(h)
	_pend_hi.fill(-1)
	dormido.resize(n)
	dormido.fill(0)
	_quieto.resize(n)
	_quieto.fill(0)
	_n_dormidos = 0
	_dx0 = w
	_dx1 = -1
	_dy0 = h
	_dy1 = -1
	for cy in range(alto):
		for cx in range(ancho):
			refrescar_casilla(Vector2i(cx, cy))
	reiniciar_balance()


## Vuelve a leer el suelo y la pared de una casilla (al levantar o deshacer tierra, al romper un muro…).
func refrescar_casilla(c: Vector2i) -> void:
	if not _dentro_casilla(c):
		return
	var y: float = float(_suelo_de.call(c)) if _suelo_de.is_valid() else 0.0
	var es_pared: bool = bool(_pared_de.call(c)) if _pared_de.is_valid() else false
	for i in _trozos(c):
		suelo[i] = y
		_ensuciar(i)
		_poner_cerrado(i, es_pared)
	if not es_pared and _estrechos.has(c):
		_aplicar_estrecho(c)                     # un canal sigue siendo estrecho aunque se vuelva a leer su suelo
	_vasos_sucios = true                         # el suelo de un vaso estable ha podido cambiar (ver `vaso_estable`)


## --- Lo que el juego hace al agua ---

## Pone agua en una casilla hasta la superficie `y_sup` (el río del mapa al arrancar). No toca las paredes.
func llenar_casilla(c: Vector2i, y_sup: float) -> void:
	var dv: float = 0.0
	for i in _trozos(c):
		if cerrado[i] == 0:
			var antes: float = prof[i]
			prof[i] = maxf(0.0, y_sup - suelo[i])
			dv += prof[i] - antes
			_incluir(i)
	bal_anadido += dv * l * l
	_avisar_casilla(c)


## Mantiene la superficie de esa casilla en `y_sup` (un río que entra y sale del nivel no se vacía). NAN/-INF lo quita.
func fijar_nivel(c: Vector2i, y_sup: float) -> void:
	_vasos_sucios = true                         # un vaso estable con nivel fijo dentro no es válido (se avisa al refrescar)
	for i in _trozos(c):
		fijo[i] = y_sup
		_incluir(i)


## Deja una casilla como CANAL ESTRECHO (12/10, canal de la tinaja): abiertos solo el trocito central y, por cada lado `d` de
## `lados` (Vector2i: (1,0), (-1,0), (0,1), (0,-1)), el trocito del borde de ese lado; los demás se cierran. Con sub = 3 son
## (1,1) y (1,1)+d. POR QUÉ: el canal de piedra tiene un cajón estrecho de ~0,8 u, no ocupa la casilla entera; con los 9 trocitos
## abiertos el agua se extendía por toda ella y la lámina quedaba a 0,13 u, por debajo del borde de la pieza. Estrecho, el agua
## sube a la altura de la piedra y solo sale por los lados que la pieza abre.
## `aplicar = false` solo RECUERDA la forma (para cuando el canal está sellado y aún no se abre): la forma se aplica la próxima vez
## que la casilla se abra (`solidificar_casilla(c, false)`) o se relea (`refrescar_casilla`). El agua que hubiera en los trocitos
## que se cierran se reparte entre los abiertos (lo hace `_poner_cerrado`).
func abrir_solo(c: Vector2i, lados: Array, aplicar: bool = true) -> void:
	if not _dentro_casilla(c):
		return
	_estrechos[c] = lados.duplicate()
	if aplicar:
		_aplicar_estrecho(c)


## 24/10 (cascada de C2 con pilares): como `abrir_solo` pero eligiendo QUÉ trocitos (sx, sy; 0..sub-1) quedan abiertos, no «el central y los de los lados». Así una casilla puede abrir sus
## tercios de los extremos y cerrar el del medio (un pilar de roca entre dos cortinas). Los demás se cierran; `aplicar = false` solo recuerda la forma (ver `abrir_solo`).
func abrir_trocitos(c: Vector2i, trocitos: Array, aplicar: bool = true) -> void:
	if not _dentro_casilla(c):
		return
	_estrechos[c] = []
	_formas[c] = trocitos.duplicate()
	if aplicar:
		_aplicar_estrecho(c)


## Vuelve a ser una casilla normal (los 9 trocitos según su pared).
func quitar_estrecho(c: Vector2i) -> void:
	_estrechos.erase(c)
	_formas.erase(c)
	refrescar_casilla(c)


func _aplicar_estrecho(c: Vector2i) -> void:
	var lados: Array = _estrechos.get(c, [])
	var m: int = sub / 2
	var abiertos := {}
	if _formas.has(c):
		for q in (_formas[c] as Array):
			abiertos[q] = true
		lados = []
	else:
		abiertos[Vector2i(m, m)] = true
	for d in lados:
		var q: Vector2i = Vector2i(m, m) + (d as Vector2i)
		if q.x >= 0 and q.y >= 0 and q.x < sub and q.y < sub:
			abiertos[q] = true
	for sy in range(sub):
		for sx in range(sub):
			var i: int = (c.y * sub + sy) * w + c.x * sub + sx
			_poner_cerrado(i, not abiertos.has(Vector2i(sx, sy)))


## Los trocitos de la casilla que NO están cerrados (en una casilla normal, los 9; en un canal estrecho, los suyos).
func _trozos_abiertos(c: Vector2i) -> PackedInt32Array:
	var r := PackedInt32Array()
	for i in _trozos(c):
		if cerrado[i] == 0:
			r.append(i)
	return r


## --- 26/11 · Paredes entre trocitos y límite de caudal ---
## POR QUÉ: cada puzle de agua obligaba a medir y ajustar a mano por dos causas que no eran «el agua»: (1) un recipiente de una casilla rebosaba en cuanto
## su nivel pasaba el suelo de al lado (la simulación solo conoce «cerrado» por trocito, no un borde que no deja pasar); (2) no había forma de acotar cuánto
## tarda un vaciado (la boca era siempre el hueco de la casilla). Aquí: la pared es una pared (caudal 0 por ese borde) y el límite es una boca más pequeña (un tope de caudal de salida):
## el agua sigue siendo agua. OJO: el límite es una COTA, no hace el tiempo independiente del ancho de la sala (ver `limitar_paso`).

const _DIRS4: Array = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]


## k (0 −x, 1 +x, 2 −z, 3 +z) de una dirección unitaria, o −1 si no lo es.
static func _k_de_dir(d: Vector2i) -> int:
	return _DIRS4.find(d)


## Bloquea (`si`) o desbloquea todos los bordes de trocito de la FRONTERA entre la casilla `c` y la vecina `c + d` (d ∈ (±1,0), (0,±1)): por ahí no pasa agua en ningún
## sentido, aunque los trocitos estén abiertos. Es simétrico. No mueve agua: lo que hubiera a cada lado se queda donde está. Si las dos casillas tienen una pared
## puesta por piezas distintas, desbloquear la frontera quita las dos (no hay cuenta de «quién la puso»; el juego pone cada frontera una sola vez).
func pared_entre(c: Vector2i, d: Vector2i, si: bool) -> void:
	var k: int = _k_de_dir(d)
	if k < 0 or not _dentro_casilla(c) or not _dentro_casilla(c + d):
		return
	var k_op: int = k ^ 1                           # 0↔1, 2↔3
	var v: int = 1 if si else 0
	_vasos_sucios = true
	for s in range(sub):
		var sx: int = s
		var sy: int = s
		match k:
			0: sx = 0
			1: sx = sub - 1
			2: sy = 0
			_: sy = sub - 1
		var i: int = (c.y * sub + sy) * w + c.x * sub + sx
		var j: int = vecinos[i * 4 + k]
		if j < 0:
			continue
		pared_borde[i * 4 + k] = v
		pared_borde[j * 4 + k_op] = v
		if _n_dormidos > 0:
			_despertar(i)                           # al quitar una pared el agua de un lado puede pasar al otro
			_despertar(j)
		if si:
			caudal[i * 4 + k] = 0.0                 # el empuje que llevaba hacia la pared se pierde (nada cruza)
			caudal[j * 4 + k_op] = 0.0
			_ensuciar(i)
			_ensuciar(j)


## `pared_entre` por varios lados de la casilla: `lados` = Array de Vector2i unitarios.
func paredes_casilla(c: Vector2i, lados: Array, si: bool) -> void:
	for d in lados:
		pared_entre(c, d as Vector2i, si)


## ¿Está bloqueado el borde `k` del trocito `i`? (para quien recorre vecinos fuera de `_paso`)
func borde_bloqueado(i: int, k: int) -> bool:
	return pared_borde[i * 4 + k] == 1


## LÍMITE DE CAUDAL de una casilla (una compuerta con `caudal=` o `tarda=`): el agua que SALE de la casilla (flujos de sus trocitos hacia trocitos de OTRA casilla) no
## pasa de `q_u3s` u³/s en conjunto; si la física da más, se escalan todos esos flujos por igual. Lo de dentro de la casilla no se toca y el volumen se conserva exactamente
## (solo se REDUCE lo que sale; lo que no sale se queda). Es una COTA: el vaciado por una compuerta no baja de V / q (V = agua de su lado alto). NO acelera nada: si la física da menos que q (sala ancha:
## el agua del fondo tarda en llegar a la boca, el tiempo crece con el cuadrado del ancho; o la cola del vaciado, con poco nivel) manda la física y el tope no se nota. Medido en prueba_agua_sim 15.
## Por eso la compuerta con límite se abre ENTERA (que la boca no sea el cuello de botella). `quitar_limite` lo retira. q ≤ 0 lo quita.
func limitar_paso(c: Vector2i, q_u3s: float) -> void:
	if q_u3s <= 0.0:
		_limites.erase(c)
	else:
		_limites[c] = q_u3s


func quitar_limite(c: Vector2i) -> void:
	_limites.erase(c)


## u³/s de límite de la casilla (INF si no tiene).
func limite_de(c: Vector2i) -> float:
	return float(_limites[c]) if _limites.has(c) else INF


## Volumen (u³) del CUERPO DE AGUA del lado alto de una casilla (`c`, normalmente una compuerta cerrada): entre sus 4 vecinas se toma el trocito con agua (más que
## PROF_CHARCO, sin hielo) de superficie más alta y se inunda desde él por los trocitos con agua conectados, respetando cerrados, hielo y `pared_borde`, sin entrar en `c`.
## Sirve para `tarda`: q = volumen / segundos. 0 si ninguna vecina tiene agua.
func volumen_cuerpo_alto(c: Vector2i) -> float:
	var semilla: int = -1
	var mejor: float = -INF
	for d in _DIRS4:
		for i in _trozos_abiertos(c + (d as Vector2i)):
			if helado[i] == 0 and prof[i] > PROF_CHARCO and suelo[i] + prof[i] > mejor:
				mejor = suelo[i] + prof[i]
				semilla = i
	if semilla < 0:
		return 0.0
	var vis := PackedByteArray()
	vis.resize(w * h)
	vis[semilla] = 1
	var pila: Array[int] = [semilla]
	var vol: float = 0.0
	while not pila.is_empty():
		var i: int = pila.pop_back()
		vol += prof[i]
		for k in range(4):
			var j: int = vecinos[i * 4 + k]
			if j < 0 or vis[j] == 1 or cerrado[j] == 1 or helado[j] == 1 or prof[j] <= PROF_CHARCO or pared_borde[i * 4 + k] == 1:
				continue
			if Vector2i((j % w) / sub, (j / w) / sub) == c:
				continue
			vis[j] = 1
			pila.append(j)
	return vol * l * l


## Un manantial: `caudal_u3s` u³/s repartidos por los trocitos ABIERTOS de la casilla (0 lo apaga). Si no hay ninguno abierto
## (casilla sellada) se reparte entre todos, como antes.
func fuente_en(c: Vector2i, caudal_u3s: float) -> void:
	var t: PackedInt32Array = _trozos_abiertos(c)
	if t.is_empty():
		t = _trozos(c)
	for i in t:
		fuente[i] = caudal_u3s / float(t.size())
		_incluir(i)


## SUMA `delta_u3s` u³/s al manantial de la casilla (negativo = resta). A diferencia de `fuente_en`, no pisa lo que ya había:
## un chorro de agua sobre el surtidor o sobre un río suma su caudal y, al acabar, lo retira sin apagar el de los demás.
func sumar_fuente(c: Vector2i, delta_u3s: float) -> void:
	var t: PackedInt32Array = _trozos_abiertos(c)       # solo los abiertos: en un canal estrecho el agua no cabe en los cerrados
	if t.is_empty():
		t = _trozos(c)
	for i in t:
		var q: float = fuente[i] + delta_u3s / float(t.size())
		fuente[i] = 0.0 if absf(q) < 1.0e-6 else maxf(q, 0.0)    # sin restos que mantengan viva la caja de trabajo
		_incluir(i)


## Como `sumar_fuente`, pero el caudal SUBE de 0 a `delta_u3s` en `segundos` s (15/10, Pablo: la tinaja llenaba el canal «muy rápido»).
## La subida es una curva suave (smootherstep): empieza goteando, acelera en el medio y llega al caudal final SIN esquina (pendiente 0 en los dos
## extremos). Con una rampa lineal el frente del agua avanzaba a tirones al cambiar de régimen; así el canal se llena como una tubería que se abre
## poco a poco (15/10, Pablo: «el detalle no es que sea más lento sino cómo se rellena»).
## POR QUÉ aquí y no con un temporizador del árbol: la simulación avanza por sus pasos fijos; así el arranque va con ella (y con las
## pruebas sin ventana, que la mueven a mano). Pasados `segundos`, el manantial queda echando `delta_u3s` fijo hasta que se cierre.
func sumar_fuente_gradual(c: Vector2i, delta_u3s: float, segundos: float) -> void:
	if segundos <= 0.0:
		sumar_fuente(c, delta_u3s)
		return
	_rampas.append({"c": c, "q": delta_u3s, "T": segundos, "t": 0.0})


## CIERRA el manantial de una casilla del todo (15/10, lab de puzles de agua: «cerrar el grifo» de la tinaja): pone a 0 lo que echa y
## retira las rampas que aún estuvieran subiéndolo. `fuente_en(c, 0)` solo no basta: una rampa en marcha seguiría sumando.
func apagar_fuente(c: Vector2i) -> void:
	var i: int = _rampas.size() - 1
	while i >= 0:
		if (_rampas[i] as Dictionary)["c"] == c:
			_rampas.remove_at(i)
		i -= 1
	fuente_en(c, 0.0)


## Hace FINITO el manantial de una casilla (15/10, tinaja con volumen): echará como mucho `volumen_u3` más y entonces se apaga solo
## (`apagar_fuente`), rampa incluida. Se cuenta con el caudal REAL de cada paso, así que vale igual con `fuente_en` que con
## `sumar_fuente_gradual`. Volumen ≤ 0 quita el tope (manantial infinito, como antes). Lo que se agota se lee con `fuentes_agotadas()`.
func limitar_fuente(c: Vector2i, volumen_u3: float) -> void:
	if volumen_u3 <= 0.0:
		_topes.erase(c)
	else:
		_topes[c] = volumen_u3


## u³ que le quedan al manantial finito de la casilla (INF si no tiene tope, 0 si ya se agotó o no hay).
func volumen_restante(c: Vector2i) -> float:
	return float(_topes[c]) if _topes.has(c) else INF


## Lo que echa ahora mismo el manantial de la casilla (u³/s, sumando sus trocitos).
func caudal_en(c: Vector2i) -> float:
	var q: float = 0.0
	for i in _trozos(c):
		q += fuente[i]
	return q


## Casillas cuyo manantial finito se agotó desde la última llamada (y se vacía la lista), como `cambios()`.
func fuentes_agotadas() -> Array:
	var r: Array = _agotadas.duplicate()
	_agotadas.clear()
	return r


func _gastar_topes(dt: float) -> void:
	for c in _topes.keys():
		var gasto: float = caudal_en(c) * dt
		if gasto <= 0.0:
			continue
		var tenia: float = float(_topes[c])
		var queda: float = tenia - gasto
		if queda <= 0.0:
			_topes.erase(c)
			apagar_fuente(c)
			# 7/12/2026 (MS-235): antes se apagaba ANTES de echar este último paso y la tinaja daba un paso de caudal de menos
			# (3 u³ a 1 u³/s echaban 2,967). Ahora este paso echa justo lo que quedaba y se cierra tras `_paso`.
			if tenia > 1.0e-9:
				fuente_en(c, tenia / dt)
				_cerrar_tras_paso.append(c)
			_agotadas.append(c)
		else:
			_topes[c] = queda


func _avanzar_rampas(dt: float) -> void:
	var i: int = _rampas.size() - 1
	while i >= 0:
		var r: Dictionary = _rampas[i]
		var T: float = float(r["T"])
		var t0: float = float(r["t"])
		var t1: float = minf(t0 + dt, T)
		# `sumar_fuente` SUMA al caudal que ya hay, así que cada paso suma lo que la curva ha subido en él: la suma de todos los pasos es
		# exactamente `q` (telescópica) y el caudal en cada instante es q·suavizado(t/T).
		sumar_fuente(r["c"] as Vector2i, float(r["q"]) * (_suavizado(t1 / T) - _suavizado(t0 / T)))
		r["t"] = t1
		if t1 >= T - 1.0e-6:
			_rampas.remove_at(i)
		i -= 1


## smootherstep: 0→1 con pendiente y curvatura 0 en los dos extremos.
static func _suavizado(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


## Echa `volumen` u³ alrededor de un punto del mundo, en un círculo de `radio` u (hechizo de agua, cubo que se vuelca…).
func anadir(pos: Vector3, volumen: float, radio: float = 0.0) -> void:
	var t: PackedInt32Array = _trozos_en_circulo(pos, maxf(radio, l * 0.5))
	if t.is_empty():
		return
	var por: float = volumen / float(t.size()) / (l * l)
	var dv: float = 0.0
	for i in t:
		if helado[i] == 1:
			continue                            # sobre el hielo el agua no entra (se pierde ese trocito del reparto)
		var antes: float = prof[i]
		prof[i] += por
		dv += prof[i] - antes
		_incluir(i)
		_evento(i, EVENTO_ENTRA, volumen / VOLUMEN_EVENTO_REF)
	bal_anadido += dv * l * l


## Quita hasta `volumen` u³ alrededor de un punto (fuego que evapora). Devuelve lo que ha quitado de verdad (para el vapor).
func quitar(pos: Vector3, volumen: float, radio: float = 0.0) -> float:
	var t: PackedInt32Array = _trozos_en_circulo(pos, maxf(radio, l * 0.5))
	var quitado: float = 0.0
	var pide: float = volumen / maxf(1.0, float(t.size())) / (l * l)
	for i in t:
		if helado[i] == 1:
			continue                            # el hielo no se evapora: se funde con derretir()
		var q: float = minf(prof[i], pide)
		var antes: float = prof[i]
		prof[i] -= q
		_ensuciar(i)
		bal_quitado += (antes - prof[i]) * l * l
		quitado += q * l * l
		if q > 0.0:
			_evento(i, EVENTO_EVAPORA, 1.0)
	return quitado


## --- Hielo (Fase 11.12) ---
## El hielo es por TROCITO y con tiempo. Un trocito helado CONSERVA su agua: no corre, no recibe caudal, no se absorbe, no se
## evapora y no le llega agua de fuentes ni de hechizos. Al soltarse (tiempo o fuego) es la misma agua de antes: el volumen
## total no cambia nunca por helar o derretir.

## Hiela los trocitos CON AGUA (más que la lámina que retiene el suelo) del círculo de `radio` u alrededor de `pos`, `segundos`
## s. Si ya estaban helados, NO se les renueva el tiempo (el hielo no se acumula). Devuelve cuántos trocitos helados hay ahora en el círculo.
func helar(pos: Vector3, radio: float, segundos: float = DURA_HIELO) -> int:
	var n: int = 0
	for i in _trozos_en_circulo(pos, maxf(radio, l * 0.5)):
		if prof[i] > RETIENE:
			if helado[i] == 0:                  # el hielo se aplica UNA vez: si ya estaba helado no se renueva ni se alarga (Pablo, 12/10)
				_helar_trozo(i, segundos)
			n += 1
	return n


## Suelta el hielo del círculo (fuego). Devuelve cuántos trocitos soltó.
func derretir(pos: Vector3, radio: float) -> int:
	var n: int = 0
	for i in _trozos_en_circulo(pos, maxf(radio, l * 0.5)):
		if helado[i] == 1:
			_soltar_trozo(i)
			n += 1
	return n


## Atajo por casilla entera (el laboratorio, las pruebas): hiela TODOS sus trocitos aunque no tengan agua, o los suelta.
func helar_casilla(c: Vector2i, si: bool) -> void:
	for i in _trozos(c):
		if si:
			_helar_trozo(i, DURA_HIELO)
		elif helado[i] == 1:
			_soltar_trozo(i)


## Y de la cara de arriba del hielo en un punto del mundo (suelo + agua), o −INF si ahí no hay hielo.
func hielo_en(pos: Vector3) -> float:
	var i: int = _trozo_de(pos)
	if i < 0 or helado[i] == 0:
		return -INF
	return suelo[i] + prof[i]


## Qué fracción de su tiempo le queda al hielo de ese punto (1 = recién hecho, 0 = a punto de soltarse), o −1 si ahí no hay
## hielo. Lo usa el Lanzador para avisar (costra con grietas) a lo que está preso cuando le queda poco.
func fraccion_hielo_en(pos: Vector3) -> float:
	var i: int = _trozo_de(pos)
	if i < 0 or helado[i] == 0:
		return -1.0
	return clampf(hielo_t[i] / maxf(hielo_ini[i], 0.001), 0.0, 1.0)


## ¿Está helada la casilla? Cuando lo está al menos la mitad de sus trocitos (5 de 9).
func casilla_helada(c: Vector2i) -> bool:
	var t: PackedInt32Array = _trozos(c)
	if t.is_empty():
		return false
	var n: int = 0
	for i in t:
		n += helado[i]
	return n * 2 > t.size()


## Hondura media (u) del hielo de la casilla: la prof media de sus trocitos helados (0 si no hay). Es lo «gordo» que es el hielo.
func espesor_hielo(c: Vector2i) -> float:
	var s: float = 0.0
	var n: int = 0
	for i in _trozos(c):
		if helado[i] == 1:
			s += prof[i]
			n += 1
	return s / float(n) if n > 0 else 0.0


## Y de la cara de arriba del hielo de una casilla (media de sus trocitos helados), o −INF si no hay. Para dónde pisa quien
## camina por encima.
func hielo_en_casilla(c: Vector2i) -> float:
	var s: float = 0.0
	var n: int = 0
	for i in _trozos(c):
		if helado[i] == 1:
			s += suelo[i] + prof[i]
			n += 1
	return s / float(n) if n > 0 else -INF


## Las casillas que han pasado a estar heladas (o a dejar de estarlo) desde la última llamada: [{c: Vector2i, helada: bool}].
## Incluye las que se sueltan solas al acabarse el tiempo. El Lanzador las usa para mantener al día `_helada` de la maqueta.
func cambios_hielo() -> Array:
	var r: Array = []
	for c in _hielo_sucias.keys():
		var ahora: bool = casilla_helada(c as Vector2i)
		var idx: int = (c as Vector2i).y * ancho + (c as Vector2i).x
		if (_hielo_estado[idx] == 1) != ahora:
			_hielo_estado[idx] = 1 if ahora else 0
			r.append({"c": c, "helada": ahora})
	_hielo_sucias.clear()
	return r


## C2 (3/11): casillas cuyo hielo se soltó porque SE ACABÓ SU TIEMPO (no porque lo fundiera el fuego). `Lanzador3D` lo pregunta (`tomar_caducado`) para soltar el vapor solo en ese caso.
var _caducados: Dictionary = {}


## ¿Se soltó el hielo de esta casilla por tiempo desde la última vez que se preguntó? Lo borra al leerlo. Helar de nuevo la casilla (`_helar_trozo`) también lo borra.
func tomar_caducado(c: Vector2i) -> bool:
	return _caducados.erase(c)


func _helar_trozo(i: int, segundos: float) -> void:
	_caducados.erase(Vector2i((i % w) / sub, (i / w) / sub))
	helado[i] = 1
	hielo_t[i] = segundos
	hielo_ini[i] = segundos
	_cero_caudal(i)
	_incluir(i)                                 # la caja de trabajo tiene que incluir el hielo, o su tiempo no baja
	_hielo_vivo = true
	_marcar_hielo(i)
	_evento(i, EVENTO_HIELA, 1.0)


func _soltar_trozo(i: int) -> void:
	helado[i] = 0
	hielo_t[i] = 0.0
	hielo_ini[i] = 0.0
	_incluir(i)
	_marcar_hielo(i)
	_evento(i, EVENTO_HIELO_ROTO, 1.0)


func _marcar_hielo(i: int) -> void:
	_hielo_sucias[Vector2i((i % w) / sub, (i / w) / sub)] = true


## Tierra (o cualquier sólido nuevo): tapa la casilla y aparta su agua a los vecinos abiertos (no se pierde ni una gota).
func solidificar_casilla(c: Vector2i, si: bool) -> void:
	if not si and _estrechos.has(c):
		_aplicar_estrecho(c)                    # abrir un canal estrecho no lo ensancha: se abre con su forma
		return
	for i in _trozos(c):
		_poner_cerrado(i, si)


## --- Lo que el juego pregunta ---

## Profundidad media del agua en la casilla (u), contando solo los trocitos abiertos: en un canal estrecho el agua está en su
## cajón, no en los trocitos cerrados de las esquinas. 0 si están todos cerrados (pared).
func profundidad_casilla(c: Vector2i) -> float:
	if not _dentro_casilla(c):
		return 0.0
	var s: float = 0.0
	var t: PackedInt32Array = _trozos_abiertos(c)
	if t.is_empty():
		return 0.0
	for i in t:
		s += prof[i]
	return s / float(t.size())


## ¿Es agua para el juego? (se nada/se hiela/conduce el rayo). Las casillas heladas no son agua: son hielo.
func es_agua_casilla(c: Vector2i) -> bool:
	if not _dentro_casilla(c):
		return false
	return not casilla_helada(c) and profundidad_casilla(c) >= UMBRAL_AGUA


func se_nada_en(c: Vector2i) -> bool:
	return es_agua_casilla(c) and profundidad_casilla(c) >= UMBRAL_NADO


## Y de la superficie del agua en un punto del mundo (o la del suelo si está seco). Para flotar y para salpicar en su sitio.
func superficie_en(pos: Vector3) -> float:
	var i: int = _trozo_de(pos)
	if i < 0:
		return -INF
	return suelo[i] + prof[i]


func profundidad_en(pos: Vector3) -> float:
	var i: int = _trozo_de(pos)
	return prof[i] if i >= 0 else 0.0


## Velocidad de la corriente en un punto (x, z del mundo, u/s). Para arrastrar lo que flota y orientar la espuma.
func corriente_en(pos: Vector3) -> Vector2:
	var i: int = _trozo_de(pos)
	if i < 0:
		return Vector2.ZERO
	return _velocidad(i)


## ¿Está mojada la casilla? (tiene agua, o la tuvo hace menos de SECA_EN s). Para el estado «mojado» del suelo.
func casilla_mojada(c: Vector2i) -> bool:
	if not _dentro_casilla(c):
		return false
	for i in _trozos(c):
		if mojado[i] > 0.0:
			return true
	return false


## SUELO MOJADO PARA EL DIBUJO (27/10). El suelo lo pedía desde el 12/10 (`PruebaTest2._actualizar_suelo_mojado`, 8 veces por segundo) y esta
## función no existía, así que el suelo que moja el agua nunca se veía. R8, un texel por trocito, 0..1:
##   · donde HAY o HUBO agua: lo que le falta para secarse (`mojado`, SECA_EN s), entero hasta que queda MOJADO_SECA_FRAC de SECA_EN y luego
##     baja: el charco que se absorbe deja el suelo oscuro y se va aclarando (DK Bananza: el suelo se oscurece con el agua y se seca).
##   · la ORILLA: el suelo junto a agua que se ve (más que PROF_CHARCO) queda húmedo en una franja de dos trocitos, ORILLA_1 en el primero
##     y ORILLA_2 en el segundo. Solo aspecto: no cuenta para `casilla_mojada` ni para ningún estado. Solo los trocitos de agua del BORDE
##     (con algún vecino sin agua) mojan alrededor: el interior de un río no hace falta mirarlo.
## Es siempre el mismo ImageTexture (se actualiza, no se recrea).
const MOJADO_SECA_FRAC: float = 0.75
const ORILLA_1: float = 0.75
const ORILLA_2: float = 0.3
## 15/12 (Pablo, balsa bajo la viga: «el río pasa por debajo»): el agua de un cauce hundido humedecía la ribera de arriba (a casi 1 u) y la hierba
## brillaba como si el río corriera por debajo. La orilla solo se humedece si su suelo no queda más alto que esto sobre la lámina de agua.
const ORILLA_ALTO_MAX: float = 0.2
var _img_mojado: Image = null
var _tex_mojado: ImageTexture = null
var _bytes_mojado := PackedByteArray()


func textura_mojado() -> ImageTexture:
	var n: int = w * h
	if n <= 0:
		return null
	if _bytes_mojado.size() != n:
		_bytes_mojado.resize(n)
	_bytes_mojado.fill(0)
	var seca_plena: float = SECA_EN * MOJADO_SECA_FRAC
	var o1: int = int(ORILLA_1 * 255.0)
	var o2: int = int(ORILLA_2 * 255.0)
	# Solo la caja donde hay agua o suelo mojado (`_x0.._x1`, la del paso): fuera de ella todo está seco. La orilla sale hasta 2 trocitos
	# fuera, pero la escriben los trocitos de dentro.
	for y in range(maxi(_y0, 0), mini(_y1, h - 1) + 1):
		for x in range(maxi(_x0, 0), mini(_x1, w - 1) + 1):
			var i: int = y * w + x
			if mojado[i] > 0.0:
				_bytes_mojado[i] = maxi(_bytes_mojado[i], int(clampf(mojado[i] / seca_plena, 0.0, 1.0) * 255.0))
			if prof[i] <= PROF_CHARCO:
				continue
			if x > 0 and x < w - 1 and y > 0 and y < h - 1 and prof[i - 1] > PROF_CHARCO and prof[i + 1] > PROF_CHARCO 					and prof[i - w] > PROF_CHARCO and prof[i + w] > PROF_CHARCO:
				continue                         # agua por los cuatro lados: no es borde
			# Agua que se ve: humedece los trocitos de alrededor (1.ª corona ORILLA_1, 2.ª ORILLA_2), sin pisar lo que ya esté más mojado.
			var tope: float = suelo[i] + prof[i] + ORILLA_ALTO_MAX
			for dy in range(-2, 3):
				var yy: int = y + dy
				if yy < 0 or yy >= h:
					continue
				for dx in range(-2, 3):
					var xx: int = x + dx
					if xx < 0 or xx >= w or (dx == 0 and dy == 0):
						continue
					var j: int = yy * w + xx
					if suelo[j] > tope:
						continue                 # una ribera alta: el agua de abajo no la moja
					var v: int = o1 if maxi(absi(dx), absi(dy)) == 1 else o2
					if _bytes_mojado[j] < v:
						_bytes_mojado[j] = v
	if _img_mojado == null or _img_mojado.get_width() != w or _img_mojado.get_height() != h:
		_img_mojado = Image.create_from_data(w, h, false, Image.FORMAT_R8, _bytes_mojado)
		_tex_mojado = ImageTexture.create_from_image(_img_mojado)
	else:
		_img_mojado.set_data(w, h, false, Image.FORMAT_R8, _bytes_mojado)
		_tex_mojado.update(_img_mojado)
	return _tex_mojado


## La caja (en trocitos) donde hay agua, fuentes, hielo o suelo mojado: lo que recorre el paso. Vacía (sin área) si no hay nada. Para quien
## dibuja (13.9: las paredes del agua solo se rehacen aquí) o mide sin recorrer toda la rejilla.
func caja_trabajo() -> Rect2i:
	if _x1 < _x0 or _y1 < _y0:
		return Rect2i()
	return Rect2i(_x0, _y0, _x1 - _x0 + 1, _y1 - _y0 + 1)


## Volumen total de agua (u³). Sirve para las pruebas: con fuentes y absorción apagadas no cambia nunca.
func volumen_total() -> float:
	var s: float = 0.0
	for i in range(prof.size()):
		s += prof[i]
	return s * l * l


## --- Balance de volumen (2/12) ---
## Pone a 0 los contadores `bal_*` y guarda el volumen de ahora como REFERENCIA. Se llama sola al final de `configurar`; llámala también tras cualquier cosa que escriba `prof` por fuera de esta clase
## (una prueba que rellena `prof` a mano, por ejemplo). (Esta clase no se guarda ni se carga: no tiene `a_dic`/`desde_dic`; una partida cargada vuelve a llamar a `configurar`.)
func reiniciar_balance() -> void:
	bal_fuentes = 0.0
	bal_anadido = 0.0
	bal_quitado = 0.0
	bal_fijo = 0.0
	bal_absorbido = 0.0
	bal_restos = 0.0
	bal_estable = 0.0
	_bal_ref = volumen_total()


## Cuentas del agua desde `reiniciar_balance`: volumen presente = referencia + entradas − salidas. {referencia, presente, entradas, salidas, bal_* (cada contador), esperado, descuadre (presente − esperado)}.
## Un descuadre ≠ 0 más allá del redondeo de float32 del movimiento (~1e-6 u³ por segundo de simulación en un vaso grande) es agua que se crea o se pierde sin contar.
func balance() -> Dictionary:
	var presente: float = volumen_total()
	var netos: Array = [bal_fuentes, bal_anadido, bal_fijo, bal_restos, bal_estable]
	var entradas: float = 0.0
	var salidas: float = bal_quitado + bal_absorbido
	for x in netos:
		if float(x) >= 0.0:
			entradas += float(x)
		else:
			salidas -= float(x)
	var esperado: float = _bal_ref + entradas - salidas
	return {"referencia": _bal_ref, "presente": presente, "entradas": entradas, "salidas": salidas,
		"bal_fuentes": bal_fuentes, "bal_anadido": bal_anadido, "bal_quitado": bal_quitado, "bal_fijo": bal_fijo,
		"bal_absorbido": bal_absorbido, "bal_restos": bal_restos, "bal_estable": bal_estable,
		"esperado": esperado, "descuadre": presente - esperado}


## --- VASO ESTABLE (2/12, opcional y APAGADO por defecto) ---
## Idea: un lago en reposo es UNA cantidad de agua más una curva de capacidad, y su nivel sube al instante al echarle agua. En un vaso de puzle el nivel tarda en igualarse y ese tiempo crece con el
## cuadrado del ancho de la sala. `vaso_estable(c, true)` registra el recipiente de la casilla `c` (la región de `recipiente`: hasta el rebose, respetando paredes, tierra y `pared_borde`). Tras mover el agua de
## cada paso, el volumen de sus trocitos se reparte en un PLANO: el nivel L con Σ max(0, L − suelo) = V (la curva de capacidad), y cada trocito se acerca a su objetivo con constante de tiempo `tau`
## (prof += (objetivo − prof)·(1 − e^(−dt/tau))). La mezcla es lineal y Σ objetivo = V, así que el volumen se conserva (`bal_estable` ≈ 0). NO toca `caudal`: las tuberías siguen igual (manantial dentro,
## compuerta con `limitar_paso` fuera: lo que sale lo decide la física y el vaso se vuelve a nivelar).
## Reglas: · los trocitos HELADOS no cuentan ni se tocan · si V no cabe bajo el rebose (V ≥ capacidad) no se hace nada y el exceso se queda donde esté: lo gestiona la física (rebosa por el borde) · un vaso
## con nivel fijo dentro no tiene sentido: no se registra (o se desactiva) y se avisa una vez con push_warning · un recipiente sin borde (llano, MAX_RECIPIENTE) tampoco se registra · el suelo de los trocitos
## de un vaso estable NO se bebe la lámina fina (ABSORBE): repartida pareja por todo el fondo se perdería más de lo que entra (el agua de HECHIZO sí se absorbe como siempre).
## La región se cachea y se recalcula cada VASO_REFRESCO pasos y siempre que cambie la geometría (`_poner_cerrado`, `refrescar_casilla`, `pared_entre`, `fijar_nivel`, formas estrechas).
## No se guarda con el resto (esta clase no se guarda): la pieza `cuenca estable=si` de puzle.gd lo registra al montar el nivel.
const VASO_TAU: float = 0.4             ## s: lo rápido que sigue un trocito a su objetivo (1/e en tau s)
const VASO_REFRESCO: int = 60           ## pasos entre recálculos de la región (red de seguridad: los cambios de geometría ya la invalidan solos)
var _vasos: Dictionary = {}             ## Vector2i (casilla de registro) -> {tau, trozos (por suelo creciente), rect (caja en trocitos), borde (Y de rebose, INF si el vaso está cerrado), valido, avisado}
var _vaso_masc := PackedByteArray()     ## 1 = el trocito es de un vaso estable válido (no absorbe láminas finas)
var _vasos_sucios: bool = false
## 23/12/2026 (Pablo: «Intentemos que el agua deje presencia en pozos de agua»): 1 = fondo de un pozo donde ha caído agua de un hechizo. No se bebe ninguna lámina: lo que se echa a mano se queda y se va sumando.
var _pozo_masc := PackedByteArray()
var _vasos_pasos: int = 0


## Registra (`si`) o quita el vaso estable del recipiente de la casilla `c`. `tau` s: constante de la mezcla. Registrar dos veces el mismo recipiente lo reemplaza.
func vaso_estable(c: Vector2i, si: bool, tau: float = VASO_TAU) -> void:
	if not _dentro_casilla(c):
		return
	var viejo: Vector2i = _vaso_de(c)
	if viejo != Vector2i(-1, -1):
		_vasos.erase(viejo)
	if si:
		_vasos[c] = {"tau": maxf(tau, 0.01), "trozos": PackedInt32Array(), "rect": Rect2i(), "borde": INF, "valido": false, "avisado": false}
		_refrescar_vaso(c)
	_reconstruir_mascara_vasos()


## ¿Está la casilla en un vaso estable registrado? Devuelve la casilla con la que se registró, o (-1, -1).
func _vaso_de(c: Vector2i) -> Vector2i:
	if _vasos.is_empty():
		return Vector2i(-1, -1)
	if _vasos.has(c):
		return c
	var t: PackedInt32Array = _trozos(c)
	for k in _vasos:
		var tz: PackedInt32Array = (_vasos[k] as Dictionary)["trozos"]
		for i in t:
			if tz.has(i):
				return k as Vector2i
	return Vector2i(-1, -1)


func _refrescar_vaso(c: Vector2i) -> void:
	var v: Dictionary = _vasos[c]
	v["valido"] = false
	v["trozos"] = PackedInt32Array()
	var inu: Dictionary = _inundar_recipiente(c)
	if inu.is_empty() or bool(inu["abierto"]) or (inu["region"] as PackedInt32Array).is_empty():
		if not bool(v["avisado"]):
			v["avisado"] = true
			push_warning("AguaSim3D.vaso_estable: la casilla %s no tiene un recipiente acotado (pared, llano o demasiado grande): no se registra." % str(c))
		return
	var region: PackedInt32Array = inu["region"]
	for i in region:
		if fijo[i] > -INF:
			if not bool(v["avisado"]):
				v["avisado"] = true
				push_warning("AguaSim3D.vaso_estable: el recipiente de %s tiene un nivel fijo dentro; un vaso con nivel fijo no puede ser estable: no se hace nada." % str(c))
			return
	var borde_r: float = float(inu["borde"])
	if borde_r != INF:
		var cap: float = 0.0
		for i in region:
			cap += maxf(0.0, borde_r - suelo[i])
		if cap <= 0.0:
			if not bool(v["avisado"]):
				v["avisado"] = true
				push_warning("AguaSim3D.vaso_estable: el recipiente de %s no tiene capacidad (su borde está a la altura del fondo: desagüe a ras): no se hace nada hasta que la tenga." % str(c))
			return
	var arr: Array = Array(region)
	arr.sort_custom(func(a: int, b: int) -> bool: return suelo[a] < suelo[b])
	var ord := PackedInt32Array(arr)
	var x0: int = w
	var y0: int = h
	var x1: int = -1
	var y1: int = -1
	for i in ord:
		x0 = mini(x0, i % w)
		x1 = maxi(x1, i % w)
		y0 = mini(y0, i / w)
		y1 = maxi(y1, i / w)
	v["trozos"] = ord
	v["rect"] = Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
	v["borde"] = float(inu["borde"])
	v["valido"] = true


func _reconstruir_mascara_vasos() -> void:
	_vaso_masc.fill(0)
	for k in _vasos:
		var v: Dictionary = _vasos[k]
		if bool(v["valido"]):
			for i in (v["trozos"] as PackedInt32Array):
				_vaso_masc[i] = 1


func _refrescar_vasos() -> void:
	for k in _vasos.keys():
		_refrescar_vaso(k as Vector2i)
	_reconstruir_mascara_vasos()
	_vasos_sucios = false


## Nivel plano L (Y del mundo) con Σ max(0, L − suelo) = V sobre los trocitos NO helados de `tz` (ordenados por suelo creciente).
func _nivel_plano(tz: PackedInt32Array, vol: float) -> float:
	var suma: float = 0.0
	var n: int = 0
	var nivel: float = -INF
	for i in tz:
		if helado[i] == 1:
			continue
		var s: float = suelo[i]
		if n > 0 and nivel <= s:
			break                                   # el agua no llega a este trocito (ni a los siguientes, más altos)
		suma += s
		n += 1
		nivel = (vol + suma) / float(n)
	return nivel


func _volumen_vaso(tz: PackedInt32Array) -> float:
	var s: float = 0.0
	for i in tz:
		if helado[i] == 0:
			s += prof[i]
	return s


func _nivelar_vasos(dt: float) -> void:
	_vasos_pasos += 1
	if _vasos_sucios or _vasos_pasos % VASO_REFRESCO == 0:
		_refrescar_vasos()
	var area: float = l * l
	for k in _vasos:
		var v: Dictionary = _vasos[k]
		if not bool(v["valido"]):
			continue
		var tz: PackedInt32Array = v["trozos"]
		var vol: float = _volumen_vaso(tz)
		if vol <= 0.0:
			continue
		var nivel: float = _nivel_plano(tz, vol)
		var borde: float = v["borde"]
		if borde != INF and nivel > borde:
			continue                                # no cabe bajo el rebose: el exceso se queda donde esté (lo reparte la física)
		var alfa: float = 1.0 - exp(-dt / float(v["tau"]))
		var neto: float = 0.0
		for i in tz:
			if helado[i] == 1:
				continue
			var antes: float = prof[i]
			prof[i] = antes + (maxf(0.0, nivel - suelo[i]) - antes) * alfa
			neto += prof[i] - antes
		bal_estable += neto * area
		var r: Rect2i = v["rect"]
		_incluir_xy(r.position.x, r.position.y)             # la caja de trabajo tiene que abarcar el vaso: el agua llega a trocitos que antes estaban secos
		_incluir_xy(r.end.x - 1, r.end.y - 1)
		for yy in range(r.position.y, r.end.y):            # y todo el vaso se recorre en el próximo paso (ver `_paso`)
			_pendiente(r.position.x, yy)
			_pendiente(r.end.x - 1, yy)
		_trabajo = _trabajo.merge(r) if _trabajo.has_area() else r


## Y del nivel plano equivalente del vaso estable de la casilla `c` (con el agua que tiene ahora; el rebose si no cabe). −INF si la casilla no está en un vaso estable válido.
func nivel_vaso(c: Vector2i) -> float:
	if _vasos_sucios:
		_refrescar_vasos()
	var k: Vector2i = _vaso_de(c)
	if k == Vector2i(-1, -1) or not bool((_vasos[k] as Dictionary)["valido"]):
		return -INF
	var tz: PackedInt32Array = (_vasos[k] as Dictionary)["trozos"]
	return minf(_nivel_plano(tz, _volumen_vaso(tz)), float((_vasos[k] as Dictionary)["borde"]))


## Qué fracción (0..1) de su capacidad hasta el rebose tiene el vaso estable de `c`. 0 si no es un vaso estable o si está cerrado del todo (sin rebose no hay capacidad que medir).
func fraccion_vaso(c: Vector2i) -> float:
	if _vasos_sucios:
		_refrescar_vasos()
	var k: Vector2i = _vaso_de(c)
	if k == Vector2i(-1, -1) or not bool((_vasos[k] as Dictionary)["valido"]):
		return 0.0
	var v: Dictionary = _vasos[k]
	var borde: float = v["borde"]
	if borde == INF:
		return 0.0
	var tz: PackedInt32Array = v["trozos"]
	var cap: float = 0.0
	for i in tz:
		if helado[i] == 0:
			cap += maxf(0.0, borde - suelo[i])
	return clampf(_volumen_vaso(tz) / cap, 0.0, 1.0) if cap > 0.0 else 0.0


## Las casillas que han pasado de seco a agua o al revés desde la última llamada: [{c: Vector2i, agua: bool}].
## El Lanzador las usa para mantener al día lo que hoy sale de la letra «~» (bloqueo a pie, nado, rayo, dibujo).
func cambios() -> Array:
	var r: Array = _cambios
	_cambios = []
	return r


## --- W0 · Llenado de un recipiente (19/10) ---
## Un pozo, un vaso o un hoyo se llena por VOLUMEN: la simulación ya guarda una cantidad de agua por trocito y la reparte hasta el borde. Lo que no
## existía es PREGUNTARLO: ¿cuánto cabe?, ¿cuánto hay?, ¿a qué altura rebosa?, ¿cuánto falta? Se contesta con el suelo, no con el agua actual: el
## recipiente es la región de trocitos abiertos que se llena antes de que el agua se escape por el punto más bajo de su borde (inundación por
## prioridad: se crece desde el fondo por el trocito más bajo de la frontera; cuando el más bajo tiene un vecino aún más bajo fuera de la región, por ahí
## se derramaría y esa es la altura de rebose). Un llano sin borde (o sin fondo: capacidad 0) o que pasa de MAX_RECIPIENTE trocitos sale `abierto`.
##
## `c` es cualquier casilla del recipiente (se baja desde ella al fondo local). `rebose` opcional fija la altura del borde (Y del mundo) en vez de
## calcularla: sirve para un vaso cuyo borde no es el punto de derrame del terreno. Devuelve {rebose (Y), capacidad (u³), volumen (u³ de agua que hay ahora
## dentro), fraccion (0..1), trozos, abierto, semilla (casilla del fondo)}; {} si la casilla es pared.
## (2/12) La inundación de `recipiente` sin el cálculo de capacidad: {region (trocitos), borde (Y de rebose, INF si no hay: recipiente CERRADO por paredes o abierto), abierto (pasó de MAX_RECIPIENTE), semilla (trocito)}.
## Es el mismo código de antes, separado para que `vaso_estable` use la región. `recipiente` se comporta igual.
func _inundar_recipiente(c: Vector2i, rebose: float = INF) -> Dictionary:
	var ab: PackedInt32Array = _trozos_abiertos(c)
	if ab.is_empty():
		return {}
	var semilla: int = ab[0]
	for i in ab:
		if suelo[i] < suelo[semilla]:
			semilla = i
	for _n in range(w + h):                     # bajar al fondo local: si un vecino de fuera de la casilla es más bajo, el agua se iría hacia allí
		var mejor: int = semilla
		for k in range(4):
			var j: int = vecinos[semilla * 4 + k]
			if j >= 0 and cerrado[j] == 0 and pared_borde[semilla * 4 + k] == 0 and suelo[j] < suelo[mejor]:
				mejor = j
		if mejor == semilla:
			break
		semilla = mejor
	var vis := PackedByteArray()
	vis.resize(w * h)
	var cola: Array = []                         # montículo mínimo de Vector2(altura de suelo, trocito)
	_mont_meter(cola, Vector2(suelo[semilla], float(semilla)))
	vis[semilla] = 1
	var region := PackedInt32Array()
	var borde: float = rebose
	var abierto: bool = false
	while not cola.is_empty():
		var top: Vector2 = _mont_sacar(cola)
		var i: int = int(top.y)
		var hi: float = top.x
		if rebose != INF and hi > rebose:
			break
		if rebose == INF:
			var derrama: bool = false
			for k in range(4):
				var j: int = vecinos[i * 4 + k]
				if j < 0 or (cerrado[j] == 0 and vis[j] == 0 and suelo[j] < hi and pared_borde[i * 4 + k] == 0):
					derrama = true
					break
			if derrama:
				borde = hi
				break
		region.append(i)
		if region.size() > MAX_RECIPIENTE:
			abierto = true
			break
		for k in range(4):
			var j2: int = vecinos[i * 4 + k]
			if j2 >= 0 and cerrado[j2] == 0 and vis[j2] == 0 and pared_borde[i * 4 + k] == 0:
				vis[j2] = 1
				_mont_meter(cola, Vector2(suelo[j2], float(j2)))
	return {"region": region, "borde": borde, "abierto": abierto, "semilla": semilla}


func recipiente(c: Vector2i, rebose: float = INF) -> Dictionary:
	var inu: Dictionary = _inundar_recipiente(c, rebose)
	if inu.is_empty():
		return {}
	var region: PackedInt32Array = inu["region"]
	var borde: float = inu["borde"]
	var abierto: bool = inu["abierto"]
	var semilla: int = inu["semilla"]
	var cap: float = 0.0
	var vol: float = 0.0
	if borde != INF and not abierto:
		for i in region:
			cap += maxf(0.0, borde - suelo[i])
			vol += prof[i]
		cap *= l * l
		vol *= l * l
		if cap <= 0.0:
			abierto = true                       # un llano: el borde está a la altura del fondo, no cabe nada
			borde = INF
	else:
		abierto = true
		borde = INF
	return {"rebose": borde, "capacidad": cap, "volumen": vol, "fraccion": clampf(vol / cap, 0.0, 1.0) if cap > 0.0 else 0.0,
		"trozos": region.size(), "abierto": abierto, "semilla": Vector2i((semilla % w) / sub, (semilla / w) / sub)}


## Segundos que faltan para llenar el recipiente de `c` echándole `caudal_u3s` (u³/s): (capacidad − volumen) / caudal. 0 si ya está lleno, INF si el
## caudal es 0 o el recipiente está abierto. Aproximado: no cuenta lo que el suelo absorbe de las láminas finas ni el tiempo que tarda el agua en repartirse.
func segundos_hasta_llenar(c: Vector2i, caudal_u3s: float, rebose: float = INF) -> float:
	var d: Dictionary = recipiente(c, rebose)
	if d.is_empty() or bool(d["abierto"]) or caudal_u3s <= 0.0:
		return INF
	return maxf(0.0, float(d["capacidad"]) - float(d["volumen"])) / caudal_u3s


func _mont_meter(m: Array, v: Vector2) -> void:
	m.append(v)
	var k: int = m.size() - 1
	while k > 0:
		var p: int = (k - 1) / 2
		if (m[p] as Vector2).x <= (m[k] as Vector2).x:
			break
		var t: Vector2 = m[p]
		m[p] = m[k]
		m[k] = t
		k = p


func _mont_sacar(m: Array) -> Vector2:
	var cima: Vector2 = m[0]
	var ult: Vector2 = m.pop_back()
	if not m.is_empty():
		m[0] = ult
		var k: int = 0
		var n: int = m.size()
		while true:
			var a: int = 2 * k + 1
			var b: int = a + 1
			var s: int = k
			if a < n and (m[a] as Vector2).x < (m[s] as Vector2).x:
				s = a
			if b < n and (m[b] as Vector2).x < (m[s] as Vector2).x:
				s = b
			if s == k:
				break
			var t: Vector2 = m[s]
			m[s] = m[k]
			m[k] = t
			k = s
	return cima


## --- W0 · Caída (cascadas) ---
## Salto de la superficie entre un trocito con agua y el vecino al que le está corriendo agua (u; 0 si no cae). A partir de UMBRAL_CAIDA es una cascada: el
## dibujo pone salpicadura y espuma ahí. Solo cuenta los saltos con caudal de verdad: un escalón con agua parada arriba no es una caída.
func caida_en_trozo(i: int) -> float:
	if i < 0 or prof[i] <= PROF_MIN or cerrado[i] == 1 or helado[i] == 1:
		return 0.0
	var sup: float = suelo[i] + prof[i]
	var m: float = 0.0
	for k in range(4):
		var j: int = vecinos[i * 4 + k]
		if j >= 0 and cerrado[j] == 0 and pared_borde[i * 4 + k] == 0 and caudal[i * 4 + k] > 0.0:
			m = maxf(m, sup - (suelo[j] + prof[j]))
	return m


func caida_en(pos: Vector3) -> float:
	return caida_en_trozo(_trozo_de(pos))


## ¿Hay una cascada en la casilla? (algún trocito suyo cae al menos UMBRAL_CAIDA)
func hay_cascada_en_casilla(c: Vector2i) -> bool:
	for i in _trozos(c):
		if caida_en_trozo(i) >= UMBRAL_CAIDA:
			return true
	return false


## Imagen w × h, FORMAT_RF: un float por trocito (u de caída), mismo origen y tamaño de texel que `textura()`. Solo recorre la caja de trabajo.
func imagen_caida() -> Image:
	var datos := PackedFloat32Array()
	datos.resize(w * h)
	if _x1 >= _x0 and _y1 >= _y0:
		for y in range(maxi(0, _y0 - 1), mini(h - 1, _y1 + 1) + 1):
			for x in range(maxi(0, _x0 - 1), mini(w - 1, _x1 + 1) + 1):
				datos[y * w + x] = caida_en_trozo(y * w + x)
	return Image.create_from_data(w, h, false, Image.FORMAT_RF, datos.to_byte_array())


func textura_caida() -> ImageTexture:
	var img: Image = imagen_caida()
	if _tex_caida == null:
		_tex_caida = ImageTexture.create_from_image(img)
	else:
		_tex_caida.update(img)
	return _tex_caida


## --- W0 · Eventos ---
## Lo que acaba de pasar y el dibujo debe animar una vez: entra agua, se rompe hielo, se evapora, se hiela. Uno por trocito (el último gana) y se tiran
## solos a los VIDA_EVENTO s si nadie los consume. No tocan la simulación.
func _evento(i: int, tipo: int, intensidad: float) -> void:
	_eventos[i] = Vector3(float(tipo), clampf(intensidad, 0.1, 1.0), _t)


func _podar_eventos() -> void:
	for i in _eventos.keys():
		if _t - (_eventos[i] as Vector3).z > VIDA_EVENTO:
			_eventos.erase(i)


## Imagen RG8 w × h (mismo origen y texel que `textura()`): R = tipo (EVENTO_*, 0 = nada), G = intensidad (255 = 1). Con `consumir` (por defecto) los
## eventos se borran: el dibujo los lee UNA vez por fotograma de dibujo.
func imagen_eventos(consumir: bool = true) -> Image:
	if _eventos.is_empty() and _img_eventos != null and _img_eventos_vacia:
		return _img_eventos
	var datos := PackedByteArray()
	datos.resize(w * h * 2)
	var n: int = 0
	for i in _eventos:
		var v: Vector3 = _eventos[i]
		if _t - v.z <= VIDA_EVENTO:
			datos[int(i) * 2] = int(v.x)
			datos[int(i) * 2 + 1] = int(roundf(v.y * 255.0))
			n += 1
	_img_eventos = Image.create_from_data(w, h, false, Image.FORMAT_RG8, datos)
	_img_eventos_vacia = n == 0
	if consumir:
		_eventos.clear()
	return _img_eventos



## Los mismos eventos como lista, con posición en el mundo (para soltar partículas): [{tipo, intensidad, pos: Vector3 (centro del trocito, en la superficie)}].
func eventos_pendientes(consumir: bool = false) -> Array:
	var r: Array = []
	for i in _eventos:
		var v: Vector3 = _eventos[i]
		if _t - v.z <= VIDA_EVENTO:
			var k: int = int(i)
			r.append({"tipo": int(v.x), "intensidad": v.y, "pos": Vector3((float(k % w) + 0.5) * l, suelo[k] + prof[k], (float(k / w) + 0.5) * l)})
	if consumir:
		_eventos.clear()
	return r


## --- El paso ---

func paso(delta: float) -> void:
	_t += delta
	if _t - _ritmo_hielo_t > 0.5:
		_ritmo_hielo_t = _t
		_ritmo_hielo_cache.clear()
	if not _eventos.is_empty():
		_podar_eventos()
	_acumulado = minf(_acumulado + delta, PASO_FIJO * float(MAX_PASOS))
	var n_pasos: int = 0
	while _acumulado >= PASO_FIJO and n_pasos < MAX_PASOS:
		_acumulado -= PASO_FIJO
		if not _rampas.is_empty():
			_avanzar_rampas(PASO_FIJO)
		if not _topes.is_empty():
			_gastar_topes(PASO_FIJO)
		_paso(PASO_FIJO)
		if not _cerrar_tras_paso.is_empty():
			for c in _cerrar_tras_paso:
				fuente_en(c, 0.0)
			_cerrar_tras_paso.clear()
		n_pasos += 1
	if n_pasos > 0:
		_revisar_casillas()


## F4 (29/10): Callable(celda: Vector2i) -> float, cuánto dura el hielo en esa casilla frente a lo normal (`Mundo3D` conecta `EstadoZona3D.factor_hielo_dura`: calor 1/3, frío ×100). Vacío = 1.
var factor_hielo_dura: Callable = Callable()
var _ritmo_hielo_cache: Dictionary = {}          ## casilla -> ritmo del reloj del hielo (1 / factor); se vacía cada medio segundo
var _ritmo_hielo_t: float = 0.0


## A qué ritmo corre el reloj del trocito `i` de hielo (1 = normal, 3 = se deshace en un tercio).
func _ritmo_hielo(i: int) -> float:
	if not factor_hielo_dura.is_valid():
		return 1.0
	var c := Vector2i((i % w) / sub, (i / w) / sub)
	if not _ritmo_hielo_cache.has(c):
		_ritmo_hielo_cache[c] = 1.0 / maxf(float(factor_hielo_dura.call(c)), 0.01)
	return float(_ritmo_hielo_cache[c])


func _paso(dt: float) -> void:
	if _x1 < _x0:
		return                                  # no hay agua, ni fuentes, ni nada mojado: nada que hacer
	var area: float = l * l
	var b_fu: float = 0.0                          # balance (ver `bal_*`): se suma a los acumulados al final del paso
	var b_fi: float = 0.0
	var b_ab: float = 0.0
	var b_re: float = 0.0
	# Solo se recorre la caja donde hay algo (más un trocito de margen: el agua avanza como mucho uno por paso).
	var x0: int = maxi(0, _x0 - 1)
	var x1: int = mini(w - 1, _x1 + 1)
	var y0: int = maxi(0, _y0 - 1)
	var y1: int = mini(h - 1, _y1 + 1)
	# (Lo que `imagen()` tiene que rehacer y las casillas que `_revisar_casillas` mira se marcan al final, con lo que el paso ha recorrido de verdad.)
	_en_paso = true
	var dormir: bool = DORMIR
	var hay_dormidos: bool = _n_dormidos > 0
	# 6/12 (optimización, mismo resultado bit a bit): de la caja solo se recorre, fila a fila, el tramo con trocitos ACTIVOS (`_activo`). Un trocito
	# inactivo de la caja no cambia en todo el paso (seco, sin fuente, sin nivel fijo, sin hielo, sin marca de hechizo, sin caudal) y los pasos 1-3
	# no le harían nada; el orden de los que sí se recorren es el mismo que antes, así que las sumas del balance salen idénticas.
	# En el Pasadizo la caja es casi toda pared y terreno seco: se recorre un 4 % de ella.
	var filas: int = y1 - y0 + 1
	var t_lo := PackedInt32Array()                  # tramo de la fila y0 + f que se recorre (vacío si t_lo > t_hi)
	var t_hi := PackedInt32Array()
	t_lo.resize(filas)
	t_hi.resize(filas)
	for fi in range(filas):
		var y: int = y0 + fi
		t_lo[fi] = maxi(x0, mini(_act_lo[y], _pend_lo[y]))
		t_hi[fi] = mini(x1, maxi(_act_hi[y], _pend_hi[y]))
	# 1) Fuentes, niveles fijos y absorción de las láminas finas.
	for fi in range(filas):
		var y: int = y0 + fi
		for x in range(t_lo[fi], t_hi[fi] + 1):
			var i: int = y * w + x
			if cerrado[i] == 1:
				continue
			if hay_dormidos and dormido[i] == 1:
				continue                            # dormido: ni se absorbe ni se fija (ver DORMIR)
			if helado[i] == 1:
				hielo_t[i] -= dt * _ritmo_hielo(i)
				if hielo_t[i] <= 0.0:
					_caducados[Vector2i((i % w) / sub, (i / w) / sub)] = true    # C2: por tiempo, no por fuego (ver `tomar_caducado`)
					_soltar_trozo(i)            # se acabó el tiempo: vuelve a ser agua, la misma de antes
				else:
					mojado[i] = SECA_EN
					continue                    # el hielo no se absorbe, ni recibe fuentes, ni se fija a un nivel
			if fuente[i] != 0.0:
				var a_fu: float = prof[i]
				prof[i] = maxf(0.0, prof[i] + fuente[i] * dt / area)
				b_fu += prof[i] - a_fu
			if fijo[i] > -INF:
				var a_fi: float = prof[i]
				prof[i] = maxf(0.0, fijo[i] - suelo[i])
				b_fi += prof[i] - a_fi
			var p: float = prof[i]
			if p > PROF_MIN:
				mojado[i] = SECA_EN
				if hz[i] == 1:
					mojado[i] = SECA_HECHIZO
				# `<=` y no `<`: el recorte K del caudal deja el último trocito justo en RETIENE (= PROF_CHARCO) y,
				# con `<`, esa lámina se quedaba para siempre (el charco nunca se absorbía ni la casilla se secaba).
				# La holgura cubre el redondeo de guardar en float32.
				# (`_vaso_masc`: el suelo de un vaso ESTABLE no se bebe la lámina: la mezcla la reparte pareja por todo el fondo y se perdería más de lo que entra. Solo se mira dentro de este `if`.)
				if p <= PROF_CHARCO + 1.0e-5 and fuente[i] == 0.0 and fijo[i] == -INF and _vaso_masc[i] == 0 and _pozo_masc[i] == 0:
					if hz[i] == 1:
						absorbido_hz += minf(p, ABSORBE * dt) * area      # (se cuenta la del agua de hechizo, para que echada = presente + absorbida)
					prof[i] = maxf(0.0, p - ABSORBE * dt)
					b_ab += p - prof[i]
				if hz[i] == 1 and prof[i] <= HZ_PELICULA and fuente[i] == 0.0 and fijo[i] == -INF and _pozo_masc[i] == 0:
					var bebe: float = minf(prof[i], ABSORBE_HZ * dt)      # la película de un hechizo se la bebe el suelo (la casilla queda empapada, esa agua desaparece)
					absorbido_hz += bebe * area
					var a_hz: float = prof[i]
					prof[i] -= bebe
					b_ab += a_hz - prof[i]
			else:
				b_re -= p                      # (balance) lo que se tira
				prof[i] = 0.0                  # restos por debajo de PROF_MIN: fuera (si no, se quedan sin absorber nunca)
				hz[i] = 0
				if mojado[i] > 0.0:
					mojado[i] = maxf(0.0, mojado[i] - dt)
	# 2) Caudal de salida de cada trocito con agua hacia sus 4 vecinos, recortado para no sacar más de lo que hay (K).
	var k_g: float = dt * l * G
	var amortigua: float = pow(AMORTIGUA, dt)  # por paso, para que no dependa de PASO_FIJO
	for fi in range(filas):
		var y: int = y0 + fi
		for x in range(t_lo[fi], t_hi[fi] + 1):
			var i: int = y * w + x
			var b: int = i * 4
			if hay_dormidos and dormido[i] == 1:
				continue                            # dormido: su caudal ya es 0
			if cerrado[i] == 1 or helado[i] == 1 or prof[i] <= RETIENE:
				caudal[b] = 0.0
				caudal[b + 1] = 0.0
				caudal[b + 2] = 0.0
				caudal[b + 3] = 0.0
				if hay_dormidos and cerrado[i] == 0 and helado[i] == 0:
					# Seco o con lámina: si un vecino dormido está más alto, ese vecino tiene que correr hacia aquí.
					var sup_s: float = suelo[i] + prof[i]
					for k in range(4):
						var j: int = vecinos[b + k]
						if j >= 0 and dormido[j] == 1 and pared_borde[b + k] == 0 and suelo[j] + prof[j] - sup_s > DORMIR_DH:
							_despertar(j)
				if dormir:
					_quieto[i] = 0
				continue
			var sup: float = suelo[i] + prof[i]
			var total: float = 0.0
			# ¿Quieto? Solo agua que no cambia sola (sin fuente, sin vaso estable, sin lámina que el suelo se beba).
			var quieto: bool = dormir and fuente[i] == 0.0 and _vaso_masc[i] == 0 and prof[i] > (HZ_PELICULA if hz[i] == 1 else PROF_CHARCO) + 0.01
			for k in range(4):
				var j: int = vecinos[b + k]
				var v: float = 0.0
				if j >= 0 and cerrado[j] == 0 and helado[j] == 0 and pared_borde[b + k] == 0:     # 26/11: un borde con pared no deja pasar
					var dif: float = sup - suelo[j] - prof[j]
					v = maxf(0.0, caudal[b + k] * amortigua + k_g * (HZ_FRENO if hz[i] == 1 else 1.0) * dif)
					if dif > DORMIR_DH or (dif < -DORMIR_DH and prof[j] > RETIENE):
						quieto = false               # el agua pasaría de uno a otro
						if hay_dormidos and dormido[j] == 1:
							_despertar(j)
				caudal[b + k] = v
				total += v
			if total > 0.0:
				var tope: float = (prof[i] - RETIENE) * area / (total * dt)
				if tope < 1.0:
					for k in range(4):
						caudal[b + k] *= tope
			if dormir:
				if quieto and total * dt / area < DORMIR_DV:
					_quieto[i] += 1
					if _quieto[i] >= DORMIR_PASOS:
						_dormir(i)
				else:
					_quieto[i] = 0
	# 2 bis) Límite de caudal de salida de las casillas limitadas (compuerta con `caudal=`/`tarda=`): solo se REDUCE lo que sale, así que el recorte K sigue valiendo.
	if not _limites.is_empty():
		for c in _limites:
			_recortar_salida(c as Vector2i, float(_limites[c]))
	# 3) Mover el agua: lo que sale de i entra en su vecino (conserva el volumen exactamente). Y la caja nueva.
	for fi in range(filas):
		var y: int = y0 + fi
		for x in range(t_lo[fi], t_hi[fi] + 1):
			var i: int = y * w + x
			var b: int = i * 4
			if hay_dormidos and dormido[i] == 1:
				continue
			for k in range(4):
				var f: float = caudal[b + k]
				if f <= 0.0:
					continue
				var j: int = vecinos[b + k]
				var dv: float = f * dt / area
				# La marca de agua de hechizo viaja con el agua, pero SOLO a suelo seco o con película (16/11, prueba_agua_hz_cauce: antes se le pegaba a todo trocito al que
				# llegara una gota y un cauce o un estanque vecino quedaban marcados para siempre: frenados al 55 % y con el nivel un 67 % distinto). El agua que ya estaba
				# (más que una película, o con manantial o nivel fijo) NO se vuelve de hechizo; y si a un trocito marcado le entra agua de verdad sin marca, gana esa.
				if hz[i] == 1:
					if hz[j] == 0 and prof[j] <= HZ_PELICULA and fuente[j] == 0.0 and fijo[j] == -INF:
						hz[j] = 1
				elif hz[j] == 1 and prof[i] > HZ_PELICULA:
					hz[j] = 0
				prof[i] -= dv
				prof[j] += dv
	_x0 = w
	_x1 = -1
	_y0 = h
	_y1 = -1
	# La caja nueva y los trocitos activos: solo pueden haber cambiado los recorridos y sus cuatro vecinos (el agua avanza un trocito por paso).
	_act_lo.fill(w)
	_act_hi.fill(-1)
	var rx0: int = w                                # lo que este paso ha podido cambiar: lo recorrido y sus vecinos (para `imagen()` y `_revisar_casillas`)
	var rx1: int = -1
	var ry0: int = h
	var ry1: int = -1
	for fi in range(filas):
		var y: int = y0 + fi
		var lo: int = w
		var hi: int = -1
		for d in range(maxi(0, fi - 1), mini(filas - 1, fi + 1) + 1):
			if t_lo[d] <= t_hi[d]:
				lo = mini(lo, t_lo[d] - 1)
				hi = maxi(hi, t_hi[d] + 1)
		lo = maxi(x0, lo)
		hi = mini(x1, hi)
		if lo <= hi:
			rx0 = mini(rx0, lo)
			rx1 = maxi(rx1, hi)
			ry0 = mini(ry0, y)
			ry1 = maxi(ry1, y)
			if lo < _sf_lo[y]:
				_sf_lo[y] = lo
			if hi > _sf_hi[y]:
				_sf_hi[y] = hi
		for x in range(lo, hi + 1):
			var i: int = y * w + x
			if prof[i] < 0.0:
				b_re -= prof[i]                # (balance) lo que se crea al recortar el negativo
				prof[i] = 0.0                  # restos de redondeo: el recorte K ya impide vaciar de más
			if prof[i] > 0.0 or mojado[i] > 0.0 or fuente[i] != 0.0 or fijo[i] > -INF or helado[i] == 1:
				_x0 = mini(_x0, x)
				_x1 = maxi(_x1, x)
				_y0 = mini(_y0, y)
				_y1 = maxi(_y1, y)
				if not hay_dormidos or dormido[i] == 0:
					_activo(x, y)
			elif hz[i] == 1:
				_activo(x, y)
			else:
				var b: int = i * 4
				if caudal[b] != 0.0 or caudal[b + 1] != 0.0 or caudal[b + 2] != 0.0 or caudal[b + 3] != 0.0:
					_activo(x, y)
		# Lo pendiente de esta fila (marcas de fuera de la clase) ya se ha recorrido si cabía en la caja: se olvida.
		if _pend_lo[y] <= _pend_hi[y] and _pend_lo[y] >= x0 and _pend_hi[y] <= x1:
			_pend_lo[y] = w
			_pend_hi[y] = -1
	if rx0 <= rx1:
		var r := Rect2i(rx0, ry0, rx1 - rx0 + 1, ry1 - ry0 + 1)
		_trabajo = _trabajo.merge(r) if _trabajo.has_area() else r
		_sx0 = mini(_sx0, rx0)
		_sx1 = maxi(_sx1, rx1)
		_sy0 = mini(_sy0, ry0)
		_sy1 = maxi(_sy1, ry1)
	# El agua dormida sigue siendo agua: la caja la abarca (la leen el dibujo, la textura de mojado…).
	if _n_dormidos > 0:
		_x0 = mini(_x0, _dx0)
		_x1 = maxi(_x1, _dx1)
		_y0 = mini(_y0, _dy0)
		_y1 = maxi(_y1, _dy1)
	else:
		_dx0 = w
		_dx1 = -1
		_dy0 = h
		_dy1 = -1
	_en_paso = false
	for i in _despiertos:
		_incluir(i)
	_despiertos.clear()
	bal_fuentes += b_fu * area
	bal_fijo += b_fi * area
	bal_absorbido += b_ab * area
	bal_restos += b_re * area
	# 4) Vasos estables (opcional, apagado por defecto): DESPUÉS de mover el agua, cada uno nivela su cantidad en un plano. Ver `vaso_estable`.
	if not _vasos.is_empty():
		_nivelar_vasos(dt)


## Escala los flujos que salen de la casilla `c` hacia trocitos de otras casillas para que sumen como mucho `q` (ver `limitar_paso`).
func _recortar_salida(c: Vector2i, q: float) -> void:
	var t: PackedInt32Array = _trozos(c)
	var suma: float = 0.0
	for i in t:
		for k in range(4):
			var j: int = vecinos[i * 4 + k]
			if j >= 0 and Vector2i((j % w) / sub, (j / w) / sub) != c:
				suma += caudal[i * 4 + k]
	if suma <= q:
		return
	var f: float = q / suma
	for i in t:
		for k in range(4):
			var j: int = vecinos[i * 4 + k]
			if j >= 0 and Vector2i((j % w) / sub, (j / w) / sub) != c:
				caudal[i * 4 + k] *= f


## El fondo de estas casillas (un pozo entero) deja de beberse el agua: ver `_pozo_masc`.
func retener_pozo(celdas: Array) -> void:
	for c in celdas:
		if _dentro_casilla(c as Vector2i):
			for i in _trozos(c as Vector2i):
				_pozo_masc[i] = 1
				hz[i] = 0


## Marca como agua de HECHIZO el agua (presente y futura) de los trocitos de una casilla: la de `HechizoVivo._materia_liquido` en suelo sin manantial. Ver HZ_PELICULA.
func marcar_hechizo(c: Vector2i) -> void:
	for i in _trozos(c):
		if prof[i] <= HZ_PELICULA and fijo[i] == -INF:      # el agua que ya había ahí (un estanque, un cauce) no pasa a ser de hechizo. (No se mira `fuente`: el hechizo acaba de abrir aquí su propio manantial temporal.)
			hz[i] = 1
			_pendiente(i % w, i / w)


## Amplía la caja de trabajo para que incluya el trocito i (al echar agua, poner una fuente, fijar un nivel…).
func _incluir(i: int) -> void:
	_incluir_xy(i % w, i / w)


func _incluir_xy(x: int, y: int) -> void:
	_x0 = mini(_x0, x)
	_x1 = maxi(_x1, x)
	_y0 = mini(_y0, y)
	_y1 = maxi(_y1, y)
	_sx0 = mini(_sx0, x)
	_sx1 = maxi(_sx1, x)
	_sy0 = mini(_sy0, y)
	_sy1 = maxi(_sy1, y)
	if x < _sf_lo[y]:
		_sf_lo[y] = x
	if x > _sf_hi[y]:
		_sf_hi[y] = x
	var r := Rect2i(x, y, 1, 1)                 # y las casillas de alrededor se revisan tras el próximo paso
	_trabajo = _trabajo.merge(r) if _trabajo.has_area() else r
	_pendiente(x, y)


## El trocito (x, y) queda ACTIVO tras el paso (ver `_paso`). Tramo por fila, de su primer a su último trocito activo.
func _activo(x: int, y: int) -> void:
	if x < _act_lo[y]:
		_act_lo[y] = x
	if x > _act_hi[y]:
		_act_hi[y] = x


## Alguien de fuera del paso ha dado trabajo al trocito (x, y): agua, fuente, nivel, hielo, marca de hechizo. El próximo paso lo recorre aunque
## no estuviera activo. Se olvida cuando un paso lo ha recorrido (si queda fuera de la caja, sigue pendiente hasta que la caja lo alcance).
func _pendiente(x: int, y: int) -> void:
	if x < _pend_lo[y]:
		_pend_lo[y] = x
	if x > _pend_hi[y]:
		_pend_hi[y] = x
	if _n_dormidos > 0:
		_despertar(y * w + x)                    # lo que alguien toca desde fuera no puede seguir dormido


## Marca el trocito `i` para que la próxima `imagen()` lo rehaga (ha cambiado su suelo, su agua o su caudal).
func _ensuciar(i: int) -> void:
	var x: int = i % w
	var y: int = i / w
	_sx0 = mini(_sx0, x)
	_sx1 = maxi(_sx1, x)
	_sy0 = mini(_sy0, y)
	_sy1 = maxi(_sy1, y)
	if x < _sf_lo[y]:
		_sf_lo[y] = x
	if x > _sf_hi[y]:
		_sf_hi[y] = x
	if _n_dormidos > 0 and not _en_paso:
		_pendiente(x, y)                         # (quitar agua, cambiar el suelo o una pared): el próximo paso lo recorre y despierta a quien haga falta


## Duerme el trocito `i` (ver DORMIR): deja de recorrerse y su caudal queda a 0.
func _dormir(i: int) -> void:
	dormido[i] = 1
	_quieto[i] = 0
	_n_dormidos += 1
	var b: int = i * 4
	caudal[b] = 0.0
	caudal[b + 1] = 0.0
	caudal[b + 2] = 0.0
	caudal[b + 3] = 0.0
	var x: int = i % w
	var y: int = i / w
	_dx0 = mini(_dx0, x)
	_dx1 = maxi(_dx1, x)
	_dy0 = mini(_dy0, y)
	_dy1 = maxi(_dy1, y)


## Despierta el trocito `i` si estaba dormido: el próximo paso vuelve a recorrerlo.
func _despertar(i: int) -> void:
	if dormido[i] == 0:
		return
	dormido[i] = 0
	_quieto[i] = 0
	_n_dormidos -= 1
	if _en_paso:
		_despiertos.append(i)                    # la caja se rehace al final del paso: se mete entonces
	else:
		_incluir(i)


## Despierta toda el agua dormida.
func despertar_todo() -> void:
	if _n_dormidos == 0:
		return
	for y in range(maxi(0, _dy0), mini(h - 1, _dy1) + 1):
		for x in range(maxi(0, _dx0), mini(w - 1, _dx1) + 1):
			if dormido[y * w + x] == 1:
				dormido[y * w + x] = 0
				_incluir_xy(x, y)
	_n_dormidos = 0
	_quieto.fill(0)


## Cuántos trocitos hay dormidos (para las pruebas y el perfil).
func n_dormidos() -> int:
	return _n_dormidos


## La próxima `imagen()` se rehace entera. Para quien escribe `suelo`, `prof` o `caudal` a mano desde fuera (pruebas y laboratorios).
func invalidar_imagen() -> void:
	_img_todo = true
	despertar_todo()                             # quien escribe a mano puede haber tocado agua dormida
	_pend_lo.fill(0)                             # y el próximo paso recorre la caja entera, como antes del 6/12
	_pend_hi.fill(w - 1)


## --- Para el dibujo (Pipeline) ---

## Imagen w × h, una texel por trocito: R = Y de la superficie (o del suelo si seco), G = profundidad, B = corriente en x,
## A = corriente en z. Formato RGBAF (32 bits por canal). El shader del agua la lee con `texelFetch` o filtrada.
## Para el dibujo: con G por debajo de ~0,05 u es una LÁMINA (suelo mojado, brillo), no agua que se vea como tal.
## Se rellena un PackedFloat32Array y se crea la imagen de golpe (set_pixel texel a texel es mucho más lento). Llamarla a
## unas 10-15 veces por segundo basta: el agua no cambia tan deprisa y el shader interpola.
func imagen() -> Image:
	# Solo se rehace la caja sucia más un trocito de margen (la corriente de un trocito lee el caudal de sus vecinos); el resto no ha cambiado.
	var x0: int = 0
	var x1: int = w - 1
	var y0: int = 0
	var y1: int = h - 1
	if _img_todo or _img_datos.size() != w * h * 4:
		_img_datos.resize(w * h * 4)
	else:
		x0 = maxi(0, _sx0 - 1)
		x1 = mini(w - 1, _sx1 + 1)
		y0 = maxi(0, _sy0 - 1)
		y1 = mini(h - 1, _sy1 + 1)
	# 13/12: dentro de la caja sucia, cada fila rehace solo su tramo sucio y el de las filas de arriba y de abajo, con un trocito de margen.
	var por_filas: bool = not _img_todo and _sf_lo.size() == h and _sf_hi.size() == h
	var f_lo := PackedInt32Array()
	var f_hi := PackedInt32Array()
	if por_filas:
		f_lo = _sf_lo.duplicate()
		f_hi = _sf_hi.duplicate()
	if _sf_lo.size() == h:
		_sf_lo.fill(w)
		_sf_hi.fill(-1)
	_img_todo = false
	_sx0 = w
	_sx1 = -1
	_sy0 = h
	_sy1 = -1
	for y in range(y0, y1 + 1):
		var fx0: int = x0
		var fx1: int = x1
		if por_filas:
			fx0 = w
			fx1 = -1
			for d in range(maxi(0, y - 1), mini(h - 1, y + 1) + 1):
				if f_lo[d] <= f_hi[d]:
					fx0 = mini(fx0, f_lo[d] - 1)
					fx1 = maxi(fx1, f_hi[d] + 1)
			fx0 = maxi(x0, fx0)
			fx1 = mini(x1, fx1)
		for x in range(fx0, fx1 + 1):
			var i: int = y * w + x
			var p: float = prof[i]
			var v: Vector2 = _velocidad(i) if p > PROF_MIN else Vector2.ZERO
			_img_datos[i * 4] = suelo[i] + p
			_img_datos[i * 4 + 1] = p
			_img_datos[i * 4 + 2] = v.x
			_img_datos[i * 4 + 3] = v.y
	if COMPROBAR_IMAGEN and _img_datos != _datos_imagen_entera():
		push_error("AguaSim3D.imagen(): la imagen por caja sucia no coincide con la entera (alguien escribe el agua sin `_ensuciar` ni `invalidar_imagen`)")
	_img = Image.create_from_data(w, h, false, Image.FORMAT_RGBAF, _img_datos.to_byte_array())
	return _img


## Los datos de la imagen calculados enteros, como se hacía antes del 6/12. Solo para comprobar (`COMPROBAR_IMAGEN`).
func _datos_imagen_entera() -> PackedFloat32Array:
	var datos := PackedFloat32Array()
	datos.resize(w * h * 4)
	for i in range(w * h):
		var v: Vector2 = _velocidad(i) if prof[i] > PROF_MIN else Vector2.ZERO
		datos[i * 4] = suelo[i] + prof[i]
		datos[i * 4 + 1] = prof[i]
		datos[i * 4 + 2] = v.x
		datos[i * 4 + 3] = v.y
	return datos


## La misma imagen como textura, actualizada en el sitio (no crea una textura nueva cada vez).
func textura() -> ImageTexture:
	var img: Image = imagen()
	if _tex == null:
		_tex = ImageTexture.create_from_image(img)
	else:
		_tex.update(img)
	return _tex


## Para el dibujo del hielo (11.14): imagen RG8 de w × h, mismo origen y tamaño de texel que `textura()`.
## R = 255 si el trocito está helado; G = lo que le queda de hielo respecto a lo que tenía al helarse (255 = recién helado,
## 0 = a punto de soltarse). Si no hay hielo, no recorre nada: devuelve la misma imagen de ceros.
func textura_hielo() -> ImageTexture:
	var img: Image = imagen_hielo()
	if _tex_hielo == null:
		_tex_hielo = ImageTexture.create_from_image(img)
	else:
		_tex_hielo.update(img)
	return _tex_hielo


## La imagen de textura_hielo() sin subirla a la tarjeta (las pruebas la leen directamente).
func imagen_hielo() -> Image:
	if _img_hielo != null and not _hielo_vivo:
		return _img_hielo
	var datos := PackedByteArray()
	datos.resize(w * h * 2)
	var vivo: bool = false
	for i in range(w * h):
		if helado[i] == 1:
			vivo = true
			datos[i * 2] = 255
			datos[i * 2 + 1] = int(clampf(hielo_t[i] / maxf(hielo_ini[i], 0.001), 0.0, 1.0) * 255.0)
	_hielo_vivo = vivo
	_img_hielo = Image.create_from_data(w, h, false, Image.FORMAT_RG8, datos)
	return _img_hielo


## --- Internos ---

func _dentro_casilla(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ancho and c.y < alto


func _trozos(c: Vector2i) -> PackedInt32Array:
	var r := PackedInt32Array()
	if not _dentro_casilla(c):
		return r
	for sy in range(sub):
		for sx in range(sub):
			r.append((c.y * sub + sy) * w + c.x * sub + sx)
	return r


func _trozo_de(pos: Vector3) -> int:
	var x: int = int(floorf(pos.x / l))
	var y: int = int(floorf(pos.z / l))
	if x < 0 or y < 0 or x >= w or y >= h:
		return -1
	return y * w + x


func _trozos_en_circulo(pos: Vector3, radio: float) -> PackedInt32Array:
	var r := PackedInt32Array()
	var x0: int = maxi(0, int(floorf((pos.x - radio) / l)))
	var x1: int = mini(w - 1, int(floorf((pos.x + radio) / l)))
	var y0: int = maxi(0, int(floorf((pos.z - radio) / l)))
	var y1: int = mini(h - 1, int(floorf((pos.z + radio) / l)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cx: float = (float(x) + 0.5) * l - pos.x
			var cy: float = (float(y) + 0.5) * l - pos.z
			var i: int = y * w + x
			if cx * cx + cy * cy <= radio * radio and cerrado[i] == 0:
				r.append(i)
	if r.is_empty():
		var i: int = _trozo_de(pos)
		if i >= 0 and cerrado[i] == 0:
			r.append(i)
	return r


func _vecino(x: int, y: int, k: int) -> int:
	match k:
		0:
			return y * w + x - 1 if x > 0 else -1
		1:
			return y * w + x + 1 if x < w - 1 else -1
		2:
			return (y - 1) * w + x if y > 0 else -1
		_:
			return (y + 1) * w + x if y < h - 1 else -1


func _cero_caudal(i: int) -> void:
	_ensuciar(i)
	for k in range(4):
		caudal[i * 4 + k] = 0.0


## Cerrar un trocito con agua dentro: el agua se reparte entre los vecinos abiertos (si no hay ninguno, se queda encima:
## no se destruye agua por levantar tierra en mitad de un lago cerrado).
## 3/12: al cerrar una casilla su agua va a las vecinas que ya tienen agua (ver `_poner_cerrado`). false = a partes iguales a todas, como antes.
static var REPARTO_A_VECINAS_CON_AGUA: bool = true


func _poner_cerrado(i: int, si: bool) -> void:
	_vasos_sucios = true                            # la geometría cambia: los vasos estables recalculan su región
	_ensuciar(i)
	if not si:
		cerrado[i] = 0
		return
	if cerrado[i] == 1:
		return
	if helado[i] == 1:
		_soltar_trozo(i)                        # la tierra o el muro desplazan el agua: el hielo se rompe
	var abiertos: Array[int] = []
	for k in range(4):
		var j: int = vecinos[i * 4 + k]
		if j >= 0 and cerrado[j] == 0 and pared_borde[i * 4 + k] == 0:     # por un borde con pared no se reparte agua
			abiertos.append(j)
	# 3/12 (sala de vasos comunicantes): antes iba a partes iguales a las cuatro vecinas y, al cerrar una compuerta entre vasos, parte del agua caía
	# en el suelo seco del pasillo: quedaba de lámina y el suelo se la bebía (0,5 u³ en la prueba). Ahora va a las vecinas que YA tienen agua (el
	# vaso de al lado); si no hay, a las de suelo más bajo que esta agua; si tampoco, a todas, como antes. (Compuerta3D sube el suelo de su casilla a
	# ras antes de cerrarla, así que comparar solo suelos no bastaba.)
	var con_agua: Array[int] = []
	var bajos: Array[int] = []
	for j in abiertos:
		if prof[j] > RETIENE:
			con_agua.append(j)
		elif suelo[j] < suelo[i] + prof[i]:
			bajos.append(j)
	if not REPARTO_A_VECINAS_CON_AGUA:
		pass
	elif not con_agua.is_empty():
		abiertos = con_agua
	elif not bajos.is_empty():
		abiertos = bajos
	if prof[i] > 0.0 and not abiertos.is_empty():
		var parte: float = prof[i] / float(abiertos.size())
		for j in abiertos:
			prof[j] += parte
			_incluir(j)
		prof[i] = 0.0
	cerrado[i] = 1
	_cero_caudal(i)


## Corriente media del trocito (u/s): lo que entra por un lado y sale por el otro, entre la sección mojada.
func _velocidad(i: int) -> Vector2:
	var p: float = prof[i]
	if p <= PROF_MIN:
		return Vector2.ZERO
	var b: int = i * 4
	var izq: int = vecinos[b]
	var der: int = vecinos[b + 1]
	var arr: int = vecinos[b + 2]
	var aba: int = vecinos[b + 3]
	var entra_izq: float = caudal[izq * 4 + 1] if izq >= 0 else 0.0
	var entra_der: float = caudal[der * 4 + 0] if der >= 0 else 0.0
	var entra_arr: float = caudal[arr * 4 + 3] if arr >= 0 else 0.0
	var entra_aba: float = caudal[aba * 4 + 2] if aba >= 0 else 0.0
	var qx: float = (entra_izq - caudal[b] + caudal[b + 1] - entra_der) * 0.5
	var qz: float = (entra_arr - caudal[b + 2] + caudal[b + 3] - entra_aba) * 0.5
	return Vector2(qx, qz) / (l * p)


func _avisar_casilla(c: Vector2i) -> void:
	var ahora: bool = es_agua_casilla(c)
	var idx: int = c.y * ancho + c.x
	if (_era_agua[idx] == 1) != ahora:
		_era_agua[idx] = 1 if ahora else 0
		_cambios.append({"c": c, "agua": ahora})


## Solo mira las casillas que tocan la caja de trabajo de los últimos pasos: fuera de ella no ha cambiado nada (lo que era
## agua tenía agua, y lo que tiene agua está siempre dentro de la caja).
func _revisar_casillas() -> void:
	if not _trabajo.has_area():
		return
	var cx0: int = _trabajo.position.x / sub
	var cy0: int = _trabajo.position.y / sub
	var cx1: int = (_trabajo.end.x - 1) / sub
	var cy1: int = (_trabajo.end.y - 1) / sub
	_trabajo = Rect2i()
	var por: float = 1.0 / float(sub * sub)
	for cy in range(cy0, cy1 + 1):
		for cx in range(cx0, cx1 + 1):
			var i0: int = (cy * sub) * w + cx * sub
			var suma: float = 0.0
			for sy in range(sub):
				for sx in range(sub):
					suma += prof[i0 + sy * w + sx]
			var n_hielo: int = 0
			for sy in range(sub):
				for sx in range(sub):
					n_hielo += helado[i0 + sy * w + sx]
			var ahora: bool = n_hielo * 2 <= sub * sub and suma * por >= UMBRAL_AGUA
			var idx: int = cy * ancho + cx
			if (_era_agua[idx] == 1) != ahora:
				_era_agua[idx] = 1 if ahora else 0
				_cambios.append({"c": Vector2i(cx, cy), "agua": ahora})
