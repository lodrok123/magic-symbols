# Borde natural legible (20/12/2026)

Pablo (chat, 20/12/2026): «Integra para crear muros naturales algo para que sea legible dónde es transitable y dónde no. Revisa cómo lo hacen otros juegos para que sea natural.» Viene de la revisión de colisiones fantasma del mismo día.

## El problema

La masa `#` del bosque bloquea su casilla entera (2,3 u). Lo que se ve es un árbol por casilla, movido al azar hasta 0,35 casillas. Entre tronco y tronco se ve suelo, así que la jugadora para antes de llegar a lo que ve: hasta 0,55 u de aire en las caras que dan al suelo (medido con `herramientas/prueba_colisiones_mapa.gd`, morado en el plano). El borde no se lee: parece que se puede pasar entre los troncos y no se puede.

## Cómo lo resuelven otros juegos (vista alta y cámara fija)

Hay poco escrito sobre los bordes en concreto. Esto sale de lo que sí está publicado (sobre muros invisibles, legibilidad y affordance) y de lo que se ve en los juegos de referencia.

1. **Un borde se ve continuo.** En Zelda (Link's Awakening, Minish Cap), el borde transitable lo marca un seto, un acantilado o una fila de rocas sin huecos, alineado con la rejilla. Cuando hay un hueco a la vista, el hueco se puede pasar. Si se ve un hueco que no se puede pasar, el jugador lo vive como un error de diseño (Game Developer, «Invisible walls and player limits»).
2. **Lo que cierra mide más que la rodilla.** Lo bajo (matas, flores, piedras planas) se lee «se pasa por encima»; lo que llega a la cintura o más se lee «no se pasa». Hob y Tunic separan las dos alturas con claridad. Aquí ya existe la regla: lo de menos de 0,45 u se pisa (`ColisionPieza.ALTO_MIN_SOLIDO`).
3. **El mismo vocabulario siempre.** Si una pieza cierra en un sitio, no puede atravesarse en otro. Death's Door y Hades usan siempre las mismas familias de borde (roca, barandilla, raíz) y el jugador aprende el idioma.
4. **Contraste y luz.** Lo jugable va más claro y con más detalle; lo que no se juega, más oscuro y más simple (Game Developer, «6 elements of visual guidance»; Sable en la GDC 2022: la luz es lo que más pesa en la legibilidad). Encaja con la decisión de que el muro tenga poca masa visual (28/11).
5. **La línea de choque es la línea del pie.** El jugador juzga el borde por donde la pieza toca el suelo, no por la copa. Por eso el frente de lo que cierra tiene que estar donde para el personaje.

## Lo que se ha hecho (primera versión, para que Pablo lo vea)

- **Cinta de cierre** (`PruebaTest2._cierre_borde`): en cada cara de una casilla `#` del bosque que da a suelo pisable van 3 piezas del papel nuevo `cierre_borde` de `presentacion/tabla_decorado_bioma.gd`, seguidas a lo largo de la cara y con el frente en la línea de la casilla, que es donde para la jugadora. Sin estirar piezas: solo escala uniforme de 0,9 a 1,1.
- **Vocabulario elegido** (tras 3 pasadas mirando las capturas): matas densas (`fantasyforest_bush3`, 0,85 u), helechos grandes (`largefern3`, 0,8 u) y alguna raíz grande (`bigroots_1`). Verde oscuro, con poca masa visual. Las rocas (`stone4`, `stone5`, `mossyrock_5`) se probaron y quedan con peso 0: con la luz del bosque salen grises claras y hacen una muralla que salta sobre el verde.
- **Seto de poco detalle** (Pablo, 20/12: «usaría setos con poco detalle para rellenar huecos; así es más legible»): detrás de la orla, a lo largo de toda la cara, 3 bultos lisos por casilla (esferas aplastadas de 0,85 u de alto y 0,9 u de fondo, verde oscuro abajo y más claro arriba, en un solo MultiMesh). El frente se queda 0,08 u detrás de la línea de choque para que la orla asome delante. No es el `seto_seco` (es de puzle y se quema). `MS_SETO_BORDE=0` lo apaga.
- **Solo dibujo:** la colisión sigue siendo la casilla. No se hornea: sale de las letras en cada carga, también en los niveles horneados. `MS_CIERRE_BORDE=0` lo apaga para comparar.

## Lo que queda para decidir

- Si esta familia de rocas y raíces vale como «lo que cierra», o si Pablo prefiere otra (seto denso, empalizada de troncos, talud de tierra).
- Si el suelo de la masa debe oscurecerse (franja de hojarasca y sombra de contacto al pie de la cinta) para reforzar el contraste del punto 4.
- Si el mismo criterio se lleva a la cueva (pared `#` de roca) y a los muretes `bajo=si`.
- Los arbustos `arbusto` hoy cierran en la masa (`masa_menor`) y se atraviesan en los claros: es justo lo que el punto 3 desaconseja.

## Fuentes

- Game Developer, «Invisible Walls and Player Limits»: https://www.gamedeveloper.com/design/invisible-walls-and-player-limits
- Wikipedia, «Invisible wall»: https://en.wikipedia.org/wiki/Invisible_wall
- Game Developer, «6 elements of visual guidance»: https://gamedeveloper.com/design/6-elements-of-visual-guidance
- Game Developer, «How Shedworks refined the art of Sable in pursuit of readability» (GDC 2022): https://www.gamedeveloper.com/marketing/how-shedworks-refined-the-art-of-sable-in-pursuit-of-readability
- 80 Level, resumen de la charla de David Shaver (GDC 2018) sobre encuadre y bloqueo: https://80.lv/articles/blockmesh-tips-from-david-shaver/
- Unity, «Level design basics: guiding players without telling them»: https://unity.com/blog/level-design-basics
