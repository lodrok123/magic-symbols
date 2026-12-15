# La Montaña · Materiales y contacto

## Comparación manual

Abre `LAB_MONTANA.cmd` o pulsa **M** en el menú. El carril dorado mantiene la pieza seca. El azul recibe las runas. Los dos parten con bloques de madera sobre piedra a 26°.

1. Pulsa **4, 4, 5**. Comprueba que la humedad azul alcanza el 100 %, que la congelación conserva la masa y que baja el coeficiente estático.
2. Pulsa **Espacio**. El bloque seco debe seguir arriba. El helado debe desplazar el carro al menos 1,5 m y encender la señal verde. Espera cinco segundos.
3. Pulsa **R** y repite el tratamiento. Aplica **6** una vez para deshelar, dos veces más para secar y otra para prender. **4** apaga la pieza. Observa el color y la masa.
4. Pulsa **R**, **2**, **3**, **5** y **Espacio**. Compara la marca de giro de las esferas. La azul debe deslizar al principio. **P** pausa y reanuda.
5. Cambia material con **1** y pendiente con **3** hasta 0°. Prueba **E** con madera y metal. Ambos carriles reciben 180 N·s. La pieza de mayor masa debe arrancar más despacio. Cambiar material, forma o pendiente reinicia las pistas. **R** conserva esas tres elecciones.

## Modelo y alcance

El [catálogo](../../nucleo/materiales/catalogo.gd) reúne madera, vegetal, piedra, metal, cristal, tela y hielo. Asigna los tipos de objetos reactivos y aporta densidades a troncos y piedras flotantes. La caja hueca conserva su densidad efectiva de 0,45. [Materia](../../nucleo/materia.gd) interpreta las runas y consulta las propiedades de combustión y conducción. El indicador magnético queda reservado para futuras interacciones.

Cada [estado](../../nucleo/materiales/estado_material.gd) conserva su humedad y sus cambios de fase por separado. La masa en kg es 1000 por densidad relativa, volumen en m³ y factor de absorción `1 + absorción × humedad`. El metal admite una película superficial sin ganar masa. La fricción de cada par usa la media geométrica de los coeficientes. El agua reduce hasta un 45 % el rozamiento. Una capa helada lo limita al del hielo.

La [pista](../../objetos/mecanismos/pista_montana.gd) integra el movimiento sobre una guía de 9 m y un tramo horizontal de 7 m. El bloque se sostiene si la tangente de la pendiente queda por debajo o al nivel del coeficiente estático. La esfera maciza usa inercia de 0,4 mR². Ambos tienen 72 cm de ancho y distinto volumen. El choque con el carro de 80 kg usa restitución y momento lineal. La pista limita el avance del carro a 4,5 m.

Los valores son parámetros de juego. La [sala](../../laboratorios/la_montana.gd) representa el movimiento en 3D con un grado de libertad de traslación. Al fundirse, la pieza desaparece sin generar un volumen de líquido. El estado dinámico de la pista aún no se aplica a todos los objetos de campaña.

## Batería automática

`PROBAR_MONTANA.cmd` o **A** ejecuta [18 casos](../../herramientas/fisica_pc2/montana.gd) a 30, 60 y 120 Hz. El integrador subdivide cada paso hasta 1/240 s. Las tres frecuencias comprueban la integración con el reloj de la escena y comparten el mismo paso interno. La revisión visual se hace por separado.

| Casos | Criterios |
|---|---|
| M01–M03 | Siete perfiles válidos, rechazo de material desconocido y copia independiente de madera de 700 kg/m³. |
| M04–M06 | Saturación en 945 kg por m³ de madera, metal mojado de 7800 kg/m³ y masa constante al congelar. |
| M07–M10 | Deshielo previo al secado, combustión y apagado, conducción del metal frente a la piedra y simetría del contacto. |
| M11–M13 | Escena real con control seco quieto, llegada del carro tratado y reinicio sin humedad ni desplazamiento. |
| M14–M15 | A un segundo, error de rodadura inferior a 0,002 m/s y deslizamiento helado superior a 0,1 m/s. |
| M16–M18 | Respuesta al impulso, parada en llano y error de momento inferior a 0,001 N·s descontando el rozamiento previo al impacto. |

El modo `montana` debe producir 3 ejecuciones y 54 filas. El modo `completo_interacciones` debe producir 48 y 503. Devuelve el ZIP de Resultados y anota material, forma, pendiente y teclas para reproducir cualquier incidencia visual. Validación en el segundo PC pendiente.
