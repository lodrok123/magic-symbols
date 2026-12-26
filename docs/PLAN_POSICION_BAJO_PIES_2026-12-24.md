# Plan: Posición también bajo los pies (variante B)

24/12/2026. Pablo eligió la variante B de la sala `tools\probar_posicion.cmd`: «Bajo los pies», sin radio por glifo ni Altura 2. Este documento es el plan; no hay código cambiado.

## Lo que cambia respecto a la sala

En la sala se subía con un **pilar de tierra + Altura**. En el juego no puede ser así:

| | Sala | Juego (demo) |
|---|---|---|
| Con qué se sube | tierra + Altura + Posición | tierra + **suelo** + Posición (el escalón); Altura está fuera de la demo |
| Cuánto sube | un nivel (2 u) | medio nivel (0,52 u de 1,035 u) |
| ¿Llega a +1? | sí | sí: desde el escalón faltan 0,515 u y andando se suben 0,55 u |
| ¿Hacía falta Posición? | sí | **no siempre**: tierra + suelo ya pone el escalón en la casilla de delante |

**Qué aporta de verdad en la demo:** subir cuando delante no hay casilla libre (una repisa, un pasillo, el borde de una sima) y elegir a propósito que el escalón salga debajo. Con hueco delante, no aporta nada nuevo.

Además, Posición se gana en Ruinas 02, que **no existe todavía**. Hoy ningún nivel de la ruta la da; solo dos niveles de prueba (`PtRevisionLaminas2` y `PtSieteCaminos`).

## La regla

Con el glifo Posición, tu propia casilla es un destino válido. Todo lo demás sigue igual: radio 3, línea de visión, rechazo antes de cobrar.

| Hechizo con Posición en tu casilla | Qué hace |
|---|---|
| Tierra + suelo | escalón bajo tus pies: te sube medio nivel |
| Fuego o agua + suelo | lo mismo que sin Posición: ya se planta a tus pies |
| Agua, fuego | nace en tu casilla; tus hechizos no te dañan (17/12) |
| Flecha, haz | sale desde ti, como sin Posición |
| Muro de tierra | **se rechaza** («estás encima»), como hoy |
| Tierra + Altura (fuera de la demo) | **se rechaza**, como hoy |

De paso se arregla una molestia. Hoy se exige una distancia de una casilla entera medida **desde tu posición**, no desde el centro de la casilla. Si estás arrimada a un lado, la casilla vecina puede salir como «demasiado cerca». Esa distancia mínima desaparece.

## Pasos

1. **Una sola función para el destino de Posición.** La comprobación está escrita dos veces en `Lanzador3D.rechazo_de_construccion` (con suelo y sin suelo). Se junta en una, `_rechazo_de_posicion`, y ahí se quita el mínimo. Es lo que más ayuda a la mantenibilidad que te preocupa.
2. **Apuntado** (`lanzador_3d.gd`): si el punto cae en tu casilla, el origen es tu centro y la dirección, hacia donde miras. Se quita el círculo rojo del radio mínimo y se marca tu casilla.
3. **Textos:** la nota del libro pasa a «Se planta donde apuntas o bajo tus pies».
4. **Interruptor** `POSICION_BAJO_PIES`, para comparar y volver atrás con una línea.
5. **Pruebas:** dos casos cambian de «se rechaza» a «vale» (`prueba_posicion_agua` R2 y `prueba_glifo_suelo` P11). Casos nuevos: el escalón te sube, desde él se llega a +1, al caducar bajas sin daño, no se apila, el muro sigue rechazado, y arrimada a un lado vale la casilla vecina.
6. **Probarlo jugando** en un nivel `Pt` pequeño con tres sitios: una repisa sin hueco delante, un borde de sima y un escalón normal de control, que se resuelve sin Posición.

No se tocan los niveles de la ruta, los costes de tinta, Altura ni el radio.

## Riesgos

- **Que sobre.** Si en el paso 6 casi siempre basta con el escalón de delante, Posición bajo los pies no justifica un glifo por sí sola. Su valor estaría en lanzar a distancia.
- **Lanzar sin querer debajo.** Con el ratón encima de la jugadora hoy sale un aviso y no se cobra; después se lanzará. La casilla marcada tiene que verse bien.
- **Atajos.** En la ruta no hay riesgo mientras ningún nivel dé Posición. Al diseñar Ruinas 02 hay que contar con ella.

## Sin comprobar

Todo sale de leer el código, no de jugarlo. Que el escalón levante bien a la jugadora se comprueba en el paso 5: ese camino ya se usa hoy cuando delante no cabe.
