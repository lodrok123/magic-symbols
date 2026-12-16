# V16 · Perfiles visuales de bioma

## Comparar sin modificar niveles

Abre LAB_BOSQUE_VISUAL.cmd. B recorre los perfiles, Tab cambia de encuadre y A alterna V15 y V16. Espacio recupera el original. Q reproduce la muestra de huellas y elementos, X limpia las marcas. El selector usa las mismas piezas y el mismo relieve en todos los casos. Es una prueba artística con la simulación pausada.

## Editar un perfil

En el inspector de Godot abre un recurso de presentacion/biomas. Los tintes de suelo multiplican el material inicial. Densidad y opacidad controlan el filtro de agua. Corriente regula su aspecto, sin cambiar el caudal físico. Hojas y partículas regulan la cantidad visible. Caída positiva desciende y negativa asciende. Los valores de zona_luz toman los colores y energías de LuzZona3D. Se conserva la dirección de la luz del mapa.

Para un perfil específico duplica un .tres, edita sus campos y asígnalo a perfil_inicial del nodo Comparador o a perfil del componente de nivel. Para añadirlo al catálogo incorpora su preload en PERFILES. Los alias de resolver relacionan la zona de iluminación y el estilo. Un nombre desconocido usa bosque.

## Uso en otros niveles

En una copia de una escena 3D que use prueba_test2.gd, añade un Node hijo con presentacion/biomas/bioma_nivel.gd. El componente espera dos fotogramas para encontrar los materiales. Con perfil vacío toma estilo y zona_luz del padre. Para alternar en ejecución usa aplicar(recurso) y restaurar(). Solo debe haber un controlador de viento activo por mundo, ya que el proyecto usa un parámetro global.

El componente básico configura luz, ambiente, suelo, agua disponible e intensidad de ráfagas. El adaptador configuracion.gd acepta además los materiales opcionales de atmósfera, vegetación, partículas y grupos de decorado que le proporciona el laboratorio. Trabaja con materiales de instancia. Si se regeneran, restaura antes de reconstruir y vuelve a aplicar el perfil. Si otro sistema modifica la iluminación durante el juego, coordina la aplicación con los cambios de zona o de hora.

Los perfiles no importan geometría, decorados ni efectos V1–V15 en niveles que no los tengan. La montaña usa la luz fría de agua y la fundición usa cueva_lava. La fundición 2D necesita su propio adaptador. No se ha modificado ninguna escena jugable.

## Verificación

Ejecuta Godot con --headless --path . --script res://herramientas/prueba_biomas_visuales.gd para probar la selección y restauración. Con ventana, --path . res://laboratorios/BosqueVisual.tscn -- --verificar genera capturas en user:// para camino y río y comprueba la vuelta a la V14 y la interacción elemental.
