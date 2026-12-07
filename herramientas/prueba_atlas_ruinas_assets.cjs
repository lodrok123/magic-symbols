/* Comprueba el atlas entregado: recursos, búsqueda, grupos y selección persistente. */
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const raiz=path.resolve(__dirname,'..'),rel='docs/PROPUESTA_PUZLES_RUINAS_ASSETS_2026-12-06.html';
const html=fs.readFileSync(path.join(raiz,rel),'utf8');
let n=0;function ok(c,m){assert.ok(c,m);n++;}
for(const m of html.matchAll(/(?:href|src)="(\.\.\/[^"#]+)"/g))ok(fs.existsSync(path.resolve(raiz,'docs',m[1])),m[1]);
const tarjetas=[...html.matchAll(/<article data-n="(\d+)" data-grupo="([^"]*)" data-texto="([^"]*)">([\s\S]*?)<\/article>/g)].map(m=>({dataset:{n:m[1],grupo:m[2],texto:m[3]},hidden:false,titulo:m[4].match(/<h2>(.*?)<\/h2>/)[1],querySelector(){return{textContent:this.titulo}}}));
ok(tarjetas.length===10,'diez mapas');ok((html.match(/<svg /g)||[]).length===10,'diez planos SVG');
const cajas=tarjetas.map(t=>({dataset:{favorita:t.dataset.n},checked:false}));
const elementos={buscar:{value:''},grupo:{value:'todas'},cuenta:{textContent:''},copiar:{textContent:''}};
const memoria=new Map();let copiado='';
const contexto={document:{querySelectorAll:s=>s==='article'?tarjetas:cajas,getElementById:id=>elementos[id]},localStorage:{getItem:k=>memoria.get(k),setItem:(k,v)=>memoria.set(k,v)},navigator:{clipboard:{writeText:async t=>{copiado=t}}},prompt:()=>{throw Error('No debe necesitar prompt')}};
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];
vm.runInNewContext(script,contexto);
const visibles=()=>tarjetas.filter(t=>!t.hidden);
ok(visibles().length===10,'todas al abrir');
elementos.grupo.value='compacta';elementos.grupo.onchange();ok(visibles().length===6,'seis compactas');
elementos.grupo.value='especial';elementos.grupo.onchange();ok(visibles().length===4,'cuatro instalaciones');
elementos.grupo.value='todas';elementos.buscar.value='sincronizacion';elementos.buscar.oninput();ok(visibles().length===1&&visibles()[0].dataset.n==='2','búsqueda sin tilde');
elementos.buscar.value='';cajas[1].checked=true;cajas[1].onchange();cajas[6].checked=true;cajas[6].onchange();
ok([...memoria.values()][0]==='[2,7]','dos favoritas guardadas');
elementos.grupo.value='favoritas';elementos.grupo.onchange();ok(visibles().length===2,'filtrar favoritas');
(async()=>{await elementos.copiar.onclick();ok(copiado==='2 · La prensa que debe seguir trabajando\n7 · El muelle que viene a ti','selección con saltos de línea');
vm.runInNewContext(script,{...contexto});ok(cajas[1].checked&&cajas[6].checked,'recuperar selección al reabrir');
console.log(`COMPROBACIONES: ${n}\nTOTAL DE FALLOS: 0`);
})().catch(e=>{console.error(e);process.exitCode=1});
