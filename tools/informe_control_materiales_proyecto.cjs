const fs=require('node:fs'),path=require('node:path');
const raiz=path.resolve(__dirname,'..'),salida=path.join(raiz,'output/control_materiales_proyecto_2026-12-02');
const m=JSON.parse(fs.readFileSync(path.join(salida,'mediciones.json')));
const auditoria=JSON.parse(fs.readFileSync(path.join(salida,'auditoria_recursos.json')));
if(m.fallos||m.mediciones.length!==18||m.mediciones.some(x=>!x.estado_intacto||!x.geometria_intacta||!x.resolucion_coherente||x.recursos.recursos_externos_norn))throw Error('Medición no válida para informe final');
const media=(x,k,c)=>{const a=x.vueltas.filter(v=>v.variante===k).map(v=>v[c]).filter(v=>v>=0);return a.length?a.reduce((s,n)=>s+n,0)/a.length:null;};
const resumen=m.mediciones.map(x=>({caso:x.caso,carga:x.carga_visual,gpu_a:media(x,'A','gpu_ms_p50'),gpu_b:media(x,'B','gpu_ms_p50'),cpu_a:media(x,'A','cpu_ms_p50'),cpu_b:media(x,'B','cpu_ms_p50'),gpu_a_rango:x.vueltas.filter(v=>v.variante==='A').map(v=>v.gpu_ms_p50),gpu_b_rango:x.vueltas.filter(v=>v.variante==='B').map(v=>v.gpu_ms_p50),llamadas_a:media(x,'A','llamadas_p50'),llamadas_b:media(x,'B','llamadas_p50')}));
const numero=n=>n===null?'n/d':n.toFixed(3);
const tabla=['| Caso | Copias | GPU A ms | GPU B ms | B − A ms |','|---|---:|---:|---:|---:|',...resumen.map(x=>`| ${x.caso} | ${x.carga} | ${numero(x.gpu_a)} | ${numero(x.gpu_b)} | ${numero(x.gpu_b-x.gpu_a)} |`)].join('\n');
const textos={agua_origen:'Agua en caldera; receptor vacío.',agua_receptor:'Origen parcialmente vacío y pila receptora llena.',mezcla:'Mezcla con aceite en superficie.',aceite_separado:'Agua visible y aceite recogido en el frasco.',baba:'Malla de baba y paleta verde actuales.',tapon:'Tapón greedy y su color actual.',escombro:'Tres fragmentos conservados.',vapor:'Mismo campo 3D estático, textura y 16 muestras; extinción y color igualados.',hoja_vapor:'Misma hoja propia vapor.png, cuadro 8 de 6×4, misma geometría y opacidad.'};
const doc=`# Prueba controlada con recursos del juego

Abrir **E:\\magic-symbols\\PRUEBA_CONTROLADA_GODOT.cmd**. [Comparador visual e informe](CONTROL_RECURSOS_JUEGO_2026-12-02.html).

A utiliza la base actual. B prueba las fórmulas adaptadas con paleta y recursos del proyecto. Ninguna muestra necesita leer las texturas originales de Norn. La prueba permanece aislada del patio y de la campaña.

## Condiciones

- Nueve casos y dos cargas: una muestra y nueve copias visuales. Se conserva el inventario de una muestra; las copias no añaden materia.
- Misma geometría y transformaciones, cámara, luz, valores de materia, recurso de densidad y reloj visual 1.25 s dentro de cada comparación A/B. Un único montaje cambia materiales sin reconstruir mallas.
- Orden A–B–B–A. Pasada previa de todos los shaders; cada vuelta calienta al menos 120 fotogramas y 300 ms, y después toma 240 muestras. Interfaz oculta, VSync desactivado durante la medida.
- Se desactiva el escalado de interfaz del juego para fijar píxeles 1:1: imagen, viewport lógico y tamaño declarado de textura coinciden en 1600×1000, comprobado en las dieciocho condiciones.
- Tiempos CPU/GPU del viewport por las consultas de RenderingServer. El intervalo entre procesos se registra por separado: no es tiempo GPU. -1 significa contador no disponible.
- La tabla usa la media de las dos medianas de cada variante; no es la mediana de todos los fotogramas juntos. Los registros incluyen P95 por vuelta y los valores CPU.
- Nueve copias se muestran con una cámara más abierta: mide otra composición, no nueve veces el mismo coste de píxel. Solo comparar A con B dentro de la misma carga.

## Recursos

Se reutilizan los métodos de dibujo de objetos/material_puzle_3d.gd en una subclase del banco que omite registro de campaña, colisiones y reacciones. Caldera abollada, pila de ofrenda, frasco de aceite, sus texturas de materiales, baba y mallas greedy del juego, ruido T_Noise_Wf4/T_Noise_W5i y hoja art/fx/vapor.png. Campo de gas propio compartido por ambas variantes, sin transporte durante el muestreo. Su coste de simulación y subidas dinámicas no está medido aquí.

En B se conserva la paleta propia: no se usa el naranja de Sticky ni la hoja Epic Toon FX. El agua procedural no necesita las texturas de ruido que sí usa A; ambas variantes utilizan los mismos recipientes y la misma geometría de contenido. En la hoja se usa exactamente la misma textura y cuadro en ambas.

No se genera arte nuevo ni se modifican los assets compartidos. La auditoría enumera las rutas reales de texturas/modelos y SHA256 del código shader; las texturas de campo sin archivo se identifican como generadas. No se toca Partida.mundo ni el guardado.

## Resultado medido

Motor ${m.motor.string}; ${m.metodo}; ${m.gpu}. Una ejecución exploratoria en esta máquina, no un presupuesto de una partida completa.

${tabla}

Las diferencias pequeñas deben contrastarse con el rango de las dos vueltas y el P95 de los registros. No se concluye una mejora global por sustituir shaders. La propuesta requiere decidir visualmente si el nuevo brillo/ruido aporta valor y perfilar después dentro del nivel con simulación y actores.

Las pasadas iniciales se conservaron como diagnóstico: hubo variación de arranque y se detectó una diferencia entre escalado lógico y tamaño declarado de textura. Se repitió con calentamiento mínimo y escalado desactivado; solo medicion_verificada.log / mediciones.json corresponden al protocolo final.

## Entrega y comprobación

Escena: escenas/ControlMaterialesProyecto.tscn; controlador escenas/control_materiales_proyecto.gd; materiales del banco presentacion/elementos/control_proyecto.gd. El tiempo se congela en copias locales de shaders expandidos, sin cambiar los originales.

Prueba sin ventana: herramientas/prueba_control_materiales_proyecto.gd, 47 comprobaciones sin fallos. Comprueba ida/vuelta A/B sin cambiar cámara/estado/geometría, carga x9, balance de materia, recursos propios y ausencia de cambios en el registro de campaña. Benchmark herramientas/medir_control_materiales_proyecto.gd: 18 condiciones, 17.280 muestras medidas, estado/geometría/resolución intactos y salida sin fallos. Dieciocho capturas PNG (A/B de nueve casos). Sin errores de script/shader en los registros finales.

Logs y JSON en output/control_materiales_proyecto_2026-12-02; capturas en docs/capturas/control_materiales_proyecto_2026-12-02. El botón «Medir caso A/B» escribe medicion_interactiva.json sin sobrescribir mediciones.json. Los botones y F8 alternan las variantes. No se cambia el material predeterminado del juego. Sin commit ni push.
`;
fs.writeFileSync(path.join(raiz,'docs/CONTROL_RECURSOS_JUEGO_2026-12-02.md'),doc);
const datos=JSON.stringify({motor:m.motor.string,gpu:m.gpu,resumen,auditoria,textos}).replaceAll('<','\\u003c');
const html=`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Prueba controlada · recursos del juego</title><style>body{font:17px/1.5 system-ui;background:#14202b;color:#edf4f6;max-width:1250px;margin:auto;padding:28px}a{color:#8edcec}.aviso{background:#243440;padding:18px;border-left:4px solid #8edcec}select{font:inherit;padding:8px;background:#243440;color:white;border:1px solid #8ba1af;border-radius:6px}.imagen{position:relative;width:100%;aspect-ratio:1.6;background:#68756d;margin:20px 0}.imagen img{position:absolute;width:100%;height:100%;object-fit:contain;inset:0}.etiquetas{display:flex;justify-content:space-between;font-weight:bold}input{width:100%}table{border-collapse:collapse;width:100%;font-size:14px}td,th{padding:9px;border-bottom:1px solid #4a5b68;text-align:right}td:first-child,th:first-child{text-align:left}pre{white-space:pre-wrap;overflow-wrap:anywhere;font-size:12px}summary{cursor:pointer}h2{margin-top:35px}</style>
<h1>Prueba controlada con nuestros recursos</h1><p>Abre <b>E:\\magic-symbols\\PRUEBA_CONTROLADA_GODOT.cmd</b>. Nueve casos, F8 o botones A/B y carga visual de una o nueve muestras.</p><p class="aviso">A: base actual. B: fórmulas adaptadas con nuestros colores y recursos. Misma geometría, cámara, cantidades y reloj congelado. Sin texturas de Norn. Banco aislado: no es una partida completa.</p>
<h2>Comparar aspecto</h2><select id="caso" aria-label="Caso"></select><p id="nota"></p><div class="etiquetas"><span>A · Actual</span><span>B · Propuesta propia</span></div><div class="imagen"><img id="a" alt="Base actual"><img id="b" alt="Propuesta con recursos propios" style="clip-path:inset(0 0 0 50%)"></div><label>Arrastra para comparar la misma imagen: <input id="corte" type="range" min="0" max="100" value="50"></label>
<h2>Tiempos GPU del viewport</h2><p id="equipo"></p><p>Media de dos medianas por variante, en milisegundos. Una ejecución; las diferencias pequeñas pueden ser ruido. Nueve copias usan una cámara más abierta: comparar A/B en cada carga, no interpretar como escalado lineal.</p><table><thead><tr><th>Caso</th><th>Copias</th><th>A ms</th><th>B ms</th><th>B − A ms</th></tr></thead><tbody id="tabla"></tbody></table><details><summary>Rangos por vuelta, CPU y recursos auditados</summary><pre id="datos"></pre></details><p>Protocolo: 1600×1000 a escala 1:1; ABBA; pasada previa, mínimo 120 fotogramas y 300 ms de calentamiento por vuelta, 240 muestras; interfaz oculta. Sin transporte de gas ni jugabilidad durante el muestreo.</p><p><a href="CONTROL_RECURSOS_JUEGO_2026-12-02.md">Alcance, recursos y validación</a> · <a href="../output/control_materiales_proyecto_2026-12-02/mediciones.json">Mediciones originales</a> · <a href="../output/control_materiales_proyecto_2026-12-02/auditoria_recursos.json">Auditoría de recursos</a></p>
<script>const datos=${datos};const s=document.querySelector('#caso');for(const c of Object.keys(datos.textos)){const o=document.createElement('option');o.value=c;o.textContent=c.replaceAll('_',' ');s.append(o);}function pintar(){const c=s.value;document.querySelector('#a').src='capturas/control_materiales_proyecto_2026-12-02/'+c+'_A.png';document.querySelector('#b').src='capturas/control_materiales_proyecto_2026-12-02/'+c+'_B.png';document.querySelector('#nota').textContent=datos.textos[c];}s.onchange=pintar;pintar();document.querySelector('#corte').oninput=e=>document.querySelector('#b').style.clipPath='inset(0 0 0 '+e.target.value+'%)';const n=x=>x===null?'n/d':x.toFixed(3);document.querySelector('#equipo').textContent=datos.motor+' · '+datos.gpu;document.querySelector('#tabla').innerHTML=datos.resumen.map(x=>'<tr><td>'+x.caso.replaceAll('_',' ')+'</td><td>'+x.carga+'</td><td>'+n(x.gpu_a)+'</td><td>'+n(x.gpu_b)+'</td><td>'+n(x.gpu_b-x.gpu_a)+'</td></tr>').join('');document.querySelector('#datos').textContent=JSON.stringify(datos,null,2);</script></html>`;
fs.writeFileSync(path.join(raiz,'docs/CONTROL_RECURSOS_JUEGO_2026-12-02.html'),html);
fs.writeFileSync(path.join(salida,'resumen.json'),JSON.stringify(resumen,null,2));
console.log(JSON.stringify({casos:resumen.length,fallos:m.fallos,resoluciones:[...new Set(m.mediciones.map(x=>x.resolucion_render))],resumen:resumen.filter(x=>x.carga===1)},null,2));
