# Gondemunde · Estudio de Ruinas

Abrir `res://escenas/PruebaRuinasGondemunde.tscn` y pulsar F6. La geometría se construye al iniciar la escena. El mapa de la demo sigue intacto.

- WASD o flechas para caminar. V alterna la vista baja. Tab cambia la altura de la cámara de recorrido. En las calles estrechas la cámara sube para despejar el primer plano.
- El umbral de adamantio se abre por proximidad para recorrer el estudio. Las viviendas son fachadas de ambientación. El interior visitable es la cárcel.
- Las piedras laterales y el reguero conducen a la bifurcación. Ambos ramales vuelven al eje de la cárcel. La Torre da Hedra marca el horizonte y queda fuera de la zona transitable.
- Las mirillas y bisagras distinguen las celdas. Las hojas cruzadas por hierro con un rombo de bronce señalan accesos sellados. El patio permite rodear el pozo.

La referencia narrativa y arquitectónica es Ciudadela de Gondemunde, láminas 1, 10–12, 17–28, 39–50 y 68–70. La puesta en escena reutiliza el modelado y el shader de la piedra de Rebote, la vegetación del proyecto y la elfa intermedia. Las celdas, el sello y el manantial son ambientales. Esta escena no añade puzles ni cambia la progresión.

Prueba de recorrido desde la raíz del proyecto con Godot 4

```
godot --headless --fixed-fps 60 --script res://herramientas/prueba_gondemunde.gd
```

