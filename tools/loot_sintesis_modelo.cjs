/* Modelo del prototipo: no lee ni modifica la partida de Godot. */
(function (raiz) {
  'use strict';
  const lista = texto => !texto || texto === '-' ? [] : texto.split(',').map(x => x.trim()).filter(Boolean);
  function totales(objetos, eleccion) {
    const porId = Object.fromEntries(objetos.map(o => [o.id, o])), total = {};
    for (const [id, n] of Object.entries(eleccion)) {
      const o = porId[id];
      if (!o || !Number.isInteger(n) || n <= 0) continue;
      for (const et of lista(o.etiquetas)) total[et] = (total[et] || 0) + Number(o.potencia) * n;
    }
    return total;
  }
  function evaluar(objetos, receta, eleccion, bolsa, oro, lugar) {
    const total = totales(objetos, eleccion), errores = [], requisitos = {};
    if (!receta) return {ok:false, errores:['Elige una receta'], total, requisitos};
    for (const req of lista(receta.requiere)) {
      const [et, n] = req.split('>='); requisitos[et] = Number(n);
      if ((total[et] || 0) < Number(n)) errores.push('Falta ' + et + ': ' + (Number(n) - (total[et] || 0)));
    }
    if (receta.ancla && receta.ancla !== '-' && !(eleccion[receta.ancla] > 0)) errores.push('Falta el ingrediente obligatorio: ' + receta.ancla);
    const ids = new Set(objetos.map(o => o.id));
    for (const [id,n] of Object.entries(eleccion)) {
      if (!ids.has(id) || !Number.isInteger(n) || n < 0 || n > (bolsa[id] || 0)) errores.push('Cantidad no disponible: ' + id);
    }
    if (!lista(receta.donde).includes(lugar)) errores.push('Esta receta no se prepara en ' + lugar);
    // Sintesis.puede cobra el oro declarado también al recibir un lugar hoguera.
    const coste = Number(receta.oro);
    if (oro < coste) errores.push('Faltan ' + (coste - oro) + ' monedas');
    return {ok:!errores.length, errores, total, requisitos, coste};
  }
  function sugerir(objetos, receta, bolsa) {
    if (!receta) return {};
    const eleccion = {}, requisitos = Object.fromEntries(lista(receta.requiere).map(x => {const [et,n]=x.split('>=');return [et,Number(n)];}));
    if (receta.ancla !== '-' && bolsa[receta.ancla] > 0) eleccion[receta.ancla] = 1;
    const candidatos = objetos.filter(o => (o.calidad === 'comun' || o.id === receta.ancla) && Number(o.potencia) > 0)
      .sort((a,b) => Number(a.potencia)-Number(b.potencia) || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
    for (const o of candidatos) {
      while ((eleccion[o.id] || 0) < (bolsa[o.id] || 0)) {
        const total = totales(objetos, eleccion);
        if (!lista(o.etiquetas).some(et => (total[et] || 0) < (requisitos[et] || 0))) break;
        eleccion[o.id] = (eleccion[o.id] || 0) + 1;
      }
    }
    return eleccion;
  }
  function fabricar(objetos, receta, eleccion, estado, lugar) {
    const revision = evaluar(objetos, receta, eleccion, estado.bolsa, estado.oro, lugar);
    if (!revision.ok) return {ok:false, revision, estado};
    const [id,n] = receta.da.split(':');
    if(id === 'mejora' && (estado.mejoras?.[n] || 0) >= (estado.topes?.[n] ?? Infinity))
      return {ok:false, revision:{...revision,ok:false,errores:['La mejora ya está al máximo']},estado};
    const nuevo = {...estado, bolsa:{...estado.bolsa}, oro:estado.oro-revision.coste, mejoras:{...(estado.mejoras || {})}};
    for (const [id,n] of Object.entries(eleccion)) nuevo.bolsa[id] -= n;
    if (id === 'mejora') nuevo.mejoras[n] = (nuevo.mejoras[n] || 0) + 1;
    else nuevo.bolsa[id] = (nuevo.bolsa[id] || 0) + Number(n);
    return {ok:true, revision, estado:nuevo};
  }
  function azarSemilla(semilla) {
    let s = Number(semilla) >>> 0;
    return () => {s = (Math.imul(s,1664525)+1013904223) >>> 0; return s / 4294967296;};
  }
  function tirar(filas, azar) {
    filas = filas.filter(f=>!f.subcanal || f.subcanal==='economia');
    const res = {}, poner = f => {if(f.objeto !== 'nada') res[f.objeto]=(res[f.objeto]||0)+Number(f.min)+Math.floor(azar()*(Number(f.max)-Number(f.min)+1));};
    const normales = filas.filter(f=>f.independiente !== 'si'), suma=normales.reduce((s,f)=>s+Number(f.peso),0);
    if(suma>0) {let x=azar()*suma; for(const f of normales) {x-=Number(f.peso);if(x<0){poner(f);break;}}}
    for(const f of filas.filter(f=>f.independiente === 'si')) if(azar()<Number(f.peso)) poner(f);
    return res;
  }
  const limitar=x=>Math.min(1,Math.max(0,x));
  function probVida(vida,maxima,pendiente=0) {
    const h=limitar((vida+pendiente)/Math.max(1,maxima));
    return .15*limitar((1-h)/.20)+.10*limitar((.50-h)/.30);
  }
  function recuperar(filas,reserva,azar,bonificacion=false) {
    const pendientes=[...(reserva.pendientes||[])], nuevos=[];
    for(const f of filas.filter(f=>f.subcanal==='tinta'||f.subcanal==='vida')) {
      const vidaPendiente=pendientes.filter(p=>p.tipo==='vida').reduce((s,p)=>s+p.valor,0);
      const prob=f.subcanal==='vida'?probVida(reserva.vida,reserva.vidaMax,vidaPendiente):Number(f.peso);
      if(azar()<prob) {
        const valor=f.subcanal==='vida'?.12*reserva.vidaMax:Number(f.min)+(bonificacion?4:0);
        const p={tipo:f.subcanal,valor};pendientes.push(p);nuevos.push(p);
      }
    }
    return {...reserva,pendientes,nuevos};
  }
  function recoger(reserva) {
    let vida=reserva.vida,tinta=reserva.tinta,recuperadoVida=0,recuperadoTinta=0,desperdiciado=0;
    const pendientes=[];
    for(const p of reserva.pendientes||[]) {
      const falta=p.tipo==='vida'?reserva.vidaMax-vida:reserva.tintaMax-tinta;
      if(falta<=0){pendientes.push(p);continue;}
      const n=Math.min(falta,p.valor);desperdiciado+=p.valor-n;
      if(p.tipo==='vida'){vida+=n;recuperadoVida+=n;}else{tinta+=n;recuperadoTinta+=n;}
    }
    return {...reserva,vida,tinta,pendientes,recuperadoVida,recuperadoTinta,desperdiciado};
  }
  const api = {lista,totales,evaluar,sugerir,fabricar,azarSemilla,tirar,probVida,recuperar,recoger};
  if(typeof module !== 'undefined') module.exports=api; else raiz.LootSintesis=api;
})(globalThis);
