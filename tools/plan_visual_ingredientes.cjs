/* Necesidad de representación: una ausencia de malla no siempre es un defecto.
 * Plan de producción, no cambio de las mecánicas actuales de recogida. */
module.exports=function planVisual(objeto,fuentes){
 const ff=fuentes.filter(f=>f.objeto===objeto.id),tipos=new Set(ff.map(f=>f.fuente));
 if(tipos.has('recoger'))return {categoria:'Fuente 3D + icono',modelo_propio:false,
  nota:'Necesita una fuente visible e interactuable en el mundo. Puede ser una planta, mata o roca; el ingrediente de mochila usa el 2D y no necesita además una malla suelta exclusiva.'};
 if(tipos.has('reaccion')||tipos.has('pulso'))return {categoria:'2D + reacción de la fuente',modelo_propio:false,
  nota:'El resultado puede representarse con su icono, una vez obtenido. Reutilizar la fuente 3D y su cambio de estado/feedback; no producir una malla distinta por variante. La implementación actual puede seguir pidiendo E para recoger: este plan no la cambia.'};
 if(tipos.has('reactivo')||tipos.has('golpe')||tipos.has('romper')||objeto.id==='carbon'||ff.some(f=>['arbol','seto'].includes(f.de)))return {categoria:'2D + fuente reactiva',modelo_propio:false,
  nota:'El árbol, nido, colmena, cristal o geoda comunica la acción. El material obtenido puede ser 2D; si cae al suelo, usar representación de botín compartida. Malla propia solo si se diseña una interacción física con el fragmento.'};
 if(tipos.has('enemigo')||tipos.has('cofre')||['pelaje_loberno','garra_canouro','gota_veneno'].includes(objeto.id))return {categoria:'2D + botín compartido',modelo_propio:false,
  nota:'Se obtiene del enemigo o del cofre: basta un icono y un botín compartido cuando haya caída física. No necesita una malla exclusiva de pelo, garra, polvo o esencia. Los premios épicos siguen siendo fijos.'};
 return {categoria:'2D suficiente; revisar fuente',modelo_propio:false,
  nota:'No se exige modelo por defecto. Confirmar la vía de obtención; si solo se entrega o procesa en bolsa, basta el icono. Si se introduce como recolectable del mundo, habrá que diseñar su fuente 3D.'};
};
