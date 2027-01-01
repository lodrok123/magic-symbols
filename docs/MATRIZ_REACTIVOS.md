# Matriz de reactivos: qué hace cada pieza con cada estímulo

Generado por `herramientas/matriz_reactivos/volcar_matriz.py` a partir de `herramientas/escenario_matriz_reactivos.gd`. **Es una medida, no una opinión**: a cada pieza del nivel de prueba `MuestrarioReactivos` se le lanza una flecha de fuego, de agua y de tierra, se le pulsa E al lado y se le suelta un pulso sin elemento, y se anota qué cambia a los 1,5 s y al final (8 s después del último estímulo). «—» = no cambió nada observable (ni señales, ni estado, ni suelo, ni botín, ni bolsa).

Límites: una sola flecha por pieza (lo que pide dos golpes no se ve), sin hechizos compuestos ni otros glifos, sin viento, hielo ni rayo (no están en la demo), y sin mirar el aspecto (eso es la revisión de Pablo, fase 3 del plan). Para verlo: `tools\Godot_v4.7.2-stable_win64.exe --path . res://escenas/PruebaMuestrarioReactivos.tscn`.

## Resumen

- Piezas medidas: 174 (estímulos: fuego, agua, tierra, E, pulso).
- Reaccionan a **fuego**: 76 de 174.
- Reaccionan a **agua**: 52 de 174.
- Reaccionan a **tierra**: 42 de 174.
- Reaccionan a **E**: 48 de 174.
- Reaccionan a **pulso**: 6 de 174.
- No reaccionan a nada de la demo (42): `l_totem_rayo`, `l_raiz`, `l_cofre`, `l_hierba`, `l_suelo`, `l_placa`, `l_charca`, `pulsador_presencia`, `puerta`, `puerta_reja`, `cofre_llave`, `brote_chispa`, `cristal_escarcha`, `rebusca`, `nenufar`, `espadana`, `mecanismo_pinchos`, `mecanismo_prensa`, `mecanismo_pendulo`, `colgante_cesta`, `colgante_balanza`, `mamoa`, `bloque_piedra`, `bloque_hielo`, `roca_empujable`, `veta`, `receptor`, `vagoneta`, `nivel`, `totem`, `puente_losas`, `mural`, `cable`, `bloque_conductor`, `q_resina_rio`, `q_llama_seca`, `brasas`, `lengua_cuenco`, `puente_tablas`, `ascensor`, `viga_baja`, `vado`.
- Lo que contesta la previsión (`spell_reacts`) no cuadra con lo medido en 34 casos: `l_seto`+agua, `l_tronco`+agua, `l_cuenco`+fuego, `barril`+agua, `barril_pequeno`+agua, `seto`+agua, `seto_mojable`+agua, `arbol`+fuego, `arbol`+tierra, `respiradero`+agua, `colgante_cesta`+fuego, `colgante_cubo`+fuego, `colgante_cubo`+agua, `colgante_balanza`+fuego, `trampa_flechas`+fuego, `trampa_flechas`+tierra, `colgante_cubo_dosis`+fuego, `resina_combustible`+tierra, `tinaja_apaga`+fuego, `q_gas_mecha`+agua, `q_explosion`+agua, `q_cadena_cortada`+agua, `q_cadena_cortada`+tierra, `q_cortafuegos`+agua, `q_tronco_astillado`+agua, `q_incendio`+agua, `q_resina_rio`+fuego, `q_resina_rio`+agua, `q_resina_rio`+tierra, `q_llama_seca`+agua, `brasas`+agua, `lengua_cuenco`+fuego, `lengua_cuenco`+agua, `pasarela_raices`+agua.
- Errores de script durante la medida: 0.

## Tabla

| Pieza (sello) | Tipo | fuego | agua | tierra | E | pulso |
|---|---|---|---|---|---|---|
| `l_seto` | seto | is_lit false → true; estado 0 → 1; señal consumido; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `l_tronco` | tronco | estado 0 → 1; is_lit false → true; señal consumido; botin_en_el_suelo 0 → 1; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | astillado false → true | — | — |
| `l_totem_fuego` | totem | señal activado; activo false → true | — | — | — | — |
| `l_totem_agua` | totem | — | señal activado; activo false → true | — | — | — |
| `l_totem_rayo` | totem | — | — | — | — | — |
| `l_fogata` | fogata | — | señal activado; señal llama; is_lit true → false | — | señal hoguera_abierta | — |
| `l_brasero` | brasero | señal activado; señal llama; is_lit false → true | — | — | — | — |
| `l_seta` | seta | objeto seta → seta_asada | objeto seta → seta_humeda | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `l_flor` | flor | objeto flor_luna → flor_ardiente | objeto flor_luna → flor_rocio | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `l_raiz` | raiz | — | — | — | — | — |
| `l_telarana` | telarana | estado 0 → 1; is_lit false → true; señal consumido; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — | — | — | — |
| `l_setas` | setas | objeto seta → seta_asada | objeto seta → seta_humeda | — | señal recogido; bolsa cambia; recogido_ya false → true | — |
| `l_emisor` | emisor | — | señal conduce_cambio | — | — | — |
| `l_cofre` | cofre | — | — | — | — | — |
| `l_surtidor` | surtidor | — | señal activado; señal agua_llega; usado false → true | — | — | — |
| `l_cuenco` | cuenco | — (dice que reacciona y no cambia nada) | señal activado; usado false → true | — | — | — |
| `l_puerta_goblin` | puerta_goblin | estado 0 → 1; is_lit false → true; señal consumido; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — | — | — | — |
| `l_torre_goblin` | torre_goblin | estado 0 → 1; is_lit false → true; señal consumido; botin_en_el_suelo 0 → 1; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — | — | — | — |
| `l_hierba` | hierba | — | — | — | — | — |
| `l_suelo` | casilla_suelo | — | — | — | — | — |
| `l_placa` | placa | — | — | — | — | — |
| `l_charca` | charca | — | — | — | — | — |
| `pulsador_magia` modo=magia | pulsador | señal pulsado; activo false → true; ruidos 0 → 1; veces 0 → 1 | señal pulsado; activo false → true; ruidos 0 → 1; veces 0 → 1 | señal pulsado; activo false → true; ruidos 0 → 1; veces 0 → 1 | — | — |
| `pulsador_agua` modo=agua | pulsador | — | señal pulsado; activo false → true; veces 0 → 1 | — | — | — |
| `pulsador_presencia` modo=presencia | pulsador | — | — | — | — | — |
| `barril` | barril | encendido false → true; prendio  → hechizo; señal explota | — (dice que reacciona y no cambia nada) | astillado false → true | — | — |
| `barril_pequeno` tam=pequeno | barril | encendido false → true; prendio  → hechizo; señal explota | — (dice que reacciona y no cambia nada) | astillado false → true | en_brazos false → true; se coge en brazos | — |
| `tinaja_fragil` | tinaja_fragil | señal derramada; rota false → true | señal derramada; rota false → true; suelo_mojada false → true | señal derramada; rota false → true; suelo_mojada false → true | — | — |
| `barril_almacen` | barril_almacen | — | — | — | señal cambiado; señal apertura_cambiada; abierto false → true | — |
| `caldera` | caldera | señal calentada; señal cambiado; caliente false → true; señal enfriada | — | señal cambiado; señal danada; abollada false → true | — | — |
| `nexo` | nexo | — | señal cambio; conduce false → true | — | — | — |
| `puerta` | puerta | — | — | — | — | — |
| `puerta_reja` modelo=reja | puerta | — | — | — | — | — |
| `puerta_llave` modelo=llave llave=mr.puerta_llave.llave gasta=no abierto=mr.puerta_llave.puerta | puerta | — | — | — | intentos_sin_llave 0 → 16 | — |
| `brasero` | brasero | señal activado; señal llama; is_lit false → true | — | — | — | — |
| `brasero_cueva` modelo=cueva | brasero | señal activado; señal llama; is_lit false → true | — | — | — | — |
| `brasero_pie` modelo=pie | brasero | señal activado; señal llama; is_lit false → true | — | — | — | — |
| `brasero_pared` modelo=pared dura=6 | brasero | señal activado; señal llama | — | — | — | — |
| `brasero_encendido` encendido=si | brasero | — | señal activado; señal llama; is_lit true → false | — | señal hoguera_abierta | — |
| `seto` | seto | is_lit false → true; estado 0 → 1; señal consumido; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `seto_mojable` mojable=si | seto | is_lit false → true; estado 0 → 1; señal consumido; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `cofre` abierto=mr.cofre.abierto da=oro:5 | cofre | — | — | — | señal abierto; es_abierto false → true; es_cerrado true → false; oro 0 → 5 | — |
| `cofre_llave` abre_si=tener.llave gasta=si abierto=mr.cofre_llave.abierto da=oro:5 | cofre | — | — | — | — | — |
| `cofre_epico` modelo=epico abierto=mr.cofre_epico.abierto da=oro:5 | cofre | — | — | — | señal abierto; es_abierto false → true; es_cerrado true → false | — |
| `muro` golpes=2 | muro | señal calienta; caliente false → true; calentamientos 0 → 1; señal se_enfria | — | recibidos 0 → 1 | oro 5 → 10 | — |
| `muro_termico` termica=si | muro | señal calienta; caliente false → true; calentamientos 0 → 1; señal se_enfria | — | — | — | — |
| `lava` celdas=3,2..3,3 vuelve=10 | lava | — | señal enfriada; señal apagada | — | — | — |
| `seta` | seta | objeto seta → seta_asada | objeto seta → seta_humeda | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `flor` | flor | objeto flor_luna → flor_ardiente | objeto flor_luna → flor_rocio | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `raiz` | raiz | objeto raiz → raiz_cenizas | objeto raiz → raiz_hinchada | objeto raiz → cristal_tierra | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `lavanda` | lavanda | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `bayas` | bayas | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `helecho` | helecho | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `flor_silvestre` | flor_silvestre | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `musgo` | musgo | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `helecho_cueva` | helecho_cueva | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `seta_palida` | seta_palida | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `alga` | alga | objeto alga_cueva → alga_seca | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `basalto` | basalto | — | — | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `tronco_resina` | tronco_resina | objeto resina → ambar | — | — | — | — |
| `ramas` | ramas | objeto corteza → carbon | — | — | — | — |
| `bejin` | bejin | recogido_ya false → true; estallidos 0 → 1 | — | recogido_ya false → true; estallidos 0 → 1 | — | — |
| `brote_chispa` | brote_chispa | — | — | — | — | — |
| `cristal_escarcha` | cristal_escarcha | — | — | — | — | — |
| `rebusca` bioma=bosque | rebusca | — | — | — | — | — |
| `nenufar` | nenufar | — | — | — | — | — |
| `espadana` | espadana | — | — | — | — | — |
| `colmena` | colmena | señal arde; colgada true → false; estado colgada → ardiendo; estado (al final) colgada → quemada | — | señal panal_cae; colgada true → false; botin_en_el_suelo 0 → 1; enjambres 0 → 1; estado colgada → vacia; via_caida  → tierra | — | — |
| `nido` | nido | señal suelta; botin_en_el_suelo 0 → 1; quemas 0 → 1 | — | señal suelta; bolsa cambia; botin_en_el_suelo 0 → 1; sacudidas 0 → 1 | — | — |
| `arbol` modelo=pino | arbol | bolsa cambia (dice que NO reacciona) | — | bolsa cambia (dice que NO reacciona) | — | — |
| `baba` | baba | señal cambio; señal secada; esta_seca false → true | — | — | — | — |
| `baba_seca` seca=si | baba | — | — | señal cambio; señal rota; esta_rota false → true; esta_seca true → false | — | — |
| `condensador` agua=6 capacidad=4 | condensador | señal cambio | — | — | — | — |
| `liquidos` agua=1 aceite=1 salmuera=1 | liquidos | — | señal cambio | — | — | — |
| `bancal_tocon` flag=mr.bancal_tocon.germino modelo=tocon | bancal | — | señal germino; germinado false → true | — | — | — |
| `bancal_surco` flag=mr.bancal_surco.germino modelo=surco dir=n | bancal | — | germinado false → true; señal germino; nudo_abierto false → true; t_nudo_abierto -1 → 481149 | — | — | — |
| `nube_veneno` vida=0 radio=1 | nube_veneno | ardiendo false → true; permanente true → false; señal disipada; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — | — | señal envenenado_a; envenenadas 0 → 59 | — |
| `respiradero` cada=4 vida=3 radio=1 | respiradero | señal prende; ardiendo false → true; señal se_apaga_llama | — (dice que reacciona y no cambia nada) | — | en_aviso false → true | — |
| `mecanismo_pinchos` tipo=pinchos | mecanismo | — | — | — | — | — |
| `mecanismo_prensa` tipo=prensa cada=3 dura=1 | mecanismo | — | — | — | — | — |
| `mecanismo_pendulo` tipo=pendulo dir=e | mecanismo | — | — | — | — | — |
| `mecanismo_roca` tipo=roca dir=n largo=3 cada=4 | mecanismo | — | — | — | golpeando false → true; fase aviso → golpe; fase (al final) aviso → recuperacion | — |
| `colgante_contrapeso` tipo=contrapeso lado=n | colgante | is_lit false → true; señal tira; tirando false → true; suelto false → true | — | — | — | — |
| `colgante_cesta` tipo=cesta pide=2 lado=n | colgante | — (dice que reacciona y no cambia nada) | — | — | — | — |
| `colgante_cubo` tipo=cubo pide=2 gotea=6 lado=n | colgante | — (dice que reacciona y no cambia nada) | señal tira; señal suelta (dice que NO reacciona) | — | — | — |
| `colgante_balanza` tipo=balanza en=5,3 lado=n | colgante | — (dice que reacciona y no cambia nada) | — | — | — | — |
| `mamoa` | mamoa | — | — | — | — | — |
| `atril` pagina=fuego+linea_x permite=fuego sala=1,1..5,5 hasta=mr.atril.limpio | atril | — | — | — | señal presto; veces 0 → 1; señal recogido; ultimo_motivo  → sala | — |
| `jarron` | jarron | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `jarron_resina` contenido=resina | jarron | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `jarron_agua` contenido=agua | jarron | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; suelo_mojada false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; suelo_mojada false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `jarron_baba` contenido=baba | jarron | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `jarron_humo` contenido=humo | jarron | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → nada; efecto_aplicado 0 → 1; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `jarron_anfora` modelo=anfora_asas_a | jarron | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `caja` | caja | señal arde; ardiendo false → true; señal roto; roto_ya false → true; botin_efectivo  → oro; quemada false → true; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `caja_pequena` pequena=si | caja | señal arde; ardiendo false → true; señal roto; roto_ya false → true; botin_efectivo  → oro; quemada false → true; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | señal roto; roto_ya false → true; botin_efectivo  → oro; tabla_usada  → jarron_bosque; zona  → bosque | en_brazos false → true; se coge en brazos | — |
| `bloque_piedra` material=piedra | bloque | — | — | — | — | — |
| `bloque_hielo` material=hielo | bloque | — | — | — | — | — |
| `roca_empujable` | roca_empujable | — | — | — | — | — |
| `roca_magma` variante=magma | roca_empujable | — | — | — | quemaduras 0 → 4 | — |
| `guardian` en=1,3+5,3 | guardian | señal levanta; levantadas 0 → 1; ultimo_elemento  → fuego | señal levanta; levantadas 0 → 1; ultimo_elemento  → agua | señal levanta; levantadas 0 → 1; ultimo_elemento  → tierra | — | — |
| `cristal` cada=0 | cristal | señal late; golpes_recibidos 0 → 1; latidos 0 → 1 | señal late; golpes_recibidos 0 → 1; latidos 0 → 1 | señal late; golpes_recibidos 0 → 1; latidos 0 → 1 | — | — |
| `veta` celdas=3,3..4,3 | veta | — | — | — | — | — |
| `receptor` elemento=fuego | receptor | — | — | — | — | — |
| `prisma` dir=o | prisma | señal gira; dir o → n; giros 0 → 1 | señal gira; dir o → n; giros 0 → 1 | señal gira; dir o → n; giros 0 → 1 | señal gira; dir o → n; giros 0 → 1 | señal emite; emisiones 0 → 1 |
| `geoda` | geoda | — | — | — | — | señal explota; explotada false → true; botin_en_el_suelo 0 → 1; pulsos_recibidos 0 → 1 |
| `estalagmita` cae=s | estalagmita | — | — | — | — | pulsos_recibidos 0 → 1 |
| `columna` golpes=2 cae=n | columna | — | — | — | — | pulsos_recibidos 0 → 1; recibidos 0 → 1 |
| `estatuas` celdas=1,1+3,1+5,1 secuencia=fuego,agua,tierra flag=mr.estatuas.hecha | estatuas | — | — | — | — | señal falla; fallos 0 → 1 |
| `pared_hueca` flag=mr.pared_hueca.abierta mira=s | pared_hueca | — | — | — | — | señal eco; señal abierto; abierta false → true; pieza_visible true → false; ecos 0 → 1; ultimo_pulso_propio false → true |
| `vagoneta` rieles=3,1..3,3 | vagoneta | — | — | — | — | — |
| `aguja` a=o b=e tronco=s | aguja | — | — | — | señal cambia; en_b false → true; cambios 0 → 1; tramo_giros 0 → 1 | — |
| `compuerta` abre_con=fuego vertical=no | compuerta | señal cambio; abierta false → true; agua false → true | — | — | — | — |
| `molino` umbral=0.3 | molino | — | agua false → true; señal girando; enganches 1 → 3; sueltas 0 → 2 | — | — | — |
| `nivel` objetivo=0.45 | nivel | — | — | — | — | — |
| `tinaja` canal=2,3 | tinaja | — | señal activado; señal agua_llega; usado false → true | — | — | — |
| `totem` | totem | — | — | — | — | — |
| `emisor` | emisor | — | señal descarga; n_descarga 0 → 6 | — | — | — |
| `balsa` ruta=3,1+4,1+4,2+4,3 cofre=balsa_cf calado=0.5 vel=1.5 | balsa | — | señal a_flote; flota false → true; varada false → true | — | — | — |
| `puente_losas` celdas=3,3+3,2 | puente | — | — | — | — | — |
| `puente_barro` celdas=3,3+3,2 estilo=barro | puente | señal losa_lista; señal completo; tendido false → true; agua true → false; letra ~ → b; estado 1 → 2 | estado 1 → 0 | — | — | — |
| `puente_arde` celdas=3,3+3,2 arde=si | puente | — | señal completo; tendido false → true | — | — | — |
| `puente_raices` celdas=3,3+3,2 estilo=raices tendido_si=flag.mr.puente_raices.germino | puente | — | tendido false → true; señal losa_lista; señal completo | — | — | — |
| `puente_zarcillos` celdas=3,3+3,2 estilo=zarcillos dir=n tendido_si=flag.mr.puente_zarcillos.germino | puente | — | señal losa_lista; señal completo; tendido false → true; anclaje_cerrado false → true | — | — | — |
| `cuerda` sostiene=cuerda_k | cuerda | señal ardiendo_cambio; is_lit false → true; estado 0 → 1; señal rota; rota_ya false → true; estado (al final) 0 → 2 | — | — | — | — |
| `trampa_dragon` mira=e ciclo=90,1 alcance=4 | trampa_dragon | — | señal apagada; activa true → false; señal encendida_otra_vez; señal escupe; escupidas 3 → 4 | — | señal escupe; escupidas 3 → 4 | — |
| `trampa_flechas` mira=e cada=1 alcance=4 elemento=ninguno | trampa_flechas | en_aviso true → false (dice que NO reacciona) | señal apagada; activa true → false; en_aviso true → false; señal encendida_otra_vez | en_aviso true → false (dice que NO reacciona) | en_aviso false → true | — |
| `mural` de=5,3+3,0+1,3 flag=mr.mural.limpio | mural | — | — | — | — | — |
| `secuencia` de=5,3+3,0+1,3 flag=mr.secuencia.hecha | secuencia | señal acierta; aciertos 0 → 1; paso 0 → 1 | — | — | — | — |
| `contador` de=3,1 | contador | señal cambio; señal todos; completo false → true; encendidos 0 → 1 | — | — | — | — |
| `vena` largo=4 dir=e | vena | señal empezo; corriendo false → true; señal llena; llena_ya false → true | señal empezo; corriendo false → true; señal llena; llena_ya false → true | señal empezo; corriendo false → true; señal llena; llena_ya false → true | — | — |
| `tintero` vena=tintero_v glifo=haz abierto=mr.tintero.escrito | tintero | — | — | — | pidiendo false → true; señal lleno; señal escrito; escrito_ya false → true; esta_lleno false → true | — |
| `arbol_talable` modelo=pino talable=si | arbol | — | — | golpes 0 → 1 | — | — |
| `brote` planta=bayas crece=6 | brote | — | señal regado; estado  → regado; riegos 0 → 1; señal maduro; estado (al final)  → maduro | — | — | — |
| `colgante_cubo_dosis` tipo=cubo pide=2 dosis=3 lado=n flag=mr.cubo_dosis.hecho | colgante | — (dice que reacciona y no cambia nada) | dosis_dadas 0 → 1 | — | — | — |
| `cable` hasta=5,3 | cable | — | — | — | — | — |
| `bloque_conductor` conductor=si | bloque | — | — | — | — | — |
| `molino_partes` hechizo=si partes=si | molino | — | señal girando; activo false → true; enganches 0 → 1; ultima_parte  → palas; sueltas 0 → 1 | — | — | — |
| `tocon_rebrota` modelo=pino talable=si rebrota=8 | arbol | — | — | golpes 0 → 1 | — | — |
| `tinaja_vuelca` canal=4,3+3,4 vuelca=si | tinaja | — | señal activado; señal agua_llega; usado false → true | señal volcada; lado e → s; vuelcos 0 → 1 | — | — |
| `nido_fuego` | nido | señal suelta; botin_en_el_suelo 0 → 1; quemas 0 → 1 | — | señal suelta; botin_en_el_suelo 0 → 1; sacudidas 0 → 1 | — | — |
| `resina_combustible` | tronco_resina | bolsa cambia; objeto resina → ambar; botin_en_el_suelo 0 → 1; prendidos 0 → 2 | — | bolsa cambia (dice que NO reacciona) | — | — |
| `caldera_niebla` niebla=si | caldera | señal calentada; señal cambiado; caliente false → true; señal enfriada | — | señal cambiado; señal danada; abollada false → true | — | — |
| `seta_riego` riego=6 | seta | objeto seta → seta_asada | objeto seta → seta_humeda | — | señal recogido; recogido_ya false → true; bolsa cambia | — |
| `tronco_flota` modelo=pino talable=si | arbol | — | — | golpes 0 → 1 | — | — |
| `comida_asada` | nido | señal suelta; botin_en_el_suelo 0 → 1; quemas 0 → 1 | — | señal suelta; botin_en_el_suelo 0 → 1; sacudidas 0 → 1 | — | — |
| `tinaja_apaga` vuelca=si | tinaja | bolsa cambia (dice que NO reacciona) | señal activado; señal agua_llega; usado false → true | señal volcada; lado e → s; bolsa cambia; vuelcos 0 → 1 | — | — |
| `q_gas_mecha` vida=600 radio=2.1 | nube_veneno | señal disipada; botin_en_el_suelo 0 → 2; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `q_explosion` | barril | encendido false → true; prendio  → hechizo; señal explota; botin_en_el_suelo 0 → 2 | — (dice que reacciona y no cambia nada) | astillado false → true | — | — |
| `q_cadena_cortada` | barril | señal explota | — (dice que reacciona y no cambia nada) | — (dice que reacciona y no cambia nada) | — | — |
| `q_choque_muro` golpes=2 | muro | señal calienta; caliente false → true; calentamientos 0 → 1; señal se_enfria | — | recibidos 0 → 1 | — | — |
| `q_choque_tinaja` golpes=2 | muro | señal calienta; caliente false → true; calentamientos 0 → 1; señal se_enfria | — | recibidos 0 → 1 | — | — |
| `q_cortafuegos` | seto | is_lit false → true; estado 0 → 1; señal consumido; botin_en_el_suelo 0 → 1; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `q_tronco_astillado` | tronco | estado 0 → 1; is_lit false → true; señal consumido; botin_en_el_suelo 0 → 1; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | astillado false → true | — | — |
| `q_incendio` | seto | is_lit false → true; estado 0 → 1; señal consumido; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `q_resina_rio` contenido=resina | jarron | — (dice que reacciona y no cambia nada) | — (dice que reacciona y no cambia nada) | — (dice que reacciona y no cambia nada) | — | — |
| `q_inundacion` encendido=si | brasero | — | señal activado; señal llama; is_lit true → false | — | señal hoguera_abierta | — |
| `q_apagar` | ramas | objeto corteza → carbon | — | — | — | — |
| `q_gas_lavado` vida=600 radio=1.6 | nube_veneno | ardiendo false → true; señal disipada; pieza_en_el_mundo true → false; pieza_visible true → (nada) | señal disipada; pieza_en_el_mundo true → false; pieza_visible true → (nada) | — | señal envenenado_a; envenenadas 0 → 59 | — |
| `q_bejin` | bejin | recogido_ya false → true; estallidos 0 → 1 | — | recogido_ya false → true; estallidos 0 → 1 | — | — |
| `q_vapor` encendido=si | brasero | — | señal activado; señal llama; is_lit true → false | — | señal hoguera_abierta | — |
| `q_llama_seca` encendido=si | brasero | — | — (dice que reacciona y no cambia nada) | — | — | — |
| `brasas` celdas=3,3..4,3 | brasas | — | — (dice que reacciona y no cambia nada) | — | — | — |
| `lengua_pez` tipo=pez reja=lengua_pez_rj flag=mr.lengua_pez.puerta | lengua | señal cambio; suelta false → true | — | — | — | — |
| `lengua_cuenco` tipo=cuenco reja=lengua_cuenco_rj flag=mr.lengua_cuenco.puerta | lengua | — (dice que reacciona y no cambia nada) | — (dice que reacciona y no cambia nada) | — | — | — |
| `pasarela_raices` celdas=3,3+3,2 raices=2,1..4,1 flag=mr.pasarela_raices.raices | pasarela_raices | quemadas false → true; caidas_totales 0 → 2 | — (dice que reacciona y no cambia nada) | — | — | — |
| `puente_tablas` celdas=3,3+3,2 margen=0.2 | puente_tablas | — | — | — | — | — |
| `mazo_colgado` | mazo_colgado | señal caido_ahora; caido false → true | — | señal golpea; eje (1, 0) → (0, -1); golpes 0 → 1 | — | — |
| `torno` molino=torno_mol pide=2 ayuda=1 lado=n | torno | — | — | señal cuna; puesta_cuna false → true | señal marcha; lenta false → true; cambios 0 → 1; puede false → true | — |
| `ascensor` plato=3,4 pide=1 niveles=2 vel=0.6 | ascensor | — | — | — | — | — |
| `viga_baja` eje=z | viga_baja | — | — | — | — | — |
| `vado` | vado | — | — | — | — | — |
| `pnj` quien=guardia nombre=Guardia mira=s dice=Alto. | pnj | — | — | — | señal leida; ultimo  → Alto.; veces 0 → 1 | — |
| `nota` titulo=Apunte flag=mr.nota.leida texto=Una_nota_de_prueba. | nota | — | — | — | señal leida; ultimo  → Una nota de prueba.; veces 0 → 1 | — |

## Tipos de pieza que no se miden aquí

- `cuenca`: solo datos del agua (sin nodo): se mide con nivel, compuerta, molino y balsa.
- `manantial`: solo datos del agua (sin nodo): se mide con compuerta y molino.
- `decorado`: adorno sin mecánica.
- `muestrario`: sala de muestra de piezas de arte, sin mecánica.
- `rostro`: pieza de escenario (rostro de Giamonios), sin reacción a hechizos.
- `entrada`: punto de llegada del nivel.
- `salida`: cambia de nivel: no se puede usar dentro de la prueba.
- `zona_recolectables`: sortea recolectables que ya se miden uno a uno.
- `vigia`: lógica de sala: depende de enemigos.
- `cerrojo`: lógica de sala: depende de enemigos.
- `limo`: enemigo (hoja Enemigos).
- `golem`: enemigo (hoja Enemigos).
- `gatopedro`: enemigo (hoja Enemigos).
- `sal`: pieza del Gatipedro (la prueba prueba_gatipedro_habilidades la mide).
- `jaula`: pieza del Gatipedro: solo la usa el gato en pánico.
- `goblin_escudo`: enemigo (hoja Enemigos).
- `goblin`: enemigo (hoja Enemigos).
- `goblin_coraza`: enemigo (hoja Enemigos).
- `chaman`: enemigo (hoja Enemigos).
- `asesino`: enemigo (hoja Enemigos).
- `loberno`: enemigo (hoja Enemigos).
- `elemental_jefe`: jefe (hoja Enemigos).
- `mouro`: enemigo (hoja Enemigos).
- `compana`: enemigo (hoja Enemigos).
- `dragon_jefe`: jefe de pruebas (hoja Enemigos).
- `verraco`: enemigo (hoja Enemigos).
- `coca`: jefe (hoja Enemigos).
- `hondero`: enemigo (hoja Enemigos).
- `druida`: enemigo (hoja Enemigos).
- `logica`: solo combina señales de otras piezas (puertas y/o/no), sin reacción a hechizos.
- `adorno_go`: atrezo de Gondemunde sin mecánica.

## Piezas que cambian solas (control sin estímulo)

La jugadora llega al sello y no hace nada. Lo que cambia aquí lo mueve el tiempo o su presencia, y está descontado de la tabla.

- `respiradero`: senal:exhala, vars:exhalaciones.
- `mecanismo_prensa`: cond:golpeando, senal:golpea, vars:_baja_sonada, vars:fase.
- `mecanismo_pendulo`: cond:golpeando, senal:golpea, vars:fase.
- `mecanismo_roca`: senal:golpea.
- `pared_hueca`: vars:_cerca, vars:avisos.
- `trampa_dragon`: senal:calla, vars:fase, vars:golpes_jugadora, vars:lanzamientos, vars:ticks, vars:ticks_en_fuego.
- `trampa_flechas`: senal:dispara, vars:disparos, vars:lanzamientos.
- `cable`: senal:pulso, vars:pulsos.

## Lo que falta por medir

- Lo que no va por pieza de mapa (enredadera, flotador, tronco del estanque, tronco-puente, cofre mágico, animales): no está en el muestrario todavía.
