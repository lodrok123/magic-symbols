class_name Logica3D
extends Node3D

## PIEZA DE LÓGICA (16/12/2026, fase 1 de docs/PRINCIPIOS_PUZLES_2026-12-16.md: «los puzles combinan las observaciones»).
## Combina CUALQUIER condición del motor de puzles (las mismas de `si=`: `<id>.<cond>`, `!<id>.<cond>`, `flag.<nombre>`, `tener.<objeto>`,
## `casilla(x,y).<estado>`, y también otra `logica`) y avisa con señales, así que cualquier regla puede mover cualquier cosa:
##   ; pieza l logica 3 2 modo=y entradas=br.encendido+pila.activo
##   ; puzle abre cuando=l.activado hace=rj.abrir
## Se evalúa EN CONTINUO (cada fotograma, por estado y no por golpe: R2). Antes la Y se escribía con dos reglas espejo
## (`cuando=a… si=b…` y `cuando=b… si=a…`) y solo se miraba en el instante de la señal.
##
## Modos (`modo=`):
##   · y        activa con `minimo` entradas a la vez (por defecto, todas).
##   · o        activa con `minimo` entradas a la vez (por defecto, 1).
##   · no       activa mientras NINGUNA entrada se cumple («la reja está abierta mientras el brasero esté apagado»).
##   · reloj    una entrada que pasa a cumplirse la activa `dura` s; otra subida la rearma (vuelve a contar). Que la entrada siga no la sostiene.
##   · orden    las entradas tienen que cumplirse UNA A UNA en el orden de la lista; una fuera de turno lo reinicia (señal `fallo`).
##              Cumplidas todas, queda activa hasta `reiniciar`.
## Claves comunes:
##   · memoria=si    activa una vez, se queda activa.
##   · flag=<flag>   la pone al activarse; con ella ya puesta al montar nace activa (partida cargada) y lo avisa al arrancar.
##   · demora=<s>    (y, o, no) espera esos segundos antes de desactivarse; si vuelve a cumplirse antes, no se desactiva.
## Señales: `cambio(activo)` (`activado` / `desactivado` en las reglas), `fallo` (orden), `avance(n)` (orden: cuántas lleva).
## Condiciones: `activo` / `inactivo`. Acción: `reiniciar`.
##
## ASPECTO: provisional. Con `modo=y` (y `o`) el surco de cada entrada llega a su cerrojo del marco como antes (ConexionesPuzle3D expande
## la lógica a sus entradas): la Y se ve en los cerrojos. El objeto de O, NO, memoria, reloj y orden está pendiente de la decisión de Pablo
## («Decide Pablo»: «¿qué objeto enseña O, NO, memoria, reloj y orden?»); hasta entonces la pieza no dibuja nada y no bloquea su casilla.

signal cambio(activo: bool)
signal fallo
signal avance(n: int)

const MODOS: Array = ["y", "o", "no", "reloj", "orden"]

var modo: String = "y"
var celda: Vector2i = Vector2i.ZERO
var minimo: int = 0                  ## 0 = el de serie del modo
var memoria: bool = false
var flag: String = ""
var dura: float = 5.0                ## reloj
var demora: float = 0.0

var activo: bool = false
var entradas_ok: Array = []          ## lo último leído de cada entrada (las pruebas y, más adelante, el aspecto)
var hechas: int = 0                  ## orden: cuántas lleva en su turno
var veces: int = 0                   ## cuántas veces se ha activado
var fallos: int = 0                  ## orden: cuántas veces se ha reiniciado por una fuera de turno

var _puzle: Object = null            ## el Puzle3D que lo monta (evalúa los términos)
var _terminos: Array = []            ## un término de condición por entrada (forma de `si_expr`)
var _previo: Array = []
var _t_reloj: float = 0.0
var _t_demora: float = 0.0
var _arrancada: bool = false


func preparar(p_puzle: Object, p_celda: Vector2i, p_modo: String, terminos: Array) -> void:
	_puzle = p_puzle
	celda = p_celda
	modo = p_modo if MODOS.has(p_modo) else "y"
	_terminos = terminos
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	entradas_ok.resize(_terminos.size())
	entradas_ok.fill(false)
	_previo = entradas_ok.duplicate()


## El mínimo efectivo de y / o.
func umbral() -> int:
	if minimo > 0:
		return mini(minimo, _terminos.size())
	return _terminos.size() if modo == "y" else 1


## Lo llama Puzle3D al acabar de conectar las reglas: lee el estado de partida y, si ya se cumple (o su flag estaba puesta), lo avisa
## para que las reglas lo apliquen (la reja de un `no` nace abierta; la de una lógica ya resuelta en la partida, también).
func arrancar() -> void:
	_leer()
	_previo = entradas_ok.duplicate()
	_arrancada = true
	if flag != "" and Flags.i().tiene(flag):
		hechas = _terminos.size()
		_poner(true)
		return
	match modo:
		"y", "o", "no":
			_poner(_combinacion())
		_:
			pass                         # reloj y orden empiezan por un flanco: lo que ya estaba al montar no cuenta


func reiniciar() -> void:
	hechas = 0
	_t_reloj = 0.0
	_t_demora = 0.0
	_previo = entradas_ok.duplicate()
	if flag != "" and Flags.i().tiene(flag):
		Flags.i().quitar(flag)
	if activo:
		activo = false
		cambio.emit(false)


func _process(delta: float) -> void:
	if not _arrancada or _puzle == null:
		return
	_leer()
	match modo:
		"y", "o", "no":
			_combinacional(delta)
		"reloj":
			_reloj(delta)
		"orden":
			_orden()
	_previo = entradas_ok.duplicate()


func _leer() -> void:
	for i in range(_terminos.size()):
		entradas_ok[i] = bool(_puzle.call("cumple_expr", [[_terminos[i]]]))


func _combinacion() -> bool:
	var n: int = entradas_ok.count(true)
	if modo == "no":
		return n == 0
	return n >= umbral()


func _combinacional(delta: float) -> void:
	if _combinacion():
		_t_demora = 0.0
		_poner(true)
		return
	if not activo or memoria:
		return
	if demora <= 0.0:
		_poner(false)
		return
	if _t_demora <= 0.0:
		_t_demora = demora
	else:
		_t_demora -= delta
		if _t_demora <= 0.0:
			_poner(false)


func _reloj(delta: float) -> void:
	for i in range(entradas_ok.size()):
		if bool(entradas_ok[i]) and not bool(_previo[i]):
			_t_reloj = dura                  # una subida lo (re)arma
			_poner(true)
	if activo and not memoria and _t_reloj > 0.0:
		_t_reloj -= delta
		if _t_reloj <= 0.0:
			_poner(false)


func _orden() -> void:
	if activo:
		return
	for i in range(entradas_ok.size()):
		if not (bool(entradas_ok[i]) and not bool(_previo[i])):
			continue
		if i == hechas:
			hechas += 1
			avance.emit(hechas)
			if hechas >= _terminos.size():
				_poner(true)
				return
		elif i > hechas:
			hechas = 0                       # fuera de turno: vuelta a empezar
			fallos += 1
			fallo.emit()
			return
		# i < hechas: una ya hecha que vuelve a cumplirse no cuenta ni rompe


## Los términos de sus entradas (forma de `si_expr`): ConexionesPuzle3D los usa para unir cada entrada con su cerrojo.
func terminos() -> Array:
	return _terminos


## Segundos que le quedan al reloj (0 si no corre): para el aspecto que falta y las pruebas.
func queda() -> float:
	return maxf(_t_reloj, 0.0) if modo == "reloj" and activo else 0.0


func _poner(si: bool) -> void:
	if si == activo:
		return
	activo = si
	if si:
		veces += 1
		if flag != "" and not Flags.i().tiene(flag):
			Flags.i().poner(flag)
	cambio.emit(si)
