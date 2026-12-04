/* Datos, rutas y capturas reales: node tools/prueba_inventario_visual_ingredientes.cjs */
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const raiz=path.resolve(__dirname,'..'),carpeta=path.join(raiz,'docs/inventario_visual_ingredientes_2026-12-01');
const {resumen,fichas}=JSON.parse(fs.readFileSync(path.join(carpeta,'inventario.json'),'utf8'));
let n=0;function comprobar(cond,motivo){assert.ok(cond,motivo);n++;}
comprobar(fichas.length===55&&new Set(fichas.map(f=>f.id)).size===55,'55 ingredientes sin duplicados');
for(const f of fichas){
 comprobar(f.uso==='ingrediente','Solo ingredientes');
 comprobar(!!f.imagen_2d,'Vista 2D disponible');
 const png=fs.readFileSync(path.join(carpeta,f.imagen_2d));
 comprobar(png.toString('hex',0,8)==='89504e470d0a1a0a'&&png.readUInt32BE(16)===320&&png.readUInt32BE(20)===320,'PNG 2D renderizado');
 comprobar(!!f.icono===fs.existsSync(path.join(raiz,'arte/iconos/'+f.id+'.png')),'PNG propio identificado');
 comprobar(!!f.modelo_vinculado===fs.existsSync(path.join(raiz,'arte/piezas/'+f.modelo+'.tscn')),'Misma resolución de modelo que BotinObjeto3D');
 if(f.ruta_captura){
  comprobar(!!f.imagen_3d&&f.captura_3d,'3D capturado cuando hay modelo/candidato');
  const b=fs.readFileSync(path.join(carpeta,f.imagen_3d));
  comprobar(b.toString('hex',0,8)==='89504e470d0a1a0a'&&b.readUInt32BE(16)===400&&b.readUInt32BE(20)===400,'PNG 3D renderizado');
 }else comprobar(!f.imagen_3d,'Sin imagen 3D engañosa cuando falta recurso');
 if(f.grupo==='Sin arte específico vinculado')comprobar(!f.icono&&!f.modelo_vinculado,'Ausencias clasificadas');
}
const html=fs.readFileSync(path.join(raiz,'docs/INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html'),'utf8');
comprobar((html.match(/<article /g)||[]).length===55,'55 fichas en la galería');
for(const m of html.matchAll(/<img[^>]+src="([^"]+)"/g))comprobar(fs.existsSync(path.join(raiz,'docs',m[1])),'Todas las fotos enlazadas existen');
for(const s of html.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(s[1]);
comprobar(resumen.capturas_2d===55&&resumen.capturas_3d===25,'Recuento de capturas');
comprobar(resumen.propuestas_2d===40,'40 propuestas nuevas');
comprobar(fichas.filter(f=>!f.propuesta_2d&&f.icono).length===15,'Conserva los 15 PNG actuales');
const asignaciones=new Set();
for(const f of fichas.filter(f=>f.propuesta_2d)){
 const p=f.propuesta_2d;
 comprobar(p.id===f.id&&p.nombre===f.nombre,'La celda pertenece al ingrediente');
 comprobar(p.fila>=1&&p.fila<=2&&p.columna>=1&&p.columna<=5,'Celda dentro del atlas');
 const celda=p.ruta+':'+p.fila+':'+p.columna;comprobar(!asignaciones.has(celda),'No reutiliza otra celda por error');asignaciones.add(celda);
 comprobar(fs.existsSync(path.join(raiz,p.ruta)),'Lámina enlazada existe');
 const [pagina,ancla]=p.enlace_galeria.split('#'),galeria=fs.readFileSync(path.join(raiz,'docs',pagina),'utf8');
 comprobar(galeria.includes('id="'+ancla+'"'),'Enlace directo a la lámina con nombres');
 if(f.id.startsWith('seta')||f.id.startsWith('esporas'))comprobar(p.archivo==='01_hongos_glossy_3d_v2.png','Usa las setas corregidas');
}
for(const m of html.matchAll(/href="([^"]+)"/g)){
 const [archivo,ancla]=m[1].split('#');
 if(!archivo){comprobar(html.includes('id="'+ancla+'"'),'Ancla del ingrediente');continue;}
 comprobar(fs.existsSync(path.join(raiz,'docs',archivo)),'Todos los enlaces de archivos existen');
}
const vm=require('node:vm');
const entradas=Object.fromEntries(['buscar','grupo','modelo','propuesta','encaje','cuenta','imprimir'].map(id=>[id,{value:'',textContent:'',addEventListener(){}}]));
const articulos=[...html.matchAll(/<article ([^>]+)>([\s\S]*?)<\/article>/g)].map(m=>({dataset:Object.fromEntries([...m[1].matchAll(/data-([^=]+)="([^"]*)"/g)].map(a=>[a[1],a[2]])),textContent:m[2].replace(/<[^>]*>/g,' '),hidden:false}));
const contexto=vm.createContext({document:{getElementById:id=>entradas[id],querySelectorAll:()=>articulos},window:{print(){}}});
for(const s of html.matchAll(/<script>([\s\S]*?)<\/script>/g))vm.runInContext(s[1],contexto);
comprobar(articulos.filter(a=>!a.hidden).length===55,'Filtro inicial');
entradas.propuesta.value='true';vm.runInContext('filtrar()',contexto);comprobar(articulos.filter(a=>!a.hidden).length===40,'Filtro de propuestas');
entradas.propuesta.value='false';vm.runInContext('filtrar()',contexto);comprobar(articulos.filter(a=>!a.hidden).length===15,'Filtro de PNG conservados');
const revision=JSON.parse(fs.readFileSync(path.join(carpeta,'asociaciones_visuales.json'),'utf8'));
comprobar(revision.revisiones.length===55,'Revisión explícita de todos los ingredientes');
for(const f of fichas){comprobar(!!f.revision_visual?.estado&&!!f.revision_visual?.nota,'Correspondencia razonada');if(f.revision_visual.futuro)comprobar(revision.futuros.some(x=>x.id===f.revision_visual.futuro),'Desajuste enlazado a recurso futuro');}
comprobar(fichas.find(f=>f.id==='seta_electrificada').revision_visual.estado==='No encaja','No equipara seta marrón con electrificada');
comprobar(fichas.find(f=>f.id==='baya').revision_visual.estado==='Fuente de obtención','Distingue arbusto de bayas recogidas');
comprobar(fichas.find(f=>f.id==='raiz').revision_visual.futuro==='raiz_cristalina','Separa raíz cristalina de raíz común');
comprobar(revision.futuros.length===7,'Siete reservas sin crear objetos del juego');
entradas.propuesta.value='';entradas.encaje.value='duda';vm.runInContext('filtrar()',contexto);
const dudas=fichas.filter(f=>f.revision_visual.estado==='No encaja'||f.revision_visual.estado.startsWith('Revisar')).length;
comprobar(articulos.filter(a=>!a.hidden).length===dudas,'Filtra solo correspondencias dudosas');
console.log('TOTAL DE FALLOS: 0 · '+n+' comprobaciones');
