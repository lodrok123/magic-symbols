# Cueva de Terra Fina: prueba de luz y coherencia visual (3/12/2026)

Pablo: «haz una escena de prueba para cueva terrafina; quiero probar conceptos como la iluminación y la coherencia visual de todo. Haz el
primer filtro tú: analiza todo lo que hay y procura utilizar todos los assets posibles de esta temática siempre que tengan lógica visual».

## Qué hay

| Archivo | Qué es |
|---|---|
| `escenas/PruebaCuevaTerrafinaLuz.tscn` | La escena de prueba (nivel `CuevaTerrafinaLuz`). Paredes con las rocas de Lost Cave, sin enemigos ni salidas. |
| `mundo/datos_nivel/mapas/CuevaTerrafinaLuz.txt` | El mapa. Lo **genera** `tools/mapa_cueva_terrafina_luz.py`: no tocarlo a mano. |
| `tools/mapa_cueva_terrafina_luz.py` | Copia la rejilla de `Cueva_Terrafina.txt` (el nivel de verdad no se toca) y viste cada sala con su paleta. |
| `escenas/cueva_terrafina_luz.gd` | Reglas de la escena: las 7 luces (tabla `LUCES`, para afinar), los saltos a cada sala y el rótulo. |
| `herramientas/captura_cueva_terrafina_luz.gd` | Saca 7 salas × 7 luces y las láminas. |

El mapa trae 290 piezas de atrezo (120 distintas) más los puzles, braseros, jarrones y cofres del nivel original. Las piezas son
`; atrezo`: son decorado y no cierran casillas. La maqueta solo lee esas líneas en las ruinas, así que aquí las lee la escena de prueba
(`_atrezo_y_techo`), sin tocar `prueba_test2.gd`.

### Abrir

```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaCuevaTerrafinaLuz.tscn
```

- **Alt+1 … Alt+7:** cambia de luz. **Alt+0:** pasa a la siguiente.
- **Ctrl+1 … Ctrl+7:** salta a cada sala: boca sur, galería de raíces, charca de cristales, mina goblin, santuario norte, setas del oeste y
  cristales del este.
- **K:** quita y pone todo el decorado.
- **F3:** abre el panel de luz.
- **+/−:** zoom.

Arranca con la luz 3. La cámara va libre (`camara_por_sala = false`) para poder mirar; el nivel de verdad la lleva por sala.

### Fotos

`C:\Users\pablo\Documents\magic-symbols\revision_cueva_terrafina_2026-12-03\`:
- `lamina_sala_<sala>.png`: una sala con las 7 luces;
- `lamina_luz<n>.png`: una luz en las 7 salas;
- y las 49 fotos sueltas.

Para repetirlas:

```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --script res://herramientas/captura_cueva_terrafina_luz.gd -- C:\Users\pablo\Documents\magic-symbols\revision_cueva_terrafina_2026-12-03
```

## Las 7 luces

| # | Luz | Lo que se ve en las fotos |
|---|---|---|
| 1 | Como el juego hoy (zona «cueva» + luz portátil) | Casi negro fuera del círculo de la jugadora: el decorado no se aprecia. |
| 2 | Azul de cueva (zona «cueva», sin luz portátil) | Todo azul. Las rocas se leen, pero los faroles y braseros apenas destacan. |
| 3 | Tierra cálida | Pardo y ocre, encaja con «Terra Fina = tierra». El agua turquesa y los cristales azules contrastan bien. Algo plano. |
| 4 | Tragaluces (techo de sombra con boquetes y bruma) | Charcos de luz en el suelo con polvo, y el resto azul oscuro. Es la más «de cueva». |
| 5 | Bioluminiscente | Solo se ven los cristales, las plantas brillantes y los braseros. Muy oscura para jugar; serviría para una sala especial. |
| 6 | Legible (EoW) | Se lee todo. Neutra y algo fría: parece de día. |
| 7 | Tierra + tragaluces | Haces cálidos y antorchas en lo oscuro. Es la de más ambiente, pero oscura fuera de los haces. |

**Recomendación (MS en «Decide Pablo»):** usar la **3** como base de la cueva y la **7** (o la 4) en dos o tres salas clave, con boquete
encima del puzle o del cofre. La 6 queda como «modo legible» si en el playtest cuesta ver. La 5, solo para la sala de cristales.

## Filtro de assets (primer filtro de Claude)

Inventario completo, pack por pack: lo hizo un agente leyendo índices, LEEME e inventarios previos (`docs/REVISION_ASSETS_CUEVA_RUINAS_2026-11-27.md`,
`docs/INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md`, `docs/fab_ue/inventario_piezas*.tsv`, `docs/assets_biomas.tsv`).

### Entran (y en qué sala)

- **Lost Cave (`lost_`), la base:**
  - paredes de roca;
  - arco, arco del santuario, columnas, estalagmitas, tótems y calcas de símbolos;
  - mina completa: raíles, vagonetas, carro, entibado, barriles, cajas, sacos, herramientas, dinamita, faroles;
  - cristales azules y rojos, hexágonos;
  - setas, raíces, plantas brillantes, helecho y matas de pared;
  - velas.
- **Kit propio (`arte/piezas`):** estalagmitas_a/b, roca_musgosa, rocas_salpicadura, helechos_cueva, musgo_colgante, raices_musgo,
  setas_azules/rojas/marrones, roca_cristal, esquirla_cristal, alga_cueva, tronco_musgoso, roca_est_*, piedra_est_*, piedras y rocas_pequenas.
- **Pure Nature (`pn_`):**
  - rocas musgosas (mossyrock_1–5), setas gigantes (bigmushroom_2_1/2/3), hongos de repisa (tinderfungus), pilas de setas, helechos grandes;
  - hiedra (ivyheart), raíz pequeña, musgo de suelo, escombro (savanna_rubblesparse, que el índice ya pone en cueva), guijarros y canto rodado;
  - en la boca, hojarasca.
- **Stylescape HD (`shd_`):** rocas de bosque y su manto de piedrecitas, rock_04, cráneos de animal, helecho, mata musgosa; en la boca, tronco
  caído, tocón y ramas.
- **Fantasy Environment (`fe_`):** brasero de piedra `fe_bigtorch_01b` (es la luz de la galería y del este), tablas y barril.
  **Licencia sin confirmar**: el proyecto se llama «East Gate of Stratholme», un lugar de Warcraft. Solo para esta prueba.

### Vistos en la cueva y dudosos (para tu ojo)

- `pn_fantasyforest_bigmushroom_2_*` (setas gigantes del oeste): salen **blanquecinas**. Destacan como cosa de otro juego. O se tiñen o se
  quitan.
- `pn_fantasyforest_mossyrock_5` (galería): una mancha **verde chillón** en medio del pardo. Iría mejor en la boca.
- Lost Cave: los faroles de pie alumbran poco con las luces 2 y 3. Se sube con `puntuales` de la luz o en `TablaLostCave.LUCES`.

### Fuera (y por qué)

- **Provencal:** color plano sin textura, que no casa con el acabado pintado de Lost Cave.
- **SH assets:** casa rústica y licencia sin identificar.
- **Sillar de Stylescape Ruins:** es piedra de ruina, no roca natural.
- **Rocas LeLu:** son lascas de los hechizos de tierra.
- **RockForm:** sin material.
- **Pure Nature fuera de tema:** lo asiático (bambú, arroz…), playa, selva (plátanos…) y las rocas de sabana con escala rota. También los
  riscos y árboles de 15–20 u.
- **Stylescape HD fuera de tema:** globos, cañón rojo, nieve, desierto y piezas de demo.
- **Fantasy Environment fuera de tema:** muralla, montaña, árbol rojo.
- **Lost Cave:**
  - el agua (ya se descartó);
  - árboles verdes y arbusto, salvo en la boca;
  - las piezas gigantes (largewall_b, portalblocks, flatplatform);
  - libros, botellas, sillas y mesas: demasiado menudas para esta cámara.
- **Variantes de magma y de hielo:** son de otros biomas y la demo es fuego, agua y tierra.

## Limitaciones vistas (no arregladas)

- **Techo de sombra:**
  - Las rocas más altas de la pared asoman por encima del techo y les da el sol: en las luces 4 y 7 algunas coronas salen claras.
  - El borde del boquete va en losetas de 1/6 de casilla. El `sombra_blur` 4 lo disimula, pero no lo quita.
- **Atrezo y techo fuera de las ruinas:** `prueba_test2.gd` solo lee `; atrezo` y `; techo` en las ruinas (`_extras_ss`). Para usarlos en las
  cuevas de verdad basta con una línea: llamar también a `_extras_ss()` con estilo cueva.
- Probado solo en fotos automáticas: no se ha jugado con ventana.
