# Plaza de la Mourindade: de la maqueta de Codex al juego

## De dónde sale
`C:\Users\pablo\Documents\Codex\2026-12-30\new-chat-4\Tanda_01\valle.gd` (la maqueta que abre `outputs\Probar_Tanda_01.cmd`).
**No se toca nada de la carpeta de Codex**: `exportar.py` copia el guion a una carpeta temporal, le mete un gancho que llama a
`exportar.gd` antes de que la maqueta junte sus mallas, y lo lanza con Godot.

## Cómo se regenera
    python herramientas\terra_fina_codex\exportar.py
(`--valle <ruta>` si la maqueta se ha movido; `--con-ventana` si sin ventana fallara.) Godot: el de `tools\godot_local.txt`.
El gancho se busca por dos trozos de texto de `valle.gd` (`PATCHES` en `exportar.py`): si Codex los cambia, el script avisa.

## Qué sale
En `arte/terra_fina_pueblo/`:

| Escena | Qué lleva | Caja en coordenadas de la maqueta |
|---|---|---|
| `mourindade_plaza.scn` | plaza alta, puente, casas-cueva del norte, atrezo, vecinos y sus luces | x ±27,6 · z −14,6..4 · y 1,2..11,2 |
| `mourindade_fondo.scn` | roca, cascada y primera galería (solo se ven) | x ±31 · z −60..4 · y −6..13,6 |

| `casa_mid_interior.scn` | la Casa de Mid por dentro (puerta 29), mallas sueltas y sus luces | sin caja; fuera, el suelo negro de 120 u |

La cama de bloques de la maqueta no se exporta: `terra_fina_casa_mid.gd` pone la de Meshy (`hogar/cama_moura.gltf`), de `CAMA_LARGO_U` de largo
(1,30 u), con el cabecero en `CABECERO_Z`, pegado a la pared del fondo sea cual sea su tamaño.
El arco de caza de la pared tampoco se exporta (soportes, cuerda y adornos): su cuerda atravesaba el cabecero de la cama nueva. El carcaj sí.
Para regenerar solo la casa, sin reescribir las escenas de la plaza: `exportar.py --solo-interior`.

Las dos galerías altas quedan fuera. El talud al sur de la plaza se siembra en `exportar.gd` (`SUR_PIEZAS`) con piezas de la maqueta. Las mallas grandes se reparten triángulo a triángulo entre las dos cajas.
La plaza se monta a **escala uniforme 1/1,65** (Mid mide 1,65 en la maqueta y 1,0 en el juego). La casa, a **1/2,2**, también uniforme:
sus muebles están hechos para una Mid de unos 2,2 m (mesa y carcaj de 1,01 m, arco de 2,6 m de ancho, techo a 4,25 m) y a 1/1,65 la mesa
le llegaba al pecho. La escala de la casa la pone `ESCALA` en `terra_fina_casa_mid.gd` al colgarla: no hace falta volver a exportar.

## En el juego
`escenas/terra_fina_plaza.gd` + `escenas/PrototipoTerraFinaPlaza.tscn` + `mundo/datos_nivel/mapas/TerraFinaPlaza.txt`.
Se abre con `tools\probar_terrafina_plaza.cmd`. La casa: `escenas/terra_fina_casa_mid.gd`, `PrototipoTerraFinaCasaMid.tscn` y
`TerraFinaCasaMid.txt`; lo común, `escenas/terra_fina_comun.gd`. No están en `nucleo/niveles.gd` (se dan de alta al abrirlos) y
guardan en `user://partidas_prototipo_terrafina/`.

Si cambia la forma de la plaza hay que revisar a mano el mapa y los círculos de `_cerrar_atrezo`: las colisiones no se exportan.
El río de abajo es solo imagen, no es agua del juego.

## Comprobar
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_plaza
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_casa_mid
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_plaza -Ventana
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_terrafina_plaza -Ventana
