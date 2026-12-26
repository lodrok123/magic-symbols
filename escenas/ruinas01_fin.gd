extends Node
## 22/12/2026 · EL FINAL DE RUINAS 01 (hito 9, Gondemunde). Hijo de `ruinas01_mundo.gd`. Con `HiloDemo.FIN_DE_LA_BUILD` = «Ruinas_01», la salida de la última reja del patio (`a_transito`, casillas
## 8..10,0) deja de viajar al pantano y enseña el final al cruzarla (`FinDemo.sustituir_salida`). Con otro valor no hace nada y la salida sigue como la puso el mapa.
## POR QUÉ DESDE AQUÍ Y NO EN EL MAPA: el mapa conserva `a_transito` con su destino para la build del pantano; lo único que cambia entre builds es la constante del hilo.
## Las piezas del mapa las monta Puzle3D un fotograma después de crearse el nivel: se espera a que la salida esté y se cambia una sola vez.

const FOTOGRAMAS_MAX: int = 900          ## a partir de aquí se deja de buscar (el mapa no la tiene)

var _n: int = 0
var sustituida: bool = false             ## la salida ya es el final (las pruebas)


func _process(_delta: float) -> void:
	_n += 1
	var mundo: Node = get_parent()
	for s in get_tree().get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and mundo.is_ancestor_of(s) and String(s.name) == HiloDemo.SALIDA_TRANSITO:
			var nueva: Node = FinDemo.sustituir_salida(s, HiloDemo.FIN_RUINAS01)
			sustituida = nueva != s
			set_process(false)
			return
	if _n > FOTOGRAMAS_MAX:
		set_process(false)
