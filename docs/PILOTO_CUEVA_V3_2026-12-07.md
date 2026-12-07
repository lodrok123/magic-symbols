# Piloto de arte de la cueva V3 (7/12/2026)

Decisión de Pablo (chat, 7/12): «Cueva V3», tras la revisión de cueva y bosque. Sigue valiendo «Seguir en Terra Fina»: la V3 va sobre la cueva de prueba.

- Escena: `laboratorios/piloto_cueva/PilotoCuevaV3.tscn` (guion `piloto_cueva_v3.gd`, hereda de la V2, que no cambia).
- Mapa: `mundo/datos_nivel/mapas/CuevaTerrafinaLuzV3.txt`, lo escribe `herramientas/mapa_piloto_cueva_v3.py` (no editar a mano). Es el de la cueva de prueba con tres afloramientos de roca.
- Lanzador: `tools\probar_piloto_cueva_v3.cmd`. Ctrl+F1 alterna piloto y base (la base es la cueva de prueba sobre el mapa de la V3, con los afloramientos pero sin vestir), Ctrl+1…7 salta de sala, Ins / Supr cambia la cámara.
- Galería V2 / V3 con cortinilla y medida de color: `Documents\magic-symbols\revision_piloto_cueva_v3_2026-12-07\index.html`.
- Capturas: `docs/capturas/piloto_cueva_v3_2026-12-07/` (`herramientas/captura_piloto_cueva_v3.gd`, 13 vistas, `-- medir` para el coste).
- Desglose de coste: `herramientas/medir_piloto_cueva_v3.gd -- escena=v2|v3`.

## Qué cambia respecto a la V2

| # | Cambio | Cómo |
|---|---|---|
| 1 | **Una luz principal por sala** y penumbra entre medias | Una antorcha de pie nueva por sala (10). Los braseros del mapa son de puzle y empiezan apagados: no sirven de foco. Las antorchas de pared bajan (×0,95 de su energía de origen; la V1 les daba ×1,9), sus rebotes también (×0,45), y el ambiente baja de 0,42 a 0,36. |
| 2 | **Presupuesto de sombras** | Medido el 7/12: las sombras de las luces puntuales eran el 80–90 % del coste de la V2. Ahora solo dan sombra las 4 luces de foco más cercanas a la jugadora (antorchas de sala y pozos); se reparten cada 0,3 s. Ningún lote de decorado proyecta sombra. |
| 3 | **Muros con alturas al este y al oeste** | Dos gradas más de roca, como las del norte de la V2. Al sur no: taparían a la jugadora. |
| 4 | **Relieve en lo abierto** | Tres afloramientos de roca con cuerpo: dos en la galería (2 × 2 y 2 × 3) y uno en el río del este. Cada uno lleva una estalagmita y piedras y musgo al pie. El generador comprueba que quedan 2 casillas de paso alrededor, que no se acercan a piezas, antorchas, pozos ni agua, y que el suelo sigue de una pieza. En la mina no cabe ninguno sin cerrar el paso. |
| 5 | **Pozos de luz con forma** | La mancha de luz tiene el borde roto (máscara de roca) y un 45 % menos de energía (salía blanca). Debajo, piedras caídas, musgo y helechos. Dos pozos nuevos: galería (30, 15) y mina (34, 28,5). |
| 6 | **Musgo propio en lugar del trébol** | Cojines de musgo hechos en el guion (malla propia, verde apagado, cada uno con su tono), en corros pegados a la orilla, al pie de las paredes y alrededor de los cristales. El centro del suelo queda limpio. El trébol y la hoja redonda del mapa se esconden (42 piezas). |
| 7 | **Plantas de la orilla apagadas** | Veladura más oscura y menos saturada en helechos, juncos y matas a menos de 1,6 casillas del agua. |
| 8 | **Setas en corros** | Cada seta grande del mapa recibe 2–4 compañeras menores (101 setas nuevas en 39 corros). |
| 9 | **Un solo suelo** | La tierra pisada «g» pierde el pardo (saturación ×0,30, brillo ×1,10): galería y mina dejan de parecer tierra de exterior junto al gris de la charca. El suelo sube de brillo (1,75 → 2,0). |
| 10 | **Turquesa solo en el agua** | Luces del agua ×0,65 y brillos de cristal ×0,75: la orilla se teñía de turquesa. |

Todo se afina en las constantes del principio de `piloto_cueva_v3.gd`.

## Carta de color de la cueva (propuesta mía, sin confirmar)

Suelo gris claro casi neutro · muros más oscuros y algo fríos · oscuridad verde azulada apagada · fuego naranja, nunca amarillo · turquesa solo en agua, cristal y planta luminosa · musgo verde apagado.

Medida en las 12 vistas que se comparan con la V2 (o con la base) en `galeria_piloto_cueva_v3.py`, que cuenta la superficie de cada familia de color:

- **Amarillo:** como mucho 1,8 % (galería, por la luz del fuego); en el resto, menos del 1 %. Cumple.
- **Suelo más claro que el fondo** (mediana del tercio de abajo frente a la franja de arriba; medida tosca): 9 de 12 vistas (la V2, 8 de 10). No cumplen la boca (el pozo alumbra el fondo), la mina (la antorcha nueva da en el muro; en la V2 sí cumplía) ni la sala del oeste.
- **Azul y violeta:** del 10 al 18 % en las vistas de la charca y del afloramiento de la galería, por la luz de los cristales azules. Es lo que más se aparta de la carta.
- El suelo de la charca queda algo más oscuro que en la V2 (0,28 frente a 0,34 de valor), porque baja la luz turquesa del agua.

## Coste (GPU, 1600 × 900, tiempo de render del viewport)

| Vista | Base, misma pasada | Piloto V3 | Piloto V2 (medido hoy, otra pasada) |
|---|---|---|---|
| Galería | 14,6 ms | 11,6 ms | 24,1 ms |
| Charca | 25,4 ms | 9,1 ms | 36,4 ms |
| Mina | 25,0 ms | 11,8 ms | 40,8 ms |
| Panorámica de la charca | 36,2 ms | 9,2 ms | 65,0 ms |

Ojo: durante las medidas había otros tres Godot abiertos (otras sesiones) y la misma vista ha dado de 9 a 20 ms según la pasada. En la peor pasada, la galería y la mina dieron 18 ms (por encima de 16,6). Lo que no cambia entre pasadas: la V3 cuesta entre 1,3 y 4 veces menos que la base en la misma pasada, y lo que queda caro son las luces de foco con sombra (quitarlas ahorra unos 10 ms en galería y mina). Para bajar más: `SOMBRAS_MAX` = 3, o menos alcance en las luces de foco (`FOCO_ALCANCE`). La pasada con `SOMBRAS_MAX` = 3 (guardada en `coste_v3.json` de la carpeta de capturas) dio 20 ms en galería y mina, más que con 4: con la máquina ocupada, la medida no distingue entre 3 y 4. `coste_v2.json` es el desglose de la V2.

## Lo que no está hecho o no está comprobado

1. **Sin jugar a mano.** Solo capturas automáticas. Los afloramientos tienen cuerpo; el generador comprueba el paso, pero nadie ha cruzado la galería con combate.
2. La mina no tiene afloramiento: su suelo libre es estrecho. Haría falta otra forma de relieve (raíles, vagonetas, apeos) o ensanchar la sala.
3. El centro de la galería sigue amplio y vacío en la vista general.
4. El musgo propio se lee como cojines: falta que Pablo diga si vale o si se busca una pieza de musgo mejor.
5. El azul de los cristales en la charca (10–18 % de la imagen).
6. Las gradas siguen sin ir al sur.
7. Falta la lámina frente a las referencias: no están en disco las dos imágenes de Pablo (Fae Farm y Free Taro).
8. Qué cueva recibe el resultado (Cueva_Terrafina, la de prueba o el pasadizo) se decide al ver la V3.

## Trampas

- Los braseros del mapa son piezas de puzle y empiezan apagados: un foco que dependa de ellos no alumbra.
- Una pieza del pack puesta en un `MultiMesh` puede perder el material (las setas pequeñas salían blancas). Las setas van como atrezo de verdad (`_atrezo_del_mapa`), movidas al nodo de la V3.
- La malla propia del musgo necesita `vertex_color_is_srgb` (sin eso sale pálida) y las caras en el orden de Godot (al revés solo se veía el borde).
- `_v3_repartir_sombras()` vuelve a encender las sombras cada 0,3 s: para medir sin sombras hay que pararlo.
- El relleno oscuro bajo los muros (`cueva_terrafina_luz.gd`) asoma como un cuadrado bajo una roca suelta; la V3 pone uno propio sin las casillas de los afloramientos.

## Revisión de Pablo (7/12)

- «Esa junta no me gusta»: el plano oscuro bajo los muros cortaba recto contra el suelo al pie de las paredes. Ahora se funde: en cada lado o esquina de casilla de muro que da al suelo, el plano se aclara hasta desaparecer en 1,1 u (`RELLENO_FUNDIDO`, 0 = junta recta; `RELLENO_TROZOS` = 6 subdivisiones por casilla). Recapturadas las vistas 02, 05, 07, 11 y 13.
