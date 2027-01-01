# LibroRojo, capa 4 de 10: lectura de trazos: rectificar, reconocer, cierre al soltar, rayas y candidatos vivos de las notas.
extends "res://presentacion/ui/libro_rojo/libro_rojo_geometria.gd"

## El gesto como lo vería el reconocedor: rectificado a la escala de la ZONA (como el libro de siempre con su círculo), si el trazo recto está activo.
func preparar_trazos(trazos: Array) -> Array:
	if not Estado.i().trazo_recto:
		return trazos
	var rz: float = float(zona_trazado()["radio"])
	var salida: Array = []
	for t in GestureRectify.rectificar_gesto(trazos, rz * ESCALA_RECTIFICADO, rz * ESCALA_FORMA):
		if (t as PackedVector2Array).size() >= 2:
			salida.append(t)
	return salida if not salida.is_empty() else trazos

## CIERRE AL SOLTAR: ¿lo dibujado ya es una runa que la jugadora conoce y ningún trazo más puede convertirlo en otra de las que conoce? Entonces no hay nada que esperar.
## Si duda (una raya vertical, con ᛒ o ᚨ aprendidas, puede ser el palo de una de ellas; un garabato, que quizá se corrige) se espera la pausa de siempre.
func gesto_terminado() -> bool:
	if not CIERRE_AL_SOLTAR or grabando or _trazos.is_empty() or familia_esperada() == "":
		return false
	var voc: Dictionary = TrazosRectos.ELEMENTOS if familia_esperada() == "sello" else TrazosRectos.SELLOS
	var prep: Array = preparar_trazos(_trazos)
	return not TrazosRectos.puede_completarse(prep, voc, conocidos_de(voc)) and _es_runa_conocida(prep)

## ¿Estos trazos (ya rectificados) son, tal cual, una runa que la jugadora conoce y que vale en el destino?
func _es_runa_conocida(prep: Array) -> bool:
	if familia_esperada() == "":
		return false
	var es_sello: bool = familia_esperada() == "sello"
	var voc: Dictionary = TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS
	if not es_sello and prep.size() == 1 and _es_raya(prep[0]):
		var v: Vector2 = (prep[0] as PackedVector2Array)[prep[0].size() - 1] - (prep[0] as PackedVector2Array)[0]
		if minf(absf(v.x), absf(v.y)) > maxf(absf(v.x), absf(v.y)) * 0.5:
			return false                         # una raya en diagonal no es claramente Haz ni Muro: quizá es el arranque de otra cosa
		return conocido(_lectura_raya(prep[0])) or conocido("linea")
	var r: Dictionary = TrazosRectos.reconocer(prep, voc)
	return bool(r["accepted"]) and conocidos_de(voc).has(String(r["name"]))

## 22/12/2026 (playtest, primeros minutos: «pararse a pensar tras el palo de ᛒ o ᚨ escribe Muro»): la pausa que espera el libro tras soltar. Es la de siempre (`PAUSA_GESTO`) salvo
## cuando lo dibujado PUEDE SER el arranque de otra runa que la jugadora conoce (un palo con suelo o buscar aprendidos): ahí da tiempo a pensar el siguiente trazo (`PAUSA_GESTO_DUDA`).
## No se alarga para todo: haría lento el dibujo, que Pablo ya aceptó rápido. Solo cuentan las runas cuya forma de la GUÍA es de varios trazos: ᚱ se enseña de una vez, y su otra forma
## (palo aparte) no debe hacer esperar 1,5 s a cada Muro de la cueva.
func _pausa_tras_soltar() -> float:
	if _trazos.is_empty() or grabando or familia_esperada() == "":
		return PAUSA_GESTO
	var voc: Dictionary = TrazosRectos.ELEMENTOS if familia_esperada() == "sello" else TrazosRectos.SELLOS
	var de_varios: Array = conocidos_de(voc).filter(func(n: Variant) -> bool: return String(voc[n]).contains("|"))
	return PAUSA_GESTO_DUDA if TrazosRectos.puede_completarse(preparar_trazos(_trazos), voc, de_varios) else PAUSA_GESTO

## 10/12/2026: qué glifo de ᛁ es una raya según su orientación en la página: horizontal = «haz», vertical = «muro».
static func _lectura_raya(t: PackedVector2Array) -> String:
	if t.size() < 2:
		return ""
	return "haz" if Sigils.orientacion_linea(t[0], t[t.size() - 1]) == "linea_x" else "muro"

static func _es_raya(t: PackedVector2Array) -> bool:
	if t.size() < 2:
		return false
	var largo: float = 0.0
	for j in range(1, t.size()):
		largo += t[j].distance_to(t[j - 1])
	var punta: float = t[0].distance_to(t[t.size() - 1])
	return punta >= 1.0 and largo / punta <= 1.15

## Lo que el reconocedor de trazos rectos lee del gesto (para el PlayLog y el hijo): contra los sellos o los glifos según el destino.
func _leer(enviar: Array) -> Dictionary:
	var voc: Dictionary = TrazosRectos.ELEMENTOS if familia_esperada() == "sello" else TrazosRectos.SELLOS
	return TrazosRectos.reconocer(enviar, voc)

## Un trazo clavado: todos los tramos en su dirección exacta (o, en la raya, a menos de 6° del eje). Se celebra con un brillo más; no da ninguna ventaja.
static func _es_perfecto(crudos: Array, lectura: Dictionary) -> bool:
	if crudos.size() == 1 and _es_raya(crudos[0]):
		var t: PackedVector2Array = crudos[0]
		var v: Vector2 = (t[t.size() - 1] - t[0]).normalized()
		return minf(absf(v.x), absf(v.y)) <= sin(deg_to_rad(6.0))
	return bool(lectura.get("accepted", false)) and int(lectura.get("desviacion", 99)) == 0

## NOTAS EN VIVO: con lo dibujado hasta ahora (también el trazo a medias), qué runas de la hoja pueden salir todavía (`TrazosRectos.puede_completarse`) y cuál
## va ganando (`reconocer`). Se recalcula solo si cambian los trazos. Sin nada dibujado, todas siguen vivas y no hay líder.
func actualizar_candidatos() -> void:
	var trazos: Array = [] if _trazo_rechazado else _trazos.duplicate()       # un intento ya rechazado no cuenta: está tachado en las notas
	if _trazo.size() >= 2:
		trazos.append(_trazo)
	var n: int = 0
	for t in trazos:
		n += (t as PackedVector2Array).size()
	var clave: String = "%s|%d|%d|%s" % [tab_notas(), trazos.size(), n, str(_trazo_rechazado)]
	if clave == _cand_clave:
		return
	_cand_clave = clave
	_cand_vivos.clear()
	_cand_lider = ""
	var ids: Array = ids_de_tab(tab_notas())
	if trazos.is_empty() or tab_notas() == "union":
		for id in ids:
			_cand_vivos[id] = true
		return
	var preparados: Array = preparar_trazos(trazos)
	var es_sello: bool = tab_notas() == "sellos"
	var voc: Dictionary = TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS
	for id in ids:
		if id == "linea" or id == "haz" or id == "muro":
			var es_una_raya: bool = preparados.size() == 1 and _es_raya(preparados[0])
			if es_una_raya and id != "linea":
				es_una_raya = _lectura_raya(preparados[0]) == id          # 10/12: el haz vive con una raya horizontal, el muro con una vertical
			_cand_vivos[id] = es_una_raya
			continue
		var t: String = TrazosRectos.texto_guia(String(id), es_sello)
		_cand_vivos[id] = t != "" and puede_ser(preparados, t)
	if not es_sello and preparados.size() == 1 and _es_raya(preparados[0]):
		var lectura_raya: String = _lectura_raya(preparados[0])
		if ids.has(lectura_raya):
			_cand_lider = lectura_raya
			return
		if ids.has("linea"):
			_cand_lider = "linea"
			return
	var r: Dictionary = TrazosRectos.reconocer(preparados, voc)
	if bool(r.get("accepted", false)) and ids.has(String(r["name"])):
		_cand_lider = String(r["name"])

## ¿Puede lo dibujado hasta ahora acabar siendo la runa de `texto`? Cada trazo terminado tiene que caber en un trazo distinto de la plantilla, y el último (quizá
## a medias) en el PRINCIPIO de otro: con la tolerancia del reconocedor, en cualquier sentido y, si la figura es cerrada, empezando por cualquier esquina.
## (`TrazosRectos.puede_completarse` no sirve aquí: mira si faltan trazos enteros, no si un trazo a medias puede acabar bien.)
static func puede_ser(trazos: Array, texto: String) -> bool:
	var leidas: Array = TrazosRectos.secuencias(trazos)
	var plantilla: Array = TrazosRectos.texto_a_gesto(texto)
	if leidas.is_empty() or leidas.size() > plantilla.size():
		return leidas.is_empty()
	return _encaja(leidas, 0, plantilla, [])

static func _encaja(leidas: Array, k: int, plantilla: Array, usados: Array) -> bool:
	if k >= leidas.size():
		return true
	var ultimo: bool = k == leidas.size() - 1
	for j in range(plantilla.size()):
		if usados.has(j):
			continue
		if _prefijo_de(leidas[k], plantilla[j], not ultimo) and _encaja(leidas, k + 1, plantilla, usados + [j]):
			return true
	return false

## ¿La secuencia leída es el principio (o, con `entera`, la totalidad) de `sec`, en algún sentido o giro? Direcciones en pasos de 45°, con la tolerancia del reconocedor.
static func _prefijo_de(leida: Array, sec: Array, entera: bool) -> bool:
	if leida.is_empty():
		return true
	var variantes: Array = []
	for base in [sec, TrazosRectos.invertir(sec)]:
		for g in range((base as Array).size()):
			var rot: Array = (base as Array).slice(g) + (base as Array).slice(0, g)        # una figura cerrada puede empezar por cualquier esquina
			variantes.append(rot)
	for v in variantes:
		if leida.size() > (v as Array).size() or (entera and leida.size() != (v as Array).size()):
			continue
		var bien: bool = true
		for i in range(leida.size()):
			var d: int = absi(int(leida[i]) - int(v[i])) % TrazosRectos.PASOS
			if mini(d, TrazosRectos.PASOS - d) > TrazosRectos.TOLERANCIA:
				bien = false
				break
		if bien:
			return true
	return false

func candidato_vivo(id: String) -> bool:
	return bool(_cand_vivos.get(id, true))

func candidato_lider() -> String:
	return _cand_lider
