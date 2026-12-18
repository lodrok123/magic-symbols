extends SceneTree

const T = preload("res://nucleo/materiales/transformaciones.gd")
const RUTA := "res://docs/TRANSFORMACIONES_FISICAS.md"

func _initialize() -> void:
	var doc := """# Transformaciones físicas

Consulta de diseño generada con [el catálogo de Godot](../nucleo/materiales/transformaciones.gd).
Para obtener la runa a partir de ingredientes, consulta [Síntesis elemental](SINTESIS_ELEMENTAL.md).
Cada columna representa una runa real aplicada una sola vez. Un guion indica que no se anuncia reacción.
Cuando hay dos respuestas se lee **reacción base → respuesta de la pieza**. La segunda tiene prioridad en EstadoMaterial.
Por ejemplo, el agua puede dar «pesa» en tela porque la pieza gana masa al mojarse.

## Condiciones del impacto

Materia combina propiedades y etiquetas. Calor requiere temperatura ≥ 0,5 y frío ≤ −0,5.
El riego requiere humedad ≥ 0,5 sin frío. La descarga exige conductividad ≥ 0,5.
El soplo requiere gas con empuje ≥ 0,5 y el golpe exige un sólido sin frío con densidad ≥ 1,5.
Magma y naturaleza tienen reglas propias. Para fuentes mixtas se puede llamar a
`consultar(id, fuente, humedad, helado, ardiendo)` y comparar `antes` y `despues`.

En una pieza fundida se detienen los impactos. En las demás se aplica la primera condición válida.

1. El calor retira la helada antes de secar.
2. El calor ordinario resta 0,5 de humedad. El magma omite este paso.
3. Riego o frío apagan una pieza en llamas y dejan humedad 0,5.
4. El frío congela la humedad presente. Repetirlo sobre esa capa congelada no produce cambio.
5. El riego suma 0,5 hasta 1. La helada y la saturación bloquean el riego.
6. Se consulta Materia. Prender elimina humedad y helada. Escarcha, rigidez y congelación activan la helada.
   Fundir marca la pieza como fundida. Otros resultados como «rompe» o «carga» requieren que el receptor los ejecute.

"""
	for caso in [["Seca",0.0,false,false],["Húmeda al 50 %",0.5,false,false],["Saturada",1.0,false,false],["Helada con humedad al 50 %",0.5,true,false],["En llamas",0.0,false,true]]:
		doc += "### %s\n\n| Material | %s |\n|---|%s\n" % [caso[0]," | ".join(T.FUENTES.keys()),"---|".repeat(T.FUENTES.size())]
		for id in Materia.MATERIALES:
			if caso[3] and not T.Pieza.Catalogo.DATOS[id].arde:
				continue
			doc += "| " + id + " |"
			for fuente in T.FUENTES.values():
				var r := T.consultar(id,fuente,caso[1],caso[2],caso[3])
				doc += " " + (_texto(r.base) + " → " if r.base != r.pieza else "") + _texto(r.pieza) + " |"
			doc += "\n"
		doc += "\n"
	doc += """## Ambiente, contacto y rotura

La [red ambiental](../nucleo/materiales/red_ambiental.gd) usa la temperatura de la pieza, en una escala distinta de la runa.

| Condición | Consecuencia |
|---|---|
| Lluvia exterior sin cubierta | Apaga y suma 0,65 de humedad por segundo hasta saturar. |
| Exterior sin lluvia efectiva y sin helada | Pierde 0,012 + 0,045 × velocidad del viento por segundo. |
| Temperatura ≥ 60 | Pierde otros 0,8 de humedad por segundo. |
| Humedad positiva y temperatura ≤ 0 | Se hiela. A partir de 3 se deshiela. Entre ambos umbrales conserva el estado. |
| Material hielo por encima de 0 | Se funde aunque la capa superficial aún no haya alcanzado 3. |
| Combustible seco sin helada a partir de 145 | Prende. La humedad o la helada lo apagan. |
| Metal o humedad ≥ 0,35 sin helada superficial | Puede conducir si sigue entero y sin fundir. El metal conserva la conducción bajo la helada. Hace falta conexión a una fuente para electrificar. |
| Humedad creciente | La masa aumenta según la absorción. La fricción baja hasta un 45 %. La helada limita la fricción a la del hielo. |
| Elemento estructural helado | Conserva el 35 % de su resistencia. La longitud superior a 3 y la parte quemada también reducen el límite. |
| Impacto o tensión superior al límite | El impacto suma desgaste cuadrático y la sobrecarga lo acumula con el tiempo. Al alcanzar 1 se rompe. |
| Estructura ardiendo | Acumula 0,19 de quemado por segundo. Al llegar a 1 se rompe aunque no soporte carga. |

Véanse [contacto](../nucleo/materiales/catalogo.gd) y [resistencia](../nucleo/materiales/elemento_estructural.gd).

## Suelo en orden de prioridad

Gana la primera fila compatible. Los sustratos enumerados excluyen la costra. «Permite» consulta la propiedad del material.
Las columnas de capas muestran los cambios de la tabla antes de la limpieza automática.
Al helarse se retiran barro, zarzas, ventisca y electricidad. Al deshelarse se retira ventisca.
En los demás casos el magma retira barro, zarzas y arcilla.
El [receptor del terreno](../mundo/reacciones_suelo_3d.gd) también distingue agua abierta y hierba.

| Runa | Requiere | Excluye | Retira | Añade | Resultado | Efecto |
|---|---|---|---|---|---|---|
"""
	for f in T.suelo():
		var req := []
		if f.con != "": req.append(f.con)
		if f.has("con_algun"): req.append("(" + " o ".join(f.con_algun) + ")")
		if f.has("sustratos"): req.append("(" + " o ".join(f.sustratos) + ")")
		if f.has("clave_material"): req.append("permite " + f.clave_material)
		var resultado := String(f.get("rotulo",""))
		if f.has("material"): resultado += " → " + f.material
		if f.get("mantiene",false): resultado += " (mantiene)"
		doc += "| %s | %s | %s | %s | %s | %s | %s |\n" % [T.Suelo.ELEMENTO_DE_ACCION[f.accion],_texto(" y ".join(req)),_texto(f.sin),_texto(", ".join(f.quita)),_texto(", ".join(f.pone)),_texto(resultado),_texto(f.efecto)]
	doc += """
## Cadenas para diseñar puzles

- **Interruptor de tela.** Un riego alcanza 0,5 y cierra un enlace eléctrico. El frío lo abre. El primer calor deshiela y restablece el contacto. El segundo seca y vuelve a abrirlo.
- **Apoyo quebradizo.** Mojar y congelar un soporte reduce su límite al 35 %. Una carga intermedia lo desgasta hasta romperlo. Deshelarlo a tiempo detiene la sobrecarga si recupera capacidad suficiente.

Para regenerar este documento, ejecutar Godot desde la raíz con
`--headless --path . --script res://herramientas/catalogo_transformaciones.gd`.
"""
	var archivo := FileAccess.open(RUTA,FileAccess.WRITE)
	if archivo == null or not archivo.store_string(doc):
		quit(1)
		return
	archivo.close()
	print("Catálogo generado. Filas de suelo: ",T.suelo().size())
	quit()

func _texto(s: String) -> String:
	return s if s != "" else "—"
