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

Dos salidas, ninguna probada con ropa:

1. **`meshy-t3` (`--inteligente 25000 --textura 4k`, 20 créditos por lámina)**, con las mismas seis láminas por tipo: 120 créditos.
   Es el modelo que dio las doce caras separadas. Su tope son 25 000 caras cuadradas PARA TODA LA LÁMINA: unos 3 800 triángulos por
   pieza con trece, 8 000 con seis (las prendas del juego tienen hoy de 14 000 a 24 000). Y no se sabe si saca la ropa hueca.
2. **Modelo denso, una lámina por oficio** (`laminas_por_oficio.json`: seis piezas distintas, como el cantero): 13 × 30 = 390 créditos.
   Ojo: varios oficios llevan dos prendas parecidas (vestido y sobrevestido, túnica y vestido), que podrían fundirse.
