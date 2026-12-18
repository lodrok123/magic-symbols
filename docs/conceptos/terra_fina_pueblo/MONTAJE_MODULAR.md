# Cómo montar Terra Fina

Edita `mundo/datos_nivel/mapas/TerraFina.txt` y abre `tools/probar_pueblo_terrafina.cmd`. Las coordenadas empiezan en cero en la esquina superior izquierda. El sur queda abajo. Cada casilla mide 2,3 unidades.

| Entrada de mapa | Resultado |
|---|---|
| `HH` | Una fachada orientada al sur. Ocupa y bloquea dos casillas contiguas de la misma altura. Deja libre la fila inferior. |
| `HHHH` | Dos viviendas adosadas. Las variantes son cueva, cueva con alero y casa con balcón. |
| `; pueblo 9 2 0` | Calle y portón en la columna 9, torres a dos casillas del centro y semilla de fachadas 0. El ancho del templo es dos veces el radio más uno. |
| `g` | Camino de tierra. Las losas siguen una curva entre los accesos más próximos al eje del templo. |
| `; altura 1 14 17 17 1` | Eleva un nivel el rectángulo entre (1,14) y (17,17), incluidos los extremos. |
| `; escalera 14 10 2` | Desde las filas 15 y 14 sube hacia la 13 por las columnas 10 y 11. Deja libre el recorrido completo en ambas filas. |
| `#` | Si la casilla inmediatamente al norte está elevada, se añade un tramo de muro de contención. |
| Dos `b` verticales | Puente norte-sur sobre dos casillas de río a nivel de la ribera. |
| `; huerto 1 14 2` | Huerto desde la columna 1 de la fila 14, de dos casillas de ancho y una de fondo. |
| `; cauce 4 18 2` | Cauce desde la columna 4 de la fila 18, con dos casillas de ancho y dos de fondo. La desembocadura mira al sur. |

Cada cota de Terra Fina mide 2,8 unidades. El templo queda 11,2 unidades por encima de la ribera. Los rectángulos superpuestos conservan la cota más alta. El seto de la fila 19 protege el primer acceso.

Para cambiar solo el aspecto de las viviendas, cambia la semilla a 1 o 2. Para ampliar el templo, reserva espacio en el borde norte y ajusta también el tramo de `muros_ruina` para que los árboles no atraviesen el edificio.

El ensamblador está en `escenas/pueblo_modular.gd`. Comparte las mallas de `arte/meshy/terra_fina/modulos.glb` y `ladera.glb`. El segundo lote aporta los riscos, las escaleras, los huertos y el cauce seco. La corriente usa el shader de la cascada de la cueva y desemboca visualmente en el río. No aporta caudal a la simulación. Reserva suelo libre para las parcelas, que bloquean su huella.

Las pruebas `herramientas/prueba_terra_fina.gd` y `herramientas/prueba_pendiente_terrafina.gd` verifican la distribución actual. Si se rediseña el mapa, actualiza sus recorridos y cantidades esperadas.
