# Revisión de las mouras por secciones (2/1/2027)

Pablo, tras ver la primera revisión: «Revisa los modelos uno a uno con varios agentes de revisión y con la referencia ve sección por
sección revisando el modelo. No veo ninguno bien.»

Trece revisores independientes (uno por oficio, sin conocer el veredicto anterior) compararon cada personaje con su lámina en diez
secciones, sobre tableros de referencia | juego por vista y por mitad del cuerpo: `docs/capturas/vecinos/mouras_revision/secciones/<oficio>/`.
Cada informe está en esta carpeta (`<oficio>.md`).

**Resultado: ninguno pasa.** Nota media de los trece: 3,2 sobre 10 (de 3 a 4). La primera revisión, que daba 45 piezas por buenas
mirándolas en pequeño, estaba mal: esas 45 sacan aquí un 3,6 de media puestas en el juego.

| | media | reparto |
|---|---|---|
| Fidelidad de la pieza generada a su recorte (78) | 5,8 | 24 con 7 u 8 · 42 con 5 o 6 · 12 con 4 o menos |
| Cómo queda puesta en el juego (65) | 3,3 | 4 con 6 · 7 con 5 · 33 con 3 o 4 · 21 con 2 o menos |

Fallos GRAVES contados en los trece informes, por causa: encaje 54 · textura 48 · tamaño o posición 38 · pieza 37 · falta 5.

## Lo que se repite

**De la colocación y el encaje (mío; se arregla sin créditos):**
1. Calzado enorme y con el pie atravesándolo, en los doce que van calzados. Lo escalé al pie del cuerpo del juego, que es grande, y el
   cuerpo no tiene zonas de piel que apagar bajo la ropa.
2. Capas invertidas: la blusa o el vestido de debajo sale por encima del corpiño o del sobrevestido (constructora, orfebre, artista).
3. Delantales y mandiles atravesados por la falda y puestos como sobrefalda entera (agricultora, herrera, hilandera, orfebre, ganadera).
4. Capas y mantones pequeños, subidos al cuello y tiesos (custodia, viajera, hilandera, minera, ganadera, cazadora).
5. Rígidos fuera de escala o de sitio: carcaj y bandolera al doble, peineta gigante, mochila en la nuca, bolsas flotando.
6. Bajos en jirones, rajas y agujeros (bombachos de cantera y minera, faldas, cuellos).

**De la generación (trece piezas parecidas por lámina; pide volver a generar):**
7. Tela de otra pieza en costados y espaldas: 22 de las 78 tienen la espalda incoherente con el frente.
8. Doce piezas irreconocibles (4 o menos): capa de la custodia (azul, era verde), capa de la cazadora, vestido de la maestra, de la
   minera y de la cantera, vestido de lino y fajín de la constructora, delantal de la agricultora (tubo cerrado), falda y brazales
   de la herrera, mantón y huso de la hilandera.
9. Dibujo borroso y oro convertido en crema en casi todas. El arreglo de «espalda con la tela del frente» lo estira en los costados.

**Del planteamiento (decide Pablo):**
10. Las figuras llevan más de seis piezas: cinturón con hebilla (agricultora, cantera, ganadera, minera, maestra), mangas de la
    cazadora, vendas de la viajera, pulseras, la segunda horquilla. No tienen recorte y por eso no existen.
11. Láminas que se contradicen: botines en la figura y zapato bajo en el recorte (agricultora, orfebre); panel azul en la figura de
    la maestra y vestido crema liso en el recorte.
12. El cuerpo: las figuras son más recias o más gruesas que el cuerpo del juego, y la silueta gruesa descoloca esta ropa.
13. El brillo: el juego pone a toda la ropa rugosidad 0,72 («juguete», `jugador/pj_3d.gd`); sobre telas claras las quema a blanco.

## Pieza a pieza

Fidelidad: la pieza generada frente a su recorte. Puesta: cómo queda en el juego. Sobre 10.

| oficio (nota) | pieza | fidelidad | puesta | lo peor |
|---|---|---|---|---|
| agricultora (3) | blusa | 5 | 4 | Restos de tela marrón en cuello, sisa y nuca, y bordado de escote duplicado detrás. |
| agricultora (3) | falda | 7 | 6 | De frente casi no se ve y la enagua es un jirón con filo rojizo. |
| agricultora (3) | delantal | 3 | 2 | Envuelve toda la falda y convierte el traje en un vestido blanco. |
| agricultora (3) | zapatos | 6 | 2 | Enormes, abiertos en abanico y con el talón atravesándolos. |
| agricultora (3) | cesta | 6 | sin montar | Pierde el naranja vivo y gana una hortaliza que no existe. |
| agricultora (3) | hoz | 6 | sin montar | Hoja pesada y sin brillo dorado. |
| artista (4) | blusa | 6 | 4 | Invade el escote y pierde el volante del puño. |
| artista (4) | corpino | 6 | 3 | Borde roto, trozos sobre el cuello y sisas huecas. |
| artista (4) | falda | 7 | 4 | Por delante es un revoltijo rosa y borroso con huecos. |
| artista (4) | fajin | 7 | 5 | Queda como cinta plana rosa. |
| artista (4) | zapatos | 5 | 2 | El pie los atraviesa y son gigantes. |
| artista (4) | pandereta | 6 | sin montar | Las sonajas no son las del concepto. |
| cantera (3) | vestido | 4 | 3 | La espalda y los costados son de otro vestido, y el cuello se come la barbilla. |
| cantera (3) | pantalones | 5 | 2 | Agujeros de piel en las corvas, y quedan flacos y grises. |
| cantera (3) | botas | 5 | 2 | Enormes, con el pantalón por fuera y el pie atravesando la suela. |
| cantera (3) | brazales | 6 | 6 | Dibujo confuso de lado, y algo anchos. |
| cantera (3) | bolsa | 7 | 5 | Cuelga del aire porque no hay cinturón. |
| cantera (3) | martillo | 7 | sin montar | Cabeza gris oscura, no piedra clara. |
| cazadora (3,5) | vestido | 6 | 4 | Costados ocres estirados, bajo roto y sin mangas crema. |
| cazadora (3,5) | capa | 3 | 3 | Manchas azules y ninguna capucha. |
| cazadora (3,5) | cinturon | 7 | 4 | Flota inclinado, con el zurrón grande y fuera del cuerpo. |
| cazadora (3,5) | botas | 8 | 4 | Enormes y con la piel asomando entre cordones y suela. |
| cazadora (3,5) | brazales | 7 | 5 | Quedan como pulseras estrechas. |
| cazadora (3,5) | carcaj | 8 | 2 | Al doble de su tamaño, tapa la espalda y no asoma por el hombro. |
| constructora (3) | sobrevestido | 6 | 2 | El cuerpo queda enterrado bajo la blusa y la falda rota en aletas. |
| constructora (3) | vestido_lino | 4 | 2 | Va por fuera, con mangas-saco borrosas y tela morada en el bajo. |
| constructora (3) | fajin | 3 | 2 | No rodea la cintura: parche delantero diminuto. |
| constructora (3) | botas | 7 | 4 | Sobredimensionadas, con pierna desnuda encima. |
| constructora (3) | planos | 7 | sin montar | Tono gris sin el crema del papel (dudoso por la luz). |
| constructora (3) | escuadra | 8 | sin montar | Madera más apagada que el naranja del concepto. |
| custodia (3) | capa | 3 | 2 | Corta, rígida y azul, deja la espalda sin capa. |
| custodia (3) | vestido | 6 | 5 | Banda central crema y borrosa en lugar de dorada. |
| custodia (3) | cinturon | 7 | 5 | Queda fino y tapado, y pierde protagonismo. |
| custodia (3) | xiganton | 7 | 6 | Flota sobre la falda sin colgar del cinto. |
| custodia (3) | broche | 5 | 4 | Gema turquesa lavada, en la punta de un cuello que vuela. |
| custodia (3) | anilla | 5 | 3 | Pulsera torcida y sin relieve. |
| ganadera (4) | vestido | 5 | 4 | Raya central, raja de perfil y bajo hecho jirones. |
| ganadera (4) | capa_lana | 5 | 5 | Pequeña, alta y blanca: pierde el peso de la lana. |
| ganadera (4) | panuelo | 6 | 3 | Puesto como faja rígida sobre la barriga. |
| ganadera (4) | botas | 6 | 4 | Piel por la puntera y pie alargado. |
| ganadera (4) | bolsa | 7 | 4 | Flota ladeada, sin cinto. |
| ganadera (4) | cayado | 8 | sin montar | Pierde el tono cálido. |
| herrera (3) | camisa | 5 | 3 | Cuello convertido en mancha crema con malla rota. |
| herrera (3) | mandil | 5 | 2 | Envuelve toda la falda y se entrelaza con ella. |
| herrera (3) | falda | 4 | 3 | Espalda con tela de otro personaje y jirones que atraviesan el mandil. |
| herrera (3) | botas | 6 | 4 | Gigantes y claras, con piel por la suela. |
| herrera (3) | martillo | 7 | sin montar | Mango demasiado oscuro. |
| herrera (3) | brazales | 4 | 4 | Motivo de hoja ajeno y holgura en la muñeca. |
| hilandera (3) | vestido | 5 | 4 | Mangas y espalda con otra tela, y perfora el delantal. |
| hilandera (3) | manton | 4 | 2 | Queda como esclavina con parches azul y tartán. |
| hilandera (3) | delantal | 6 | 2 | Gigante, brillante, a la altura del pecho y atravesado por la falda. |
| hilandera (3) | zapatos | 6 | 4 | Largos como aletas y con piel por debajo. |
| hilandera (3) | huso | 4 | sin montar | Ha perdido el dorado. |
| hilandera (3) | ovillo | 6 | sin montar | Color apagado y silueta poligonal. |
| maestra (3) | tunica | 5 | 3 | Galones a rayas, mangas rotas y parches crema en la espalda. |
| maestra (3) | vestido | 2 | 3 | Convierte el centro del personaje en una franja ciruela. |
| maestra (3) | estola | 6 | 1 | Arrugada en el cuello y rota en fragmentos. |
| maestra (3) | zapatos | 6 | 3 | El pie desnudo los atraviesa por talón y empeine. |
| maestra (3) | libro | 6 | sin montar | Ha perdido el marrón rojizo y el oro. |
| maestra (3) | horquilla | 7 | 3 | Solo hay una y el tallo cruza la frente. |
| minera (3) | vestido | 4 | 4 | La llama magenta del frente. |
| minera (3) | manton | 5 | 2 | Encogido a bufanda, ya no es el volumen del personaje. |
| minera (3) | pantalones | 6 | 2 | Rotos por detrás, con las pantorrillas al aire. |
| minera (3) | botas | 6 | 3 | Gigantes y con piel entre los cordones. |
| minera (3) | bandolera | 7 | 2 | Doble de grande, flotando y sin cruzar el pecho. |
| minera (3) | farol | 6 | sin montar | No parece encendido ni dorado. |
| orfebre (3,5) | blusa | 5 | 2 | Va por fuera del corpiño y enseña un cuello rojo. |
| orfebre (3,5) | corpino | 5 | 1 | Prácticamente no se ve. |
| orfebre (3,5) | falda | 6 | 4 | Costados a franjas rojas y trasera pixelada. |
| orfebre (3,5) | delantal | 7 | 6 | Tapa toda la trasera, donde el concepto solo tiene dos solapas. |
| orfebre (3,5) | zapatos | 6 | 3 | Enormes y con el pie asomando. |
| orfebre (3,5) | peineta | 8 | 2 | Gigante y sin clavar. |
| viajera (3) | capa | 6 | 1 | Es una gorguera con repisa delantera en vez de una capa envolvente larga. |
| viajera (3) | vestido | 7 | 4 | Columna blanca central con raja y bordados borrosos. |
| viajera (3) | botas | 5 | 3 | Enormes y con la piel atravesándolas. |
| viajera (3) | mochila | 8 | 5 | Demasiado alta y despegada, ocupa el sitio de la capucha. |
| viajera (3) | bolsa | 7 | 3 | De canto en la cadera, tapada y sin correa. |
| viajera (3) | catalejo | 6 | sin montar | Ha perdido el oro y el tono cálido. |

## Cómo se hizo

- Fotos del juego a 1000 × 1720 por vista (antes 500 × 860), con la cabeza, el pelo y la piel del concepto; pose de reposo.
- Tableros: `0_entero` (tres vistas), `1`–`6` (frente, perfil y espalda, mitad de arriba y mitad de abajo) y `7_piezas` (recorte, pieza
  generada de frente y de espalda). En `7_piezas` la luz oscurece las piezas: su color no vale; medido con luz plana, la claridad de
  la textura coincide con la del recorte y el color sale algo menos saturado.
- Lo que los revisores no pudieron juzgar: nada en movimiento; la cabeza y el peinado (son de otro lote).
