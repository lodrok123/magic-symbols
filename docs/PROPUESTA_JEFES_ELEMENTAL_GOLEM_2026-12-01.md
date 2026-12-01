# Propuesta: jefes Elemental del bosque y Gólem (1/12/2026)

Pedido de Pablo: el **Elemental** es el jefe al salir de **Cueva_Terrafina**; el **Gólem**, el jefe antes del **pantano** (final de Ruinas_02).
Base: `enemigos/combate_3d.gd` (elemental V2, 6/11), `enemigos/golem_3d.gd`, `enemigos/presentacion_jefe.gd` y la hoja ZONAS de `docs/MAPA CONCEPTUAL DEMO.xlsx`.

## El problema de partida

| | Qué lo vence HOY | ¿Vale en ese punto de la demo? |
|---|---|---|
| Elemental V2 | fuego (debilidad), agua lo cura, hielo tras agua lo congela, la barrera lo aturde, corteza delantera (espalda ×1,5), perforar | **No del todo.** Al salir de Cueva_Terrafina la jugadora solo tiene **fuego + flecha + línea vertical/horizontal**. No hay agua, hielo, barrera ni perforar. |
| Gólem | inmune de pie; núcleo expuesto tras su mazazo; **resbala sobre hielo con viento** y cae al agua/lava | **No.** Hielo y viento están fuera de la demo. Además tiene 70 de vida: es un enemigo de sala, no un jefe. |

Las dos propuestas reaprovechan lo que ya funciona y cambian solo lo que choca con el kit de la demo.

---

## 1 · ELEMENTAL DEL BOSQUE — «Guardián de la boca de la cueva»

**Dónde:** el claro de salida de Cueva_Terrafina hacia Bosque 01 (la salida este, `salida_m1` en 61,19). Es medio cueva y medio bosque: el primer claro con hierba que ve la jugadora.
**Qué examina:** la **línea** recién ganada en la cueva (la ficha pide dos puzles que la enfaticen; el jefe es el tercero) y el fuego como debilidad.
**Kit de la jugadora:** fuego · flecha · línea vertical (muro) · línea horizontal (haz).

### Arena (~12 × 10 casillas)
- Suelo de tierra con **3–4 manchas de hierba alta** (arde) y **dos charcas** pequeñas con goteo del techo de la cueva.
- Las enredaderas brotan junto a las paredes del claro.
- Sin pilares ni coberturas: el muro de fuego es la cobertura.

### Reglas (V2 adaptado)
| Regla | Se queda / cambia |
|---|---|
| Puñetazo avisado (A3, ~1,4 s) | Se queda. |
| Enredaderas vinculadas que lo curan; quemarlas le cuesta 90 | **Cambia (Pablo, 1/12):** quemarlas ya no le quita vida. Son una **defensa**: paran la flecha y lo que no sea línea. La **línea** las atraviesa: el haz pasa y quema las que cruza; el muro de fuego quema la que tiene encima. Siguen curándolo mientras viven. Lección: hay glifos mejores para cada situación. **Un muro de fuego entre él y una enredadera corta esa cura** (y su tirante). |
| Raíces bajo la jugadora si está lejos (anti-kite) | Se queda. |
| Enfurecido mientras arde (más rápido, prende la hierba) | Se queda: quemarlo es arriesgado; la hierba del claro convierte su furia en peligro real. |
| Corteza delantera (espalda ×1,5) | Se queda; perforar no existe aún, así que flanquear es la única forma de saltarla. |
| **El agua lo cura** | **Cambia de dueño:** no es agua de la jugadora, son las **charcas** de la arena. Cuando baja de vida va andando a una charca a curarse y crecer (`_agua_elemental` ya existe). **Con un muro de fuego delante (entre él y la charca, o sobre ella) no puede beber** (Pablo, 1/12). |
| **La barrera lo aturde** | **Pasa al muro de fuego:** si embiste o atraviesa un **muro de fuego** (línea vertical) se prende y queda aturdido 1,5 s. Reutiliza `ELEM_BARRERA_ATURDE`; él ya «embiste» los muros en vez de rodearlos. |
| Hielo tras agua | Fuera (no hay hielo). |

### Fases
1. **100–60 % · Enredaderas.** Puño y dos enredaderas que hacen de parapeto. Aprende: «la flecha se estrella contra ellas; la línea pasa».
2. **60–25 % · Va a beber.** Cada ~12 s, o al bajar de un umbral, camina hacia la charca más cercana. Si llega, se cura y crece. **Aprende la línea vertical:** levantar un muro de fuego en su camino lo prende, lo aturde y deja su espalda a la vista.
3. **< 25 % · Raíces.** Las raíces bajo la jugadora salen el doble de a menudo y las enredaderas brotan de tres en tres, en fila. **Aprende la línea horizontal:** el haz las quema todas de una pasada.

**Vida:** 500 de hoy como punto de partida (débil al fuego). En el playtest de Sumicio el combate fue fácil: medirlo con `prueba_elemental_v2.gd` y en el playtest, no a ojo.
**Presentación:** `PresentacionJefe` con epíteto «Guardián de la boca de la cueva» (propuesta) y nombre «Elemental del bosque». Cámara fija.
**Coste:** bajo. Modelo, clips (attack, cast), raíces, tirantes, aviso y barra ya existen. Lo nuevo es la IA «ir a la charca», el aturdimiento al cruzar el muro de fuego y los umbrales de fase.

---

## 2 · GÓLEM — «Centinela de las ruinas»

**Dónde:** la última sala de Ruinas_02, la puerta hacia Pantano_01.
**Qué examina:** que la tierra tenga **peso** (decisión del 28/11), la combinación **fuego + agua** y el glifo **posición** (la ficha lo da al inicio de Ruinas_02 «con un puzle que obliga a utilizarlo»).
**Kit:** fuego · agua · tierra · flecha · línea · rebote · buscar · suelo · posición (+ perforar si hizo el Cementerio Mouro).

### Arena (~12 × 12 casillas, ruinas)
- Losas con **dos fosos** (precipicio) en los laterales y una franja de **agua honda** al fondo, delante de la puerta del pantano.
- **4 pilares** rotos que él puede arrancar.
- Suelo partido en algunos tramos (para «suelo»).

### Reglas
| Regla | Se queda / cambia |
|---|---|
| De pie y armado nada le hace daño («Piedra») | Se queda. |
| Mazazo avisado → de rodillas con el **núcleo expuesto** (×1,5) | Se queda: es la **lección 1**. |
| Resbalar sobre hielo con viento | **Fuera.** Lo sustituye el **empuje de tierra**: él solo se mueve con hechizos de tierra (lo único que «pesa»). Cada impacto de tierra lo arrastra 1 casilla. |
| Cae al agua o a la lava → muere | **Cambia para el jefe:** caer a un foso o al agua le quita **un tercio de su vida máxima**; después trepa (clip `levantarse`) por el borde más cercano. La muerte instantánea queda para los gólems normales. |
| Inmune a calor | **Cambia: CHOQUE TÉRMICO.** El fuego no lo daña, pero lo **calienta** (vetas al rojo; 3 impactos = al rojo vivo durante 6 s). **Agua sobre el gólem al rojo** = vapor y **la coraza se agrieta**: una placa salta y el núcleo queda expuesto 4 s aunque esté de pie. Encaja con «fuego sobre mojado = vapor», que ya existe. |
| Núcleo por delante | **Fase 3:** se cubre el pecho con los brazos y el núcleo solo se alcanza por la **espalda**. Con **posición** el hechizo nace detrás de él: es el examen del glifo. |

### Fases
1. **100–66 % · Aprende el núcleo.** Persigue y da mazazos; tras cada uno, ventana de núcleo. Igual que hoy.
2. **66–33 % · Coraza cerrada.** Tras el mazazo ya no se arrodilla. La única forma de abrirlo es el **choque térmico** (fuego y luego agua). Empujarlo con tierra a un foso también sirve.
3. **< 33 % · Arranca pilares.** Coge un pilar y lo lanza (aviso circular). El pilar caído queda como **bloque empujable**: cobertura o proyectil con tierra. Pecho cubierto: **posición** para el núcleo por la espalda, o tierra para llevarlo al agua del fondo.

**Vida:** de 70 a **~400** con DEF 10. Ajustar en el playtest.
**Presentación:** `PresentacionJefe` con «Centinela de las ruinas» / «Gólem». Cámara fija.
**Coste:** medio.
- Hay que crear: estado «calentado» (material de vetas al rojo), reacción choque térmico, empuje solo por tierra, caída al foso como daño, fases y lanzar pilar.
- Clips: `lanzar` y `cubrirse` faltan. Se pueden sacar del flujo Mixamo → `mixamo_clips_a_glb.gd` (probado el 5/11).
- Reutiliza el núcleo, el aviso, la barra, el `levantarse` y la pieza `golem` de Puzle3D.

---

## Decisiones que te tocan

1. **Bosque 02 se queda sin jefe.** La hoja ZONAS ponía allí al Elemental; ahora va a la salida de Cueva_Terrafina. ¿Bosque 02 sin jefe, o lo ocupa otro (Ojáncano, Santa Compaña…)?
2. **Elemental curándose en charcas:** ¿te vale que el agua siga curándolo aunque sea agua del escenario?
3. **Gólem · choque térmico** (fuego → agua = coraza rota): ¿sí?
4. **Gólem · caer al foso o al agua:** ¿un tercio de vida y vuelve a subir, o muerte directa como el gólem normal?
5. **Recompensas:** quedan aplazadas, como decidiste el 28/11. Los cofres de jefe de PtJefe* dan hoy oro + pociones + fragmento de savia.
