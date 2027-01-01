# La Mourindade: de la maqueta de Codex al juego

## De dónde sale
`C:\Users\pablo\Documents\Codex\2026-12-30\new-chat-4\Tanda_01\valle.gd` (la maqueta que abre `outputs\Probar_Tanda_01.cmd`).
**No se toca nada de la carpeta de Codex**: `exportar.py` copia el guion a una carpeta temporal, le mete un gancho que llama a
`exportar.gd` antes de que la maqueta junte sus mallas, y lo lanza con Godot.

## Cómo se regenera
    python herramientas\terra_fina_codex\exportar.py
(`--valle <ruta>` si la maqueta se ha movido; `--con-ventana` si sin ventana fallara; `--sin-interior` para no reescribir la casa.)
No exportar mientras haya un Godot con la ciudad cargada: no puede sobrescribir las escenas («Cannot create file»). Godot: el de `tools\godot_local.txt`.
El gancho se busca por dos trozos de texto de `valle.gd` (`PATCHES` en `exportar.py`): si Codex los cambia, el script avisa.

## Qué sale
En `arte/terra_fina_pueblo/`:

| Escena | Qué lleva | Caja en coordenadas de la maqueta |
|---|---|---|
| `mourindade_plaza.scn` | plaza alta, puente, casas-cueva del norte, atrezo, vecinos y sus luces | x ±27,6 · z −14,6..4 · y 1,2..11,2 |
| `mourindade_fondo.scn` | roca, cascada y primera galería (solo se ven) | x ±31 · z −60..4 · y −6..13,6 |
| `mourindade_baja.scn` | escaleras, casas del talud, terraza baja, puente bajo, mercado, hogar común, vecinos y luces; nodo `Tapas` con las `hideables` | z 4..27 · y −2..11,2 |
| `mourindade_cierre.scn` | lo que sobra de la maqueta y cierra la vista (laterales, galerías altas, roca del sur) | x ±50 · z −25..50 · base por debajo de 13,6 |
| `casa_mid_interior.scn` | la Casa de Mid por dentro (puerta 29), mallas sueltas y sus luces | sin caja; fuera, el suelo negro de 120 u |

Cada pieza va a una sola escena (en ese orden de preferencia) y ningún archivo puede pasar de 90 MB (límite de GitHub).
El exportador cambia dos cosas de la maqueta: la tierra entre calle y calle del barrio bajo sale empedrada, y `_cerrar_tunel` tapa la boca
del «Túnel de los custodios» (puerta de tablones y rocas) y pone una boca de cueva donde el río sale por el sur.

La cama de bloques de la maqueta no se exporta: `terra_fina_casa_mid.gd` pone la de Meshy (`hogar/cama_moura.gltf`), de `CAMA_LARGO_U` de largo
(1,30 u), con el cabecero en `CABECERO_Z`, pegado a la pared del fondo sea cual sea su tamaño.
El arco de caza de la pared tampoco se exporta (soportes, cuerda y adornos): su cuerda atravesaba el cabecero de la cama nueva. El carcaj sí.
Para regenerar solo la casa, sin reescribir las escenas de la plaza: `exportar.py --solo-interior`.

Las puertas, ventanas, barandillas, balcones, ménsulas, jardineras, toldos y estandartes son modelos de `arte/meshy/piezas/`, puestos por
`piezas_meshy.py` y `piezas_meshy.gd` como escenas instanciadas (ver `LEEME_VALLE.md`). `--sin-piezas` exporta con las cajas de antes.

Las galerías altas solo se ven. Las mallas grandes se reparten triángulo a triángulo entre las cajas.
La plaza y la casa se montan a **escala uniforme 1/2,2**: la maqueta está hecha para una Mid de unos 2,2 m (puertas de 2,75 m, mesa de
1,01 m, techo a 4,25 m) y a 1/1,65 todo le quedaba grande. La escala la pone `ESCALA` en cada guion al colgar la escena: no hace falta
volver a exportar. El mapa solo dice por encima lo pisable; dónde se para Mid lo dicen las barreras de `_cerrar_atrezo`, `_cerrar_barrio_bajo` y `_montar_paredes`.

## En el juego
En la ciudad no se lanzan hechizos: los dos niveles declaran `var sin_hechizos := true` (`Lanzador3D.sin_hechizos`).

`escenas/terra_fina_plaza.gd` + `escenas/PrototipoTerraFinaPlaza.tscn` + `mundo/datos_nivel/mapas/TerraFinaPlaza.txt`.
Se abre con `tools\probar_terrafina_plaza.cmd`. La casa: `escenas/terra_fina_casa_mid.gd`, `PrototipoTerraFinaCasaMid.tscn` y
`TerraFinaCasaMid.txt`; lo común, `escenas/terra_fina_comun.gd`. No están en `nucleo/niveles.gd` (se dan de alta al abrirlos) y
guardan en `user://partidas_prototipo_terrafina/`.

Si cambia la forma de la ciudad hay que revisar a mano el mapa y las barreras: las colisiones no se exportan.

- **Alturas:** las escaleras, los puentes y la terraza se miden en la geometría al exportar (metas `puente_perfil`, `escalera_perfil`, `suelo_bajo`)
  y `_relieve` las pone en `Terreno3D.perfil_relieve`.
- **Lo que tapa a Mid:** `_fundible` añade a los materiales de la maqueta un recorte en trama alrededor de ella y de lo pegado a la cámara;
  `_abrir_lo_que_tapa` solo lo pone en los trozos que pueden quedar en medio (puesto en todo costaba unos 6 ms de gráfica).
- **Dibujo del juego:** `_ocultar_dibujo_del_juego` esconde precipicio, bordes y hierba del mapa; todo lo que se ve es de la maqueta.
El río es solo imagen, no es agua del juego.

## Comprobar
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_plaza
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_casa_mid
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_plaza -Ventana
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_terrafina_plaza -Ventana

Para ver que la prueba se entera de los fallos: `-Extra "--romper=puente"` (o `escalera`, `barrera`, `suelo`); tiene que salir MAL.
