extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · DENTRO DE FuegoToy._construir (55 ms al nacer y 40 ms otra vez en `empezar_carga`): cronometra por separado cada pieza que monta la
## BOLA, sobre un nodo de usar y tirar, cinco veces cada una. CON VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_toy_construir.gd -- <escena.tscn>


func _ms(desde: int) -> float:
	return float(Time.get_ticks_usec() - desde) / 1000.0


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	await cargar(a[0] if a.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	await avanzar(120)
	var vt: Node = root.find_child("VfxToyJuego", true, false)
	var mundo: Node3D = vt.get("_mundo")
	var t: Node3D = vt.call("_nuevo", "fuego")
	mundo.add_child(t)
	t.global_position = jugador.global_position + Vector3(0.0, 1.0, 0.0)
	await avanzar(5)
	var luz: OmniLight3D = t.get_node("Luz")
	for sn in ["node_added", "tree_changed"]:
		for s in get_signal_connection_list(sn):
			var cb: Callable = s["callable"]
			print("@@OYE_ARBOL %s → %s.%s" % [sn, (cb.get_object() as Node).get_path() if cb.get_object() is Node else str(cb.get_object()), cb.get_method()])
	for nodo in [t, t.get_node("Cuerpo")]:
		for sn in ["child_entered_tree", "child_order_changed", "child_exiting_tree"]:
			for s in (nodo as Node).get_signal_connection_list(sn):
				var cb2: Callable = s["callable"]
				print("@@OYE_NODO %s.%s → %s.%s" % [(nodo as Node).name, sn, str(cb2.get_object()), cb2.get_method()])
	print("@@CUERPO hijos %d · visible %s · escala %s · script %s" % [t.get_node("Cuerpo").get_child_count(), t.get_node("Cuerpo").visible, t.get_node("Cuerpo").scale, str(t.get_node("Cuerpo").get_script())])
	# En el CUERPO de verdad: (a) vaciarlo y montar, como _construir; (b) montar encima sin vaciar; (c) vaciar, esperar un fotograma y montar.
	var cuerpo: Node3D = t.get_node("Cuerpo")
	for modo in ["vaciar_y_montar", "montar_sin_vaciar", "vaciar_esperar_montar"]:
		for i in 3:
			if modo != "montar_sin_vaciar":
				for h in cuerpo.get_children():
					cuerpo.remove_child(h)
					h.free()
			if modo == "vaciar_esperar_montar":
				await process_frame
			var t7: int = Time.get_ticks_usec()
			t.call("_bola", cuerpo, luz)
			print("@@CUERPO_REAL %s · montar %.1f ms · %d hijos" % [modo, _ms(t7), cuerpo.get_child_count()])
			await avanzar(3)
	# ¿Es el AnimationPlayer del toy? Sus pistas apuntan a rutas como Cuerpo/Frente. Lista de pistas y la misma prueba sin él activo.
	var ap: AnimationPlayer = t.get_node_or_null("Anim")
	if ap != null:
		var rutas: Dictionary = {}
		for lib_n in ap.get_animation_library_list():
			var lib: AnimationLibrary = ap.get_animation_library(lib_n)
			for an_n in lib.get_animation_list():
				var an: Animation = lib.get_animation(an_n)
				for k in an.get_track_count():
					rutas[str(an.track_get_path(k))] = true
		print("@@ANIM %d pistas distintas: %s · reproduciendo %s · activa %s" % [rutas.size(), str(rutas.keys().slice(0, 12)), ap.current_animation, ap.active])
		for modo in ["anim_inactivo", "anim_activo"]:
			ap.active = modo == "anim_activo"
			for i in 2:
				for h in cuerpo.get_children():
					cuerpo.remove_child(h)
					h.free()
				var t8: int = Time.get_ticks_usec()
				t.call("_bola", cuerpo, luz)
				print("@@CON_ANIM %s · montar %.1f ms" % [modo, _ms(t8)])
				await avanzar(3)
	# HIPÓTESIS: al liberarse la última pieza que usa un shader o una textura, Godot los saca de la caché y el siguiente `load` los vuelve a leer y a
	# compilar. Prueba: vaciar y montar sin sujetar nada, y luego igual sujetando todos los .gdshader de los toys y las texturas de TEX.
	var sujetos: Array = []
	for modo in ["sin_sujetar", "sujetando"]:
		if modo == "sujetando":
			for dir in ["res://presentacion/vfx/toy/", String(t.get("TEX"))]:
				for f in DirAccess.get_files_at(dir):
					var ruta: String = dir + f.trim_suffix(".remap").trim_suffix(".import")
					if (ruta.ends_with(".gdshader") or ruta.ends_with(".png")) and ResourceLoader.exists(ruta):
						sujetos.append(load(ruta))
			print("@@SUJETO %d recursos" % sujetos.size())
		for i in 3:
			for h in cuerpo.get_children():
				cuerpo.remove_child(h)
				h.free()
			await avanzar(3)
			var t10: int = Time.get_ticks_usec()
			t.call("_bola", cuerpo, luz)
			print("@@CACHE %s · montar %.1f ms" % [modo, _ms(t10)])
			await avanzar(3)
	# Sujetando solo los MATERIALES de una bola (sin dejar nodos vivos): se monta, se recogen y se libera.
	var mats: Array = []
	var tmp: Node3D = vt.call("_nuevo", "fuego")
	mundo.add_child(tmp)
	for n in tmp.find_children("*", "", true, false):
		if n is GeometryInstance3D and (n as GeometryInstance3D).material_override != null:
			mats.append((n as GeometryInstance3D).material_override)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			for s in (n as MeshInstance3D).mesh.get_surface_count():
				if (n as MeshInstance3D).mesh.surface_get_material(s) != null:
					mats.append((n as MeshInstance3D).mesh.surface_get_material(s))
		if n is GPUParticles3D:
			mats.append((n as GPUParticles3D).process_material)
			for p in (n as GPUParticles3D).draw_passes:
				var dm: Mesh = (n as GPUParticles3D).get_draw_pass_mesh(p)
				if dm != null:
					for s in dm.get_surface_count():
						mats.append(dm.surface_get_material(s))
	tmp.free()
	await avanzar(3)
	for i in 3:
		for h in cuerpo.get_children():
			cuerpo.remove_child(h)
			h.free()
		await avanzar(3)
		var t12: int = Time.get_ticks_usec()
		t.call("_bola", cuerpo, luz)
		print("@@CACHE solo_materiales (%d) · montar %.1f ms" % [mats.size(), _ms(t12)])
		await avanzar(3)
	# Y con una BOLA oculta viva al lado (sujeta también los materiales automáticos de partículas y estándar).
	var oculta: Node3D = vt.call("_nuevo", "fuego")
	mundo.add_child(oculta)
	oculta.visible = false
	await avanzar(3)
	for i in 3:
		for h in cuerpo.get_children():
			cuerpo.remove_child(h)
			h.free()
		await avanzar(3)
		var t11: int = Time.get_ticks_usec()
		t.call("_bola", cuerpo, luz)
		print("@@CACHE con_bola_oculta · montar %.1f ms" % _ms(t11))
		await avanzar(3)
	# ¿Importa el NOMBRE "Cuerpo"? (1) el cuerpo real con otro nombre; (2) uno nuevo llamado "Cuerpo" en su sitio; (3) uno nuevo con otro nombre.
	for modo in ["real_renombrado", "nuevo_llamado_Cuerpo", "nuevo_llamado_Otro"]:
		for i in 2:
			var cb5: Node3D
			if modo == "real_renombrado":
				cb5 = t.get_node_or_null("Cuerpo") as Node3D
				if cb5 == null:
					cb5 = t.get_node("CuerpoX") as Node3D
				cb5.name = "CuerpoX"
				for h in cb5.get_children():
					cb5.remove_child(h)
					h.free()
			else:
				var viejo: Node = t.get_node_or_null("Cuerpo")
				if viejo == null:
					viejo = t.get_node_or_null("CuerpoX")
				if viejo != null:
					t.remove_child(viejo)
					viejo.free()
				var otro: Node = t.get_node_or_null("Otro")
				if otro != null:
					t.remove_child(otro)
					otro.free()
				cb5 = Node3D.new()
				cb5.name = "Cuerpo" if modo == "nuevo_llamado_Cuerpo" else "Otro"
				t.add_child(cb5)
			var t9: int = Time.get_ticks_usec()
			t.call("_bola", cb5, luz)
			print("@@NOMBRE %s · montar %.1f ms" % [modo, _ms(t9)])
			await avanzar(3)
	# Liberar una bola montada y montar otra EN EL MISMO FOTOGRAMA (lo que hace _construir), en un nodo aparte.
	for modo in ["free", "queue_free", "free_otro_fotograma"]:
		for i in 3:
			var cv := Node3D.new()
			mundo.add_child(cv)
			t.call("_bola", cv, luz)
			await avanzar(3)
			var t5: int = Time.get_ticks_usec()
			if modo == "queue_free":
				cv.queue_free()
			else:
				cv.free()
			var lib_ms: float = _ms(t5)
			if modo == "free_otro_fotograma":
				await process_frame
			var cn := Node3D.new()
			mundo.add_child(cn)
			var t6: int = Time.get_ticks_usec()
			t.call("_bola", cn, luz)
			print("@@REHACER %s · liberar %.1f · montar %.1f ms" % [modo, lib_ms, _ms(t6)])
			await avanzar(3)
			cn.free()
	# La misma prueba que _construir pero en un nodo llamado "Cuerpo" fuera del toy, y otro dentro del toy con otro nombre.
	for nombre in ["CuerpoAparte", "Cuerpo2"]:
		for i in 3:
			var c3 := Node3D.new()
			c3.name = nombre
			if nombre == "CuerpoAparte":
				mundo.add_child(c3)
			else:
				t.add_child(c3)
			var t3: int = Time.get_ticks_usec()
			t.call("_bola", c3, luz)
			print("@@PRUEBA %s · %.1f ms" % [nombre, _ms(t3)])
			await avanzar(3)
			c3.free()
	var piezas: Dictionary = {
		"_construir entero": func() -> void: t.call("_construir"),
		"_recoger (duplica materiales)": func() -> void: t.call("_recoger"),
		"_bola": func() -> void:
			var c := Node3D.new(); t.add_child(c); t.call("_bola", c, luz); c.free(),
		"_halo": func() -> void:
			var c := Node3D.new(); t.add_child(c); t.call("_halo", c, "H", Vector2(1, 1), Vector3.ZERO, 0.3, 3.0, 2, Color.ORANGE); c.free(),
		"_mat_fuego": func() -> void: t.call("_mat_fuego", t.get("SH_BOLA"), {"semilla": 0.3}, 0, null),
		"_vuelo": func() -> void:
			var c := Node3D.new(); t.add_child(c); t.call("_vuelo", c, 1.0); c.free(),
		"_particulas (chispas)": func() -> void:
			var c := Node3D.new(); t.add_child(c); t.call("_particulas", c, "P", 8, 1.3, 0.07, Vector3.ONE * 0.2, Vector2(0.3, 0.8), Vector3.UP, 40.0, Vector3.ZERO,
				[Color.ORANGE, Color.RED, Color(1, 0, 0, 0)], "chispas", Vector3.ZERO, 4.0); c.free(),
		"_trocitos": func() -> void:
			var c := Node3D.new(); t.add_child(c); t.call("_trocitos", c, 2, Vector3.ONE * 0.1, Vector3.ZERO, 1.0, 0.2); c.free(),
		"_formas_extra": func() -> void:
			var c := Node3D.new(); t.add_child(c); t.call("_formas_extra", c); c.free(),
		"_anim_si_hace_falta (forzada)": func() -> void:
			t.set("_figura_anim", -1); t.call("_anim_si_hace_falta"),
		"_set_proyectil": func() -> void: t.call("_set_proyectil", false),
		"_aplicar_todo": func() -> void: t.call("_aplicar_todo"),
	}
	# Liberar lo que había: se monta una bola en un nodo aparte, se deja vivir unos fotogramas (como en el juego) y se cronometra solo el `free`.
	for i in 5:
		var c := Node3D.new()
		t.add_child(c)
		t.call("_bola", c, luz)
		await avanzar(3)
		var partes: Dictionary = {}
		for h in c.get_children():
			var t1: int = Time.get_ticks_usec()
			var cls: String = h.get_class()
			c.remove_child(h)
			h.free()
			partes[cls] = snappedf(float(partes.get(cls, 0.0)) + _ms(t1), 0.1)
		c.free()
		print("@@LIBERAR vez %d · %s" % [i + 1, str(partes)])
		await process_frame
	for nombre in piezas:
		var tiempos: Array = []
		for i in 5:
			var t0: int = Time.get_ticks_usec()
			(piezas[nombre] as Callable).call()
			tiempos.append(snappedf(_ms(t0), 0.1))
			await process_frame
		print("@@PIEZA %-32s %s ms" % [nombre, str(tiempos)])
	print("@@FIN")
