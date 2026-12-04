/* Regenera el inventario completo, las listas propuestas y la mesa de mezclas.
 * node tools/prototipo_loot_sintesis.cjs. No altera tablas activas ni partidas. */
const fs=require('node:fs'),path=require('node:path');
const raiz=path.resolve(__dirname,'..'), salida=path.join(raiz,'docs/loot_sintesis_2026-12-01');
const leer=p=>fs.readFileSync(path.join(raiz,p),'utf8').replace(/^\uFEFF/,'');
function tabla(nombre){const lineas=leer('nucleo/datos/'+nombre+'.tsv').split(/\r?\n/), ks=lineas.shift().split('\t');return lineas.filter(l=>l.trim()&&!l.startsWith('#')).map(l=>Object.fromEntries(ks.map((k,i)=>[k,l.split('\t')[i]||''])));}
const nombres=['objetos','fuentes','recetas','botin_tablas','mejoras','tiendas','reactivos_mapa'];
const datos=Object.fromEntries(nombres.map(n=>[n,tabla(n)])), porId=Object.fromEntries(datos.objetos.map(o=>[o.id,o]));
function fuentesDe(id){return [...new Set([
  ...datos.fuentes.filter(f=>f.objeto===id).map(f=>f.fuente+': '+f.de+' → '+f.via+' ('+f.zona+(f.condicion&&f.condicion!=='-'?'; '+f.condicion:'')+')'),
  ...datos.recetas.filter(r=>r.da.split(':')[0]===id).map(r=>'Síntesis: '+r.nombre+' ('+r.donde+')'),
  ...datos.tiendas.filter(t=>t.objeto===id).map(t=>'Compra: '+t.tienda),
  ...datos.botin_tablas.filter(f=>f.objeto===id).map(f=>'Botín: '+f.tabla)
])].join(' | ')||'Sin fuente tabulada; comprobar mapas/código';}
let loot=[];
function fila(bioma,canal,especie,objeto,peso,min=1,max=min,independiente='-',nota=''){
  loot.push({tabla:'loot_'+bioma+'_'+canal+(especie?'_'+especie:''),bioma,canal,especie:especie||'-',objeto,peso,min,max,independiente,nota});
}
// Los enemigos conservan la identidad de su material. El bioma decide qué especies
// pueden usar estas listas; nunca se sortea polvo de gólem al matar un loberno.
const especies={bosque:{goblin:['colmillo_goblin',60,10],limo:['baba_limo',70,5],chaman:['pluma_chaman',50,15],loberno:['pelaje_loberno',60,6],canouro:['garra_canouro',55,8]},
  ruinas:{goblin:['colmillo_goblin',60,10],limo:['baba_limo',70,5],chaman:['pluma_chaman',50,15],golem:['polvo_golem',100,40],mouro:['esquirla_cristal',30,12]}};
for(const [bioma,enemigos] of Object.entries(especies))for(const [especie,[material,peso,oro]] of Object.entries(enemigos)){
  fila(bioma,'enemigos',especie,'oro',1,oro,oro,'si','Oro independiente; no reemplaza el material');
  fila(bioma,'enemigos',especie,material,peso,1,['baba_limo','polvo_golem'].includes(material)?2:1,'-','Material propio de la especie; propuesta inicial');
  if(peso<100)fila(bioma,'enemigos',especie,'nada',100-peso,0,0,'-','Sin material adicional; mantiene el oro');
  if(especie==='chaman'){
    fila(bioma,'enemigos',especie,'antidoto',0.5,1,1,'si','Conserva el canal independiente actual del chamán');
    fila(bioma,'enemigos',especie,'gota_veneno',0.3,1,1,'si','Conserva el canal independiente actual del chamán');
  }
}
const suelo={bosque:[['baya',22,1,2],['seta',18,1,1],['helecho',12,1,1],['lavanda',10,1,1],['flor_silvestre',12,1,1],['flor_luna',6,1,1],['resina',8,1,1],['corteza',6,1,1],['raiz_hinchada',4,1,1],['pluma',2,1,1]],
  ruinas:[['esquirla_cristal',24,1,1],['mineral_veta',18,1,1],['corteza',12,1,1],['seda',10,1,1],['seta',10,1,1],['flor_luna',8,1,1],['resina',8,1,1],['flor_silvestre',6,1,1],['baya',4,1,2]]};
for(const [bioma,filas] of Object.entries(suelo))for(const [id,peso,min,max] of filas)
  fila(bioma,'suelo','',id,peso,min,max,'-','Recogida suelta garantizada; densidad del mapa aparte. Sin transformación elemental previa.');
// Esta tabla es la fuente editable. Las copias de docs son exportaciones; una
// regeneración posterior respeta las afinaciones de pesos hechas en la fuente.
const fuenteLoot=path.join(raiz,'nucleo/datos/loot_biomas_prototipo.tsv');
if(fs.existsSync(fuenteLoot))loot=tabla('loot_biomas_prototipo').map(f=>({...f,peso:Number(f.peso),min:Number(f.min),max:Number(f.max)}));
else {const ks=Object.keys(loot[0]);fs.writeFileSync(fuenteLoot,ks.join('\t')+'\n'+loot.map(f=>ks.map(k=>f[k]).join('\t')).join('\n')+'\n');}
// Los recogibles son recursos de combate, no pociones ni objetos de mochila.
for(const tablaId of [...new Set(loot.filter(f=>f.canal==='enemigos').map(f=>f.tabla))]){
 const base=loot.find(f=>f.tabla===tablaId);
 for(const [objeto,subcanal,peso,min,regla] of [
  ['recogible_tinta','tinta',1,base.especie==='golem'?10:6,'base 6 normal / 10 grande por masa; +4 una sola vez por debilidad o reacción'],
  ['recogible_vida','vida',.25,12,'0–25 % por necesidad; cura 12 % vida máxima; cuenta curación pendiente accesible']])
 if(!loot.some(f=>f.tabla===tablaId&&f.objeto===objeto))loot.push({...base,objeto,subcanal,peso,min,max:min,independiente:'si',nota:regla});
}
loot=loot.map(f=>({...f,subcanal:f.subcanal||'economia',
 fuente_obtencion:f.fuente_obtencion||(f.objeto==='nada'?'Sin material adicional':f.canal==='enemigos'?'Derrotar '+f.especie+' · '+f.bioma+(f.subcanal?' → recoger recurso en el suelo':' → recoger botín'):'Recoger del suelo · '+f.bioma+' (distribución propuesta)'),
 fuentes_actuales:f.subcanal==='vida'||f.subcanal==='tinta'?'Combate3D._soltar_recogibles → Botin3D; canal existente, fuera de la mochila':fuentesDe(f.objeto)}));
for(const f of loot){
  if(!['bosque','ruinas'].includes(f.bioma)||!['suelo','enemigos'].includes(f.canal)||!Number.isFinite(f.peso)||f.peso<=0||!Number.isInteger(f.min)||!Number.isInteger(f.max)||f.min<0||f.max<f.min)throw Error('Fila de loot inválida: '+JSON.stringify(f));
  if(f.independiente==='si'&&f.peso>1)throw Error('Probabilidad independiente fuera de 0..1: '+f.tabla);
}
for(const f of loot){if(f.objeto==='nada'||['recogible_vida','recogible_tinta'].includes(f.objeto))continue;const o=porId[f.objeto];if(!o)throw Error('Objeto desconocido: '+f.objeto);if(o.calidad!=='comun'||['glifo','mejora','ropa'].includes(o.uso))throw Error('Premio fijo en loot: '+f.objeto);}
const inventario=datos.objetos.map(o=>({...o,
  reparto:loot.filter(f=>f.objeto===o.id).map(f=>f.tabla).join(' | ')||'Fuera del sorteo inicial',
  politica:o.calidad==='epico'||o.calidad==='legendario'?'FIJO: asignación explícita, nunca sorteo':o.uso==='ingrediente'?'Ingrediente; revisar bioma/fuente':'Conservar fuente actual; sin incorporación automática',
  fuentes:fuentesDe(o.id),
  botin_actual:datos.botin_tablas.filter(f=>f.objeto===o.id).map(f=>f.tabla).join(' | '),
  recetas_resultado:datos.recetas.filter(r=>r.da.split(':')[0]===o.id).map(r=>r.id).join(' | '),
  recetas_ancla:datos.recetas.filter(r=>r.ancla===o.id).map(r=>r.id).join(' | ')}));
const fijos=inventario.filter(o=>['epico','legendario'].includes(o.calidad));
fs.mkdirSync(salida,{recursive:true});
function guardar(nombre,filas){const ks=Object.keys(filas[0]||{});fs.writeFileSync(path.join(salida,nombre),ks.join('\t')+'\n'+filas.map(f=>ks.map(k=>String(f[k]??'').replace(/[\r\n\t]/g,' ')).join('\t')).join('\n')+'\n');}
guardar('inventario_completo.tsv',inventario);guardar('recompensas_fijas.tsv',fijos);guardar('loot_biomas.tsv',loot);
// Guardar el esquema enriquecido en la fuente mantiene editables los pesos.
fs.writeFileSync(fuenteLoot,fs.readFileSync(path.join(salida,'loot_biomas.tsv'),'utf8'));
for(const bioma of ['bosque','ruinas'])for(const canal of ['enemigos','suelo'])guardar('loot_'+bioma+'_'+canal+'.tsv',loot.filter(f=>f.bioma===bioma&&f.canal===canal));
for(const nombre of nombres.filter(n=>n!=='objetos'))guardar(nombre+'_actual.tsv',datos[nombre]);
const resumen={fecha:'2026-12-01',objetos:inventario.length,recetas:datos.recetas.length,premios_fijos:fijos.length,filas_loot:loot.length,tablas:[...new Set(loot.map(f=>f.tabla))],integracion:'Prototipo aislado: no cambia el loot activo ni el generador'};
const paquete={...datos,inventario,loot,fijos,resumen};
fs.writeFileSync(path.join(salida,'datos.json'),JSON.stringify(paquete,null,2)+'\n');
const plantilla=leer('tools/prototipo_loot_sintesis.html');
const html=plantilla.replace('/* MODELO */',leer('tools/loot_sintesis_modelo.cjs')).replace('/* DATOS */','const DATOS='+JSON.stringify(paquete).replace(/</g,'\\u003c')+';');
fs.writeFileSync(path.join(raiz,'docs/PROTOTIPO_LOOT_SINTESIS_2026-12-01.html'),html);
console.log(JSON.stringify(resumen,null,2));
