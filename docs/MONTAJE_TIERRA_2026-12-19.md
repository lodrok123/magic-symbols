# Montaje de la identidad de la tierra (19/12/2026)

Pablo aceptó las diez láminas de `docs/conceptos/tierra_identidad` («todos los usos aceptados, prepara el montaje»). Regla: **la tierra pesa, empuja y aguanta; tiende camino sobre el vacío y en el agua se hunde** (DECISIONES_VIGENTES §2).

Cada fase acaba igual: plantilla en `herramientas/generador_mapas/catalogo/tierra_*.txt` con sus líneas `; prueba` (comprobador `comprobar_puzles_agua.gd`), sala en el nivel de playtest **PtTierra**, captura de la sala para el nivel 2 del lab (`capturas_salas_montados.py`), `tanda_conceptos_montados.py` regenerado y tarjeta en «Para probar».

**Estado (19/12):** F0 y F1 montados y probados (`prueba_tierra_se_hunde.gd`, sala `tierra_regla_agua` en PtTierra), entregados para jugar con `tools\probar_pttierra.cmd`. Veredicto de F1: sobre el agua sale la misma losa y se desvanece (hecho). F2 montado y probado (`prueba_tierra_sima.gd`, cuatro salas nuevas en PtTierra); el relleno de piedra y muro dura al menos 8 s (`GlifoSuelo.RELLENO_SIMA_MIN_S`). F3 montado (20/12): no hizo falta pieza nueva, la columna agrietada tiene el modo `sima=si` (`MuroAgrietado3D.como_puente_sima`, escala uniforme 1,4, sin estirar); sala `tierra_columna_puente`, `prueba_tierra_columna.gd`. F4 montado (20/12): la balanza nivelada es la balanza justa que ya había (`colgante tipo=balanza justa=0.3 pesa=2`, sala `tierra_balanza`); el ascensor es pieza nueva `ascensor` (`objetos/plataforma_contrapeso_3d.gd`, sala `tierra_ascensor`), con la cornisa tras una zanja para que el escalón de suelo + tierra no la alcance; la piedra de la tierra sola que cae en un plato se queda 12 s y pesa 1 (`PiedraTierra._posar_en_plato`); `prueba_tierra_peso.gd`. F5 montado (20/12): sin glifo nuevo, se lanza el tramo y se vuelve a pulsar su página antes de 0,8 s (`Lanzador3D.VENTANA_LOSA_S`, como el haz sostenido); nace `LosaMontada` bajo los pies y cruza el vacío con la jugadora (3,2 u/s, hasta 8 casillas), se deshace en la otra orilla y en el agua se hunde con ella; caso `losa_montada` en el lab de físicas (mapa `LosaMontada`), sala `tierra_losa_viaja`, `prueba_tierra_losa.gd`. F6 montado (20/12): cada pieza de tierra hundida echa `TierraHundida.DESPLAZA_U3` (3 u³) en la simulación, salvo las rocas empujadas, que vuelven; sala `tierra_sube_agua` (estanque 2 × 2 y canal con `fondo=0.6`: una carga sube ≈0,15 u y no llega, dos rebosan y el sensor abre la reja; sin rueda, porque el rebose no da corriente sostenida), `prueba_tierra_agua.gd`. Las diez láminas están montadas.

## F0 · Nivel PtTierra (base)
- Lote copiado de `lotes/revision_haz_por_elemento.json` + receta `recetas/pt_tierra.json` + `herramientas/crear_pttierra.gd` (como `crear_pthazelementos.gd`). Arranca en cámara A, con tierra y los glifos que pide cada sala.

## F1 · La regla del agua (lámina 0) — base de todo lo demás
Una sola función `Lanzador3D.hundir_tierra(c, tamano)`: losa que baja bajo el agua, `VfxPuzle3D.burbujas` + `salpicadura`, mancha turbia que se va, aviso del libro «La tierra se hunde: el agua pide hielo» (por `_avisar_sin_construir`/`avisar`). La llaman:
- piedra que levita: `piedra_tierra.gd` `_romper` (l.133), rama `Terreno3D.es_agua(c)`; hoy se rompe a la cota baja sin más;
- muro que viaja: `hechizo_vivo.gd` `_materia_solido` (l.1596), cuando `construir_tierra` falla por agua (hoy se salta en silencio);
- tramo: `glifo_suelo.gd` `plan_tramo`/`paso_tramo` (l.174/336): la primera casilla de agua recibe la losa que se hunde en vez de cortar mudo;
- rocas: `bloque_empujable_3d.gd` `_casilla_libre` (l.444) deja entrar al agua y la roca se hunde (patrón de `hundirse_en_lava`, l.817) y reaparece en su origen.
- **La excepción de las pozas de la Coca (`pozas_tapables`) no se toca** hasta que Pablo decida (pregunta en «Decide Pablo»).

## F2 · Simas con lo que ya hay (láminas 1, 2, 3 y 8) — coste pequeño
- **Piedra que se encaja**: en `_romper`, si `es_vacio(c)` → `levantar_plataforma_tierra(c, …)` en vez de posarse a la cota de los pies. Dura lo que una losa del tramo (análisis de la lámina 1).
- **Muro que cae a la sima**: en `_materia_solido`, si falla por «no hay suelo» sobre vacío → plataforma de tierra a la cota del borde, una por casilla del muro.
- **Rocas a la sima**: generalizar la rama `atado` de `_casilla_libre`/`_mover` (l.445/618): la roca cae al vacío y la casilla pasa a pisable **para siempre** (la roca se queda). Que `_perdido` no la devuelva una vez dentro.
- **Combate**: `combate_3d.gd` `_puede_estar_desde` (l.3629), junto a la rama de agua honda (l.3638): `empujado and es_vacio(c)` → cae y muere. Jefes y gólem no caen.

## F3 · La columna que cae de puente (lámina 4) — coste medio
Pieza nueva `ColumnaAgrietada3D`: dirección de caída como `arbol_talable_3d.gd` `casilla_de_caida` (l.126), pero **sobre vacío** sí cae; pisable como `TroncoPuente3D._al_caer` (l.244: `fijar_y_puente` + letra `b` + `_liberar`), ampliado a casillas de vacío. Cae con una flecha de tierra y con el raído (pulso). Persistencia por bandera. Sobre agua: se hunde (F1).

## F4 · Peso (láminas 5 y 6) — coste medio
- **Balanza nivelada**: sobre `peso_colgante_3d.gd` (ya tiene balanza) y `pulsador_3d.gd` `peso_en_casilla` (l.843): dos platos, la reja abre con la diferencia en 0. Cada forma de tierra pesa 1; la piedra fija del plato, 2.
- **Ascensor de contrapeso**: **no existe ninguna plataforma que lleve a la jugadora**. Pieza nueva `PlataformaContrapeso3D` que cambia la cota de sus casillas (como `plataformas_tierra` en `y_pies`) entre 0 y +1 al pesar el plato; baja despacio y nunca deja a la jugadora entre dos alturas.

## F5 · La losa que te lleva (lámina 7) — coste alto
Se apoya en la plataforma móvil de F4. Primero un caso en el lab de físicas (`laboratorios/fisicas/casos.json`): losa que nace bajo los pies y avanza recta con la jugadora encima; al llegar a tierra firme se deshace; sobre agua se hunde con ella (caída normal: `caer_de_plataforma`). Falta decidir en qué glifo vive: propuesta, **tierra + suelo + flecha lanzado de pie en el borde con la tecla sostenida** (sin glifo nuevo); si no se distingue bien del tramo, preguntar.

## F6 · La tierra sube el agua (lámina 9) — cuando haya agua (tras Gondemunde)
`hundir_tierra` añade volumen con `agua_sim.anadir(centro_de(c, y), vol)` (`agua_sim_3d.gd` l.600). Plantilla con estanque cerrado, canal más alto y rueda. Medir cuánto sube con cada hechizo.

## Orden y riesgo
F0 → F1 → F2 (lo más barato y lo que más identidad da) → F3 → F4 → F5; F6 cuando se gane el agua en la ruta. Pruebas con el Godot de consola, de una en una (`--fixed-fps 30`). Riesgo general: los cambios de F1 y F2 tocan `lanzador_3d.gd`, `hechizo_vivo.gd`, `bloque_empujable_3d.gd` y `combate_3d.gd`, que otras sesiones también editan: cambios pequeños y la batería de pruebas de tierra (`escenario_puzles_tierra.gd`) antes y después.
