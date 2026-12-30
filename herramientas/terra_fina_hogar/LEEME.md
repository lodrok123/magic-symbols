# Objetos de casa de Terra Fina

Nueve piezas sacadas de una sola hoja de Meshy (`Meshy_AI_Cozy_3D_Still_Life_of_Bread_Grape_Basket_20261230_texture.glb`, en Descargas; no está en el repo). Meshy deja todos los objetos del mismo tamaño, así que aquí se separan y se les da su tamaño real.

Salida: `arte/terra_fina_pueblo/hogar/` (un `.gltf` + `.bin` por pieza y las tres texturas compartidas).

## Regenerar

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup -P herramientas\terra_fina_hogar\separar_hoja_hogar.py -- [ruta del glb]
& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup -P herramientas\terra_fina_hogar\vista_hogar.py
```

El segundo saca las imágenes en `docs/capturas/terrafina_hogar_2026-12-30/` (no van en git).

## Manchas de la cama

Meshy pintó la cama con tela crema donde no tocaba: en postes, patas y larguero, en los costados y los pies de la manta, y la estrella delantera salía doblada. `reparar_textura_cama.py` lo repinta; `separar_hoja_hogar.py` lo llama al terminar, así que al regenerar no se pierde. Suelto:

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup -P herramientas\terra_fina_hogar\reparar_textura_cama.py -- [ruta del glb] [--depura carpeta]
```

- Lee las texturas originales del GLB y escribe las tres en `hogar/` (el color en PNG). No toca geometría ni UV, y comprueba al final que fuera de lo repintado no cambia ni un téxel.
- Como la cama es una sola malla, cada téxel se clasifica por su posición 3D en madera, tela crema (no se toca) o manta. Se marca el que no tiene el color de su clase y se copia de otro bueno: el simétrico; si no, madera siguiendo la veta y manta tomando los cuadros de la parte de arriba.
- La estrella delantera se calca de la de atrás.
- Las medidas y umbrales son de **esta** cama: si cambia el GLB de Meshy, hay que revisarlos con `--depura`.

## Medidas

La escala es **uniforme**: un solo factor por pieza, nunca se estira un eje. Las otras dos dimensiones salen de la forma que trae Meshy. 1 u = 1,65 m (la jugadora mide 1,0 u). Las medidas son una estimación; se cambian en la tabla `PIEZAS` de arriba del guion.

| Pieza | Medida | Sobre |
|---|---|---|
| `cama_moura` | 1,80 m | el largo |
| `manta_rombos` | 0,70 m | eje mayor en planta |
| `cojin_capitone` | 0,90 m | eje mayor en planta |
| `cesta_asa` | 0,45 m | eje mayor en planta |
| `cesta_ropa` | 0,60 m | eje mayor en planta |
| `saco_grano` | 0,60 m | el alto |
| `hogaza` | 0,32 m | eje mayor en planta |
| `tarta_castanas` | 0,30 m | eje mayor en planta |
| `racimo_uvas` | 0,22 m | eje mayor en planta |

Cada pieza tiene el origen en el centro de la base. La cama mira con el cabecero a −Z; cama, manta y cojín van enderezados, con el eje largo en Z.
