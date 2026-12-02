extends SceneTree
## CALCAS PROPIAS (3/12/2026, prueba pedida por Pablo): tallas que no vienen en ningún pack (el trisquel de Gondemunde), hechas como Decal
## —una imagen proyectada sobre el muro o el suelo, con normales para que la luz la marque como grabada—, sin modelar nada.
##
## Lee los PNG de arte/calcas/fuente/ (los dibuja tools/dibujar_calcas.py) y deja en arte/piezas/ dos piezas por dibujo:
##   calca_<nombre>_muro    proyecta hacia -Z: se pone en la casilla de DELANTE del muro (como las lost_calca_*), `; atrezo calca_trisquel_muro x y dz=-1.0`
##   calca_<nombre>_suelo   proyecta hacia abajo: se pone en la casilla, `; atrezo calca_trisquel_suelo x y`
##
## Uso:  Godot --headless --path . -s res://herramientas/generar_calcas_propias.gd
const FUENTE: String = "res://arte/calcas/fuente/"
const DESTINO_TEX: String = "res://arte/calcas/"
const DESTINO_PIEZAS: String = "res://arte/piezas/"
const DIBUJOS: Array = ["trisquel", "hexapetala", "espiral", "petroglifo", "triquetra", "rueda"]
const LADO_MURO: float = 1.5      ## u de lado en el muro (el muro mide 2,3 de ancho)
const ALTO_MURO: float = 0.95     ## altura del centro sobre el suelo
const FONDO_MURO: float = 3.0     ## alcance de la proyección, igual que las calcas de Lost Cave
const LADO_SUELO: float = 2.1     ## u de lado en el suelo: cabe en una casilla (2,3)
const FONDO_SUELO: float = 0.5


func _init() -> void:
	for nombre in DIBUJOS:
		var d: Texture2D = _textura(nombre + "_D")
		var n: Texture2D = _textura(nombre + "_N")
		if d == null:
			print("FALLO  falta %s%s_D.png (pasa antes tools/dibujar_calcas.py)" % [FUENTE, nombre])
			continue
		_pieza("calca_%s_muro" % nombre, d, n, Vector3(LADO_MURO, FONDO_MURO, LADO_MURO), Vector3(90, 0, 0), Vector3(0, ALTO_MURO, 0), 0.6)
		_pieza("calca_%s_suelo" % nombre, d, n, Vector3(LADO_SUELO, FONDO_SUELO, LADO_SUELO), Vector3.ZERO, Vector3(0, 0.05, 0), 0.3)
	quit()


func _textura(nombre: String) -> Texture2D:
	var ruta: String = ProjectSettings.globalize_path(FUENTE + nombre + ".png")
	if not FileAccess.file_exists(ruta):
		return null
	var img := Image.load_from_file(ruta)
	if img == null:
		return null
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	var destino: String = DESTINO_TEX + nombre + ".res"
	ResourceSaver.save(t, destino)
	return load(destino) as Texture2D


func _pieza(id: String, d: Texture2D, n: Texture2D, tam: Vector3, giro: Vector3, pos: Vector3, fundido: float) -> void:
	var raiz := Node3D.new()
	raiz.name = id
	raiz.set_meta("id", id)
	raiz.set_meta("bloquea", false)
	raiz.set_meta("reactivo", false)
	raiz.set_meta("inflamable", false)
	raiz.set_meta("categoria", "calca")
	var dc := Decal.new()
	dc.name = "calca"
	dc.size = tam
	dc.rotation_degrees = giro
	dc.position = pos
	dc.normal_fade = fundido
	dc.texture_albedo = d
	if n != null:
		dc.texture_normal = n
	raiz.add_child(dc)
	dc.owner = raiz
	var ps := PackedScene.new()
	ps.pack(raiz)
	var err: int = ResourceSaver.save(ps, DESTINO_PIEZAS + id + ".tscn")
	raiz.free()
	print("%s  %s" % ["OK    " if err == OK else "FALLO ", id])
