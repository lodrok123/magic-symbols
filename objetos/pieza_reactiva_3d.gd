extends Area3D

## PIEZA REACTIVA: la clase padre de las piezas de `objetos/` que reciben hechizos. Sin `class_name`: se hereda por ruta
## (`extends "res://objetos/pieza_reactiva_3d.gd"`).
##
## Los hechizos encuentran lo que tocan con `has_method` (ver `magia/lanzador/lanzador_trazado.gd`): la PRESENCIA de un método ya significa algo. Por eso aquí solo
## viven las respuestas que coinciden con lo que se supone cuando el método falta. Todo lo demás lo declara cada pieza.
##
## OBLIGATORIO (no está aquí: tenerlo significa «recibo hechizos»)
##   on_spell_hit(rune_data: RuneData, direccion: Vector3, hechizo: Hechizo = null) -> void
##       Un Area3D en la capa `Lanzador3D.CAPA_REACTIVO`. Se decide por las etiquetas de `rune_data.tags` (o por `Materia`), nunca por `rune_type`. `direccion` es
##       horizontal y unitaria, o ZERO si el hechizo está quieto. El tercer argumento es opcional: solo se pasa a quien declara tres (`Lanzador3D._admite_hechizo`).
##
## OPCIONALES, con valor por defecto AQUÍ (la hija que responda otra cosa lo sobrescribe)
##   nivel_altura() -> int          niveles que ocupa. Falta = 1 (objeto de pie). 0 = a ras (fogata, charco, placa, puente): reacciona pero no frena.
##   carried_element() -> RuneData  lo que el viento puede llevarse (una llama). Falta = null (nada).
##
## OPCIONALES, SIN valor por defecto (no subirlos: su presencia cambia el trato, o cada pieza tiene su firma)
##   spell_reacts(rune_data, direccion[, hechizo]) -> bool   ¿cambia algo de verdad? Falta = sí. Hay firmas de dos y de tres argumentos.
##   punto_activacion() -> Vector3          tenerlo hace la pieza ACTIVABLE: el golpe (y su chispa) van a ese punto.
##   spell_passes_through() -> bool         superficie: reacciona pero no detiene. Falta = detiene si reacciona.
##   spell_flies_over(rune_data, cargado) -> bool   deja pasar a algunos hechizos. Falta = no.
##   bloquea_proyectiles(proyectil) -> bool         (zona en `CAPA_BLOQUEO`) ¿para a este proyectil? Falta = no.
##   refleja_a(proyectil) -> bool           (zona en `CAPA_BLOQUEO`) ¿lo devuelve? Falta = no.
##   acepta_proyectil(elemento) -> bool     el proyectil pregunta antes de golpear. Falta = sí.
##   bebe_materia(elemento) -> bool         la pieza se traga el proyectil (un embudo). Falta = no.
##   reaccion_a(...)                        qué le haría un hechizo (previsión y encadenados). La firma y el retorno cambian de una pieza a otra.
##   push(direccion: Vector3, fuerza: float)        viento y atracción empujan a quien lo tenga.
##   calentar(segundos: float, elemento: String)    el haz la calienta mientras la toca (solo cuenta la versión de dos argumentos).
##   apagar_fuego() -> bool, esta_ardiendo() -> bool   el agua del entorno la apaga.
##   recibir_explosion(punto: Vector3)      la alcanza una explosión (la pieza está además en el grupo «explosionable»).
##   contacto_sin_efecto()                  aviso de que la han tocado sin que cambie nada.


func nivel_altura() -> int:
	return 1


func carried_element() -> RuneData:
	return null


## Alta como blanco de hechizos: capa reactiva, sin vigilar a nadie y visible para quien la busca. Se llama desde `_ready` (o `preparar`) de la hija.
func _hacerse_blanco() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO


## La caja que reciben los hechizos: `tamano` y `centro` en unidades, en coordenadas de la pieza.
func _poner_caja_de_golpe(tamano: Vector3, centro: Vector3) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tamano
	forma.shape = caja
	forma.position = centro
	add_child(forma)
