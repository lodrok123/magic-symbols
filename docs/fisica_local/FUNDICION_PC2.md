# La Fundición · Guía de la segunda sesión

En INICIAR.cmd pulsa **F** para abrir la sala o **U** para ejecutar la batería. También puedes usar LAB_FUNDICION.cmd y PROBAR_FUNDICION.cmd. Los botones de pantalla y las teclas hacen lo mismo.

## Recorridos manuales

1. **Lluvia y apertura.** Pulsa **1** para activar la fuente. La madera seca deja la bobina apagada. Pulsa **5** para que llueva. Espera cinco segundos. La película de agua debe unir el circuito, atraer el carro y abrir la compuerta. Pulsa **8** para invertir el campo. La compuerta debe cerrarse.
2. **Cobertura.** Reinicia con **R**. Pulsa **6**, **1** y **5**. El techo protege el puente mientras se mojan los extremos. Retira el techo con **6** y observa la apertura. Pulsa **7** para separar el puente de la bobina. El muelle devuelve el carro.
3. **Frío y calor.** Reinicia, pulsa **1**, **2** y **4**. El frío interrumpe la conducción superficial hasta el deshielo. Pulsa **3** para encender el horno. El metal transmite calor y la madera se seca. Espera doce segundos para comprobar la ignición. Apaga el horno con **3** y moja con **2**.
4. **Alternativa seca.** Desde el inicio pulsa **9** tres veces para seleccionar metal y luego **1**. La compuerta debe abrirse sin agua. Cambiar material reinicia el mecanismo. **P** detiene o reanuda el reloj.
5. **La Montaña.** En LAB_MONTANA.cmd pulsa **C** para exponer solo la muestra azul a lluvia, helada o sol con viento. Una pulsación más suspende el clima y conserva el estado. **R** reinicia la muestra. **M** aplica un pulso al metal. Compara madera y metal a 0° con el carril de control.

## Modelo compartido

El [catálogo](../../nucleo/materiales/catalogo.gd) define capacidad térmica específica relativa y velocidad de intercambio para siete materiales. Cada [estado](../../nucleo/materiales/estado_material.gd) aporta masa, temperatura, humedad, cobertura y respuesta magnética. La [red ambiental](../../nucleo/materiales/red_ambiental.gd) opera en subpasos de hasta 1/120 s.

- Los enlaces se declaran por pares y se deduplican. El calor intercambiado se acumula antes de actualizar las temperaturas. En un sistema aislado de masa constante se conserva la suma de capacidad por temperatura.
- Una búsqueda desde las fuentes marca solo los conductores alcanzables. El metal conduce en seco. Otras superficies requieren humedad de al menos 35 % y película sin congelar. La congelación empieza a 0 °C y el deshielo a 3 °C. El agua no convierte una pieza en magnética.
- El [mecanismo](../../objetos/mecanismos/fundicion.gd) usa fuerza limitada a 90 N, polaridad reversible, muelle y amortiguación. El carro recorre 2 m y la compuerta empieza a abrirse al llegar a 1,9 m. La Montaña adapta la fuerza a un pulso para sus bloques grandes.
- El clima alterna entre templado (20 °C), lluvia (12 °C), helada (−18 °C) y sol con viento (38 °C). El [campo de viento](../../mundo/aire_compartido.gd) acelera el secado. La cubierta solo bloquea la precipitación. El horno aporta calor hasta 410 °C. El umbral de ignición del juego es 145 °C para materiales combustibles secos.

La [sala](../../laboratorios/la_fundicion.gd) es un esquema interactivo en 2D. Las magnitudes son parámetros de juego. La electricidad usa conectividad binaria, el magnetismo actúa a lo largo de una guía y el clima se aplica a piezas registradas en cada sala. Los contactos de campaña no se registran automáticamente. La fusión retira el hielo del circuito sin crear líquido. El fuego se mantiene hasta que se apaga, sin consumo de combustible.

## Resultados esperados

El [ensayo](../../herramientas/fisica_pc2/fundicion.gd) repite los siguientes controles a 30, 60 y 120 Hz. Los pasos internos se mantienen acotados para comparar relojes externos.

| Casos | Criterios |
|---|---|
| U01–U06 | Transferencia, aislamiento, error de balance inferior a 0,00001 unidades, ignición, apagado y fusión. |
| U07–U12 | Aislamiento seco, película conductora, congelación, apertura del enlace, ciclo sin duplicados y corte de fuente. |
| U13–U18 | Alcance, selección de material en La Montaña, inversión, llegada al tope, repulsión y retorno a menos de 0,1 m. |
| U19–U24 | Techo, lluvia en ambas salas, helada, secado, apertura desde la escena y reinicio. |

El modo fundicion debe producir tres ejecuciones y 72 filas. El modo completo_interacciones incluye Fundición en los procesos 40 a 42 y alcanza 503 filas. Devuelve el ZIP de Resultados y anota por separado los problemas visuales, las teclas y el material elegido. Validación en el segundo PC pendiente.
