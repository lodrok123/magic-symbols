# Kit del pueblo de Terra Fina (12/12/2026)

Lámina: `lamina_2026-12-12.webp`. Maqueta: `laboratorios/terra_fina_pueblo/MaquetaPuebloTerraFina.tscn`.
Postura del titán aprobada por Pablo el 12/12: sentado al norte, abrazando el pueblo.
Pablo, 12/12: aprovechar el material que ya existe (por ejemplo, el de ruinas) y construir **por módulos**.

## 1. Lo que se hace con material que ya existe

Visto en las capturas del piloto de ruinas V2 (`docs/capturas/piloto_ruinas_v2_2026-12-06/`) y de la torre de Sumicio
(`docs/capturas/revision_torre_2026-12-11/`). El pack de ruinas (`ss_*`, 199 piezas) ya es modular y su piedra gris con musgo y hiedra
es la de la lámina. Los tamaños y encajes no están comprobados todavía sobre la maqueta.

| Parte del pueblo | Módulos que ya hay | Cómo |
|---|---|---|
| Muros de terraza | `ss_wall_thick_*`, `ss_wall_half_*`, `ss_wall_ledge_*`, `ss_edge_stones_*` | muro grueso o medio muro con cornisa arriba |
| Fachada de casa-cueva | `ss_wall_arch_01`, `ss_wall_door_01`, `ss_arch_01`, `ss_doorframe_01`, `ss_wooddoor_single`, `ss_wall_windows_*` | muro con arco + puerta de madera (ya es de medio punto) |
| Balcón de madera | `ss_wood_floor_2x1`, `ss_railing_*`, `ss_rafter_*` | tarima + baranda + vigas |
| Escaleras | `ss_stairs_half`, `ss_stairs_railing_*`, `lost_stair_a…e` | tramo de piedra con pretil |
| Suelo de plazas y camino | `ss_floor_*` (losas) | como en el patio del piloto de ruinas |
| Castillo: lienzos y portón | `ss_wall_thick_*`, `ss_wall_loopholes_*`, `ss_wall_door_thick_01`, `ss_wooddoor_double`, `ss_pillar_*` | muralla con saeteras y puerta doble |
| Claustro de la escuela | `ss_wall_arch_01`, `ss_pillar_*`, `ss_railing_*` | arcos sobre pilares y baranda |
| Hiedra y musgo | `ss_hangingivy_*` (la 04 es plana), `sh_enredadera`, `sh_planta_*` | sobre muros y arcos |
| Farol, estandarte, tinajas, macetas | `sh_farol_pared`, `lost_lantern`, `estandarte_trisquel`, `sh_tinaja_*`, `sh_cantaro_*` | atrezo |
| Entrelazado del titán | calcas `calca_triquetra_muro`, `calca_trisquel_muro`, `calca_espiral_muro` | sobre roca de los packs |
| Roca del titán a ras de suelo | rocas de Lost Cave, Pure Nature y RockForm | antebrazos y dedos como roca apilada |
| Escuela: mobiliario | `sumicio_pupitre_limpio`, `sumicio_silla`, `sumicio_mesas`, `sumicio_estanteria_despacho`, `sumicio_armario_mapas`, `sumicio_libro`, `sumicio_pergamino`, alfombra y bancos de la torre | el interior de la torre de Sumicio ya funciona así |
| Casa de los mouros: mobiliario | `sumicio_arcon_aprendiz`, `sh_arcon`, `sumicio_estanteria_despacho`, `sumicio_mesas`, `sumicio_silla`, `sh_cantaro_*`, alfombra | todo menos cama, lareira y rueca |
| Árbol con savia de la escuela | árbol viejo + `savia_venas.gdshader` | identidad de la cueva |
| Agua: río, cascada, poza | agua aprobada del juego (`RecursosElementales.liquido`) | sin piezas nuevas |

## 2. Lo que falta (módulos nuevos, tres por hoja de Meshy)

Estilo común: «stylized hand-painted low-poly game asset, warm grey granite ashlar, moss and ivy, soft rounded edges, Galician castro
village, three separate modular pieces on a plain background».

1. **Teja roja** (no hay nada de teja en el proyecto). (a) tejadillo de teja sobre puntales, para puertas y balcones; (b) tramo de tejado a
   dos aguas que se repite; (c) cubierta de torre a cuatro aguas.
2. **Puente y remates.** (a) ojo de puente de piedra con pretil, módulo que se repite tres veces; (b) almena (remate de muralla que se
   repite sobre los muros del pack); (c) bancal de huerto con tutores de palo.
3. **Casa de los mouros.** (a) cama de madera con manta roja de rombos; (b) lareira de piedra con pote colgado; (c) rueca con cestas de lana.
4. **Titán y escuela.** (a) dedo de piedra tumbado con entrelazado tallado; (b) losa grande de entrelazado (trozo de la máscara);
   (c) atril de madera con libro abierto.

Antes eran siete hojas; con el pack de ruinas quedan cuatro. Las hojas 1 y 2 son las que hacen falta para el exterior.
El titán de lejos (cabeza, hombros, brazos) solo haría falta para un plano de presentación (pregunta en el tablero).

## 3. Conjuntos montados con los módulos

Como la cabaña (`arte/piezas/cabana_guardabosques.tscn` = instancias de módulos), cada conjunto es una escena hecha de módulos:

- `casa_cueva_a` (arco + puerta + farol), `casa_cueva_b` (con ventana), `casa_cueva_balcon` (con balcón y tejadillo).
- `terraza_tramo`, `terraza_esquina`, `escalera_terraza`.
- `puente_tres_ojos`, `castillo_lienzo`, `castillo_torre`, `castillo_porton`.
- `claustro_tramo` (escuela), `titan_dedo`, `titan_antebrazo_tramo`.

Todo a escala uniforme y con giros; nada se deforma. Donde un módulo no cuadre con la casilla (2,3 u), se solapa o se hunde.

## 4. Consecuencia del tope de +2

El tope de altura +2 de Terra Fina ya está decidido (DIARIO, octubre, y concepto de alturas del 8/12). En la maqueta una terraza mide
1,5 u y una fachada 2,6 u. Por eso las casas-cueva van en dos sitios: en la cara interior de los antebrazos (ahí no hay tope) y en caras
de terraza que salten dos niveles de golpe (de 0 a +2). Las caras de un solo nivel llevan muro bajo, huerto o escalera.
