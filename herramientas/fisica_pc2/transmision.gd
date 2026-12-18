extends "res://herramientas/fisica_pc2/ensayo.gd"

const Poleas = preload("res://objetos/mecanismos/sistema_poleas.gd")

## Ensayo reducido. Un par constante se traduce en fuerza sobre el tambor.
## El contrapeso y la carga se integran en SistemaPoleas con sus subpasos.
func ejecutar() -> void:
	var libre := avanzar(0, 1, 0.5)
	var ligera := avanzar(1, 1, 0.5)
	var pesada := avanzar(4, 1, 0.5)
	var reducida := avanzar(4, 0.35, 0.5)
	medir("Avance sin carga",libre,"m",libre>0)
	medir("La carga ralentiza",ligera,"m",ligera>0 and ligera<libre)
	medir("La sobrecarga impide abrir",pesada,"m",is_zero_approx(pesada))
	medir("La reducción recupera el avance",reducida,"m",reducida>0)
	var sistema := Poleas.new()
	sistema.masa_a = 3
	sistema.masa_b = 1
	sistema.relacion = 0.5
	sistema.retenido = true
	sistema.avanzar(1.0)
	medir("Freno aplicado",sistema.posicion,"m",is_zero_approx(sistema.posicion))
	sistema.retenido = false
	var error := 0.0
	for ciclo in range(20):
		for i in range(hz*2):
			sistema.avanzar(1.0/hz)
		error = maxf(error,absf(sistema.altura_b(0)-sistema.recorrido*sistema.relacion))
		sistema.reiniciar()
		error = maxf(error,absf(sistema.posicion))
		if not is_zero_approx(sistema.velocidad):
			error = INF
	medir("Veinte ciclos sin deriva",error,"m",error<0.001)
	# Cazo de tara 0,5 frente a contrapeso 1,5. Solo se varía la masa.
	sistema.relacion = 1.0
	sistema.masa_b = 1.5
	sistema.masa_a = 0.5
	sistema.avanzar(1.0)
	medir("Cazo vacío",sistema.posicion,"m",is_zero_approx(sistema.posicion))
	sistema.masa_a += 2.0
	sistema.avanzar(2.0)
	medir("Cazo lleno abre la reja",sistema.posicion,"m",is_equal_approx(sistema.posicion,sistema.recorrido))
	sistema.masa_a -= 2.0
	sistema.avanzar(2.0)
	medir("Vaciado devuelve la reja",sistema.posicion,"m",is_zero_approx(sistema.posicion))

func avanzar(carga: float, relacion: float, segundos: float) -> float:
	var sistema := Poleas.new()
	var par := 4.0
	var radio := 0.2
	sistema.masa_a = par / (radio * sistema.gravedad)
	sistema.masa_b = carga
	sistema.relacion = relacion
	for i in range(roundi(hz * segundos)):
		sistema.avanzar(1.0/hz)
	return sistema.altura_b(0)
