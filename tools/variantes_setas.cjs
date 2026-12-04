/* Empaqueta variantes no destructivas y galería; no modifica la partida.
 * --preparar: escenas/manifest; sin argumento: exige capturas y crea galería. */
const fs=require('node:fs'),path=require('node:path');
const raiz=path.resolve(__dirname,'..'),arte='arte/variantes_ingredientes_2026-12-01/setas',doc='docs/variantes_setas_2026-12-01';
const variantes=[
 ['seta','Seta normal','',.55,0,'Base original sin sustituir el material.'],
 ['seta_asada','Seta asada','asada',.48,0,'Tostado y zonas chamuscadas en el albedo.'],
 ['seta_humeda','Seta empapada','humeda',.12,0,'Sombrero azul y material húmedo. Las gotas del albedo no sobresalen de la superficie.'],
 ['seta_helada','Seta helada','helada',.24,0,'Escarcha y venas de hielo en superficie; no se añade una cubierta gruesa ni carámbanos.'],
 ['seta_electrificada','Seta electrificada','electrificada',.30,1,'Sombrero pizarra y fisuras doradas; emisión limitada por máscara de color.'],
 ['esporas','Esporas','palida',.40,0,'Muestra de la seta emisora crema con partículas blancas estáticas. Resultado de inventario 2D; no nueva malla de ingrediente.'],
 ['seta_resonante','Seta resonante','resonante',.26,2,'Sombrero violeta, anillos cian con emisión contenida.'],
 ['esporas_luminosas','Esporas luminosas','resonante',.26,2,'Fuente resonante con pequeños orbes cian estáticos sobre los sombreros. No se simula la reacción completa.'],
 ['seta_cristalizada','Seta cristalizada','cristalizada',.18,0,'Superficie violeta facetada; la geometría y silueta se conservan, sin cristales salientes.'],
 ['seta_palida','Seta pálida','palida',.40,0,'Sombrero marfil y manchas oliva.']
].map(([id,nombre,textura,rugosidad,luz,nota],i)=>({id,nombre,textura,rugosidad,luz,nota,fila:Math.floor(i/5)+1,columna:i%5+1}));
fs.mkdirSync(path.join(raiz,doc,'imagenes'),{recursive:true});
for(const v of variantes){
 v.ruta_captura='res://arte/piezas/setas_rojas.tscn';
 if(v.textura){
  v.ruta_textura=arte+'/texturas/'+v.textura+'_v1.png';
  if(!fs.existsSync(path.join(raiz,v.ruta_textura)))throw Error('Falta '+v.ruta_textura);
  v.escena=arte+'/'+v.id+'_v1.tscn';v.ruta_captura='res://'+v.escena;
  fs.writeFileSync(path.join(raiz,v.escena),`[gd_scene load_steps=3 format=3]\n[ext_resource type="PackedScene" path="res://arte/piezas/setas_rojas.tscn" id="1"]\n[ext_resource type="Script" path="res://${arte}/material_variante.gd" id="2"]\n[node name="${v.id}" instance=ExtResource("1")]\nscript = ExtResource("2")\ntextura = "res://${v.ruta_textura}"\nrugosidad = ${v.rugosidad}\ngrietas_electricas = ${v.luz===1}\nresonancia = ${v.luz===2}\nesporas = ${v.id==='esporas'}\nesporas_luminosas = ${v.id==='esporas_luminosas'}\n`);
 }
 v.solo_3d=true;
}
fs.writeFileSync(path.join(raiz,doc,'manifest.json'),JSON.stringify(variantes,null,2));
fs.writeFileSync(path.join(raiz,arte,'variantes.json'),JSON.stringify(variantes,null,2));
if(process.argv.includes('--preparar')){console.log('10 estados preparados; 7 texturas distintas y geometría original compartida.');process.exit(0);}
const capturas=JSON.parse(fs.readFileSync(path.join(raiz,doc,'capturas.json'),'utf8'));
for(const v of variantes)if(!capturas.find(c=>c.id===v.id)?.captura_3d)throw Error('Falta captura: '+v.id);
const e=x=>String(x).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const lamina='arte/laminas/ingredientes_2d_2026-12-01/01_hongos_glossy_3d_v2.png';
const html=`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Variantes 3D de setas</title><style>*{box-sizing:border-box}body{margin:0;background:#f1eee5;color:#2c3932;font:15px/1.5 system-ui}header{padding:30px;background:#203e34;color:white}main{max-width:1400px;margin:auto;padding:24px}.nota{padding:18px;background:white;border-left:4px solid #9cad81;margin:16px 0}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px}article{background:white;border:1px solid #d5dccf;border-radius:12px;overflow:hidden;scroll-margin-top:20px}.fotos{display:grid;grid-template-columns:1fr 1fr}.fotos img{display:block;width:100%;aspect-ratio:0.8;object-fit:contain;background:#eeeae0}.icono{display:block;aspect-ratio:0.8;background-image:url('../${lamina}');background-size:500% 200%;background-repeat:no-repeat;background-color:#e4e6dc}.pie,.info{padding:16px}h2{font-size:21px;margin:0 0 8px}a{color:#3f6b4c}code{font-size:12px;overflow-wrap:anywhere}button{font:inherit;padding:8px;cursor:pointer}@media(max-width:750px){.grid{grid-template-columns:1fr}}</style><header><small>MAGIC SYMBOLS · PRIMER LOTE DE VARIANTES</small><h1>La misma base, diez estados de seta</h1><p>7 texturas UV editadas, materiales por variante y capturas reales de Godot. Las escenas originales se conservan.</p></header><main><div class="nota"><b>Izquierda: referencia 2D. Derecha: el modelo 3D con su material nuevo.</b> Se reutilizan malla y UV de setas_rojas. Las esporas se muestran como feedback de la fuente, no como nuevos objetos físicos. No se ha conectado este lote a la recogida ni se han sustituido los recursos del juego.</div><div class="nota">Alcance: textura/albedo, rugosidad, normales originales y emisión controlada. Las escamas de hielo, facetas y manchas pintadas no añaden volumen a la silueta. Las UV de las imágenes generadas requieren revisión manual de costuras a corta distancia antes de integración. <a href="../${arte}/prompts.json">Prompts completos (image_gen)</a> · <a href="INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html">Comparación general</a>.</div><div class="grid">${variantes.map(v=>`<article id="${e(v.id)}"><div class="info"><h2>${e(v.nombre)}</h2><code>${v.id}</code></div><div class="fotos"><a class="icono" href="../${lamina}" style="background-position:${(v.columna-1)*25}% ${(v.fila-1)*100}%" aria-label="Referencia 2D de ${e(v.nombre)}"></a><a href="${doc.replace('docs/','')}/imagenes/${v.id}_3d.png"><img src="${doc.replace('docs/','')}/imagenes/${v.id}_3d.png" alt="Captura 3D real de ${e(v.nombre)}"></a></div><div class="pie"><p>${e(v.nota)}</p>${v.escena?'<a href="../'+e(v.escena)+'">Escena de la variante</a> · <a href="../'+e(v.ruta_textura)+'">Textura UV</a>':'<a href="../arte/piezas/setas_rojas.tscn">Escena original</a>'}</div></article>`).join('')}</div></main></html>`;
fs.writeFileSync(path.join(raiz,'docs/VARIANTES_SETAS_3D_2026-12-01.html'),html);
console.log('Galería creada: 10 estados, 10 capturas, 7 texturas distintas.');
