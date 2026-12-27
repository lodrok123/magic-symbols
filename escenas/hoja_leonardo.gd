class_name HojaLeonardo
extends Habla3D
## 22/12/2026 · UNA HOJA DEL DIARIO DE LEONARDO (puesto de Leonardo, hito 4). Es un papel de `Habla3D` (mismo dibujo, rótulo «E · leer» y casilla cerrada), pero al
## usarlo abre el `PanelLectura` del contrato y no la caja de 7 s: las hojas llevan 35-45 palabras y de la última depende el avance.
## La flag de la hoja se pone AL ABRIR (señal `abierto` del panel), no al cerrar. `cerrada(id)` avisa a `puesto_leonardo.gd` (las vigas empiezan 1,2 s después de cerrar la última).
## `activa = false` la deja invisible y sin E (la hoja «Última» no existe hasta leer la V).

signal cerrada(id: String)

## Textos de las hojas (diario de Leonardo, versión de la crítica de historia: sin «me arrastró hasta la cueva»). Una página por « / »: cada una ronda las 60 palabras.
const TEXTOS: Dictionary = {
	"jornada1": ["Hoja I", "Día 26 de la luna menguante. Una de las trampas ha sido arrancada de su anclaje y aparece doblada hacia fuera. No encuentro sangre ni pelos entre las ramas. La cuerda está cortada limpiamente. / Encuentro huellas grandes en la orilla opuesta. Podrían pertenecer a un lobo, pero la distancia entre las pisadas es excesiva y algunas marcas parecen corresponder a pies descalzos. / Durante el ascenso oigo tres golpes secos en los troncos del robledal, siempre a mi izquierda. No veo a nadie. El eco de las montañas puede engañar al oído. — Leonardo"],
	"jornada2": ["Hoja II", "Día 27 de la luna menguante. Las huellas del arroyo siguen allí: cinco dedos largos y una hendidura profunda en el talón. Lo extraño es que aparecen en la orilla oriental y continúan por el agua sin volver a salir. / Encuentro tres marcas nuevas en la puerta del puesto. Son surcos profundos, paralelos, demasiado separados para proceder de un zorro, lobo o incluso loberno. / Una voz pronuncia mi nombre desde el exterior. No responderé. Mi padre me enseñó que, en el bosque, nunca debe contestarse a una voz que no se pueda ver. — Leonardo"],
	"jornada3": ["Hoja III", "Día 28 de la luna menguante. La voz habló tres veces durante la noche. Primero sonaba como la de mi hermana, muerta hace cuatro inviernos. Después, como la de mi sobrino. En la tercera, como la mía propia, llamándome desde el bosque. / He visto la figura entre dos piedras. Sus brazos eran demasiado largos. La cabeza parecía la de un perro salvaje, pero recordaba a una persona que sonríe sin mover la boca. / La Maestre Marimanta ha concluido que lo que me persigue es un Canouro. Su consejo es que no regrese al puesto. La vieja no ha querido enviar a nadie a acompañarme. — Leonardo"],
	"jornada4": ["Hoja IV", "Tres jornadas antes de la festividad. He encontrado una figura en la torre, sentada donde suelo vigilar. No he escuchado sus pasos en la escalera. Llevaba mi manto. / He quemado el mechón de pelo gris en el hogar. El humo ha descendido en lugar de ascender. La llama se ha vuelto azul. / He intentado abandonar el puesto. Cada vez que llegaba a un claro, la torre aparecía delante de mí, a la misma distancia. / Desde hace un rato escucho a mi hermana en el piso superior. Dice que ha encontrado la salida. Mi hermana está enterrada tras el círculo de piedra. El Canouro ya no está fuera. — Leonardo"],
	"jornada5": ["Hoja V", "Comienzo de la estación oscura. He oído arañazos bajo las tablas del suelo. No tengo sótano. Desde debajo de la tierra alguien ha susurrado: «Leonardo, tengo frío.» / He oído pasos en la escalera, uno por uno, lentos y pesados. La figura llevaba mi rostro, pero la boca era demasiado ancha y los dientes parecían raíces blancas. / No miraré. No miraré. No miraré. / He llegado al arroyo. Al otro lado estaba mi hermana. «Leonardo», me ha dicho. «¿Por qué tardaste tanto?» He cruzado el arroyo."],
	"ultima": ["Última hoja", "Fecha desconocida. He intentado salir, pero el bosque siempre me devuelve a esta cabaña. Cada sendero regresa al mismo claro. / Ya no recuerdo cómo era el amanecer. Hay algo en la habitación contigua, lo escucho respirar. No encuentro el grimorio, la puerta se está abriendo… no puede ser. Yo cerré la puerta. / ¡Yo cerré la puerta! / Fin de la guardia. Sin más incidencias."],
}

var id: String = ""                  ## «jornada1»..«jornada5» o «ultima»
var activa: bool = true              ## false: no se ve ni se lee
var _panel: PanelLectura = null
const Vuelo = preload("res://diario3d/lectura.gd")
const Modelo = preload("res://diario3d/papel.glb")
const ORDEN := ["jornada1", "jornada2", "jornada3", "jornada4", "jornada5", "ultima"]
var _papel: Node3D

func _poner_nota() -> void:
	_papel = Modelo.instantiate() as Node3D
	_papel.name = "papel"
	_papel.position.y = 0.035
	_papel.scale = Vector3.ONE * 0.34 # 0,17 × 0,22 unidades, sin contar las hebras.
	_papel.rotation.y = 0.26
	for m: MeshInstance3D in _papel.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as StandardMaterial3D
			if mat and mat.albedo_texture:
				var copia := mat.duplicate() as StandardMaterial3D
				# La silueta de Mid se dibuja sobre oclusores opacos. El papel
				# se compone después y no escribe en el búfer de profundidad.
				copia.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				copia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				copia.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				copia.render_priority = 8
				copia.disable_fog = true
				m.set_surface_override_material(i,copia)
	add_child(_papel)

func _process(d: float) -> void:
	super._process(d)
	if _papel and not leyendo():
		var leida_antes := flag != "" and Flags.i().tiene(flag)
		_papel.visible = not leida_antes
		_rotulo.text = "E · releer" if leida_antes else "E · recoger"


## `id_` es la clave de TEXTOS; `flag_` la flag que se pone al abrir; `celda_` la casilla.
func poner(id_: String, flag_: String, celda_: Vector2i) -> void:
	id = id_
	en_cofre = true # La hoja no debe dejar una celda bloqueada al guardarla.
	var datos: Array = TEXTOS[id_]
	preparar("nota", celda_, {"titulo": String(datos[0]), "texto": String(datos[1]), "flag": flag_})


func activar(si: bool) -> void:
	activa = si
	visible = si


func cerca() -> bool:
	return activa and super.cerca() and _accesible()

func _accesible() -> bool:
	if flag != "" and Flags.i().tiene(flag):
		return true
	var j := Niveles._jugador(get_tree()) as Jugador3D
	if not j or not j.pj or j.pj.casteo_libro_activo() or j.pj.libro_estado() not in ["cinto","volando"]:
		return false
	var delta := global_position - j.global_position
	if absf(delta.y) > 0.13 or delta.length() > ALCANCE_USAR:
		return false
	var fin := Vuelo.apoyo(j, global_position)
	var pasos := maxi(1,ceili(j.global_position.distance_to(fin)/0.12))
	for i in range(1,pasos+1):
		if not j._puede_estar(j.position + (fin-j.global_position)*float(i)/pasos):
			return false
	return true


## E a su lado (o una prueba): abre el panel. Devuelve el título (cadena vacía si no se abre).
func usar() -> String:
	if not activa or not _accesible() or (_panel != null and is_instance_valid(_panel)):
		return ""
	var paginas: Array = Array(dice.split(" / ", false))
	veces += 1
	ultimo = String(paginas[0])
	var repetida := flag != "" and Flags.i().tiene(flag)
	_rotulo.hide()
	var vuelo := Vuelo.new()
	_panel = vuelo
	add_child(vuelo)
	vuelo.abierto.connect(_al_abrir)
	vuelo.cerrado.connect(func() -> void: cerrada.emit(id))
	vuelo.cerrado.connect(vuelo.queue_free)
	vuelo.abrir(nombre,paginas)
	vuelo.iniciar(self,ORDEN.find(id),repetida)
	return nombre


func _al_abrir() -> void:
	if flag != "":
		Flags.i().poner(flag)
	leida.emit()
	PlayLog.event("habla", {"tipo": "hoja", "nombre": nombre, "veces": veces})


## Las pruebas: ¿hay un panel abierto de esta hoja?
func leyendo() -> bool:
	return _panel != null and is_instance_valid(_panel) and _panel.esta_abierto
