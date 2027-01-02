# Mouras: el vestuario de trece oficios (1/1/2027)

Conceptos de Pablo (`Terra_Fina_Mouras_Meshy.zip`): trece oficios de mujer, cada uno con su lámina de concepto (el personaje vestido
en tres vistas + seis piezas sueltas) y las seis piezas ya recortadas. «Yo los agruparía en láminas de 6 para ahorrar créditos
(agrupemos lo máximo posible)».

- `conceptos/<oficio>.jpg`: la lámina de concepto entera. Es la referencia de cómo debe quedar; no se manda a Meshy.
- `piezas/<oficio>/<pieza>.png`: los 78 recortes de Pablo, una pieza cada uno.
- `laminas.json`: qué pieza va en qué lámina. `laminas/<n>.png` es lo que se manda a Meshy; `laminas/<n>.ids.txt`, los ids en el
  orden en que los cuenta `separar_lamina.py`. La copia sobre blanco (`<n>_blanco.png`) no está en el repositorio: se rehace.

      python3 arte/meshy/componer_lamina.py arte/meshy/entrada/mouras/laminas.json

## Por qué seis láminas de trece y no trece de seis

Una generación cuesta 30 créditos lleve una pieza o trece: **6 láminas = 180 créditos; 13 láminas = 390**. Lo que se reparte entre las
piezas de un lote es la textura (una para todo el lote), y eso se compensa pidiéndola a 4K, que cuesta lo mismo que a 2K
(`meshy_generar.py --textura 4k`): trece piezas a 4K tocan a más que seis a 2K, que es como salió bien el cantero.

Agrupadas **por tipo** y no por oficio, porque las de un tipo se colocan igual (`colocar_kit.py`: `caja`, `pie`, `hueso`):

| Lámina | Piezas |
|---|---|
| `1_vestidos` | los once vestidos, túnicas y sobrevestidos, el mandil de la herrera y el delantal de la agricultora |
| `2_torso_y_faldas` | blusas y camisa, corpiños, faldas, los dos pantalones y el delantal de la hilandera |
| `3_capas_y_cintos` | capas, mantones, pañuelo, estola, fajines, cinturones y el delantal de la orfebre |
| `4_calzado` | siete pares de botas, cinco de zapatos y los brazales de la cantera |
| `5_puestos` | brazales, bolsas, bandolera, mochila, carcaj, broche, anilla, peineta, horquilla y el xigantón |
| `6_objetos` | lo que va en la mano: cesta, hoz, pandereta, martillos, planos, escuadra, cayado, huso, ovillo, libro, farol, catalejo |

Los objetos de mano no son ropa: si hay que esperar con algo, es la lámina 6.

## Generar y partir (cuando Pablo dé el visto bueno: gasta créditos)

    python3 herramientas/rig/meshy_generar.py arte/meshy/entrada/mouras/lotes/1_vestidos_meshy.glb \
        arte/meshy/entrada/mouras/laminas/1_vestidos.png --textura 4k
    python3 arte/meshy/separar_lamina.py arte/meshy/entrada/mouras/lotes/1_vestidos_meshy.glb <carpeta> \
        --lamina arte/meshy/entrada/mouras/laminas/1_vestidos_blanco.png --ids "$(cat arte/meshy/entrada/mouras/laminas/1_vestidos.ids.txt)"

Después, como el cantero (encargo E de `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`): colocar sobre `jugadora_intermedia`, instalar y dar de
alta cada oficio. Se instalan una vez, sobre el cuerpo de serie: las cinco siluetas las llevan sin más.

## Estado: la prueba falló (1/1/2027)

**Lámina 1 (trece vestidos), modelo denso `latest`, textura 4K: 30 créditos, y salió UN SOLO vestido**, inventado: largo, sin mangas,
azul marino con bordado dorado; ninguno de los trece. `lotes/1_vestidos_meshy.glb` (1,43 M de triángulos, un solo trozo; tarea
`01a2d3ac-16f0-76fe-9fd8-b33ff4d6fbd0`) y `lotes/1_vestidos_vistas.png`. Está bien hecho y hueco: puede servir de prenda, pero no es de Pablo.

**Era un fallo ya apuntado** (`../cabezas_varon/LEEME.md`): el modelo denso toma varios objetos PARECIDOS por vistas del mismo y los
funde. Pasó con cuatro caras, con ocho peinados y ahora con trece vestidos. Agrupar por tipo es justo lo que lo provoca: junta lo
parecido. El lote del cantero salió separado porque eran seis piezas DISTINTAS.

Lo que sí quedó probado: `--textura 4k` funciona y cuesta lo mismo (textura de 4096, 30 créditos).

## Segunda prueba: `meshy-t3` — funciona (2/1/2027)

La misma lámina 1 con `--inteligente 25000 --textura 4k`: **20 créditos, y los trece vestidos SEPARADOS**, huecos y con volumen.
`lotes/1_vestidos_t3_meshy.glb` (45 806 triángulos: de 1 450 a 6 510 por pieza; textura de 4096; tarea
`01a2d3b5-32ef-745c-bbf2-7b2e007ff090`) y `lotes/1_vestidos_t3_vistas.jpg` (cada pieza de frente, tres cuartos, espalda, arriba y abajo).

Lo que hay que saber de este modelo con ropa:

- **Malla tosca:** se ve a facetas tal cual. Con `"subdividir": 1` en el kit (`colocar_kit.py`) queda lisa: el vestido de la custodia
  pasa de 2 736 a 11 664 triángulos, lo que tienen las prendas del juego.
- **La espalda se la inventa**, y con trece vestidos juntos a varios les puso la tela del vecino. De los trece:
  - bien por delante y por detrás: cantera, constructora (sobrevestido), custodia, ganadera, maestra (túnica), viajera, herrera (mandil);
  - frente bien y espalda de otro color: cazadora (verde / marrón), constructora (lino: crema / granate), hilandera (morado / naranja),
    agricultora (delantal: crema / marrón). Se arregla con `"espalda_del_frente": true`: probado en la hilandera;
  - **frente mal, sin arreglo:** maestra (vestido: debía ser todo crema y salió con paños granates) y minera (le puso la llama de la
    cazadora). Para tenerlos fieles hay que volver a generarlos.
- **Instalado de prueba:** `custodia_vestido_int` (`herramientas/rig/kit_mouras/<oficio>.json`, `ropa_intermedia_custodia_vestido.json`),
  visto en el juego sobre el cuerpo de serie, la voluptuosa y la gruesa: `docs/capturas/vecinos/mouras_prueba_t3.png`. Le cuelga una
  tira suelta en el bajo, por detrás, y la manga se arruga sobre la gruesa. Sin dar de alta en ningún oficio.

## Las seis láminas, generadas e instaladas (2/1/2027)

Pablo: «Ok, créalo y prepara una revisión parecida a los conceptos para validar la tarea». Láminas 2 a 6 con `meshy-t3` a 4K:
100 créditos (saldo **278**). Las 78 piezas salieron separadas: `lotes/<n>_t3_meshy.glb` y `lotes/<n>_t3_vistas.jpg`.

- **Puestas en el juego: 65 prendas** (`<oficio>_<pieza>_int` en `arte/modelos/ropa.json`), con `herramientas/rig/instalar_kit.py` y
  `herramientas/rig/kit_mouras/<oficio>.json`. Van sobre el cuerpo SIN el conjunto de camisa y pantalón (`quitar_ropa("conjunto_int")`).
- **Sin montar: los 13 objetos de mano** (cesta, hoz, pandereta, martillos, planos, escuadra, cayado, huso, ovillo, libro, farol,
  catalejo). Están generados y partidos; falta decidir cómo se llevan (en la mano, al cinto).
- **La revisión:** `docs/capturas/vecinos/mouras_revision/<oficio>.jpg` (arriba el concepto, abajo lo mismo en el juego) y
  `00_todas.jpg`. OJO: el veredicto que llevan impreso esas láminas (45 piezas «puestas») era demasiado benévolo y NO vale.
- **Revisión por secciones (la que vale):** Pablo no vio ninguno bien. Trece revisores, uno por oficio, con tableros de
  referencia | juego (`docs/capturas/vecinos/mouras_revision/secciones/`): nota media 3,2 sobre 10; fidelidad de las piezas 5,8 y
  puestas en el juego 3,3. Causas y pieza a pieza en `revision_agentes/RESUMEN.md`; notas en `revision.json`. **Ningún oficio pasa.**
- **No comprobado:** andando (todo se vio en la pose de reposo); sobre las otras siluetas (en la GRUESA la ropa de capas se descoloca:
  constructora, hilandera y orfebre se fotografiaron sobre el cuerpo de serie); con otros peinados (peineta y horquilla están puestas
  para la cabeza de su concepto).
- **Sin hacer:** dar de alta los trece oficios y sus piezas en `nucleo/datos/vecinos.json`.

Para repetirlo: partir cada lote (`separar_lamina.py --lamina laminas/<n>_blanco.png --ids "$(cat laminas/<n>.ids.txt)"`), juntar las
piezas en una carpeta y `instalar_kit.py` por tandas (primero lo que no lleva `"sobre"`), luego `--alta` y `godot --import`.

## La ronda de pulido (2/1/2027, sin créditos)

Los trece rehechos desde lo ya generado: recolocados, vueltos a pintar con los recortes de Pablo, y los delantales y cinturones hechos a
mano (`herramientas/rig/pano_sobre.py`). Segunda revisión independiente: **5,2 de media (era 3,2)**, `revision_agentes/segunda_ronda/RESUMEN.md`.
Antes | referencia | ahora: `docs/capturas/vecinos/mouras_revision/pulido/antes_y_ahora_{1,2,3}.jpg`. Falta la inspección de Pablo.

## Lo que se descartó

Dos salidas, ninguna probada con ropa:

1. **`meshy-t3` (`--inteligente 25000 --textura 4k`, 20 créditos por lámina)**, con las mismas seis láminas por tipo: 120 créditos.
   Es el modelo que dio las doce caras separadas. Su tope son 25 000 caras cuadradas PARA TODA LA LÁMINA: unos 3 800 triángulos por
   pieza con trece, 8 000 con seis (las prendas del juego tienen hoy de 14 000 a 24 000). Y no se sabe si saca la ropa hueca.
2. **Modelo denso, una lámina por oficio** (`laminas_por_oficio.json`: seis piezas distintas, como el cantero): 13 × 30 = 390 créditos.
   Ojo: varios oficios llevan dos prendas parecidas (vestido y sobrevestido, túnica y vestido), que podrían fundirse.
