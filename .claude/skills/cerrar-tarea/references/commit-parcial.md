# Un archivo con cambios tuyos y de otra sesión

El 2/12/2026 se corrompieron tres commits por aplicar trozos **sin contexto** (`-U0`): git los coloca por número de línea y cayeron desplazados. Con contexto, git se niega en vez de equivocarse.

1. Saca el diff con contexto: `git diff -U3 HEAD --output="<scratchpad>\mio.patch" -- ruta\compartida.gd`
2. Borra de `mio.patch` los trozos ajenos; cada uno empieza en `@@`. Si un trozo mezcla líneas tuyas y ajenas, edítalo: quita las líneas `+` ajenas y convierte en contexto (un espacio delante) las `-` ajenas.
3. `python tools\commit_mio.py --mensaje … --parche "<scratchpad>\mio.patch" --ensayo`, y sin `--ensayo` si lo que sale es solo lo tuyo.
4. Comprueba con `git show HEAD -- ruta\compartida.gd` que está lo tuyo, y con `git diff -- ruta\compartida.gd` que en el disco solo queda lo ajeno.

Si lo tuyo depende de código ajeno sin confirmar, o no se puede separar, no lo confirmes: dile a Pablo qué falta y por qué.

Las pruebas se han pasado con las dos cosas juntas, no con la versión confirmada sola. Dilo en el diario.
