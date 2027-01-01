extends SceneTree
## Padre común de las pruebas (27/12/2026). Junta lo que antes repetía cada `prueba_*.gd`.
##
## Qué da:
##     · contadores `_fallos`, `_dichos` (comprobaciones hechas) y `_avisos`;
##     · `_ok(nombre, bien, info)`: una comprobación; si `bien` es falso suma un fallo;
##     · `_aviso(nombre, info)`: algo que se mide y se enseña pero todavía no es una exigencia (no suma fallos);
##     · `_saltar_prueba(motivo)`: la prueba no puede correr aquí (pide ventana, un argumento, un archivo que no va en git). Imprime
##       `SALTADA: motivo` y el corredor la da por SALTADA, que no es ni BIEN ni MAL. Después se llama a `_cerrar_prueba()` sin comprobar nada más;
##     · `_cerrar_prueba()`: imprime `FALLOS: n`, espera las lecturas en segundo plano y sale con 1 si n > 0.
##
## Cómo se escribe una prueba nueva:
##     extends "res://herramientas/base_prueba.gd"
##
##     func _initialize() -> void:
##         await process_frame
##         var suma: int = 2 + 2
##         _ok("1 la suma sale", suma == 4, "da %d" % suma)
##         _aviso("2 se mide, pero aún no se exige", "dato")
##         _cerrar_prueba()
##
## Quien además suma `_fallos` a mano (sin pasar por `_ok`) imprime y sale por su cuenta: la guarda de «no comprobó nada» de
## `_cerrar_prueba` le daría un falso fallo.
##
## Los escenarios (los que cargan la ESCENA de verdad) no heredan de aquí sino de `escenario_base.gd`, que a su vez hereda de
## este: el cierre lo hace él, después de `_escenario()`.
##
## Las pruebas escritas con el molde viejo (`extends SceneTree` + su propio `_ok`) se pasan aquí con
## `python -X utf8 tools/sanear_pruebas.py` (se puede repetir: con `--comprobar` dice si queda alguna, tras fusionar una rama).
##
## Ojo al nombre: empieza por `base_` y no por `prueba_` porque `tools\pruebas.cmd` lanza todo lo que se llame `prueba_*.gd`.

var _fallos: int = 0
var _dichos: int = 0            ## cuántas comprobaciones se han hecho
var _avisos: int = 0
var _se_salta: bool = false     ## la prueba ha dicho que aquí no puede correr (`_saltar_prueba`)


## La prueba no puede correr aquí (pide ventana, un argumento o un archivo que no va en git): lo dice con su motivo y no se le exige haber
## comprobado nada. El resumen la da por SALTADA, que no es ni BIEN ni MAL. Después de llamarla, la prueba vuelve sin comprobar nada más.
func _saltar_prueba(motivo: String) -> void:
	_se_salta = true
	print("SALTADA: " + motivo)


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	_dichos += 1
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Algo que se mide y se enseña, pero que todavía no es una exigencia: no suma fallos.
func _aviso(nombre: String, info: String = "") -> void:
	_avisos += 1
	print("AVISO " + nombre + "  " + info)


## Cierre común: una prueba que no ha comprobado nada es un fallo (22/12/2026: tres pasaron en falso con «FALLOS: 0»).
## `FALLOS:` se imprime antes de esperar: si el corredor corta la prueba, el resultado ya está escrito.
func _cerrar_prueba() -> void:
	if _dichos == 0 and _fallos == 0 and not _se_salta:
		_ok("la prueba ha comprobado algo", false, "ninguna comprobación: mira si hay un error de script más arriba")
	print("FALLOS: %d" % _fallos)
	await _soltar_precargas()
	quit(1 if _fallos > 0 else 0)


## 22/12: cada salida pide leer su nivel vecino en segundo plano (`Niveles.precargar`). Si la prueba se cerraba a media lectura, el motor la cortaba y salían errores rojos de piezas que están
## bien («Could not preload… sumicio_oficios_*.res»). Se olvida lo que no ha empezado y se espera a que acabe lo que se está leyendo (como mucho 60 s de pared).
func _soltar_precargas() -> void:
	Niveles._por_precargar.clear()
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		var leyendo: bool = false
		for ruta in Niveles._vecinas:
			leyendo = leyendo or ResourceLoader.load_threaded_get_status(String(ruta)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS
		if not leyendo:
			return
		await process_frame
