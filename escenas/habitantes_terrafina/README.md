# Habitantes de Terra Fina

Abre Prueba.tscn con F6 en Godot. Es una escena heredada de la plaza, separada del mapa y de las dos escenas binarias que genera el exportador. El mensajero empieza cerca del punto de entrada. Acércate y pulsa la tecla de interacción para conversar. Otra pulsación confirma el cierre. Alejarse cancela.

## Añadir a tu nivel

1. Arrastra Poblacion.tscn a la raíz del nivel jugable. Mantén su escala a 1 y su origen en cero. Usa una sola población por nivel.
2. Añade instancias de Habitante.tscn como hijos directos de Poblacion. Ponles un nombre e identidad únicos. La posición del nodo representa los pies.
3. En Ficha arrastra un recurso .tres. Duplica la ficha antes de personalizarla si quieres que las otras copias conserven sus datos. Los textos y oficios de ejemplo son provisionales.
4. Si debe pasear, rellena Recorrido con desplazamientos locales desde el origen. Por ejemplo (2,0,0) y (2,0,3). Al final vuelve al origen en línea recta. Deja libre el camino de ida y vuelta. Este primer sistema no calcula rutas ni añade obstáculos. Con la lista vacía se queda en su puesto.
5. Puedes asignar una escena decorativa sin colisiones a Accesorio y ajustar Anclaje y Giro accesorio en el espacio del modelo. Es un complemento fijo. No sigue huesos. Comprueba los accesorios en ejecución.
6. Conecta la señal conversacion de Poblacion al nivel para recibir identidad y acción al confirmar el cierre. Las acciones de ejemplo son identificadores para integrar después con encargos, tienda o historia. La segunda frase se recuerda mientras la escena siga cargada.

## Vecinos ya colocados

Al entrar, Poblacion busca los modelos Vecino_* bajo su padre y compara sus rutas GLB con las fichas de Adoptar. Los dos actuales mantienen su transformación, el bloqueo de la plaza y las animaciones. Si varias copias usan un modelo se toma la primera ficha coincidente. Si quieres controlar cada una por separado, usa instancias manuales y elimina esa ficha de Adoptar para evitar dobles interacciones.

Los índices Vecino_* pueden variar al volver a exportar. No uses esos índices como claves permanentes de misión. Para personajes de historia usa Identidad en una instancia manual. La vista previa se conecta a la jugadora del grupo spellcaster. También se puede asignar Jugador explícitamente.

## Arte

La escala de las fichas está en unidades del juego, con la conversión de la maqueta de 1,65 a 1. Para otro GLB, configura escala y frente en grados. Si el clip no se detecta por nombre en el primer AnimationPlayer, indica las pistas de reposo, hablar y caminar. Sin clip específico usa el reposo. No se modifican los archivos de animación compartidos.

