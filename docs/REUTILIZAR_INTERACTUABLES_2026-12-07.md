# Interactuables: qué podemos reutilizar para que algo se recoja o se use

7/12/2026 · Revisión pedida por Pablo: «Revisa los interactuables. Mira qué podemos reutilizar de lo que ya exista para que o sea recolectable o sea interaccionable».

Fuentes: hoja `Interactuables` de `docs/BD_INTERACTUABLES.xlsx` (del 21/11, en parte desfasada), `nucleo/datos/fuentes.tsv`, `objetos.tsv`, `recetas.tsv`, `reactivos_mapa.tsv`, el código de `objetos/` y `arte/piezas/`, y un repaso de los packs de arte. **No se ha cambiado nada del juego.** Es una propuesta: decides tú.

Regla que manda: la demo solo tiene **fuego, agua y tierra** (18/11). Todo lo que se propone aquí se consigue con esos tres, con E o con el pulso.

---

## 1. Lo más urgente: en la demo hay ingredientes que no se pueden conseguir

Hoy 19 ingredientes solo salen con **viento, hielo o rayo**, o con el **golpe F** (que nadie usa: 0 golpes en 5 h de partidas, auditoría de gamefeel del 6/12):

| Cómo se consigue hoy | Ingredientes |
|---|---|
| viento | esporas, esporas luminosas, pétalos, panal (colmena), pluma (nido) |
| hielo | seta helada, seta cristalizada, flor de escarcha, seda (telaraña), obsidiana (lava) |
| rayo | seta electrificada, flor chispa, alga cargada, raíz magnética, cristal cargado |
| golpe F | resina, corteza (sacudir el árbol) |
| charca helada (hielo) | alga de cueva y, de rebote, alga seca |

Consecuencia en las recetas (que piden propiedades, no ingredientes):

- **«Eléctrico» no sale de nada en la demo.** Bloquea la mejora **Frasco hondo I y II** (más tinta), el pigmento ámbar, el fruto chispa y la semilla imantada.
- **«Frío»** solo sale del pelaje de loberno (botín, 60 %). Frescor, elixir templado, bola helada, bordado de escarcha y pigmento de escarcha dependen de matar lobernos.
- **«Viento»** solo sale de la lavanda (E) y de garra de canouro y pluma de chamán. Pigmento de musgo, bomba de humo (ancla: esporas) y saquito de vendaval (ancla: pluma) no se pueden hacer.
- **Anclas inalcanzables:** cebo de miel (panal), bomba de humo (esporas), saquito de vendaval (pluma), semilla imantada (raíz magnética).
- **Resina y corteza** (calor y protección) dependen del golpe F: bálsamo protector, savia aislante, bomba de resina, pigmento carmesí y Piel de corteza I y II se resienten.

### Propuesta: cambiar la vía, no el objeto (reutiliza todo lo que ya hay)

Las piezas, los objetos y las tablas ya existen. Solo cambia **qué lo dispara**, con fuego, agua o tierra:

| Fuente | Hoy | Propuesta para la demo | Qué se toca |
|---|---|---|---|
| Colmena (panal) | viento la descuelga | **tierra** (la losa o el temblor la sacude) la descuelga; el fuego sigue dando veneno y nada | `colmena_3d.gd`: aceptar tierra además de viento |
| Nido (pluma) | viento | **tierra** o **agua** lo sacude | `nido_3d.gd` |
| Árbol (resina, corteza) | golpe F | **tierra** (o el empujón) lo sacude; el F sigue valiendo | `objetos_3d.gd`, papel `sacudible` |
| Seta / flor → esporas, pétalos | viento | **tierra** sobre la seta = esporas (la aplasta); sobre la flor = pétalos | una fila en la tabla de reacciones de la planta |
| Telaraña (seda) | hielo + E | **agua** + E: mojada no arde y se recoge | `objetos_3d.gd`, papel `helable` → aceptar agua |
| Charca (alga) | helada | alga **siempre visible en la orilla** o con el agua baja (la cuenca vaciada) | `coge_si` del mapa, sin código |
| Lava → obsidiana | hielo | **tierra** sobre lava enfriada = obsidiana (el agua sigue dando basalto) | `lava_3d.gd`, `via_de_roca` |
| Propiedad «eléctrico» | solo rayo | **cristal resonante + pulso** da cristal cargado; o la **seta resonante** pasa a eléctrico | fila de `fuentes.tsv` y etiqueta en `objetos.tsv` |
| Propiedad «frío» | hielo y loberno | **agua sobre musgo o helecho de cueva** (cueva fría) da su versión «escarchada»; o el alga cuenta como frío | etiquetas de `objetos.tsv` |

Alternativa más barata (sin tocar código): **quitar de la demo las recetas que no se pueden hacer** y dejar sus ingredientes para cuando vuelvan los otros elementos. Lo malo: Frasco hondo es una mejora que importa.

---

## 2. Piezas que ya existen y no se usan como recolectable

Hay modelos en `arte/piezas/` que hoy solo son decorado (o se usan 1-2 veces) y encajan en `Recolectable3D` tal cual (basta una fila en `objetos.tsv`, otra en `fuentes.tsv` y la pieza en `Objetos.PIEZAS_PLANTA`; así se hizo el nenúfar el 3/12):

| Pieza | Propuesta | Por qué |
|---|---|---|
| `tronco_resina` / `tronco_sin_resina` | **fuente de resina con E** (el tronco con resina pasa a «sin resina» y rebrota) | quita la resina del golpe F; las dos piezas ya están hechas en pareja y hoy solo sale la «sin resina», de decorado en la cabaña |
| `hongo_estante`, `lirio_pantano`, `seta_luminosa` (decorado del pantano) | plantas del pantano: el hongo de repisa (en troncos, protección o tóxico), el lirio (agua, vital) y la seta luminosa (resonante: da una vía a «eléctrico»/«resonante» sin rayo) | el pantano solo tiene nenúfar y espadaña propios |
| `farolillo_pantano` | brasero con `modelo=` (como la antorcha del pack): se enciende con fuego | |
| `caldero_bruja` | **hoguera** sin fuego: E abre la síntesis de campo (recetas `donde=hoguera`) | |
| ~~`setas_pantano`~~ | no: ya es el aspecto del **respiradero** (`respiradero_3d.gd`); si se recoge, confunde | |
| `setas_amarillas`, `seta_amarilla_alta` | modelo de las **esporas** (tu icono de esporas ya es de sombrero amarillo, 1/12) | enlace icono↔3D que faltaba |
| `seta_quemada` | modelo de la **seta asada** | hoy la asada tiñe la roja |
| `flores_amarillas`, `flor_heliconia`, `arbusto_flores` | variantes de flor silvestre por bioma | |
| `nenufar_flor` | segunda variante del nenúfar | |
| `roca_cristal`, `cristal_elemental` | fuente de **esquirla** con tierra (como la veta) en el bosque, no solo en la cueva | |
| `tocon_hueco` | **escondite**: E da una tirada pequeña (oro, setas) una vez por nivel | reutiliza `Rompible3D` sin romper, o `Cofre3D` sin tapa |

Variantes de setas recoloreadas (`setas_caramelo`, `setas_grises`, `setas_crema`): siguen sin enlazar porque así lo dijiste el 1/12. No las propongo.

---

## 3. Atrezo que podría pasar a interaccionable

El atrezo de los packs (`; atrezo`, la cabaña, el vestido de ruinas) es solo decorado. Ya hay mecánica para casi todo:

| Atrezo de hoy | Mecánica que ya existe | Cómo |
|---|---|---|
| Barriles, barril abierto, cajas, jarras y ánforas de Provencal, Lost Cave y Fantasy Environment | `Rompible3D` (jarrón/caja: se rompe y suelta la tabla de la zona) | añadir sus piezas a `Rompible3D.MODELOS` como `modelo=` nuevo; en las ruinas y la cabaña, poner **1 de cada 3-4** como rompible (no todos: la sala se vaciaría) |
| Barriles de madera | contrato de combustión del `LabCombustionObjetos` (arde, se apaga con agua) | papel `inflamable` sin explotar (el barril de pólvora sigue siendo otra cosa) |
| Sacos y cestas (Lost Cave `Bag_`) | `Rompible3D` con botín de ingredientes (setas, bayas) en vez de oro | |
| Antorchas de pared del pack | ya son braseros (`brasero_pack.gd`, 3/12) | hecho |
| Faroles de pared (`sh_farol_pared`) | `brasero modelo=` como la antorcha | tarjeta «los faroles no dan luz» en playtest: se juntaría |
| Velas y candelabros (Lost Cave, `SM_Shrine_Candle`) | brasero pequeño: se encienden con fuego, se apagan con agua; sirven de **pista** o de relé | |
| Vagonetas (`lost_trolley_*`) | `vagoneta_3d.gd` ya existe (puzle de la cueva) | las del atrezo de la mina, fuera de la vía, quitarlas (MS en «Hecho» del 7/12) |
| Leñera / troncos apilados | `Reactivo3D` inflamable que suelta **carbón** (tabla `seto_quemado`) | |
| Tinaja de ruina | ya es `tinaja_fragil_3d` / jarrón cargado (PtCombate4) | usar las del vestido como jarrones cargados de agua en salas de combate |

---

### 3b. Piezas de los packs que ya están en disco y encajan

Lo más claro (el resto está en el repaso completo de abajo):

| Pieza(s) | Para qué | Hoy |
|---|---|---|
| `lost_singlecrystal_*`, `lost_smallcrystals` | modelo de cristal de tierra, polvo de cristal y mineral de veta (hoy son **esferas**) | decorado en la cueva |
| `lost_root_*`, `pn_fantasyforest_smallroot*` | modelo de la **raíz** y sus variantes (la columna `modelo` pide `raiz`, que no existe) | decorado |
| `lost_brokenbox_*` | restos de la caja rota (`Rompible3D` no tiene) | decorado |
| `lost_bag_*`, `sh_cantaro_01-21`, `prov_jar_*`, `sh_caja_*`, `lost_box_*` | más modelos de jarrón y caja rompibles | decorado o sin uso |
| `sh_tinaja_a-f` | la tinaja frágil (hoy cilindro azul «provisional») | atrezo |
| `lost_bottle_*` | tarro de baba, frasco vacío (hoy esferas) | sin uso |
| `lost_book_*`, `sumicio_pergamino` | hoja de grimorio, fragmento de tintero | decorado |
| `lost_candle_*`, `prov_shrine_candle`, `lost_lantern`, `fe_streetlight_01a` | braseros pequeños con `modelo=` | decorado |
| `lost_rope_*` | cuerda (hoy cilindros) | decorado |
| `lost_totemstone_b`, `lost_totemrock_*`, `idolo_a/b` | tótem | decorado |
| `pn_asianvalley_bamboo_raft` | **balsa** (hoy cuatro tablones de caja) | sin uso |
| `shd_fallenlog_*`, `shd_stump_*`, `shd_bush_*`, `sh_troncos` | tronco y seto inflamables, tronco-puente | sin uso o decorado |
| `shd_flower_white_01-03`, `shd_flower_red_*` | flor de rocío, chispa y escarcha (hoy tiñen la blanca) | sin uso |
| `pn_islands_pearl`, `pn_islands_shell*` | perla (objeto de misión sin modelo), conchas de orilla | sin uso |
| `pn_fantasyforest_tinderfungus_*` | hongo yesca: fuente de carbón o resina sin golpe F | decorado |
| `meshy/blender_interacciones/ceniza_restos.glb` | carbón | sin uso |
| `fe_coin01-03` | oro | aparcado por licencia (MS-277) |

**Ojo con las licencias:** Fantasy Environment, el pack SH y Provencal tienen la licencia sin documentar (tarjeta de créditos en «Decide Pablo»). Lo de `lost_*` (Cosmos), `shd_*`, `pn_*` y Meshy se puede usar ya.

### Qué hace falta en el código

Hoy solo cuatro sitios leen piezas de pack con mecánica: `MODELO_PACK` del recolectable (solo `shd_`), `brasero_pack.gd` (solo `fe_`), la vagoneta y el contador. Lo barato:

1. Que el recolectable y el botín del suelo (`botin_objeto_3d.gd:88`) resuelvan los prefijos `lost_`, `shd_`, `pn_`… como ya hace el atrezo (`prueba_test2.gd:5301`). O crear en `arte/piezas` un `.tscn` envoltorio con el nombre que ya pide `objetos.tsv` (`moneda`, `raiz`, `cristal_tierra`, `carbon`…): sin tocar código.
2. Abrir `modelo=` del jarrón y la caja (`puzle.gd:632`, `rompible_3d.gd:159`) a las piezas de pack.
3. Copiar `BraseroPack.vestir` para el seto, el tronco, el tótem, la balsa y el flotador.

---

## 4. Lo que está a medias en la hoja maestra

- **Colmena y nido ya tienen modelo** (`arte/piezas/colmena.tscn` y `nido.tscn`); la hoja todavía dice «primitivas hasta que haya pieza».
- **28 scripts sin fila** en la hoja (detectados el 21/11: balsa, cofre mágico, lanzable, mámoa, respiradero, trampas…) y otros posteriores (`atril_prestamo_3d`, `tinaja_fragil_3d`, `jarron_cargado`, `trampa_mecanica_ruinas`, `puente_raices_3d`, `vagoneta_3d`, `brasero_pack`).
- **Hierba segada → tabla**: ya está hecho (`Botin.al_segar`); la hoja dice «falta».
- **Oro sin modelo**: las monedas `fe_coin02/03` esperan a la licencia de Fantasy Environment (MS-277, aparcada).
- **84 de 113 objetos** no tienen pieza 3D propia; los que se tiran al suelo salen como esfera con aro. Los que más se ven en la demo: oro, carbón, resina, corteza, colmillo, baba de limo.

---

## 5. Orden que recomiendo

1. **Vías de la demo (punto 1)**: colmena, nido y árbol con tierra; telaraña con agua; una fuente de «eléctrico». Es poco código y desbloquea 14 recetas.
2. **Tronco con resina con E** (punto 2): la pieza ya está hecha para eso.
3. **1 de cada 3-4 barriles/cajas/ánforas del atrezo, rompibles** en ruinas y cabaña (punto 3).
4. Envoltorios `.tscn` para los objetos que hoy salen como esfera (raíz, cristales, carbón, frascos), sobre todo lo que cae al suelo en la demo.
5. Enlazar modelos que faltan (esporas, seta asada) y poner al día la hoja maestra.

Nada de esto está hecho ni probado: es lectura de datos y código.
