class_name LobernoSalto
extends RefCounted
## 5/12/2026 · EL LOBERNO SALTA (decisión de Pablo: «un enemigo más agresivo que cierre distancia»). Lo crea `Combate3D._ready` para el id «loberno» (`LobernoSalto.nuevo`) y lo consulta en tres sitios:
## `_physics_process` (`tick`: el enfriamiento), `_ia` (`continuar` mientras dura el salto y `intentar` en la rama «persigue») y `_cancelar_ataque` (`cancelar`: golpe, aturdimiento, empuje, hielo...).
## Interruptor: `LobernoSalto.ACTIVO = false` y el loberno vuelve al cuerpo a cuerpo genérico de siempre (mordisco).
##
##  1. SE AGAZAPA: a entre LOBERNO_SALTO_MIN y LOBERNO_SALTO_MAX u de la jugadora, a su nivel y con línea libre, se queda quieto LOBERNO_SALTO_AVISO s. Saca el aviso de siempre (`AvisoAtaque3D`, ROJO: la
##     guardia lo para y la voltereta lo esquiva) con la FRANJA hasta donde caerá: la posición de la jugadora al EMPEZAR + LOBERNO_SALTO_PASADO u, a lo largo de la línea que los une. No corrige en el aire.
##     El aviso dura hasta el aterrizaje (AVISO + VUELO): la ventana de voltereta perfecta (VENTANA_CUERPO, 0,25 s) son los últimos 0,25 s, ya con él en el aire.
##  2. SALTA: LOBERNO_SALTO_VUELO s en línea recta por la franja (arco vertical del modelo, sin clip de salto). Se para donde algo sólido le corte el paso (`Combate3D._puede_estar`): nunca atraviesa un muro.
##  3. ATERRIZA: si la jugadora está dentro de la franja recorrida le hace LOBERNO_SALTO_DANO (con empuje: es un `recibir_dano` normal, que pasa por la guardia). Tras caer queda VENDIDO
##     LOBERNO_SALTO_DESCANSO s (ni ataca ni se aparta). El enfriamiento LOBERNO_SALTO_CD corre desde el aterrizaje; mientras tanto (y a menos de LOBERNO_SALTO_MIN u) usa su mordisco de siempre.
##  Coordinador de encuentros: el salto cuenta como ataque (necesita ficha de `CoordinadorEncuentro`; la suelta al aterrizar, porque `_golpe_pendiente` pasa a false).

## ---- Valores de diseño (Pablo los ajusta aquí) ----
static var ACTIVO: bool = true                      ## false = el loberno solo muerde, como antes
static var LOBERNO_SALTO_MIN: float = 2.5           ## u: más cerca muerde
static var LOBERNO_SALTO_MAX: float = 6.0           ## u: más lejos corre hacia ella
static var LOBERNO_SALTO_AVISO: float = 0.55        ## s agazapado y quieto antes de saltar (con el aviso rojo en el suelo)
static var LOBERNO_SALTO_VUELO: float = 0.35        ## s en el aire
static var LOBERNO_SALTO_DANO: float = 16.0         ## daño si la alcanza (bruto: la guardia gasta esto de aguante)
static var LOBERNO_SALTO_DESCANSO: float = 1.2      ## s vendido tras caer
static var LOBERNO_SALTO_CD: float = 3.5            ## s entre un salto y otro, contados desde que aterriza
static var LOBERNO_SALTO_CD_CORTADO: float = 1.0    ## s de enfriamiento si le cortan el salto (golpe, aturdimiento...) antes de aterrizar
static var LOBERNO_SALTO_PASADO: float = 1.0        ## u que cae más allá de donde estaba ella al empezar el aviso
static var LOBERNO_SALTO_ANCHO: float = 0.7         ## u: mitad del ancho de la franja (lo que hiere y lo que pinta el aviso)
static var LOBERNO_SALTO_ALTO: float = 0.9          ## u: altura del arco del modelo en el punto más alto del salto
static var LOBERNO_SALTO_PASO: float = 0.15         ## u: paso con que se comprueba el suelo durante el vuelo (que un muro fino no se salte)

enum Fase { LIBRE, AGAZAPADO, VUELO, DESCANSO }

var fase: Fase = Fase.LIBRE
var cd: float = 0.0                                 ## s de enfriamiento que quedan
var saltos: int = 0                                 ## saltos que han aterrizado (pruebas)
var aciertos: int = 0                               ## aterrizajes que han dado a la jugadora en la franja (los pare o no la guardia; pruebas)
var cortados: int = 0                               ## saltos cortados antes de aterrizar (pruebas)
var parados_por_muro: int = 0                       ## vuelos que acabaron antes por algo sólido (pruebas)
var recorrido: float = 0.0                          ## u recorridos en el último vuelo
var largo: float = 0.0                              ## u de la franja del último aviso
var dir: Vector3 = Vector3.ZERO                     ## hacia dónde salta (fijado al empezar el aviso)
var origen: Vector3 = Vector3.ZERO                  ## de dónde salta

var _c: Combate3D = null
var _t: float = 0.0


## Crea el salto de `c` si es un loberno. null en otro caso o con el interruptor apagado.
static func nuevo(c: Combate3D) -> LobernoSalto:
	if not ACTIVO or c == null or c.pj == null or c.pj.id != "loberno":
		return null
	var s := LobernoSalto.new()
	s._c = c
	return s


func activo() -> bool:
	return fase != Fase.LIBRE


## Cada fotograma (desde `Combate3D._physics_process`): el enfriamiento.
func tick(delta: float) -> void:
	cd = maxf(0.0, cd - delta)


## La rama «persigue» de `_ia`, a `distancia` u (horizontal) de la jugadora: ¿empieza un salto? true = sí (este fotograma ya es del salto).
func intentar(distancia: float) -> bool:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if not ACTIVO or fase != Fase.LIBRE or cd > 0.0 or j == null or not is_instance_valid(j) or j.muerto:
		return false
	if distancia < LOBERNO_SALTO_MIN or distancia > LOBERNO_SALTO_MAX:
		return false
	if absf(j.position.y - c.position.y) >= Terreno3D.ALTO_NIVEL * 0.9:
		return false
	if not Terreno3D.linea_libre(c.position, j.position) or (c.lanz != null and c.lanz.muro_entre(c.position, j.position)):
		return false
	if c._coordinable() and not CoordinadorEncuentro.puede(c):
		return false                                 # ya hay bastantes atacando: sigue con su conducta de siempre (se recoloca)
	_empezar(j)
	return true


func _empezar(j: Jugador3D) -> void:
	var c: Combate3D = _c
	var al_j: Vector3 = j.position - c.position
	al_j.y = 0.0
	dir = al_j.normalized() if al_j.length() > 0.01 else c.mirada
	origen = c.position
	largo = al_j.length() + LOBERNO_SALTO_PASADO
	recorrido = 0.0
	fase = Fase.AGAZAPADO
	_t = 0.0
	c.mirada = dir
	c.moviendo = 0
	c._carga = 0.0
	c._golpe_pendiente = true                        # mantiene la ficha del coordinador y deja claro que hay un golpe en camino
	c._quitar_aviso()
	if Combate3D.AVISAR_ATAQUES and c.mundo != null and c.is_inside_tree():
		c._aviso = AvisoAtaque3D.rectangulo(c.mundo, c.position, dir, largo, LOBERNO_SALTO_ANCHO, LOBERNO_SALTO_AVISO + LOBERNO_SALTO_VUELO, c, 0.0)
		c._aviso.ventana = AvisoAtaque3D.VENTANA_CUERPO       # la esquiva perfecta: los últimos 0,25 s, como el cuerpo a cuerpo
		c.avisos_dados += 1
	c._sostener_anticipacion(LOBERNO_SALTO_AVISO)
	Sfx3D.play(c, c.snd_alerta)
	PlayLog.event("loberno_salto_aviso", {"distancia": snappedf(al_j.length(), 0.1), "largo": snappedf(largo, 0.1), "aviso": LOBERNO_SALTO_AVISO})


## Mientras dura el salto (agazapado, en el aire o vendido), en lugar de la IA normal.
func continuar(delta: float) -> void:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	if j == null or not is_instance_valid(j) or j.muerto:
		cancelar()
		return
	match fase:
		Fase.AGAZAPADO:
			c.moviendo = 0
			c.mirada = dir
			_t += delta
			if _t >= LOBERNO_SALTO_AVISO:
				_despegar()
		Fase.VUELO:
			_volar(delta)
		Fase.DESCANSO:
			c.moviendo = 0
			var a: Vector3 = j.position - c.position
			a.y = 0.0
			if a.length() > 0.05:
				c.mirada = a.normalized()
			_t += delta
			if _t >= LOBERNO_SALTO_DESCANSO:
				fase = Fase.LIBRE


func _despegar() -> void:
	var c: Combate3D = _c
	fase = Fase.VUELO
	_t = 0.0
	recorrido = 0.0
	c.moviendo = 2
	c._v_avance = largo / maxf(LOBERNO_SALTO_VUELO, 0.05)
	PlayLog.event("loberno_salto", {"largo": snappedf(largo, 0.1)})


func _volar(delta: float) -> void:
	var c: Combate3D = _c
	_t += delta
	var k: float = clampf(_t / maxf(LOBERNO_SALTO_VUELO, 0.05), 0.0, 1.0)
	var meta: float = largo * k
	c.mirada = dir
	c.moviendo = 2
	while recorrido < meta - 0.0001:
		var paso: float = minf(LOBERNO_SALTO_PASO, meta - recorrido)
		var destino: Vector3 = c.position + dir * paso
		if not c._puede_estar(destino):
			parados_por_muro += 1
			_aterrizar()                             # algo sólido le corta el salto: cae ahí
			return
		c.position.x = destino.x
		c.position.z = destino.z
		recorrido += paso
	c._salto_y = LOBERNO_SALTO_ALTO * 4.0 * k * (1.0 - k)
	if k >= 1.0:
		_aterrizar()


func _aterrizar() -> void:
	var c: Combate3D = _c
	var j: Jugador3D = c.jugador
	c._salto_y = 0.0
	c.moviendo = 0
	c._golpe_pendiente = false                       # la ficha del coordinador pasa a otro en este mismo fotograma
	c._aviso = null                                  # el aviso acaba solo en su instante (destello); cancelar el ataque ya no lo toca
	fase = Fase.DESCANSO
	_t = 0.0
	cd = LOBERNO_SALTO_CD
	saltos += 1
	var dio: bool = false
	if not c.muerto and j != null and is_instance_valid(j) and not j.muerto and c.stun_timer <= 0.0 and c.interrupcion <= 0.0 and c.congelado <= 0.0 \
			and absf(j.position.y - c.position.y) < Terreno3D.ALTO_NIVEL * 0.9:
		var rel: Vector3 = j.position - origen
		rel.y = 0.0
		var delante: float = rel.dot(dir)
		var lado: float = absf(rel.dot(Vector3(-dir.z, 0.0, dir.x)))
		if delante >= 0.0 and delante <= recorrido and lado <= LOBERNO_SALTO_ANCHO:
			dio = true
			aciertos += 1
			Sfx3D.play(c, "maza_impacto")
			j.recibir_dano(LOBERNO_SALTO_DANO, c.position)
	PlayLog.event("loberno_aterriza", {"recorrido": snappedf(recorrido, 0.1), "dio": dio})


## Lo llama `Combate3D._cancelar_ataque` (golpe, aturdimiento, hielo, empuje, patina, cebo...). Idempotente. Cortarlo en el aire lo deja caer donde está, sin daño.
func cancelar() -> void:
	var c: Combate3D = _c
	match fase:
		Fase.LIBRE:
			return
		Fase.AGAZAPADO, Fase.VUELO:
			cortados += 1
			cd = maxf(cd, LOBERNO_SALTO_CD_CORTADO if fase == Fase.AGAZAPADO else LOBERNO_SALTO_CD)
			if c != null and is_instance_valid(c):
				c._salto_y = 0.0
				c._golpe_pendiente = false
				c._quitar_aviso()
			PlayLog.event("loberno_salto_cortado", {"fase": int(fase)})
	fase = Fase.LIBRE
