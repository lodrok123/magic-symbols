extends SceneTree

const T = preload("res://nucleo/materiales/transformaciones.gd")
const UI = preload("res://presentacion/ui/sintesis_ui.gd")

func _initialize() -> void:
	var doc := """# Síntesis elemental

Cada unidad reparte cuatro puntos por grado de potencia. Fuego representa calor y energía, agua humedad y savia, tierra estructura y minerales, viento movimiento y dispersión.
Los pesos son decisiones de diseño. Por ejemplo, la raíz conserva más tierra que la baya, y moler cristal desplaza peso hacia el viento.
Las etiquetas de receta como vital, tóxico o protección siguen siendo independientes.

Primero se suman las unidades. Fuego cancela agua y tierra cancela viento punto por punto.
Si no queda nada la mezcla es neutra. Si un eje supera el doble del otro domina por sí solo.
En los demás casos se usa la combinación de sellos del libro.

| Afinidad | Fuego | Agua | Tierra | Viento |
|---|---:|---:|---:|---:|
| Fuego | 4 | 0 | 0 | 0 |
| Agua | 0 | 4 | 0 | 0 |
| Tierra | 0 | 0 | 4 | 0 |
| Viento | 0 | 0 | 0 | 4 |
| Magma | 2 | 0 | 2 | 0 |
| Naturaleza | 0 | 2 | 2 | 0 |
| Hielo | 0 | 2 | 0 | 2 |
| Rayo | 2 | 0 | 0 | 2 |

Dos piedras y una pluma dejan un punto de potencia de tierra. Una piedra con una pluma queda neutra.
Una resina con una piedra da magma justo en el límite 2 a 1. Dos resinas con una piedra dan fuego.

## Ingredientes y previsión sobre piezas

Aporte por unidad antes de cancelar. Las dos últimas columnas simulan un impacto de la runa resultante en una pieza seca.
## Fabricación de lanzables

En bomba de resina, bola helada y fruto chispa la afinidad decide el producto final.
Se admiten ingredientes extra y se consumen todos. Hay que cumplir los requisitos originales.
Una mezcla neutra conserva el producto base. Las demás recetas graduadas conservan su función y cambian de intensidad.
El nombre y el icono anticipan la entrega. Cada producto ocupa su propia pila y reacciona al caer.

| Añadir a dos resinas | Producto | Efecto al caer |
|---|---|---|
| Nada | Bomba de resina | Prende madera seca |
| Dos piedras | Orbe de magma II | Prende madera húmeda |
| Dos plumas | Fruto chispa II | Electrifica agua y puede alcanzar a la jugadora |
| Tres flores de rocío | Orbe de agua | Moja o apaga |
| Tres flores de rocío y dos plumas | Bola helada | Congela humedad |
| Tres flores de rocío y dos piedras | Orbe de naturaleza | Germina en terreno apto |
| Dos flores de rocío y una piedra | Orbe de tierra | Astilla madera |
| Dos flores de rocío y una pluma | Orbe de viento | Seca barro |

## Intensidad de un lote

Se suman los cuatro valores después de cancelar opuestos. Añadir ingredientes puede bajar el grado.
Cada grado ocupa una pila independiente. La mesa indica los puntos y el resultado antes de gastar.

| Grado | Puntos netos | Potencia y tiempo | Radio adicional | Agua en suelo normal |
|---|---:|---:|---:|---|
| I | 0–23 | ×1 | 0 | 1 casilla, 20 s |
| II | 24–39 | ×1,25 | 1 casilla | 5 casillas, 25 s |
| III | 40 o más | ×1,5 | 2 casillas | 13 casillas, 30 s |

- **Impactos elementales.** Se amplían el daño cuando existe, el volumen de agua añadido o evaporado, el empuje y la duración de estados temporales. Las reacciones instantáneas siguen siendo instantáneas. El rayo también amplía el riesgo para la jugadora.
- **Odre de rocío y saquito de vendaval.** Lanzan agua y viento respectivamente. Conservan su elemento en los tres grados.
- **Humo, baba, luz y miel.** Aumentan alcance y duración. El bulbo gana intensidad luminosa. El tarro cubre hasta 29 casillas si están libres.
- **Tres pociones e infusión.** Escalan la curación y la regeneración cuando corresponde. La mejora permanente de curación se suma después.
- **Bálsamo, antídoto, frescor, abrigo, savia y ambos elixires.** Dura más la protección. El bálsamo sigue absorbiendo un golpe.
- **Sin grados.** Tónico de un frasco, pigmentos, ropa y mejoras permanentes. Repique, raíces e imán aún carecen de interacción al lanzar.

Ejemplo de prueba en la hoguera: dos, tres o cinco resinas producen bombas I, II y III con 10, 12,5 y 15 de daño.
Cinco setas húmedas aportan 40 puntos de agua. Si se añaden cinco asadas, la mezcla queda neutra y la poción vuelve al grado I.

## Consulta de afinidad pura
Para otros estados, usar `prever_mezcla(eleccion, id, humedad, helado, ardiendo)` en [Transformaciones](../nucleo/materiales/transformaciones.gd).
Devuelve también las reglas candidatas de [suelo](TRANSFORMACIONES_FISICAS.md), que dependen de la casilla.

| Ingrediente | Fuego | Agua | Tierra | Viento | Afinidad | Madera | Cristal |
|---|---:|---:|---:|---:|---|---|---|
"""
	var vistos := []
	for ids in Sintesis.Afinidades.PERFILES.values():
		for id in ids:
			assert(id not in vistos and Objetos.potencia(id) > 0, id)
			vistos.append(id)
	for id in BD.objetos():
		if Objetos.potencia(id) <= 0:
			continue
		var m := T.prever_mezcla({id:1},"madera")
		var v: Vector4i = m.bruto
		assert(v.x+v.y+v.z+v.w == 4*Objetos.potencia(id),id)
		var c := T.prever_mezcla({id:1},"cristal")
		doc += "| %s | %d | %d | %d | %d | %s | %s | %s |\n" % [Objetos.nombre(id),v.x,v.y,v.z,v.w,m.elemento,m.material.pieza,c.material.pieza]
	for caso in [[{"resina":1,"piedra":1},"magma"],[{"resina":2,"piedra":1},"fuego"],[{"pluma":1,"piedra":1},""],[{"resina":1,"flor_rocio":1},""],[{"pluma":1,"flor_rocio":1},"hielo"],[{"pluma":1,"resina":1},"rayo"],[{"piedra":1,"flor_rocio":1},"naturaleza"]]:
		var r := T.prever_mezcla(caso[0],"tela",0.5)
		assert(r.elemento == caso[1],str(caso))
		if r.elemento == "":
			assert(r.suelo.is_empty() and r.material.antes == r.material.despues)
		if r.elemento == "hielo":
			assert(r.material.pieza == "congela")
	var archivo := FileAccess.open("res://docs/SINTESIS_ELEMENTAL.md",FileAccess.WRITE)
	if archivo == null or not archivo.store_string(doc):
		quit(1)
		return
	archivo.close()
	print("OK síntesis ",vistos.size())
	quit()
