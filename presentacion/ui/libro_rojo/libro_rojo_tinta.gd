@abstract
# LibroRojo, capa 5 de 10: la tinta: vuelo y escritura del símbolo, letra de la jugadora, huecos y alojamientos encendidos.
extends "res://presentacion/ui/libro_rojo/libro_rojo_trazos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _dibujar_guia_en(d: String, p: Vector2, radio: float) -> void

## EL VUELO (tanda 2): el trazo se endereza donde está y va a su hueco, donde se queda como LETRA de la jugadora (`Grimorio.poner_letra`). El hechizo ya está escrito: esto es solo dibujo.
func _echar_a_volar(simbolo: String, lectura: Dictionary, crudos: Array, enviar: Array) -> void:
	var de: Array = []
	var letra_px: Array = []
	for i in range(crudos.size()):
		var a: PackedVector2Array = TintaViva.remuestrear(crudos[i])
		var recto: PackedVector2Array = TintaViva.remuestrear(enviar[i]) if enviar.size() == crudos.size() else a
		var m := PackedVector2Array()
		for k in range(a.size()):
			m.append(a[k].lerp(recto[k], K_LETRA))
		de.append(a)
		letra_px.append(m)
	var letra: Array = TintaViva.normalizar(letra_px)
	for i in range(_vuelos.size() - 1, -1, -1):
		if String(_vuelos[i]["destino"]) == destino:
			_vuelos.remove_at(i)                   # dos veces el mismo hueco: solo vuela lo último
	_vuelos.append({"destino": destino, "simbolo": simbolo, "de": de, "letra_px": letra_px, "letra": letra, "t": 0.0, "perfecto": _es_perfecto(crudos, lectura)})
	var clave: String = clave_letra_de(destino)
	var c: Grimorio = caster()
	if clave != "" and c != null:
		c.poner_letra(clave, simbolo, TintaViva.a_numeros(letra))
	_sonar_escritura()

## Con qué clave guarda el `Grimorio` la letra de un destino; "" = no se guarda (el hijo de la anidación es una maqueta) o está vacío.
func clave_letra_de(d: String) -> String:
	if d == "nucleo":
		return "sello"
	if d == "nucleo2":
		return "sello2"
	if d.begins_with("hueco:"):
		for g in glifos_en_huecos():
			if int(g["i"]) == int(d.substr(6)) and g.has("dir"):
				return Grimorio.clave_letra(g["dir"])
	return ""

func _letra_de(d: String, simbolo: String) -> Array:
	var c: Grimorio = caster()
	var clave: String = clave_letra_de(d)
	return [] if c == null or clave == "" else TintaViva.de_numeros(c.letra(clave, simbolo))

func tiene_letra(d: String) -> bool:
	return not _letra_de(d, _simbolo_actual_de(d)).is_empty()

func _empezar_escritura(simbolo: String) -> void:
	_escritura = {"destino": destino, "simbolo": simbolo, "polis": polilineas(simbolo), "t": 0.0}
	_sonar_escritura()

## 29/12/2026: la pluma que escribe la runa (antes, la tiza).
func _sonar_escritura() -> void:
	Sfx.play_ui(SONIDO_ESCRIBIR if Sfx.CATALOGO.has(SONIDO_ESCRIBIR) else "trazo")

## 29/12/2026 · La tinta de un sello (la paleta `COLOR_SELLO`); TINTA para los glifos o con `COLOR_ELEMENTO` apagado.
func color_de_sello(nombre: String) -> Color:
	return COLOR_SELLO.get(nombre, TINTA) if COLOR_ELEMENTO else TINTA

## El color de una guía animada: el del sello; transparente = «el acento del libro», como antes.
func _color_guia(nombre: String, es_elemento: bool) -> Color:
	return color_de_sello(nombre) if es_elemento and COLOR_ELEMENTO else Color(0.0, 0.0, 0.0, 0.0)

## El color de lo que se está dibujando AHORA: en cuanto el reconocedor ve un sello, su tinta; si no, la negra.
func _tinta_en_vivo() -> Color:
	if not COLOR_ELEMENTO or grabando or _trazo_rechazado or (_trazos.is_empty() and _trazo.size() < 2):
		return TINTA
	var lider: String = candidato_lider()
	return color_de_sello(lider) if tab_notas() == "sellos" and FAMILIA_SELLOS.has(lider) else TINTA

## 0..1, despacio: el borde del destino elegido respira.
func _latido() -> float:
	return 0.5 + 0.5 * sin(_reloj * 3.2) if LATIDO_DESTINO else 0.0

func escribiendo() -> bool:
	return not _escritura.is_empty() or not _vuelos.is_empty()

## ¿Hay algo camino de este destino? Mientras, el hueco no pinta aún su símbolo.
func _volando_a(d: String) -> bool:
	for v in _vuelos:
		if String(v["destino"]) == d:
			return true
	return false

## Un paso de lo que vive con el reloj del libro: la velocidad de la pluma (grosor y sonido), los vuelos, los destellos y la corona que se enciende.
func _avanzar_tinta(delta: float) -> void:
	_reloj += delta
	_tinte = _tinte.lerp(_tinta_en_vivo(), 1.0 - exp(-delta / 0.09))
	if not _borrado.is_empty():
		_borrado["t"] = float(_borrado["t"]) + delta
		if float(_borrado["t"]) >= T_BORRADO:
			_borrado = {}
	if _dibujando and delta > 0.0:
		_pluma_vel = lerpf(_pluma_vel, _pluma_pos.distance_to(_pluma_pos_prev) / delta, 0.5)
		_pluma_pos_prev = _pluma_pos
		_pluma = TintaViva.sonar_pluma(self, _pluma, _pluma_vel, delta)
	elif _pluma != null:
		TintaViva.parar_pluma(_pluma)
		_pluma = null
	var c: Grimorio = caster()
	if c != null and c.page != _pagina_tinta:
		_pagina_tinta = c.page                     # otra página: lo que volaba era de la anterior
		_vuelos.clear()
		_destellos.clear()
	for i in range(_vuelos.size() - 1, -1, -1):
		var v: Dictionary = _vuelos[i]
		if _simbolo_actual_de(String(v["destino"])) != String(v["simbolo"]):
			_vuelos.remove_at(i)                   # se borró (o se cambió) mientras iba de camino
			continue
		v["t"] = float(v["t"]) + delta
		if float(v["t"]) >= T_ENDEREZA + T_VIAJE:
			_destellos.append({"destino": v["destino"], "t": 0.0, "perfecto": v["perfecto"]})
			_vuelos.remove_at(i)
	for i in range(_destellos.size() - 1, -1, -1):
		_destellos[i]["t"] = float(_destellos[i]["t"]) + delta
		if float(_destellos[i]["t"]) >= T_DESTELLO:
			_destellos.remove_at(i)
	var llenos: float = 0.0
	if color_de_pagina() != TINTA:
		llenos = float(n_glifos_principal()) / maxf(float(Grimorio.huecos_abiertos()), 1.0)
	_corona = move_toward(_corona, llenos, delta * 2.5)

## El color del elemento de la página (el derivado, si hay dos sellos que reaccionan); TINTA si no tiene sello.
func color_de_pagina() -> Color:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return TINTA
	var rune: RuneData = c.rune_de_ficha(f)["rune"]
	return COLOR_SELLO.get(Objetos.elemento_de(rune), TINTA) if rune != null else TINTA

func _hueco(p: Vector2, radio: float, d: String, nombre: String) -> void:
	var sel: bool = destino == d
	draw_circle(p, radio, Color(PERGAMINO_SOMBRA, 0.35))
	_encender(p, radio, d, nombre, color_de_pagina())
	draw_arc(p, radio, 0.0, TAU, 48, _c_sel if sel else Color(TINTA, 0.45), 2.5 if sel else 1.2, true)
	if sel:
		var late: float = _latido()             # 29/12/2026: el segundo borde respira
		draw_arc(p, radio * (1.18 + 0.08 * late), 0.0, TAU, 48, Color(_c_sel, 0.5 - 0.2 * late), 1.2, true)       # doble borde: no depende solo del color
	if nombre != "":
		_simbolo(nombre, p, radio * 0.62, d)
	else:
		_dibujar_guia_en(d, p, radio * 0.62)

func _alojamiento(p: Vector2, radio: float, d: String, nombre: String) -> void:
	var sel: bool = destino == d
	draw_circle(p, radio, Color(PERGAMINO_SOMBRA, 0.4))
	_encender(p, radio, d, nombre, COLOR_SELLO.get(nombre, TINTA))
	draw_arc(p, radio, 0.0, TAU, 64, _c_sel if sel else TINTA, 2.5 if sel else 1.6, true)
	if sel:
		var late: float = _latido()
		draw_arc(p, radio * (1.1 + 0.05 * late), 0.0, TAU, 64, Color(_c_sel, 0.5 - 0.2 * late), 1.2, true)
	if nombre != "":
		_simbolo(nombre, p, radio * 0.62, d)
	else:
		_dibujar_guia_en(d, p, radio * 0.62)

## Un símbolo ya escrito (o escribiéndose): mientras la tinta lo escribe, sus trazos a medias; después, la runa de la lámina.
func _simbolo(nombre: String, p: Vector2, radio: float, d: String) -> void:
	if not _escritura.is_empty() and String(_escritura["destino"]) == d:
		return                                   # lo pinta `_dibujar_escritura`
	if _volando_a(d):
		return                                   # lo pinta `_dibujar_vuelos`
	var tinta: Color = color_de_sello(nombre)       # 29/12/2026: un sello, con la tinta de su elemento
	var letra: Array = _letra_de(d, nombre)
	if not letra.is_empty():
		_pintar_letra(letra, p, radio, tinta)
		return
	var tex: Texture2D = _textura_de(nombre)
	if tex != null:
		var lado := Vector2.ONE * radio * 2.0
		draw_texture_rect(tex, Rect2(p - lado * 0.5, lado), false, tinta)
		return
	for poli in polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(p + (q as Vector2) * radio * 1.6)
		draw_polyline(pts, tinta, 3.0, true)

## La letra de la jugadora en un hueco de este radio.
func _pintar_letra(letra: Array, p: Vector2, radio: float, col: Color) -> void:
	for l in letra:
		var pl := PackedVector2Array()
		for q in (l as PackedVector2Array):
			pl.append(p + q * _lado_letra(radio))
		draw_polyline(pl, col, clampf(radio * 0.16, 2.2, 5.0), true)

## 29/12/2026: el glifo borrado, yéndose: se aclara, encoge un poco y suelta unas motas de tinta raspada que caen.
func _dibujar_borrado() -> void:
	if _borrado.is_empty():
		return
	var d: String = String(_borrado["destino"])
	if _simbolo_actual_de(d) != "":
		return                                   # ya hay otra runa escrita ahí
	var pr: Array = _pos_y_radio_de(d)
	var p: Vector2 = pr[0]
	var k: float = clampf(float(_borrado["t"]) / maxf(T_BORRADO, 0.01), 0.0, 1.0)
	var radio: float = float(pr[1]) * 0.62 * (1.0 - 0.12 * k)
	var col := Color(TINTA, (1.0 - k) * (1.0 - k))
	var letra: Array = _borrado["letra"]
	if not letra.is_empty():
		_pintar_letra(letra, p, radio, col)
	else:
		var tex: Texture2D = _textura_de(String(_borrado["nombre"]))
		if tex != null:
			var lado := Vector2.ONE * radio * 2.0
			draw_texture_rect(tex, Rect2(p - lado * 0.5, lado), false, col)
	for j in range(5):
		var a: float = float(j) * 1.26 + 0.4
		var mota: Vector2 = p + Vector2(cos(a), sin(a) * 0.6) * radio * (0.5 + 0.5 * k) + Vector2(0.0, radio * 1.1 * k * k)
		draw_circle(mota, lerpf(1.9, 0.6, k), Color(TINTA, 0.65 * (1.0 - k)))

## Un hueco escrito se enciende con el color del elemento (fondo suave y aro), y destella al llegar su trazo. Un trazo clavado lleva además unos rayos cortos.
func _encender(p: Vector2, radio: float, d: String, nombre: String, col: Color) -> void:
	if nombre == "" or col == TINTA or _volando_a(d):
		return
	draw_circle(p, radio * 0.97, Color(col, 0.16))
	draw_arc(p, radio * 0.90, 0.0, TAU, 48, Color(col, 0.75), 2.0, true)
	for e in _destellos:
		if String(e["destino"]) != d:
			continue
		var k: float = clampf(float(e["t"]) / T_DESTELLO, 0.0, 1.0)
		var sale: float = 1.0 - (1.0 - k) * (1.0 - k)
		draw_circle(p, radio, Color(col, 0.45 * (1.0 - k)))
		draw_arc(p, radio * lerpf(1.0, 1.7, sale), 0.0, TAU, 48, Color(col, 0.9 * (1.0 - k)), lerpf(4.0, 1.0, k), true)
		if bool(e["perfecto"]):
			for r in range(8):
				var u: Vector2 = Vector2.RIGHT.rotated(TAU * (float(r) + 0.5) / 8.0)
				draw_line(p + u * radio * lerpf(1.15, 1.75, sale), p + u * radio * lerpf(1.35, 2.05, sale), Color(col.lightened(0.15), 1.0 - k), 2.4, true)

func _dibujar_vuelos() -> void:
	for v in _vuelos:
		var pr: Array = _pos_y_radio_de(String(v["destino"]))
		var lado: float = _lado_letra(float(pr[1]) * 0.62)
		var t: float = float(v["t"])
		var ke: float = smoothstep(0.0, 1.0, clampf(t / maxf(T_ENDEREZA, 0.01), 0.0, 1.0))
		var kv: float = clampf((t - T_ENDEREZA) / maxf(T_VIAJE, 0.01), 0.0, 1.0)
		kv = kv * kv * (3.0 - 2.0 * kv)
		var col: Color = COLOR_SELLO.get(String(v["simbolo"]), color_de_pagina())
		var es_de_color: bool = color_de_sello(String(v["simbolo"])) != TINTA      # un sello acaba exactamente en su color
		for i in range((v["de"] as Array).size()):
			var de: PackedVector2Array = v["de"][i]
			var en: PackedVector2Array = v["letra_px"][i]
			var fin: PackedVector2Array = v["letra"][i]
			var pts := PackedVector2Array()
			for k in range(de.size()):
				pts.append(de[k].lerp(en[k], ke).lerp((pr[0] as Vector2) + fin[k] * lado, kv))
			draw_polyline(pts, Color(col, 0.35 * sin(PI * clampf(t / (T_ENDEREZA + T_VIAJE), 0.0, 1.0))), 9.0, true)
			draw_polyline(pts, TINTA_HUMEDA.lerp(col, ke if es_de_color else 0.35 * ke), lerpf(3.4, 2.6, kv), true)

func _dibujar_escritura() -> void:
	if _escritura.is_empty():
		return
	var pr: Array = _pos_y_radio_de(String(_escritura["destino"]))
	var p: Vector2 = pr[0]
	var radio: float = float(pr[1]) * 0.62
	var polis: Array = _escritura["polis"]
	var k: float = clampf(float(_escritura["t"]) / T_ESCRITURA, 0.0, 1.0)
	var tinta: Color = color_de_sello(String(_escritura["simbolo"]))
	var humeda: Color = TINTA_HUMEDA if tinta == TINTA else tinta.darkened(0.45).lerp(tinta, 0.35)
	if polis.is_empty():
		var tex: Texture2D = _textura_de(String(_escritura["simbolo"]))
		if tex != null:
			var lado := Vector2.ONE * radio * 2.0
			draw_texture_rect(tex, Rect2(p - lado * 0.5, lado), false, Color(tinta, k))
		return
	var total: float = 0.0
	for poli in polis:
		for j in range(1, (poli as PackedVector2Array).size()):
			total += (poli[j] - poli[j - 1]).length()
	var hasta: float = total * k
	var punta: Vector2 = p
	for poli in polis:
		var pts := PackedVector2Array([p + (poli[0] as Vector2) * radio * 1.6])
		for j in range(1, (poli as PackedVector2Array).size()):
			var seg: float = (poli[j] - poli[j - 1]).length()
			if hasta <= 0.0:
				break
			var q: Vector2 = poli[j - 1].lerp(poli[j], clampf(hasta / seg, 0.0, 1.0))
			pts.append(p + q * radio * 1.6)
			punta = pts[pts.size() - 1]
			hasta -= seg
		if pts.size() >= 2:
			draw_polyline(pts, humeda, 3.4, true)
		if hasta <= 0.0:
			break
	if k < 1.0:
		draw_circle(punta, 4.0, humeda)           # la punta de tinta: una pequeña acumulación oscura que avanza


# ---------------------------------------------------------------------------------------------------------------------
#  Tanda 3 (21/12/2026): ver qué hace mientras se escribe
# ---------------------------------------------------------------------------------------------------------------------
