extends "res://herramientas/fisica_pc2/ensayo.gd"

## Prototipo de carga integrada. No añadir una segunda caja que transmita su peso.
class Casco extends Flotador3D:
	var masa_vacia := 1.0

	func cargar(carga: float, x: float) -> void:
		mass = masa_vacia + carga
		center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		center_of_mass = Vector3(x * carga / mass, 0, 0)
		sleeping = false

	func muelle_y_freno() -> Vector2:
		var base := super.muelle_y_freno()
		var proporcion := masa_vacia / mass
		return Vector2(base.x * proporcion, base.y * sqrt(proporcion))

var barco := Casco.new()

func equilibrar(carga: float, x: float) -> Vector2:
	barco.cargar(carga, x)
	for paso in range(hz * 6):
		await physics_frame
	return Vector2(1.0 - barco.global_position.y + barco.tamano.y / 2.0,
		barco.global_transform.basis.x.y)

func ejecutar() -> void:
	var agua := AguaSim3D.new()
	agua.configurar(6, 6, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	for x in range(6):
		for y in range(6):
			agua.llenar_casilla(Vector2i(x,y), 1.0)
	barco.agua = agua
	barco.tamano = Vector3(2.0,0.4,1.2)
	barco.densidad = 0.5
	barco.vaiven = 0
	barco.reacciona_ondas = 0
	barco.salpica = false
	barco.con_malla = false
	barco.can_sleep = false
	barco.position = Vector3(6.9,1.0,6.9)
	root.add_child(barco)
	var vacio := await equilibrar(0,0)
	medir("Calado vacío",vacio.x,"m",absf(vacio.x-0.2)<0.025)
	var centro := await equilibrar(0.4,0)
	medir("Calado con carga",centro.x,"m",absf(centro.x-0.28)<0.025 and centro.x>vacio.x)
	medir("Nivelado al centro",centro.y,"seno",absf(centro.y)<0.01)
	var derecha := await equilibrar(0.4,0.65)
	var izquierda := await equilibrar(0.4,-0.65)
	medir("Cae el extremo positivo",derecha.y,"seno",derecha.y < -0.01)
	medir("Cae el extremo negativo",izquierda.y,"seno",izquierda.y > 0.01)
	medir("Escora simétrica",absf(izquierda.y+derecha.y),"seno",absf(izquierda.y+derecha.y)<0.02)
	medir("Conserva el calado medio",izquierda.x,"m",absf(izquierda.x-centro.x)<0.025)
	var descargado := await equilibrar(0,0)
	medir("Recupera altura",descargado.x,"m",absf(descargado.x-vacio.x)<0.025 and absf(descargado.y)<0.01)
	barco.cargar(1.5,0)
	for paso in range(hz):
		await physics_frame
	medir("Sobrecarga hunde el casco",barco.position.y,"m",barco.position.y<0.75)
	barco.queue_free()
