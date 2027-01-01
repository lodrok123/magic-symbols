# Cantero: el primer kit por oficio (1/1/2027)

Lámina de Pablo (`lamina_cantero_v1.png`): a la izquierda la referencia de cómo debe quedar, a la derecha las piezas sueltas.

- `lote_piezas.png`: el panel de las piezas, recortado y ampliado ×2,5. Es lo que se mandó a Meshy.
- `cantero_lote_meshy.glb`: **las seis piezas en un solo modelo** (una generación, 30 créditos), con la malla densa que da Meshy sin
  rehacer: 1,7 millones de triángulos. Pablo: «genera por lotes como has hecho con otros assets. Hazlo con muchos polígonos para no
  perder detalle y después quitamos nosotros los polígonos optimizando».
- `cantero_lote_vistas.png`: cada pieza de frente, tres cuartos, espalda, desde arriba y desde abajo. Todas salen huecas.

Para volver a partir el lote en un `.glb` por pieza (túnica 468 k triángulos, cinturón 304 k, pantalón 207 k, cada bota 168 k, cada
brazal 117 k, piedra 156 k):

    python3 arte/meshy/separar_lamina.py arte/meshy/entrada/cantero/cantero_lote_meshy.glb <carpeta> \
        --lamina arte/meshy/entrada/cantero/lote_piezas_fondo_blanco.png \
        --ids tunica,cinturon,pantalon,bota_a,bota_b,brazal_a,brazal_b,piedra

(`separar_lamina.py` busca las piezas sobre fondo blanco: por eso la copia de la lámina con el fondo crema pasado a blanco.)
