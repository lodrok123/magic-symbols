# Vecinos y mouras: lo pendiente (2/1/2027)

Venía en `docs/PENDIENTES.md`, retirado el 27/12/2026. Al unir las ramas se conserva aquí solo lo que añadió la rama de los vecinos.

## Encargo aparte (1/1/2027, Pablo): vestir al mouro

Pablo, al pasar la lámina de las seis prendas de los oficios: «Anota para otro encargo para vestir al mouro». Sin empezar. Lo que se sabe:

- [ ] **Qué mouro y con qué.** El enemigo es `enemigos/mouro_espectro_3d.gd` (modelo `fantasma_elfo_rig`, un fantasma de elfo que se desliza);
  también está `arte/modelos/moura_viajera.glb`. Falta que Pablo diga cuál (o los dos) y qué ropa: ¿el armario de los vecinos, o prendas propias?
- [ ] **Se puede con lo que hay.** `fantasma_elfo_rig` lleva los 65 huesos de Mixamo, con el prefijo `mixamorig:` (dos puntos) en vez de
  `mixamorig_`. `herramientas/pasar_ropa_a_cuerpo.gd` pasa una prenda de `jugadora_intermedia` a cualquier cuerpo con esos huesos; hay que
  enseñarle esa equivalencia de nombres y darle al mouro zonas con nombre en el cuerpo (hoy es una sola superficie: la ropa no le apagaría nada).
- [ ] **Es un fantasma.** Su material es translúcido; la ropa puesta tendría que llevar el mismo tratamiento o se vería un traje sólido sobre un
  espectro. Es del dueño del dibujo del enemigo (`_morir`, el velo): decidir con él antes de tocar.
- [ ] Procedimiento y herramientas: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md` (encargos C y D).

## Vecinos por oficios (1/1/2027, noche; decisiones de Pablo al ver la lámina del cantero)

- [x] **Kits por oficio en vez de la ropa de la jugadora intermedia.** Pablo: «no es necesario integrar la ropa de mid, vamos a crear módulos por
  profesiones de los npcs». Hecho el primero, el **cantero**: las seis piezas en un lote de Meshy (30 créditos), cinco instaladas sobre
  `habitante_varon` y el oficio `cantero` en `vecinos.json`. Cómo: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`, encargo E.
- [ ] **Del cantero queda:** la versión de mujer (pasar el kit del varón a `jugadora_intermedia`: `pasar_ropa_a_cuerpo.gd` vale en los dos
  sentidos, sin probar); la piedra del lote (es un objeto, no ropa); el martillo va fundido al cinturón (no se puede llevar a la mano); optimizar
  polígonos (el kit son 67 000 triángulos, a ojo: túnica 24 000, cinturón 14 000); un poco de piel asoma por el puño de la manga, de lado.
- [ ] **Sin contestar:** ¿las piezas se mezclan entre oficios o cada oficio es un traje cerrado? Hoy el cantero solo usa las suyas, en ranuras
  nuevas (`piernas`, `pies`, `brazos`, `cinto`); los oficios de antes siguen con el conjunto base.
- [x] **Cabezas como pieza: el sistema.** Hecho con una cabeza de prueba, la 03 de la lámina de doce de Pablo (`arte/meshy/entrada/cabezas_varon/`):
  se cose al cuello sin costura, cambia de pelo y piel y el sorteo la reparte. `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`, encargo F.
- [x] **Las doce cabezas del varón.** Pablo las generó de una vez en la web de Meshy (topología inteligente, 25 000 caras) y están
  instaladas y en el sorteo (`cabeza_01` a `cabeza_12`). Mis tres lotes por la API (90 créditos; quedan 508) se fundieron en un objeto cada
  uno; la 03 densa y la del bigote que salieron de ellos se quitaron del juego.
- [x] **Cuerpo grueso para las caras gordas.** El varón engordado al cargar (`Silueta`, antes `FormaGruesa`), con todo su armario; lo piden las cabezas 02, 05,
  07 y 10. Falta que Pablo dé por buena la silueta (`docs/capturas/vecinos/grueso.png`; el varón derivado de la mujer lo rechazó) y, si la
  quiere más o menos gorda, tocar la silueta «grueso» de `nucleo/datos/siluetas.json`. El peto del mandil se despega.
- [x] **Cabezas de las vecinas**: las doce de la lámina de Pablo, por la API de Meshy con `meshy-t3` (20 créditos) e instaladas
  (`cabeza_m01` … `cabeza_m12`). Saldo real a 1/1/2027 por la noche, leído de Meshy: 428 créditos.
- [ ] **De las cabezas de mujer queda** (`arte/meshy/entrada/cabezas_mujer/LEEME.md`): que Pablo diga si el tamaño le vale (son más pequeñas
  que la de la jugadora); mechas de color carne al teñir de oscuro la 04, la 06 y la 08; adornos dorados que se tiñen con el pelo; el pelo
  largo cortado al hombro.
- [ ] **Vestuario de las mouras (trece oficios, 78 piezas): NO VALE.** Pablo (2/1/2027, tras el pulido): «la ropa sigue
  sin estar integrada; también hemos perdido detalle en los personajes». Las dos cosas son ciertas
  (`docs/capturas/vecinos/mouras_revision/pulido/detalle_perdido.jpg`): no seguir puliendo prenda a prenda. HECHO el piloto de la
  herrera entera (`docs/capturas/vecinos/vestidas/herrera.jpg`), pendiente de su visto bueno para seguir con las otras doce. Era:
  generar la figura VESTIDA entera desde sus tres vistas (piloto: herrera, `arte/meshy/entrada/mouras/entera/herrera/`, 30 créditos).
  Lo anterior: Nota de revisores independientes:
  5,2 de media (era 3,2), de 4 (artista, maestra) a 6,5 (minera), antes del último arreglo. Láminas:
  `docs/capturas/vecinos/mouras_revision/pulido/antes_y_ahora_{1,2,3}.jpg`; fallos en
  `arte/meshy/entrada/mouras/revision_agentes/segunda_ronda/RESUMEN.md`. DECIDE PABLO: si se vuelven a generar (créditos; saldo 278) las
  capas de custodia y viajera, la túnica de la maestra, la camisa de la constructora y los zapatos de la artista; y si dibuja lo que no
  tiene recorte (mangas de la cazadora, polainas, correas, joyas). Después: objetos de mano, alta en `vecinos.json`, verlo andando.
- [x] **Siluetas de mujer y paleta de piel** (1/1/2027, noche): voluptuosa, rellena, gruesa, robusta y delgada, sacadas del cuerpo de ella
  al cargar (`nucleo/datos/siluetas.json`); las caras gruesas (02, 07, 10) piden la gruesa. Diez tonos de piel, seis medidos en las láminas.
- [ ] **De las siluetas queda:** que Pablo las dé por buenas o diga cuánto más o menos (`docs/capturas/vecinos/siluetas.png`; se tocan
  los números del json); verlas andando y en una escena; la gruesa lleva el brazo pegado al costado; cada silueta tarda medio segundo la
  primera vez que se carga. Los VESTIDOS de la lámina que prepara Pablo se instalan una vez, sobre el cuerpo de serie.
- [ ] **De las cabezas queda:** que convivan con sombreros y capuchas (hoy quien lleva uno se queda con la cabeza del cuerpo); cabezas de mujer;
  las canas no cambian con el color de pelo; mechas de color carne en el pelo teñido de oscuro, sobre todo en la 04; la cara, con luz plana,
  depende de sombra pintada; verlas en un nivel y en movimiento (solo se han mirado quietas y andando en la lámina).
- [ ] **«Vestir al mouro»** (la nota de más arriba): puede que Pablo se refiriera al varón base del pueblo (los mouros son los elfos) y no al espectro
  enemigo. Preguntado, sin respuesta.
