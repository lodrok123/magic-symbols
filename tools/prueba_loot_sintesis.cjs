/* Pruebas del prototipo y sus datos; node tools/prueba_loot_sintesis.cjs */
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
const M=require('./loot_sintesis_modelo.cjs'),raiz=path.resolve(__dirname,'..');
const D=JSON.parse(fs.readFileSync(path.join(raiz,'docs/loot_sintesis_2026-12-01/datos.json'),'utf8'));
let comprobaciones=0;function comprobar(cond,motivo){assert.ok(cond,motivo);comprobaciones++;}
const ids=new Map(D.objetos.map(o=>[o.id,o]));
comprobar(ids.size===D.objetos.length,'IDs únicos');
for(const f of D.loot){const recurso=['recogible_vida','recogible_tinta'].includes(f.objeto);comprobar(recurso||f.objeto==='nada'||ids.has(f.objeto),'Objeto existente');comprobar(recurso||f.objeto==='nada'||ids.get(f.objeto).calidad==='comun','Sin épicos ni legendarios aleatorios');comprobar(f.min>=0&&f.max>=f.min&&f.peso>0,'Rango y peso válidos');comprobar(!!f.fuente_obtencion&&!!f.fuentes_actuales,'Fuente visible y trazable');}
for(const tabla of D.resumen.tablas){
 const filas=D.loot.filter(f=>f.tabla===tabla),normales=filas.filter(f=>f.independiente!=='si');
 comprobar(normales.reduce((s,f)=>s+f.peso,0)===100,'Peso ponderado 100: '+tabla);
 const a=M.azarSemilla(123),b=M.azarSemilla(123);
 for(let i=0;i<80;i++){assert.deepEqual(M.tirar(filas,a),M.tirar(filas,b));comprobaciones++;}
 if(filas[0].canal==='suelo')comprobar(!filas.some(f=>f.objeto==='nada'),'Recogida siempre material');
 if(filas[0].canal==='enemigos'){
  comprobar(filas.some(f=>f.subcanal==='vida')&&filas.some(f=>f.subcanal==='tinta'),'Ambos recursos por especie');
  assert.deepEqual(M.tirar(filas,M.azarSemilla(72)),M.tirar(filas.filter(f=>f.subcanal==='economia'),M.azarSemilla(72)));comprobaciones++;
 }
}
for(const [vida,esperado] of [[100,0],[90,.075],[80,.15],[50,.15],[40,.1833333333],[20,.25]])comprobar(Math.abs(M.probVida(vida,100)-esperado)<1e-8,'Curva vida: '+vida);
comprobar(M.probVida(20,100,80)===0,'Cuenta curación pendiente');
const filasRec=D.loot.filter(f=>f.tabla==='loot_ruinas_enemigos_golem');
let reserva={vida:20,vidaMax:100,tinta:30,tintaMax:100,pendientes:[]};
reserva=M.recuperar(filasRec,reserva,()=>0,true);
comprobar(reserva.pendientes.some(p=>p.tipo==='vida'&&p.valor===12),'Vida recogible 12 %');
comprobar(reserva.pendientes.some(p=>p.tipo==='tinta'&&p.valor===14),'Tinta grande y bonus único');
comprobar(reserva.vida===20&&reserva.tinta===30,'No restaura antes de recoger');
let recogido=M.recoger(reserva);comprobar(recogido.vida===32&&recogido.tinta===44&&recogido.pendientes.length===0,'Recogida aplica recursos');
recogido=M.recoger({...reserva,vida:100,tinta:100});comprobar(recogido.pendientes.length===2,'Barras llenas conservan pendientes');
recogido=M.recoger({...reserva,vida:99,tinta:99});comprobar(recogido.vida===100&&recogido.tinta===100&&recogido.desperdiciado===24,'Exceso no supera máximos');
const receta=id=>D.recetas.find(r=>r.id===id);
let estado={bolsa:{baya:3},oro:0,mejoras:{},topes:{defensa:2}};
let mezcla=M.fabricar(D.objetos,receta('pocion'),{baya:3},estado,'hoguera');
comprobar(mezcla.ok&&mezcla.estado.bolsa.pocion===1&&mezcla.estado.bolsa.baya===0,'Fabricar consume y produce');
comprobar(estado.bolsa.baya===3&&!estado.bolsa.pocion,'No muta estado de entrada');
for(const seleccion of [{baya:2},{baya:4},{baya:-1},{baya:1.5},{inventado:3}])comprobar(!M.fabricar(D.objetos,receta('pocion'),seleccion,estado,'hoguera').ok,'Rechazar cantidades o ingredientes inválidos');
comprobar(!M.evaluar(D.objetos,receta('infusion_brezo'),{lavanda:4},{lavanda:4},100,'hoguera').ok,'Ancla obligatoria');
comprobar(!M.evaluar(D.objetos,receta('pocion_grande'),{baya:6,raiz_hinchada:1},{baya:6,raiz_hinchada:1},0,'alquimista').ok,'Oro insuficiente');
comprobar(!M.evaluar(D.objetos,receta('pocion_grande'),{baya:6,raiz_hinchada:1},{baya:6,raiz_hinchada:1},100,'hoguera').ok,'Taller incompatible');
comprobar(M.totales(D.objetos,{corteza:2}).proteccion===4&&M.totales(D.objetos,{corteza:2}).tierra===4,'Aporta a cada etiqueta');
const seleccion=M.sugerir(D.objetos,receta('pocion'),{baya:3,savia_elemental:1});
comprobar(!seleccion.savia_elemental&&seleccion.baya===3,'Sugerencia no gasta épicos');
const bolsa=Object.fromEntries(D.objetos.map(o=>[o.id,30])),topes=Object.fromEntries(D.mejoras.map(m=>[m.id,Number(m.tope)]));
for(const r of D.recetas){
 let eleccion=M.sugerir(D.objetos,r,bolsa);const e={bolsa,oro:1000,mejoras:{},topes},lugar=M.lista(r.donde)[0];
 // Las recetas avanzadas exigen seleccionar materiales raros deliberadamente.
 if(!M.evaluar(D.objetos,r,eleccion,bolsa,1000,lugar).ok) eleccion={...bolsa};
 const res=M.fabricar(D.objetos,r,eleccion,e,lugar);
 comprobar(res.ok,'Receta fabricable con ingredientes: '+r.id);
 comprobar(res.estado.oro===1000-Number(r.oro),'Coste exacto: '+r.id);
 if(r.da.startsWith('mejora:')){const id=r.da.slice(7);comprobar(!M.fabricar(D.objetos,r,eleccion,{...e,mejoras:{[id]:topes[id]}},lugar).ok,'Tope mejora: '+id);}
}
const html=fs.readFileSync(path.join(raiz,'docs/PROTOTIPO_LOOT_SINTESIS_2026-12-01.html'),'utf8');
for(const s of html.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(s[1]);
comprobar(!html.includes('/* DATOS */')&&!html.includes('/* MODELO */'),'HTML autónomo con datos y modelo');
// Ejecuta los controladores con elementos mínimos de prueba. Verifica los flujos
// sin necesitar navegador; no sustituye la revisión visual del documento.
const vm=require('node:vm');
class Elemento {
 constructor(id){this.id=id;this.value='';this.textContent='';this.hidden=false;this.dataset={};this.options=[];}
 set innerHTML(v){this.html=v;if(this.id==='receta'||this.id==='especie'){
  this.options=[...v.matchAll(/<option(?: value="([^"]*)")?>([^<]*)<\/option>/g)].map(m=>({value:m[1]||m[2]}));this.value=this.options[0]?.value||'';
 }}
 get innerHTML(){return this.html||'';}
 setAttribute(k,v){this[k]=v;}
}
const elementos=Object.fromEntries([...html.matchAll(/id="([^"]+)"/g)].map(m=>[m[1],new Elemento(m[1])]));
for(const [id,value] of Object.entries({bioma:'bosque',canal:'suelo',semilla:'42',tiradas:'10',lugar:'hoguera',oro:'0',vida:'40',tinta:'30',bonus:'0'}))elementos[id].value=value;
const contexto=vm.createContext({document:{getElementById:id=>elementos[id],querySelectorAll:()=>[]}});
for(const s of html.matchAll(/<script>([\s\S]*?)<\/script>/g))vm.runInContext(s[1],contexto);
comprobar(elementos.tablaLoot.innerHTML.includes('Bayas'),'UI lista inicial');
elementos.simular.onclick();comprobar(elementos.resultadoLoot.textContent.includes('10 tiradas'),'Simulación de expedición');
elementos.cargar.onclick();elementos.receta.value='pocion';elementos.receta.onchange();elementos.sugerir.onclick();
comprobar(!elementos.fabricar.disabled,'UI permite mezcla con sugerencia');elementos.fabricar.onclick();
comprobar(elementos.registro.textContent.includes('Poción'),'UI registra resultado');
elementos.bioma.value='ruinas';elementos.canal.value='enemigos';elementos.canal.onchange();elementos.especie.value='golem';elementos.especie.onchange();
comprobar(elementos.tablaLoot.innerHTML.includes('Polvo de gólem'),'UI filtra bioma y especie');
comprobar(elementos.tablaLoot.innerHTML.includes('Fuente de obtención')&&elementos.tablaLoot.innerHTML.includes('Derrotar golem'),'UI muestra fuente');
elementos.simular.onclick();comprobar(elementos.pendientes.textContent.includes('100.0 tinta'),'UI genera tinta sin meterla en mochila');
elementos.recoger.onclick();comprobar(elementos.tinta.value===100,'UI recoge hasta el máximo');
elementos.caducar.onclick();comprobar(elementos.pendientes.textContent.includes('0.0 tinta'),'UI caduca pendientes');
elementos.vaciar.onclick();comprobar(elementos.registro.textContent==='Sin mezclas todavía.','Reinicio del laboratorio');
console.log('TOTAL DE FALLOS: 0 · '+comprobaciones+' comprobaciones');
