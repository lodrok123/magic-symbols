# Materiales integrados y patio jugable

2 de diciembre de 2026. [Galería del recorrido real](MUESTRA_JUGABLE_MATERIALES_2026-12-02.html).

## Abrir directamente

```bat
cd /d E:\magic-symbols
MUESTRA_MATERIALES.cmd
```

Escena: `escenas/PruebaMuestraMateriales.tscn`. Mapa: `mundo/datos_nivel/mapas/MuestraMateriales.txt` (31×19). Usa la maqueta de juego `PruebaTest2`, la jugadora, el libro, el lanzador, la tinta, la física y los puzles normales. No es una vista del laboratorio con botones que ejecutan las reacciones.

El lanzador usa un perfil de usuario separado en `output/muestra_materiales_2026-12-02/appdata`. Dentro de la campaña, en **Bosque 02**, hay un acceso voluntario junto al camino de la boca de la Cueva: pieza `patio_materiales`, casilla **(32,35)**, rótulo **«E Patio de materiales»**. El regreso deja a la jugadora en **(31,36)**. Ambas entradas están registradas en `Niveles` y el viaje de ida y vuelta se ha probado con el bosque horneado real.

## Recorrido

1. **Baba:** en (7,11), aplicar fuego y después tierra. El calor convierte 4 de baba en 3 de sólido y 1 de vapor; tierra convierte el sólido en escombro y libera el paso. La solidificación se rechaza si una jugadora o enemigo ocupa el hueco. En (5,9) hay otro tapón que empieza seco para probar la rotura directa.
2. **Condensador:** en (16,11), alternar fuego e hielo dos veces. Cada golpe mueve hasta 2 unidades entre reserva, vapor y receptor. Empieza con 6 de agua; el receptor admite 4. Al llenarse se abre la segunda puerta. El sobrante permanece recuperable en su inventario.
3. **Decantador:** en (25,11), aplicar viento. Extrae una unidad de la capa superior y la conserva en recipientes por identidad. El aceite, menos denso, sale primero y abre el acceso al cofre de (25,5). Se pueden seguir extrayendo agua y salmuera y probar cómo se conservan las cantidades.

El patio incluye un estanque del agua normal para comparar agua, hielo y orillas con los materiales nuevos. Los recipientes son piezas con inventario propio: no simulan una red global de líquidos mezclables.

**Controles:** movimiento y libro habituales; `T` abre el libro, las páginas se lanzan con `1/2/3`. La escena presta el kit `pruebas` con los seis sellos para poder recorrer los tres retos. `F1` permite mostrar la paleta auxiliar de selección; de entrada se oculta junto con los rótulos técnicos de la maqueta. `E` usa la salida al bosque.

## Guardado

- `F11`: guarda una ranura independiente en `user://muestra_materiales/ranura_0.json`.
- `F12`: restaura esa muestra mediante `Partida.aplicar_continuar`, incluyendo posición, recursos, flags y cantidades de los materiales; no recarga una copia visual del laboratorio.
- El directorio y la ranura de guardado de campaña se restauran después de estas operaciones. El estado de materiales también forma parte del guardado y autoguardado normales, en `mundo.<nivel>.materiales`.
- Viajar al bosque y volver conserva las piezas mediante `MaterialesNivel` y `Partida.mundo`. Los ids se separan por nivel. Volver a montar una pieza no genera material extra ni vuelve a emitir recompensas.

## Integración reutilizable

Los tres tipos están dados de alta en el catálogo, las señales y las condiciones de `escenas/puzle.gd`:

```text
; pieza baba_1 baba 4 5
; pieza tapon_1 baba 6 5 seca=si
; pieza receptor condensador 9 5 agua=6 capacidad=4
; pieza mezcla liquidos 12 5 agua=1 aceite=1 salmuera=1
; puzle logro cuando=baba_1.rota hace=flag.poner(nivel.materiales.baba)
; puzle abre cuando=flag.nivel.materiales.baba hace=puerta.abrir
```

| Tipo | Señales | Condiciones |
|---|---|---|
| `baba` | `seca`, `rota`, `cambio` | `seca`, `rota` |
| `condensador` | `lleno`, `cambio` | `lleno` |
| `liquidos` | `separado`, `cambio` | `separado` (aceite recogido ≥1) |

Implementación de campaña: `objetos/material_puzle_3d.gd`, derivada del reactor probado. Usa los materiales completos de `RecursosElementales`, el shader líquido para la baba húmeda y el agua del recipiente, y la malla greedy para el tapón seco. La colisión sólida se separa del área que recibe hechizos. Las piezas participan en el grupo de reactivos para impactos y zonas.

Se corrigió un fallo descubierto por el escenario real: el reactor anterior heredaba de `StaticBody3D`, pero los rayos del lanzador buscan **Area3D** reactivas. El reactor ahora usa un área de recepción y un cuerpo sólido hijo independiente. También se comprueba explícitamente a `Jugador3D`, que es un `Node3D` y no aparece en una consulta de cuerpos físicos.

`mundo/materiales_nivel.gd` mantiene los estados por nivel/id, permite restaurar antes de montar las piezas y recoge sus inventarios para `EstadoZona3D.a_dic/desde_dic`. Los datos nuevos son opcionales para partidas anteriores. La retirada de un líquido conserva el contenido en `recogidos`; su restauración se valida y aplica de forma atómica.

El catálogo de salidas admite ahora `rotulo=<texto_con_guiones_bajos>` para señalar accesos sin reglas específicas del patio dentro del motor.

## Validación

- `prueba_materiales_nivel`: **19 comprobaciones**, salida 0. Catálogo, ocupación de actores Node3D, colisión y terreno, conservación, receptor lleno, recogida por identidad, restauración atómica, archivo de `Partida`, recreación y separación de ids entre niveles.
- `escenario_muestra_materiales -- probar_viaje`: **28 comprobaciones**, salida 0. Escena completa, selección de páginas, proyectiles reales, cruce de la puerta andando, guardado/restauración y viaje **patio → Bosque 02 → patio**, manteniendo cantidades y pasos abiertos.
- Escenario renderizado con Forward+/Vulkan: **24 comprobaciones**, seis capturas y salida 0. Incluye la marcha real por el paso abierto. Capturas en `docs/capturas/muestra_materiales_2026-12-02/`.
- Regresiones `prueba_puzle`, `prueba_partida_entera`, `prueba_base_elementos` (36) y `prueba_laboratorio_elementos_integrados` (21): salida 0. Sin errores de script/shader en los escenarios finales. El bosque emite dos avisos previos de clips de NPC ausentes (`walk`/`talk`), que no impiden el viaje.

Logs y datos de prueba: `output/muestra_materiales_2026-12-02/`. Los recipientes provisionales iniciales se sustituyeron después por caldera, pila y frascos propios: [revisión visual y límites](RECIPIENTES_PRUEBA_2026-12-02.html). El entorno es el bosque normal. Sigue utilizando el coste de CPU de la base de agua/vapor ya documentado. Sin commit ni push.
