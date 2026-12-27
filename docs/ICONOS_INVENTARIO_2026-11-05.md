# Iconos de inventario de la lámina de Pablo (5/11/2026)

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Fuente: `arte/iconos/fuente/lamina_inventario_2026-11-05.webp` (24 objetos, 4 filas). Recortados con `herramientas/recortar_lamina_iconos.py` (fondo blanco roto quitado con alfa suave, sombra del suelo fuera salvo en pluma, seda y frasco de frescor, cuadrado de 256×256 con 14 px de margen). Cada PNG vive en `arte/iconos/<id>.png`.

**Cómo se ven en el juego:** `Objetos.dibujar` usa el PNG si existe (bolsa, aviso «has cogido…», HUD de consumibles y panel de detalle pasan todos por él); la bolsa lo prefiere al arte viejo de `presentacion/ui/laminas/objeto_<id>.png`. Se reduce una vez a 32/64/128 px según el tamaño pedido (a 40 px usa la copia de 64). Sin PNG, el objeto sigue dibujándose en código como siempre.

**IDs:** 23 de los 24 objetos YA existían y reutilizan su ID; solo `gota_veneno` es nuevo. De dónde sale cada uno está en `nucleo/datos/fuentes.tsv` y las recetas que los piden, en `nucleo/datos/recetas.tsv` (la gota de veneno la suelta el chamán, 30 %).

| Miniatura | Ruta | ID | Nombre | Categoría | Etiquetas (potencia) o efecto |
|---|---|---|---|---|---|
| <img src="../arte/iconos/resina.png" width="64"> | `arte/iconos/resina.png` | `resina` | Resina | planta | calor, tinta (2) |
| <img src="../arte/iconos/corteza.png" width="64"> | `arte/iconos/corteza.png` | `corteza` | Corteza | planta | proteccion, tierra (2) |
| <img src="../arte/iconos/panal.png" width="64"> | `arte/iconos/panal.png` | `panal` | Panal | animal | vital, tinta (2) |
| <img src="../arte/iconos/pluma.png" width="64"> | `arte/iconos/pluma.png` | `pluma` | Pluma | animal | viento, vital (1) |
| <img src="../arte/iconos/seda.png" width="64"> | `arte/iconos/seda.png` | `seda` | Seda de araña | animal | frio, proteccion (2) |
| <img src="../arte/iconos/carbon.png" width="64"> | `arte/iconos/carbon.png` | `carbon` | Carbón | mineral | calor, tierra (2) |
| <img src="../arte/iconos/jiron_escudo.png" width="64"> | `arte/iconos/jiron_escudo.png` | `jiron_escudo` | Jirón de escudo | animal | calor, proteccion (2) |
| <img src="../arte/iconos/gota_veneno.png" width="64"> | `arte/iconos/gota_veneno.png` | `gota_veneno` | Gota de veneno | animal | toxico (3) |
| <img src="../arte/iconos/obsidiana.png" width="64"> | `arte/iconos/obsidiana.png` | `obsidiana` | Obsidiana | mineral | tierra, frio, calor (3) |
| <img src="../arte/iconos/polvo_cristal.png" width="64"> | `arte/iconos/polvo_cristal.png` | `polvo_cristal` | Polvo de cristal | mineral | resonante, tinta (3) |
| <img src="../arte/iconos/ceniza_geoda.png" width="64"> | `arte/iconos/ceniza_geoda.png` | `ceniza_geoda` | Polvo de geoda | mineral | resonante, tierra (2) |
| <img src="../arte/iconos/cristal_cargado.png" width="64"> | `arte/iconos/cristal_cargado.png` | `cristal_cargado` | Cristal cargado | mineral | resonante, electrico (3) |
| <img src="../arte/iconos/baba_limo.png" width="64"> | `arte/iconos/baba_limo.png` | `baba_limo` | Baba de lesma | animal | agua, toxico (2) |
| <img src="../arte/iconos/pluma_chaman.png" width="64"> | `arte/iconos/pluma_chaman.png` | `pluma_chaman` | Pluma de chamán | animal | viento, toxico (3) |
| <img src="../arte/iconos/cristal_tierra.png" width="64"> | `arte/iconos/cristal_tierra.png` | `cristal_tierra` | Cristal de tierra | mineral | tierra (3) |
| <img src="../arte/iconos/pocion.png" width="64"> | `arte/iconos/pocion.png` | `pocion` | Poción de vida | consumible | `cura=40` |
| <img src="../arte/iconos/antidoto.png" width="64"> | `arte/iconos/antidoto.png` | `antidoto` | Antídoto | consumible | `cura_estado=veneno;inmune=veneno;dura=90` |
| <img src="../arte/iconos/frescor.png" width="64"> | `arte/iconos/frescor.png` | `frescor` | Frasco de frescor | consumible | `cura_estado=calor;inmune=calor;dura=90` |
| <img src="../arte/iconos/abrigo.png" width="64"> | `arte/iconos/abrigo.png` | `abrigo` | Brasa embotellada | consumible | `cura_estado=frio;inmune=frio;dura=90` |
| <img src="../arte/iconos/pigmento_carmesi.png" width="64"> | `arte/iconos/pigmento_carmesi.png` | `pigmento_carmesi` | Pigmento Resina Carmesí | pigmento | `pigmento=resina_carmesi` |
| <img src="../arte/iconos/pigmento_ocre.png" width="64"> | `arte/iconos/pigmento_ocre.png` | `pigmento_ocre` | Pigmento Ocre del Túmulo | pigmento | `pigmento=ocre_tumulo` |
| <img src="../arte/iconos/pigmento_musgo.png" width="64"> | `arte/iconos/pigmento_musgo.png` | `pigmento_musgo` | Pigmento Verde de Musgo | pigmento | `pigmento=verde_musgo` |
| <img src="../arte/iconos/pigmento_ambar.png" width="64"> | `arte/iconos/pigmento_ambar.png` | `pigmento_ambar` | Pigmento Ámbar Volcánico | pigmento | `pigmento=ambar_volcanico` |
| <img src="../arte/iconos/pigmento_eco.png" width="64"> | `arte/iconos/pigmento_eco.png` | `pigmento_eco` | Pigmento Azul de Eco | pigmento | `pigmento=azul_eco` |

## Decisiones de ID (por si Pablo quiere cambiar alguna)

- Fila 4, los cinco tarros cuadrados con corcho y cuerda, de izquierda a derecha rojo, ámbar, verde, naranja y azul con anillo: son los **cinco pigmentos** (carmesí, ocre, musgo, ámbar volcánico, azul de eco), que casan uno a uno con su color.
- Fila 3, las cuatro pociones redondas: roja = `pocion` (Poción de vida), verde = `antidoto`, azul con escarcha = `frescor`, naranja = `abrigo` (Brasa embotellada, #FF9E47). `pocion_grande` no tiene icono de esta lámina.
- Carbón con grietas de lava = `carbon`; roca de grietas rojas podría ser también `basalto`, que conserva su arte viejo.
- Pila de polvo gris con cristales azules = `ceniza_geoda` (Polvo de geoda); saco de polvo azul = `polvo_cristal`; cristal con rayos amarillos = `cristal_cargado`.
- Montón de piedras con cristal ámbar = `cristal_tierra` (color #B38C4D). Si Pablo lo quiere como material propio (otra cosa que el cristal de tierra), hay que crear el objeto.
- Gota verde con aura morada = `gota_veneno`: categoría animal, común, material de receta con etiqueta `toxico` (potencia 3).
- Limo verde = `baba_limo`. Pluma morada con cuentas = `pluma_chaman`. Cuero chamuscado con remache = `jiron_escudo`. Cristal oscuro = `obsidiana`.
