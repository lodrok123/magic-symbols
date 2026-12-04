/* Inventario de los 55 ingredientes: PNG, dibujo por código, modelo vinculado
 * y candidatos 3D sin vínculo. No asigna arte nuevo ni modifica el juego.
 * node tools/inventario_visual_ingredientes.cjs --preparar
 * Godot: herramientas/captura_inventario_ingredientes.gd
 * node tools/inventario_visual_ingredientes.cjs
 */
const fs=require('node:fs'),path=require('node:path');
const raiz=path.resolve(__dirname,'..'),carpeta='docs/inventario_visual_ingredientes_2026-12-01',dest=path.join(raiz,carpeta);
const leer=p=>fs.readFileSync(path.join(raiz,p),'utf8').replace(/^\uFEFF/,'');
function tabla(p){const l=leer(p).trimEnd().split(/\r?\n/),k=l.shift().split('\t');return l.filter(s=>s.trim()&&!s.startsWith('#')).map(s=>Object.fromEntries(k.map((t,i)=>[t,s.split('\t')[i]||''])));}
const objetos=tabla('nucleo/datos/objetos.tsv').filter(o=>o.uso==='ingrediente'),fuentes=tabla('nucleo/datos/fuentes.tsv');
const existe=p=>fs.existsSync(path.join(raiz,p));
function recorrer(p){return fs.readdirSync(path.join(raiz,p),{withFileTypes:true}).flatMap(e=>e.isDirectory()?recorrer(p+'/'+e.name):[p+'/'+e.name]);}
const archivos=recorrer('arte').filter(p=>/\.(glb|gltf|blend|tscn)$/i.test(p));
const buscados=new Set(objetos.flatMap(o=>[o.id,o.modelo]).filter(x=>x&&x!=='-'));
const nodos=[];
for(const p of archivos.filter(p=>p.endsWith('.glb'))){
 const fd=fs.openSync(path.join(raiz,p),'r');
 try{
  const cab=Buffer.alloc(20);if(fs.readSync(fd,cab,0,20,0)!==20||cab.toString('ascii',0,4)!=='glTF')continue;
  const n=cab.readUInt32LE(12);if(n>8000000||cab.toString('ascii',16,20)!=='JSON')continue;
  const b=Buffer.alloc(n);fs.readSync(fd,b,0,n,20);const doc=JSON.parse(b.toString('utf8').trim());
  // Un hueso llamado «raiz» no es un modelo de ingrediente. Solo candidatos
  // cuyo subárbol contiene geometría, sin confundir el esqueleto con el objeto.
  const contieneMalla=(i,vistos=new Set())=>{if(vistos.has(i))return false;vistos.add(i);const n=doc.nodes?.[i];return n&&(n.mesh!==undefined||(n.children||[]).some(h=>contieneMalla(h,vistos)));};
  const huesos=new Set((doc.skins||[]).flatMap(s=>s.joints||[]));
  // «raiz» también se usa como nombre genérico del nodo raíz de escenas enteras.
  // Revisado visualmente: enredadera.glb no representa las raíces de síntesis.
  for(const [i,nodo] of (doc.nodes||[]).entries())if(buscados.has(nodo.name)&&nodo.name!=='raiz'&&!huesos.has(i)&&contieneMalla(i))nodos.push({ruta:p,nodo:nodo.name});
 }catch(e){console.warn('No se pudo indexar '+p+': '+e.message);}finally{fs.closeSync(fd);}
}
fs.mkdirSync(path.join(dest,'imagenes'),{recursive:true});
let fichas=objetos.map(o=>{
 const icono=existe('arte/iconos/'+o.id+'.png')?'arte/iconos/'+o.id+'.png':'';
 const pieza='arte/piezas/'+o.modelo+'.tscn',modelo=existe(pieza)?pieza:'';
 const candidatosArch=archivos.filter(p=>[o.id,o.modelo].includes(path.basename(p,path.extname(p)))&&p!==modelo);
 const candidatosNodos=nodos.filter(n=>[o.id,o.modelo].includes(n.nodo));
 const candidato=candidatosArch.find(p=>p.endsWith('.glb'));
 const candidatoNodo=candidatosNodos[0];
 const rutaCaptura=modelo||candidato||candidatoNodo?.ruta||'';
 return {...o,icono,tipo_2d:icono?'PNG propio':'Dibujo por código (provisional)',modelo_vinculado:modelo,
  candidatos_archivo:candidatosArch,candidatos_nodo:candidatosNodos,
  ruta_captura:rutaCaptura?'res://'+rutaCaptura:'',nodo_captura:modelo||candidato?'':candidatoNodo?.nodo||'',
  estado_3d:modelo?'Modelo vinculado':rutaCaptura?'3D localizado sin vincular':'Sin modelo identificado',
  grupo:icono&&modelo?'2D y 3D':icono?'Solo 2D':modelo?'Solo 3D':'Sin arte específico vinculado',
  fuentes:fuentes.filter(f=>f.objeto===o.id).map(f=>f.fuente+': '+f.de+' → '+f.via+' ('+f.zona+')').join(' | ')||'Sin fuente tabulada',
  compartido:objetos.filter(x=>x.modelo===o.modelo&&o.modelo!=='-').map(x=>x.nombre).join(', ')};
});
fs.writeFileSync(path.join(dest,'manifest.json'),JSON.stringify(fichas,null,2));
if(process.argv.includes('--preparar')){console.log('Manifest preparado: '+fichas.length+' ingredientes; '+fichas.filter(f=>f.ruta_captura).length+' modelos para capturar.');process.exit(0);}
const capturas=existe(carpeta+'/capturas.json')?JSON.parse(leer(carpeta+'/capturas.json')):[];
const carpetaLaminas='arte/laminas/ingredientes_2d_2026-12-01';
const atlas=JSON.parse(leer(carpetaLaminas+'/manifest_glossy_3d.json'));
const propuestas=new Map(atlas.asignaciones.map(a=>[a.id,a]));
fichas=fichas.map(f=>({...f,captura_3d:!!f.ruta_captura&&!!capturas.find(c=>c.id===f.id&&c.ruta_captura===f.ruta_captura)?.captura_3d,
 imagen_2d:existe(carpeta+'/imagenes/'+f.id+'_2d.png')?'imagenes/'+f.id+'_2d.png':'',
 imagen_3d:f.ruta_captura&&existe(carpeta+'/imagenes/'+f.id+'_3d.png')&&capturas.find(c=>c.id===f.id&&c.ruta_captura===f.ruta_captura)?.captura_3d?'imagenes/'+f.id+'_3d.png':''}));
fichas=fichas.map(f=>{const a=propuestas.get(f.id);return {...f,propuesta_2d:a?{...a,ruta:carpetaLaminas+'/'+a.archivo,enlace_galeria:'LAMINAS_INGREDIENTES_2D_GLOSSY_3D_2026-12-01.html#lamina-'+a.lamina}:null};});
const revisionVisual=require('./revision_asociaciones_ingredientes.cjs');
const planVisual=require('./plan_visual_ingredientes.cjs');
const revisionPacks=existe('docs/revision_packs_ingredientes_2026-12-01/candidatos.json')?JSON.parse(leer('docs/revision_packs_ingredientes_2026-12-01/candidatos.json')).candidatos:[];
for(const f of fichas){
 const r=revisionVisual.revisiones[f.id];if(!r)throw Error('Falta revisión explícita: '+f.id);
 f.revision_visual=r;
 f.plan_visual=planVisual(f,fuentes);
 f.candidatos_pack=revisionPacks.filter(c=>c.ingredientes.includes(f.id)).map(c=>({id:c.id,nombre:c.nombre,uso:c.uso,estado:c.estado,enlace:'REVISION_PACKS_INGREDIENTES_2026-12-01.html#'+c.id}));
 const ref=r.referencia?fichas.find(o=>o.id===r.referencia):null;
 f.referencia_3d=ref?{id:ref.id,nombre:ref.nombre,imagen:ref.imagen_3d,ruta:ref.ruta_captura}:null;
}
const futuros=revisionVisual.futuros.map(o=>{const f=fichas.find(x=>x.id===o.desde);return {...o,imagen:o.tipo==='Recurso 2D'?f.imagen_2d:f.imagen_3d,ruta:o.tipo==='Recurso 2D'?f.icono:f.ruta_captura.replace(/^res:\/\//,'')};});
fs.writeFileSync(path.join(dest,'asociaciones_visuales.json'),JSON.stringify({criterio:'Correspondencia por forma y función; no asignación por nombre. No cambia el juego.',revisiones:fichas.map(f=>({id:f.id,...f.revision_visual})),futuros},null,2));
const resumen={ingredientes:fichas.length,png:fichas.filter(f=>f.icono).length,icono_por_codigo:fichas.filter(f=>!f.icono).length,
 modelos_vinculados:fichas.filter(f=>f.modelo_vinculado).length,candidatos_sin_vincular:fichas.filter(f=>!f.modelo_vinculado&&f.ruta_captura).length,
 sin_arte_especifico:fichas.filter(f=>f.grupo==='Sin arte específico vinculado').length,sin_png_ni_modelo_localizado:fichas.filter(f=>!f.icono&&!f.ruta_captura).length,
 capturas_2d:fichas.filter(f=>f.imagen_2d).length,capturas_3d:fichas.filter(f=>f.imagen_3d).length,propuestas_2d:fichas.filter(f=>f.propuesta_2d).length,
 correspondencias_por_revisar:fichas.filter(f=>f.revision_visual.estado==='No encaja'||f.revision_visual.estado.startsWith('Revisar')).length,recursos_futuros:futuros.length};
fs.writeFileSync(path.join(dest,'inventario.json'),JSON.stringify({resumen,fichas,futuros},null,2));
const filas=fichas.map(f=>({id:f.id,nombre:f.nombre,propiedades:f.etiquetas,potencia:f.potencia,grupo:f.grupo,tipo_2d:f.tipo_2d,icono:f.icono,propuesta_lamina:f.propuesta_2d?.ruta||'',propuesta_fila:f.propuesta_2d?.fila||'',propuesta_columna:f.propuesta_2d?.columna||'',enlace_lamina:f.propuesta_2d?.enlace_galeria||'',estado_3d:f.estado_3d,modelo_vinculado:f.modelo_vinculado,ruta_captura:f.ruta_captura,nodo_captura:f.nodo_captura,compartido:f.compartido,fuentes:f.fuentes,candidatos:JSON.stringify(f.candidatos_archivo.concat(f.candidatos_nodo))}));
for(const fila of filas){const f=fichas.find(o=>o.id===fila.id),r=f.revision_visual;Object.assign(fila,{correspondencia:r.estado,nota_correspondencia:r.nota,referencia_ingrediente:r.referencia||r.relacionado||'',futuro_candidato:r.futuro||'',representacion_recomendada:f.plan_visual.categoria,nota_representacion:f.plan_visual.nota,candidatos_pack:f.candidatos_pack.map(c=>c.enlace).join(' | ')});}
const ks=Object.keys(filas[0]);fs.writeFileSync(path.join(dest,'inventario.tsv'),ks.join('\t')+'\n'+filas.map(f=>ks.map(k=>String(f[k]).replace(/[\r\n\t]/g,' ')).join('\t')).join('\n'));
const esc=x=>String(x??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const ruta=p=>'../'+p;
const tarjetas=require('./plantilla_comparacion_ingredientes.cjs')(fichas,{esc,ruta,carpeta});
const reservas=`<section id="ingredientes-futuros" class="nota"><h2>Recursos para posibles ingredientes futuros</h2><p>No se fuerzan equivalencias. Estos nombres son propuestas de organización, sin objetos, propiedades ni recetas nuevas en el juego.</p><div class="reservas">${futuros.map(f=>`<div id="futuro-${esc(f.id)}" class="reserva"><h3>${esc(f.nombre)}</h3>${f.imagen?`<a href="${esc(carpeta.replace('docs/','')+'/'+f.imagen)}"><img loading="lazy" src="${esc(carpeta.replace('docs/','')+'/'+f.imagen)}" alt="Recurso candidato para ${esc(f.nombre)}"></a>`:''}<p><b>${esc(f.tipo)}</b></p><p>${esc(f.nota)}</p><p><a href="${esc(ruta(f.ruta))}">Archivo de origen</a> · ${f.afecta.map(id=>'<a href="#'+esc(id)+'">Volver a '+esc(fichas.find(x=>x.id===id).nombre)+'</a>').join(' · ')}</p></div>`).join('')}</div></section>`;
const html=`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Inventario visual · Ingredientes</title><style>
*{box-sizing:border-box}body{margin:0;background:#f1eee5;color:#2c3932;font:15px/1.5 system-ui}header{background:#203e34;color:white;padding:36px max(24px,calc((100vw - 1440px)/2))}h1{font-size:36px;margin:6px 0}header p{max-width:90ch;color:#e0e6dc}main{max-width:1488px;margin:auto;padding:24px}.stats{display:flex;gap:12px;flex-wrap:wrap;margin:20px 0}.stats div{padding:14px 20px;background:white;border-radius:12px}.stats b{font-size:28px;display:block}.filtros{position:sticky;top:0;background:#f1eee5ed;padding:12px 0;z-index:2;display:flex;gap:10px;flex-wrap:wrap}input,select{font:inherit;padding:10px;border:1px solid #bdc7ba;border-radius:8px}input{min-width:260px;flex:1}.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:18px}article{background:white;border:1px solid #d5dccf;border-radius:15px;overflow:hidden}article[hidden]{display:none}.cab{padding:18px}.cab h2{margin:3px 0;font-size:21px}.cab small{color:#657264;text-transform:uppercase;font-size:11px;letter-spacing:1px}code{font-size:12px;overflow-wrap:anywhere}.fotos{display:grid;grid-template-columns:1fr 1fr;gap:1px;background:#d8dacd}figure{margin:0;background:#eeeae0}img{width:100%;aspect-ratio:1;object-fit:contain;display:block}.vacio{aspect-ratio:1;display:grid;place-items:center;padding:20px;text-align:center;color:#8a8b7f;border:12px solid #eeeae0;background:repeating-linear-gradient(45deg,#ebe8de,#ebe8de 8px,#e6e3d9 8px,#e6e3d9 16px)}figcaption{padding:10px;font-size:12px;min-height:54px}.info{padding:18px}.badge{display:inline-block;background:#e6eddf;border-radius:20px;padding:4px 10px;font-size:12px}details{font-size:12px}summary{cursor:pointer;color:#436b4b}details p{overflow-wrap:anywhere}.aviso{color:#9e6928}a{color:#366b51}.nota{padding:18px;background:#fff;border-left:4px solid #aebd8d;margin-bottom:12px}footer{margin-top:24px;color:#697466}@media(max-width:1050px){.grid{grid-template-columns:repeat(2,minmax(0,1fr))}}@media(max-width:650px){.grid{grid-template-columns:1fr}h1{font-size:28px}main{padding:14px}}@media print{.filtros{display:none}.grid{grid-template-columns:repeat(2,1fr)}article{break-inside:avoid}details{display:none}}</style>
<header><small>MAGIC SYMBOLS · COMPARACIÓN DE ARTE · 1 DIC 2026</small><h1>3D / 2D nuevo / 2D actual</h1><p>55 ingredientes comparados uno a uno. La propuesta 2D usa las cuatro láminas glossy actualizadas, incluidas las setas corregidas. Cada correspondencia se revisa por forma y función. Si no encaja, se anota y se conserva el recurso para otro posible ingrediente.</p></header><main>
<div class="stats">${[['Ingredientes',resumen.ingredientes],['Propuestas 2D glossy',resumen.propuestas_2d],['PNG existentes conservados',resumen.png],['Modelos 3D vinculados',resumen.modelos_vinculados],['3D candidato sin vincular',resumen.candidatos_sin_vincular]].map(([t,n])=>'<div><b>'+n+'</b>'+t+'</div>').join('')}</div>
<div class="nota"><b>Un resultado 2D no implica un asset 3D pendiente.</b> El plan de producción distingue fuente del mundo, resultado reactivo y botín compartido. No se crea una malla exclusiva de cada polvo, esencia o variante. <a href="REVISION_PACKS_INGREDIENTES_2026-12-01.html">Ver la revisión de packs y sus 28 capturas</a>.</div><div class="nota"><b>Cómo leer cada ficha.</b> Izquierda: captura del modelo 3D disponible. Centro: propuesta 2D glossy o PNG propio que se conserva. Derecha: icono que usa actualmente el juego. Las notas distinguen equivalencia, fuente de obtención, base para variante y desajuste. <a href="#ingredientes-futuros">Ver los recursos reservados para futuros ingredientes</a>. Las 40 propuestas nuevas todavía no sustituyen esos iconos; se muestran como ventanas sobre la lámina original, sin alterar los PNG. <a href="LAMINAS_INGREDIENTES_2D_GLOSSY_3D_2026-12-01.html">Abrir las cuatro láminas con sus nombres</a>.</div><div class="nota">Los filtros de arte integrado describen los archivos actuales del juego, no las propuestas nuevas. Los modelos compartidos se muestran tal como están guardados, con luz neutra y encuadre normalizado. Una seta transformada puede reutilizar la seta base: no implica que tenga un aspecto exclusivo. No se simulan reacciones, partículas ni cambios de material durante el juego. Esta revisión abarca ingredientes, no ropa, pociones o glifos.</div>
<div class="filtros"><input id="buscar" type="search" placeholder="Buscar ingrediente, propiedad, modelo o fuente" aria-label="Buscar ingrediente"><select id="propuesta" aria-label="Filtrar propuesta 2D"><option value="">Todo el 2D</option><option value="true">Con propuesta 2D glossy</option><option value="false">PNG existente conservado</option></select><select id="encaje" aria-label="Filtrar correspondencia"><option value="">Todas las correspondencias</option><option value="duda">No encaja / por revisar</option><option value="fuente">Fuente de obtención</option><option value="base">Base para variante</option><option value="sin3d">Sin modelo</option><option value="encaja">Encaja</option></select><select id="grupo" aria-label="Filtrar arte integrado"><option value="">Todo el arte integrado</option>${['2D y 3D','Solo 2D','Solo 3D','Sin arte específico vinculado'].map(t=>'<option>'+t+'</option>').join('')}</select><select id="modelo" aria-label="Filtrar 3D"><option value="">Todo el 3D</option>${['Modelo vinculado','3D localizado sin vincular','Sin modelo identificado'].map(t=>'<option>'+t+'</option>').join('')}</select><button id="imprimir">Imprimir / PDF</button></div><p id="cuenta"></p><div class="grid">${tarjetas}</div>${reservas}<footer>Fuentes: objetos.tsv, fuentes.tsv, Objetos.dibujar, BotinObjeto3D.ruta_modelo y manifest_glossy_3d.json. Datos descargables: <a href="${carpeta.replace('docs/','')}/inventario.tsv">inventario TSV con enlaces</a> · <a href="${carpeta.replace('docs/','')}/inventario.json">JSON completo</a>. Las coincidencias por nombre son candidatas, no asignaciones.</footer>
<script>function filtrar(){const q=document.getElementById('buscar').value.toLocaleLowerCase('es'),g=document.getElementById('grupo').value,m=document.getElementById('modelo').value,p=document.getElementById('propuesta').value,e=document.getElementById('encaje').value;let n=0;document.querySelectorAll('article').forEach(a=>{a.hidden=!(a.textContent.toLocaleLowerCase('es').includes(q)&&(!g||a.dataset.grupo===g)&&(!m||a.dataset['3d']===m)&&(!p||a.dataset.propuesta===p)&&(!e||a.dataset.encaje===e));if(!a.hidden)n++;});document.getElementById('cuenta').textContent=n+' / 55 ingredientes';}['buscar','grupo','modelo','propuesta','encaje'].forEach(id=>document.getElementById(id).addEventListener('input',filtrar));document.getElementById('imprimir').onclick=()=>window.print();filtrar();</script></main></html>`;
const final=html.replace('</style>', '.grid{grid-template-columns:repeat(2,minmax(0,1fr))}.fotos{grid-template-columns:repeat(3,minmax(0,1fr))}.fotos img,.fotos .vacio{aspect-ratio:0.8;object-fit:contain}.atlas{display:block;width:100%;aspect-ratio:0.8;background-repeat:no-repeat}.propuesta{background-color:#e6e9df}.foto{display:block}.enlaces{font-size:12px}.cab h2 a{color:inherit;text-decoration:none}article{scroll-margin-top:85px}@media(max-width:850px){.grid{grid-template-columns:1fr}}@media print{.grid{grid-template-columns:1fr}}.revision{padding:14px;background:#eef3e7;border-left:4px solid #6d8b63;margin:12px 0}.revision.duda{background:#fff1df;border-color:#bc8139}.reservas{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px}.reserva{padding:15px;background:#f4f1e8;border:1px solid #d5dccf;scroll-margin-top:100px}.reserva img{max-width:180px;margin:auto}.reserva h3{margin-top:0}.reserva p{font-size:13px}@media(max-width:850px){.reservas{grid-template-columns:1fr}}html{scroll-behavior:smooth}</style>');
fs.writeFileSync(path.join(raiz,'docs/INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html'),final);
console.log(JSON.stringify(resumen,null,2));
