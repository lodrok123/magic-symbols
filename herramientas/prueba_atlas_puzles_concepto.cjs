/* Prueba el HTML entregado: planos, archivos enlazados, filtros y favoritos. */
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const raiz=path.resolve(__dirname,'..');
const documento=JSON.parse(fs.readFileSync(path.join(raiz,'laboratorios/puzles_concepto/conceptos.json'),'utf8'));
const html=fs.readFileSync(path.join(raiz,'docs/MAPAS_CONCEPTOS_PUZLES_2026-12-05.html'),'utf8');
let comprobaciones=0;
function ok(condicion,mensaje){assert.ok(condicion,mensaje);comprobaciones++;}
ok(documento.conceptos.length===20,'20 conceptos');
for(const c of documento.conceptos){
 ok(c.filas.length===c.alto&&c.filas.every(f=>f.length===c.ancho),c.n+' plano rectangular');
 ok(c.filas.join('').split('S').length===2,c.n+' inicio único');
 for(const rel of ['mundo/datos_nivel/mapas/'+c.nombre+'.txt','escenas/Prueba'+c.nombre+'.tscn'])ok(fs.existsSync(path.join(raiz,rel)),rel);
 // Acceso al premio después de abrir los mecanismos: evita salidas aisladas.
 // No es un solver de agua, tiempo, enemigos ni colisiones de modelos.
 const suelo=new Set();
 c.filas.forEach((f,y)=>[...f].forEach((t,x)=>{if(t!=='#'&&t!==' ')suelo.add(x+','+y)}));
 for(const a of c.datos.puente||[])suelo.add(a.join(','));
 const pendientes=[c.inicio],visitado=new Set([c.inicio.join(',')]);
 while(pendientes.length){const [x,y]=pendientes.pop();for(const [dx,dy]of[[1,0],[-1,0],[0,1],[0,-1]]){const p=[x+dx,y+dy],k=p.join(',');if(suelo.has(k)&&!visitado.has(k)){visitado.add(k);pendientes.push(p)}}}
 ok(visitado.has(c.premio.join(',')),c.n+' premio conectado con mecanismos abiertos');
}
const tarjetas=[...html.matchAll(/<article data-n="(\d+)" data-buscar="([^"]*)">([\s\S]*?)<\/article>/g)].map(m=>({dataset:{n:m[1],buscar:m[2]},hidden:false,titulo:m[3].match(/<h2>(.*?)<\/h2>/)[1],querySelector(){return{textContent:this.titulo}}}));
ok(tarjetas.length===20,'20 tarjetas reales');
const cajas=tarjetas.map(t=>({dataset:{favorito:t.dataset.n},checked:false}));
const elementos={buscar:{value:''},filtro:{value:'todos'},cuenta:{textContent:''},copiar:{textContent:''}};
const almacenamiento=new Map();let copiado='';
const contexto={document:{querySelectorAll:s=>s==='article'?tarjetas:cajas,getElementById:id=>elementos[id]},localStorage:{getItem:k=>almacenamiento.get(k),setItem:(k,v)=>almacenamiento.set(k,v)},navigator:{clipboard:{writeText:async t=>{copiado=t}}},prompt:()=>{throw Error('No debe necesitar prompt')}};
vm.runInNewContext(html.match(/<script>([\s\S]*?)<\/script>/)[1],contexto);
ok(tarjetas.filter(t=>!t.hidden).length===20,'todos visibles al abrir');
elementos.buscar.value='esclusa';elementos.buscar.oninput();
ok(tarjetas.filter(t=>!t.hidden).length===1&&!tarjetas[1].hidden,'buscar una sala');
cajas[1].checked=true;cajas[1].onchange();
ok([...almacenamiento.values()].includes('[2]'),'favorito guardado');
elementos.buscar.value='';elementos.filtro.value='favoritos';elementos.filtro.onchange();
ok(tarjetas.filter(t=>!t.hidden).length===1,'filtrar favoritos');
(async()=>{await elementos.copiar.onclick();ok(copiado==='2 · La esclusa','copiar selección');console.log('COMPROBACIONES: '+comprobaciones+'\nTOTAL DE FALLOS: 0')})().catch(e=>{console.error(e);process.exitCode=1});
