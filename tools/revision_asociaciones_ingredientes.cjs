/* Revisión visual explícita; no cambia objetos.tsv ni asignaciones de Godot.
 * Estados se refieren a correspondencia semántica, no a integración técnica. */
const revisiones={};
function anotar(ids,estado,nota,extra={}){for(const id of ids.split(','))revisiones[id]={estado,nota,...extra};}
anotar('seta','Fuente de obtención','El grupo de amanitas rojas sirve como fuente. El 2D representa una seta individual; no es una copia exacta del grupo.');
anotar('seta_asada','Base para variante','El 3D sigue siendo la amanita roja sin asar. Sirve de base, pero faltan tostado y marcas de calor.');
anotar('seta_humeda','Base para variante','La seta azul es una base compatible; el 3D necesita humedad/gotas para corresponder al 2D empapado.');
anotar('seta_helada','Base para variante','Comparte la seta azul y no muestra hielo en la captura. No confundirla con la empapada.');
anotar('seta_resonante','Base para variante','La seta azul no tiene los anillos de resonancia del icono. Falta su transformación visual.');
anotar('seta_cristalizada','Base para variante','La seta azul no tiene cristales. El 2D sí identifica la transformación; queda pendiente la versión 3D.');
anotar('seta_electrificada','No encaja','El grupo marrón no muestra ni gris pizarra ni grietas eléctricas. No se acepta como equivalente terminado del icono.',{futuro:'seta_parda'});
anotar('seta_palida','No encaja','El mismo grupo marrón no representa una seta marfil con rasgos tóxicos. Puede conservarse como otra especie.',{futuro:'seta_parda'});
anotar('esporas','Fuente de obtención','El 2D enseña la seta que expulsa las esporas, según la corrección solicitada. Es un icono de la fuente, no un montón de polvo.',{referencia:'seta'});
anotar('esporas_luminosas','Fuente de obtención','El 2D enseña la seta emisora con esporas cian. La seta resonante sirve solo como referencia de origen; su 3D actual no tiene esos efectos.',{referencia:'seta_resonante'});
anotar('flor_luna','Revisar correspondencia','En la captura de flores_blancas se ven tallos y hojas, pero no la flor blanca/lila del 2D. Revisar también el render/material antes de decidir que falta la flor.',{futuro:'ramita_prado'});
anotar('flor_ardiente,flor_rocio,flor_chispa,flor_escarcha','Sin modelo','Las variantes 2D identifican sus efectos. La flor de luna es su origen lógico, pero su 3D requiere revisión: no se enlaza automáticamente como arte válido.',{relacionado:'flor_luna'});
anotar('petalos','Fuente de obtención','Los pétalos separados y la flor completa son objetos visuales distintos. La flor de luna es la fuente; aún falta el 3D del ingrediente desprendido.',{relacionado:'flor_luna'});
anotar('lavanda','Fuente de obtención','Las espigas violetas son compatibles con la lavanda. El 3D muestra la planta completa; el 2D, la ramita recogida.');
anotar('baya','Fuente de obtención','El arbusto es la fuente, no el racimo que entra en la mochila. La captura no muestra bayas identificables. Existe un recurso de bayas separadas usado por Recolectable3D; revisar su encuadre antes de elegirlo como icono.',{alternativa:'arte/meshy/blender_interacciones/bayas_separadas.glb'});
anotar('helecho,helecho_cueva','Fuente de obtención','La planta 3D y la fronda 2D son compatibles. El icono debe representar una hoja recogida, no toda la mata.');
anotar('flor_silvestre','Revisar correspondencia','La captura parece una planta de espigas pálidas; no la flor amarilla de cinco pétalos. Revisar material/render. No dar por equivalentes solo por el nombre flores_colores.',{futuro:'espiga_silvestre'});
anotar('alga_cueva','Fuente de obtención','El manojo de hojas acuáticas es una fuente compatible. El 2D simplifica una porción recogida y cambia el verde a turquesa.');
anotar('alga_seca','Base para variante','El 3D sigue verde y húmedo. Hace falta la versión seca/ocre; no se considera terminada por compartir alga_cueva.');
anotar('alga_cargada','Base para variante','El 3D verde no tiene fisuras eléctricas ni material oscuro. Puede reutilizar geometría con transformación visual.');
anotar('musgo_cueva','Fuente de obtención','El musgo colgante es una fuente compatible. La almohadilla de musgo del 2D representa la porción recogida, no una copia del decorado.');
anotar('raiz','No encaja','La raíz reactiva tiene cristales cian grandes y aspecto mágico mineral. No representa bien la raíz común con tierra/vital del 2D.',{futuro:'raiz_cristalina'});
anotar('raiz_cenizas,raiz_hinchada,raiz_magnetica','Sin modelo','El icono conserva una raíz reconocible con su transformación. La raíz reactiva cristalina no se asigna a estas variantes por coincidencia de nombre.',{relacionado:'raiz'});
anotar('piedra','Encaja','La piedra gris corresponde al material. El 2D agrupa cantos y el 3D es una pieza: diferencia de presentación aceptable.');
anotar('esquirla_cristal','Fuente de obtención','El cristal cian es compatible, pero el 3D es un racimo. El icono representa una esquirla individual; conviene separar una punta.');
anotar('cristal_cargado','Base para variante','El 3D comparte el cristal cian y no muestra carga eléctrica. El PNG actual sí la comunica, aunque con rayos externos; revisar ese acabado más adelante.');
anotar('basalto','Revisar correspondencia','La captura es un canto azulado redondeado y el 2D es basalto oscuro columnar. El origen por enfriamiento puede justificar basalto, pero no hay correspondencia visual directa.',{futuro:'canto_azulado'});
anotar('geoda_resonante','Encaja con ajuste','La geoda abierta es inequívoca en ambas versiones. Acordar la paleta: cristales cian en el 3D y violetas en el 2D.');
anotar('pluma','Revisar correspondencia','El 3D candidato lleva mango/punta de escritura y no es una pluma suelta como el PNG. No se acepta por coincidencia de nombre.',{futuro:'pluma_escriba'});
anotar('cristal_tierra','Sin modelo','El PNG de cristal ocre entre piedras encaja con tierra. Se conserva; falta modelo de ingrediente.');
anotar('resina','Sin modelo','La gota ámbar adherida a corteza comunica resina. Se conserva el PNG; no hay modelo de ingrediente identificado.');
anotar('corteza','Sin modelo','El trozo de corteza con musgo es coherente con la función. Se conserva como ingrediente, sin asignar un tronco entero.');
anotar('panal','Sin modelo','El panal con miel identifica bien el ingrediente. Se conserva el PNG; una colmena completa sería la fuente.');
anotar('seda','Sin modelo','El ovillo blanco con cristales encaja con seda recogida de una telaraña helada: aporta frío/protección. No es seda genérica sin transformar.');
anotar('carbon','Sin modelo','El PNG representa carbón encendido, coherente con calor/tierra. Anotar esta condición; no es carbón frío.');
anotar('obsidiana','Sin modelo','La esquirla de vidrio volcánico oscuro encaja. Se conserva el PNG; no se le asigna una roca gris por similitud genérica.');
anotar('polvo_cristal','Revisar 2D','El PNG muestra granos grandes dentro de una bolsa, no polvo fino. Se conserva como recurso actual, pero no se acepta sin revisar su identidad.',{futuro:'granulado_cristalino'});
anotar('ceniza_geoda','Sin modelo','El montón violeta molido encaja con Polvo de geoda. El ID histórico ceniza_geoda no lo convierte en ceniza de fuego.');
anotar('jiron_escudo','Sin modelo','El fragmento chamuscado con remache comunica un jirón de escudo. Se conserva.');
anotar('baba_limo','Sin modelo','La masa viscosa verde es adecuada para baba. No se enlaza un limo entero como si fuera el ingrediente.');
anotar('gota_veneno','Sin modelo','La gota verde con borde violeta se distingue de la baba y comunica veneno. Se conserva.');
anotar('pluma_chaman','Sin modelo','La pluma con cuentas/hueso comunica origen chamánico, distinta de la pluma común. Se conserva.');
anotar('mineral_veta','Sin modelo','La roca atravesada por una veta violeta comunica tierra/resonancia. Propuesta 2D adecuada; falta el modelo del fragmento.');
anotar('colmillo_goblin','Sin modelo','El colmillo con raíz es inequívoco como material de criatura; falta 3D propio.');
anotar('pelaje_loberno','Sin modelo','El mechón de pelo representa material recogido; no se sustituye por el modelo entero del loberno.');
anotar('garra_canouro','Sin modelo','La garra curva con pequeño mechón identifica el material; el modelo del canouro sería su fuente.');
anotar('polvo_golem','Sin modelo','El montón de polvo y fragmentos representa el material, no un gólem pequeño. Falta 3D del ingrediente.');
anotar('nucleo_eco','Sin modelo','El núcleo con resonancia interna se distingue de la geoda abierta. Mantener como ingrediente épico con premio fijo.');
anotar('savia_elemental','Sin modelo','La gota verde con hojas internas comunica esencia vegetal. El elemental entero es su fuente; el premio épico sigue fijo.');
const futuros=[
 {id:'seta_parda',nombre:'Seta parda',desde:'seta_electrificada',afecta:['seta_electrificada','seta_palida'],tipo:'Recurso 3D',nota:'El grupo marrón puede ser una especie nueva. Sin propiedades ni receta asignadas.'},
 {id:'ramita_prado',nombre:'Ramita de prado',desde:'flor_luna',afecta:['flor_luna'],tipo:'Candidato sujeto a revisión',nota:'La captura muestra tallos y hojas. Revisar material/render antes de separar este recurso definitivamente.'},
 {id:'espiga_silvestre',nombre:'Espiga silvestre',desde:'flor_silvestre',afecta:['flor_silvestre'],tipo:'Candidato sujeto a revisión',nota:'La captura parece una espiga. Si se confirma, conservarla para otro ingrediente, no para la flor amarilla.'},
 {id:'raiz_cristalina',nombre:'Raíz cristalina',desde:'raiz',afecta:['raiz'],tipo:'Recurso 3D',nota:'Raíces con cristales cian. Podría tener una identidad mineral propia; sin imponer propiedades a la raíz común.'},
 {id:'canto_azulado',nombre:'Canto azulado',desde:'basalto',afecta:['basalto'],tipo:'Alternativa de identidad',nota:'Si se mantiene el aspecto redondeado y azulado, puede servir como otra piedra. No se afirma su composición geológica.'},
 {id:'pluma_escriba',nombre:'Pluma de escriba',desde:'pluma',afecta:['pluma'],tipo:'Recurso 3D sin integrar',nota:'Pluma de escritura con mango. Conservar como utensilio futuro, distinto de la pluma natural.'},
 {id:'granulado_cristalino',nombre:'Granulado cristalino',desde:'polvo_cristal',afecta:['polvo_cristal'],tipo:'Recurso 2D',nota:'La bolsa con granos cian puede representar un material distinto del polvo fino. Sin receta nueva asignada.'}
];
module.exports={revisiones,futuros};
