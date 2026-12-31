# El valle de Giamonios: de la maqueta de Codex al juego

La zona exterior de la maqueta (`valle.gd`, zona 0) como nivel `TerraFinaValle`. La ciudad de debajo está en `LEEME.md`; esto va aparte
y tiene su propio exportador. No se toca nada de la carpeta de Codex.

## Regenerar
    python herramientas\terra_fina_codex\exportar_valle.py
No exportar con el valle abierto en un Godot. Escribe en `arte/terra_fina_pueblo/` `valle_{aldea,naturaleza,titan,horizonte}.scn` y
`valle_suelo.res`, y el mapa `mundo/datos_nivel/mapas/TerraFinaValle.txt` (no se edita a mano).

## Suelo y barreras
Salen de la **física de la propia maqueta**: el exportador recorre el valle con su cápsula y guarda en `valle_suelo.res` una rejilla de
0,25 m con la altura de cada punto que se pisa. De ahí salen el relieve (`_relieve`) y las barreras (`_cerrar`) de `escenas/terra_fina_valle.gd`.
Si una pieza nueva sobresale más que la que sustituye, hay que volver a medir y pasar la prueba. Solo cabe una altura por punto: en 17
sitios de la maqueta hay dos (sobre todo la escalera del fuerte) y uno de ellos no se anda.

## Uniones
| Desde | Hasta |
|---|---|
| Casa-cantera «Descenso a la Mourindade» (19, 13) | `TerraFinaPlaza`, entrada `valle`, delante del marco (6, −9,1) |
| Marco «Subida a Terra Fina» (6, −10,9), en `terra_fina_plaza.gd` | `TerraFinaValle`, entrada `ciudad` (19, 15) |

Se pasa andando hasta el hueco, o con E.

## El titán
La cámara A mira hacia abajo y no lo enseña nunca. `escenas/terra_fina_mirador.gd` tiene la lista `MIRADORES` (sitio de Mid, cámara, punto
mirado, fov) y la presentación del puente, que sale una vez (`terrafina.valle.presentacion`). Son encuadres fijos con fundido: los
movimientos de cámara marean. Para buscar otro encuadre:

    … captura_terrafina_valle -Ventana -Extra "--encuadres=midx,midz,ojox,ojoy,ojoz,mirax,miray,miraz,fov;…"

## Comprobar
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_valle
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_valle -Ventana
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_terrafina_valle -Ventana

`-Extra "--romper=puente"` (o `suelo`, `barrera`, `mirador`, `presentacion`, `salida`) tiene que salir MAL.
