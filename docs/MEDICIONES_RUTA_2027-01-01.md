# Mediciones de la ruta hasta Monte Sumicio

> Generado el 01/01/2027 03:32 con `python herramientas\mediciones_ruta.py` (commit 712ff46ba). **No editar a mano: se reescribe entero.** Vuelve a pasarlo cuando cambien los mapas.

| Nivel | Enemigos | Salas pz_ | Cofres | Hechizos medidos | Forma que domina |
|---|---|---|---|---|---|
| Cueva_Terrafina | 9 | 8 | 7 | 4 | haz (4 de 4) |
| Bosque01Prototipo01 | 9 | 14 | 12 | 12 | haz (9 de 12) |
| BosqueProto02 | 12 | 15 | 18 | sin medir | — |
| PuestoLeonardo | 0 | 5 | 5 | 14 | haz (9 de 14) |
| CuevaCanouro | 0 | 0 | 0 | 51 | flecha (39 de 51) |
| MonteSumicio | 0 | 0 | 0 | 2 | haz (2 de 2) |

## Qué está medido, con qué y cuándo

| Dato | Con qué | Al día | Ojo |
|---|---|---|---|
| Enemigos, cofres y salas | Los mapas .txt, al generar este documento | 01/01/2027 | El nivel horneado (.tscn) puede ir por detrás del .txt |
| Soluciones de cada sala | herramientas/soluciones_zonas.json y el catálogo | 01/01/2027 | «diseño, sin medir» y «plantilla del catálogo» no están probadas en el motor; las «medida» dicen con qué prueba, que no se ha vuelto a pasar al generar |
| Uso de hechizos | Registros de partida de personas desde el 2026-12-20, hasta 5 por nivel | al generar | Muestras pequeñas; las partidas son de commits distintos y de antes de los cambios posteriores |
| Hechizo × enemigo | Eventos `golpe_*` | desde el 01/01/2027 | Todo registro anterior sale «sin dato» |
| Daño y tinta | herramientas/medir_dano_vivos.gd y prueba_dano_tinta | ver docs/DANO_Y_TINTA.md | Aquí no se repite |

## Cueva_Terrafina

Leído de: mapa en el commit a3ed7d7ca del 01/01 02:57.

**Enemigos en el mapa: 9** (gatopedro 4, limo 4, elemental_jefe 1).

| Zona | Enemigos |
|---|---|
| (fuera de zona) | gatopedro ×3, limo ×2 |
| claro_13 | gatopedro ×1, limo ×2 |
| claro_15 | elemental_jefe ×1 |

**Salas de puzle (zonas pz_): 8.** Una «x» = esa forma aparece en alguna solución declarada.

| Zona | flecha | haz | muro | toque | suelo | rebote | buscar | empujar | Combinaciones | Soluciones | De dónde sale |
|---|---|---|---|---|---|---|---|---|---|---|---|
| pz_barril_muro | x |  |  |  |  |  |  |  |  | flecha de fuego | diseño, sin medir |
| pz_braseros_premio | x |  |  |  |  |  |  |  |  | flecha de fuego | diseño, sin medir |
| pz_braseros_puerta | x |  |  |  |  |  |  |  |  | flecha de fuego | diseño, sin medir |
| pz_cristal_receptor |  |  |  |  |  |  |  |  |  | — | **no se sabe** · La zona sigue en el mapa, pero ya no tiene puzle. |
| pz_pista_dos_piedras |  |  |  |  |  |  |  | x |  | empujar | plantilla del catálogo |
| pz_rele_braseros |  | x |  |  |  |  |  |  |  | haz de fuego | medida: prueba_glifos_cueva |
| pz_vagoneta_boton |  |  |  |  |  |  |  |  |  | — | **no se sabe** · Accionar la palanca (E): la vagoneta rueda y revienta el muro. |
| pz_vagoneta_pista |  |  |  |  |  |  |  | x |  | empujar | diseño, sin medir |

Salas que admiten cada cosa: flecha 3 · haz 1 · muro 0 · toque 0 · suelo 0 · rebote 0 · buscar 0 · empujar 2 · sin solución declarada 2.

**Cofres en el mapa: 7** (epico 3, común 2, raro 1, legendario 1).

| Cofre | Zona | Clase | Da |
|---|---|---|---|
| jefe1_cofre | claro_15 | epico | fragmento_savia:1 |
| cofre_m1 | (fuera de zona) | legendario | glifo muro |
| tesoro | claro_13 | común | oro:60+esquirla_cristal:2+pocion:1 |
| cats10_cofre | pz_pista_dos_piedras | raro | esporas_luminosas:1 |
| cats8_cofre | pz_barril_muro | epico | frasco_vacio:1 |
| cats6_premio | pz_braseros_premio | epico | fragmento_savia:1 |
| cats3_cofre | pz_vagoneta_boton | común | oro:20+seta:2+musgo_cueva:1 |

**Uso real: 4 hechizos en 1 partidas.**

- Partidas: 2026-12-29T20-01-10 (sin commit, 4 hechizos)
- Hechizos: haz de fuego ×4
- Por forma base: haz ×4
- Por apoyo: ninguno

## Bosque01Prototipo01

Leído de: mapa en el commit 00b36a227 del 31/12 22:54 **más cambios sin confirmar**.

**Enemigos en el mapa: 9** (limo 3, guerrero 2, arquero 2, asesino 1, verraco 1).

| Zona | Enemigos |
|---|---|
| (fuera de zona) | arquero ×2, asesino ×1, guerrero ×2, limo ×3 |
| fr_cementerio | verraco ×1 |

**Salas de puzle (zonas pz_): 14.** Una «x» = esa forma aparece en alguna solución declarada.

| Zona | flecha | haz | muro | toque | suelo | rebote | buscar | empujar | Combinaciones | Soluciones | De dónde sale |
|---|---|---|---|---|---|---|---|---|---|---|---|
| pz_b1_antorcha_oculta | x |  |  |  |  | x |  |  | flecha+rebote | flecha+rebote de fuego | plantilla del catálogo |
| pz_b1_antorchas_tronco | x | x |  |  |  |  |  |  | flecha+pulso | haz de fuego / flecha+pulso de fuego / flecha+pulso de fuego + haz de fuego | plantilla del catálogo |
| pz_b1_cortina_zarzas |  | x | x |  |  |  |  |  |  | muro de fuego / haz de fuego | plantilla del catálogo |
| pz_b1_doble_rebote | x |  |  |  |  | x |  |  | flecha+rebote | flecha+rebote de fuego | plantilla del catálogo |
| pz_b1_haz_esquina | x | x |  |  |  | x |  |  | flecha+pulso, haz+pulso, haz+rebote | haz+rebote de fuego / haz+pulso de fuego / flecha+pulso de fuego | plantilla del catálogo |
| pz_b1_piedra_muro |  |  |  |  |  |  |  |  |  | — | **no se sabe** · No es un puzle: un cofre en un corro de piedras. |
| pz_b1_tres_braseros |  | x | x |  |  |  |  |  |  | muro de fuego / haz de fuego | plantilla del catálogo |
| pz_b1_vereda_zarzas |  | x |  |  |  |  |  |  |  | haz de fuego | plantilla del catálogo |
| pz_braseros_premio | x |  |  |  |  |  |  |  |  | flecha de fuego | diseño, sin medir |
| pz_contrafuego | x |  |  |  |  |  |  |  |  | flecha de fuego | diseño, sin medir |
| pz_cu_vallecito | x |  |  | x |  |  |  | x |  | empujar + toque de fuego / empujar + flecha de fuego | medida: prueba_cuestas_ruta vallecito |
| pz_ds_puente_torcido | x |  |  |  |  |  |  |  |  | flecha de fuego | diseño, sin medir |
| pz_fr_campana |  |  |  |  |  |  |  |  |  | — | **no se sabe** · Vetas y receptor de fuego que suena la campana; sin prueba de la forma. |
| pz_lugar_laxe_laberinto |  |  |  |  |  |  |  |  |  | — | **no se sabe** · Capilla con un brasero y contador; la plantilla no declara con qué forma. |

Salas que admiten cada cosa: flecha 8 · haz 5 · muro 2 · toque 1 · suelo 0 · rebote 3 · buscar 0 · empujar 1 · sin solución declarada 3.

**Cofres en el mapa: 12** (común 5, raro 3, legendario 2, epico 2).

| Cofre | Zona | Clase | Da |
|---|---|---|---|
| cats12_cofre | pz_b1_doble_rebote | epico | fragmento_savia:1 |
| cats22_cofre | pz_b1_haz_esquina | epico | fragmento_tintero:1 |
| cats9_cofre | pz_contrafuego | raro | esporas:2 |
| cats10_cofre | lugar_laxe_laberinto | legendario | glifo rebote |
| cats10_premio | lugar_laxe_laberinto | raro | resina:2 |
| cats8_cofre | pz_b1_tres_braseros | común | oro:60+pocion:1 |
| cats21_cofre | pz_cu_vallecito | común | oro:20+seta:2+baya:1 |
| torcido_cofre | pz_ds_puente_torcido | común | oro:25+corteza:2 |
| cats5_cofre | pz_b1_piedra_muro | común | oro:20+raiz:2+pocion:1 |
| cats3_cofre | pz_b1_antorchas_tronco | raro | pigmento_carmesi:1 |
| fr_pulso | pz_fr_campana | legendario | glifo pulso |
| cats11_cofre | pz_fr_campana | común | oro:20+flor_ardiente:1+resina:1 |

**Uso real: 12 hechizos en 3 partidas.**

- Partidas: 2026-12-31T19-46-42 (06b924867, 4 hechizos) · 2026-12-31T20-24-25 (dd894d2e3, 6 hechizos) · 2026-12-31T22-10-45 (b9d95c30b, 2 hechizos)
- Hechizos: haz de fuego ×9 · flecha+rebote de fuego ×2 · toque+pulso de fuego ×1
- Por forma base: haz ×9 · flecha ×2 · toque ×1
- Por apoyo: rebote ×2 · pulso ×1
- Haz sostenido: 2 veces · 0.5 s en total · 1.8 casillas de media al soltar · sin dato de giro · acaba por suelta 2
- Enemigos caídos: Lesma de agua ×2, Lesma de tierra ×2

Hechizo × enemigo (golpes que llegan; «sin dato» = registro anterior al 01/01/2027, que no lo apuntaba):

| Enemigo | Hechizo | Golpes | Daño |
|---|---|---|---|
| sin dato | fuego (forma sin dato) | 4 | 106 |

## BosqueProto02

Leído de: mapa en el commit 3871b7df0 del 31/12 22:42 **más cambios sin confirmar**.

**Enemigos en el mapa: 12** (guerrero 4, loberno 3, arquero 2, jabali_madera 2, goblin 1).

| Zona | Enemigos |
|---|---|
| campamento_1 | arquero ×1, guerrero ×1 |
| claro_14 | arquero ×1, jabali_madera ×1 |
| fr_caza | jabali_madera ×1 |
| fr_valla | goblin ×1 |
| lugar_foxo_lobo | loberno ×3 |
| pz_cornisa | guerrero ×3 |

**Salas de puzle (zonas pz_): 15.** Una «x» = esa forma aparece en alguna solución declarada.

| Zona | flecha | haz | muro | toque | suelo | rebote | buscar | empujar | Combinaciones | Soluciones | De dónde sale |
|---|---|---|---|---|---|---|---|---|---|---|---|
| pz_b2_peso_lejos | x |  |  |  |  | x |  | x | flecha+rebote | empujar / flecha+rebote de fuego | plantilla del catálogo |
| pz_buscar_farol_movil | x |  |  |  |  |  | x |  | flecha+buscar | flecha+buscar de fuego | plantilla del catálogo |
| pz_cofre_balsa | x |  |  |  |  |  |  |  |  | flecha de agua / flecha de fuego / flecha de agua + flecha de fuego | plantilla del catálogo |
| pz_cornisa |  |  |  |  |  |  |  |  |  | — | **no se sabe** · Ya no hay compuerta ni puente: arroyo con vado; barril, roca y vigía. |
| pz_corredoira | x |  |  | x |  |  |  | x |  | empujar + toque de fuego / empujar + flecha de fuego | medida: prueba_ruta_solo_fuego b2, prueba_puzles_fisica 1.x |
| pz_cu_caida | x |  |  | x |  |  |  | x |  | empujar + toque de fuego / empujar + flecha de fuego | medida: prueba_cuestas_ruta caida |
| pz_cu_contrapeso | x |  |  |  |  |  |  | x |  | empujar / empujar + flecha de fuego | medida: prueba_cuestas_ruta contrapeso |
| pz_gotera_brasero | x |  | x |  |  |  |  |  |  | flecha de fuego / flecha de fuego + muro de tierra | plantilla del catálogo |
| pz_lugar_apostadero_biosbardo | x |  |  | x |  |  |  |  |  | flecha de fuego / toque de fuego | medida: prueba_ruta_lugares |
| pz_lugar_foxo_lobo |  |  |  |  |  |  |  |  |  | — | **no se sabe** · Combate (tres lobernos), no puzle de formas. |
| pz_lugar_muino_ribera |  |  |  |  |  |  |  |  |  | — | **no se sabe** · Sin hechizo: el cofre se alcanza por el vado. |
| pz_poza | x |  |  | x |  |  |  | x |  | empujar + flecha de fuego / empujar + toque de fuego | medida: prueba_puzles_fisica 3.x |
| pz_tocones |  |  |  |  |  |  |  | x |  | empujar | medida: prueba_puzles_fisica 2.x |
| pz_tres_braseros | x |  |  |  |  |  |  |  |  | flecha de fuego | medida: prueba_ruta_solo_fuego b2 |
| pz_vagoneta_curva |  |  |  |  |  |  |  | x |  | empujar | medida: prueba_haz_puzles_02 |

Salas que admiten cada cosa: flecha 10 · haz 0 · muro 1 · toque 4 · suelo 0 · rebote 1 · buscar 1 · empujar 7 · sin solución declarada 3.

**Cofres en el mapa: 18** (común 8, raro 5, epico 4, legendario 1).

| Cofre | Zona | Clase | Da |
|---|---|---|---|
| cat7_cofre | pz_cofre_balsa | raro | flor_chispa:1+flor_rocio:1 |
| cat10_cofre | pz_corredoira | común | oro:20+carbon:2 |
| cat11_cofre | pz_gotera_brasero | raro | pigmento_carmesi:1 |
| cat6_cofre | pz_b2_peso_lejos | común | oro:20+raiz:2 |
| cofre_m1 | pz_tres_braseros | común | oro:20+flor_luna:2 |
| b2_cofre_buscar | claro_0 | legendario | glifo buscar |
| cat21_cofre | pz_cu_contrapeso | común | oro:25+resina:2 |
| cat12_cofre | pz_vagoneta_curva | común | oro:30+mineral_veta:1 |
| jefe1_cofre | claro_14 | epico | fragmento_savia:1+oro:80 |
| cat8_cofre | (fuera de zona) | común | oro:40+colmillo_goblin:2+pocion:1 |
| cat4_cofre | lugar_foxo_lobo | epico | atuendo_lobo:1 |
| cat3_nota | lugar_apostadero_biosbardo | común | pluma:2 |
| camp1_cofre | campamento_1 | epico | nucleo_eco:1+oro:60 |
| cat20_cofre | pz_cu_caida | común | oro:25+esporas:2+pocion:1 |
| cat14_cofre | pz_buscar_farol_movil | epico | fragmento_tintero:1 |
| cat13_cofre | pz_tocones | raro | bomba_resina:1+bomba_humo:1 |
| cat2_cofre | lugar_muino_ribera | raro | panal:1+baya:1 |
| cat5_cofre | pz_poza | raro | alga_cueva:2+panal:1 |

**Uso real de hechizos: sin medir** (ninguna partida de una persona con hechizos en este nivel desde 2026-12-20).

## PuestoLeonardo

Leído de: mapa en el commit d82f2826a del 31/12 03:54.

**Enemigos en el mapa: 0.**

**Salas de puzle (zonas pz_): 5.** Una «x» = esa forma aparece en alguna solución declarada.

| Zona | flecha | haz | muro | toque | suelo | rebote | buscar | empujar | Combinaciones | Soluciones | De dónde sale |
|---|---|---|---|---|---|---|---|---|---|---|---|
| pz_cu_calzo |  | x | x | x |  |  |  | x |  | toque de fuego / haz de fuego / muro de fuego / empujar | medida: prueba_cuestas_bosques calzo |
| pz_cu_hondonada |  |  |  |  |  |  |  | x |  | empujar | medida: prueba_cuestas_ruta hondonada |
| pz_cu_no_sube |  |  |  |  |  |  |  | x |  | empujar | medida: prueba_cuestas_ruta no_sube |
| pz_secadero |  | x |  |  |  |  |  |  | haz+carga | haz+carga de fuego | medida: prueba_talleres_fraga |
| pz_tahona |  |  |  |  | x |  |  |  |  | suelo de fuego | medida: prueba_talleres_fraga |

Salas que admiten cada cosa: flecha 0 · haz 2 · muro 1 · toque 1 · suelo 1 · rebote 0 · buscar 0 · empujar 3 · sin solución declarada 0.

**Cofres en el mapa: 5** (legendario 2, común 1, raro 1, epico 1).

| Cofre | Zona | Clase | Da |
|---|---|---|---|
| b3_cofre_carga | (fuera de zona) | legendario | glifo carga |
| cat14_cofre | pz_cu_no_sube | raro | corteza:1+raiz:1 |
| cat15_cofre | pz_cu_hondonada | epico | fragmento_savia:1 |
| cat3_cofre | pz_cu_calzo | común | oro:15+seta_asada:2+baya:1 |
| b3_cofre_suelo | pz_tahona | legendario | glifo suelo |

**Uso real: 14 hechizos en 3 partidas.**

- Partidas: 2026-12-24T21-28-36 (sin commit, 9 hechizos) · 2026-12-24T23-55-55 (sin commit, 1 hechizos) · 2026-12-25T00-00-05 (sin commit, 4 hechizos)
- Hechizos: haz de fuego ×9 · flecha de fuego ×2 · suelo de fuego ×2 · flecha+suelo de fuego ×1
- Por forma base: haz ×9 · flecha ×3 · suelo ×2
- Por apoyo: suelo ×1

## CuevaCanouro

Leído de: mapa en el commit 6de1beb8e del 22/12 15:34.

El único enemigo es el Canouro, que no está en el mapa: lo pone el guion (escenas/canouro_ruta.gd). Las piezas son la entrada y el brasero.

**Enemigos en el mapa: 0.**

**Salas de puzle (zonas pz_): 0.**

**Cofres: 0.**

**Uso real: 51 hechizos en 2 partidas.**

- Partidas: 2026-12-25T00-00-05 (sin commit, 32 hechizos) · 2027-01-01T01-35-09 (24c5384e0, 19 hechizos)
- Hechizos: flecha de fuego ×32 · flecha+carga de fuego ×7 · muro de fuego ×5 · toque+carga de fuego ×4 · haz de fuego ×3
- Por forma base: flecha ×39 · muro ×5 · toque ×4 · haz ×3
- Por apoyo: carga ×11
- Haz sostenido: 1 veces · 0.2 s en total · 2.0 casillas de media al soltar · sin dato de giro · acaba por suelta 1
- Enemigos caídos: Canouro, Señor de la Niebla ×2

Hechizo × enemigo (golpes que llegan; «sin dato» = registro anterior al 01/01/2027, que no lo apuntaba):

| Enemigo | Hechizo | Golpes | Daño |
|---|---|---|---|
| sin dato | fuego (forma sin dato) | 17 | 231 |

## MonteSumicio

Leído de: mapa en el commit 75067fbdb del 14/11 00:42.

El nivel que se juega es escenas/Nivel_MonteSumicio.tscn, no el .txt (que es solo un plano de referencia). Sin enemigos de combate: el jabalí y el cerdo son animales de los corrales y los guardianes son personajes.

**Enemigos en el mapa: 0.**

**Salas de puzle (zonas pz_): 0.**

**Cofres: 0.**

**Uso real: 2 hechizos en 1 partidas.**

- Partidas: 2026-12-31T17-56-52 (5317602a6, 2 hechizos)
- Hechizos: haz de agua ×2
- Por forma base: haz ×2
- Por apoyo: ninguno
