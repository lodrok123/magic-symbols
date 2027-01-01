# Materiales de la Cueva

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Materiales dados de alta para el nivel `Cueva` (`mundo/datos_nivel/mapas/Cueva.txt`, `escenas/PruebaCueva.tscn`). **Ese nivel no está en la ruta de la demo** (la cueva de la ruta es `Cueva_Terrafina`); los objetos y sus mecánicas siguen en el juego.

## Regla

**Los ingredientes salen de hacer reaccionar algo del mundo con un elemento**: una seta tal cual es una seta; electrificada es otro ingrediente.

## De dónde sale cada uno

La fuente de verdad es `nucleo/datos/fuentes.tsv` (y `objetos.tsv` para nombre, calidad y etiquetas).

| id | cómo |
|---|---|
| `seta` | E (las tres variantes de color dan la misma) |
| `seta_asada`, `seta_humeda`, `seta_helada`, `seta_electrificada`, `esporas` | fuego, agua, hielo, rayo o viento a una seta |
| `seta_resonante` | una seta con `madura=si` madura con el pulso |
| `alga_cueva` | E con la charca helada |
| `alga_seca` | fuego al alga |
| `mineral_veta` | tierra a una veta con `mineral=si` |
| `esquirla_cristal` | golpear dos veces un cristal resonante, o romper un jarrón de cueva |
| `basalto` | E en la roca de lava enfriada, antes de que vuelva a ser lava |
| `colmillo_goblin` | goblin vencido (60 %): cae al suelo como botín |
| `nucleo_eco` | cofre épico que aparece tras las estatuas (`cueva.c1.estatuas`) |
| `geoda_resonante` | cofre épico; no tiene sitio en ningún mapa |

## Calidades

Campo `calidad` de `objetos.tsv`: `comun`, `epico` y `legendario`. `Objetos.CALIDADES` da el color (gris/blanco, morado, dorado) y lo que dura el aviso. Los épicos son **ingredientes** para mejorar al personaje (decisión de Pablo, 24/10): las recetas están en `nucleo/datos/recetas.tsv`. La ropa no sale de recetas: llega ya hecha en cofres o misiones.

## Cómo está hecho

- **Recolectables con condición:** piezas de mapa `alga` y `basalto` (`Recolectable3D` con `coge_si=<expresión de si=>`). Mientras no se cumple, la planta no se ve, no se coge y no reacciona. `coge_si=casilla(x,y).helada` para el alga; `casilla(x,y).roca` (lava enfriada, `Lava3D.es_roca`) para el basalto.
- **Iconos:** `presentacion/ui/laminas/objeto_<id>.png`, salvo los que ya tienen PNG en `arte/iconos/`.
- **Aviso al coger:** `AvisoObjeto.mostrar` (`nucleo/aviso_objeto.gd`), con borde del color de la calidad en los épicos.

Prueba: `herramientas/prueba_materiales_cueva.gd`.
