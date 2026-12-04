/* Datos y evidencias de la revisión local de packs. */
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const raiz=path.resolve(__dirname,'..'),carpeta=path.join(raiz,'docs/revision_packs_ingredientes_2026-12-01');
const datos=JSON.parse(fs.readFileSync(path.join(carpeta,'candidatos.json'),'utf8'));
const inv=JSON.parse(fs.readFileSync(path.join(raiz,'docs/inventario_visual_ingredientes_2026-12-01/inventario.json'),'utf8'));
let n=0;function comprobar(cond,motivo){assert.ok(cond,motivo);n++;}
comprobar(datos.candidatos.length===28,'28 recursos seleccionados');
comprobar(new Set(datos.candidatos.map(c=>c.id)).size===28,'IDs únicos');
for(const c of datos.candidatos){
 comprobar(c.estado!=='Candidato por revisar','Hay revisión visual individual');
 comprobar(c.capturado,'Captura de Godot confirmada');
 comprobar(fs.existsSync(path.join(raiz,c.ruta_captura.replace('res://',''))),'Recurso existe');
 const b=fs.readFileSync(path.join(raiz,c.imagen));
 comprobar(b.toString('hex',0,8)==='89504e470d0a1a0a'&&b.readUInt32BE(16)===400&&b.readUInt32BE(20)===400,'Captura 400x400');
 for(const id of c.ingredientes)comprobar(inv.fichas.some(f=>f.id===id),'Referencia de ingrediente existente');
}
for(const f of inv.fichas){
 comprobar(!!f.plan_visual?.categoria&&!!f.plan_visual?.nota,'Plan de representación para todos');
 for(const c of f.candidatos_pack)comprobar(datos.candidatos.some(d=>d.id===c.id),'Enlace desde comparación válido');
}
comprobar(inv.fichas.find(f=>f.id==='seta_asada').plan_visual.categoria==='2D + reacción de la fuente','No exige malla distinta de seta asada');
comprobar(inv.fichas.find(f=>f.id==='seta').plan_visual.categoria==='Fuente 3D + icono','Conserva fuente física de seta base');
comprobar(inv.fichas.find(f=>f.id==='resina').plan_visual.categoria==='2D + fuente reactiva','Resina obtenida del árbol');
comprobar(inv.fichas.find(f=>f.id==='polvo_golem').plan_visual.categoria==='2D + botín compartido','Polvo de enemigo sin malla exclusiva');
const html=fs.readFileSync(path.join(raiz,'docs/REVISION_PACKS_INGREDIENTES_2026-12-01.html'),'utf8');
for(const m of html.matchAll(/(?:href|src)="([^"]+)"/g)){
 const [archivo,ancla]=m[1].split('#'),dest=path.resolve(raiz,'docs',archivo);
 comprobar(fs.existsSync(dest),'Enlace local existe');
 if(ancla)comprobar((archivo?fs.readFileSync(dest,'utf8'):html).includes('id="'+ancla+'"'),'Ancla de ingrediente o candidato existe');
}
for(const m of html.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(m[1]);
console.log('TOTAL DE FALLOS: 0 · '+n+' comprobaciones');
