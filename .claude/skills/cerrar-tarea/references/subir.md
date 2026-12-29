# Subir a GitHub cuando la rama ha divergido

Solo si Pablo ha pedido subir. La copia de trabajo la comparten varias sesiones con cambios a medias: un `git merge` o `git pull` aquí movería sus archivos, y forzar el push borraría trabajo del remoto. La fusión se hace sin tocar la copia.

1. `git fetch origin` y `git rev-list --left-right --count "HEAD...@{u}"`. Si el segundo número es 0, no ha divergido: basta con `git push origin <mi commit>:refs/heads/<rama>`.
2. `git merge-tree --write-tree --name-only --messages <mi commit> <punta remota>`. Con salida 0 no hay choques y la primera línea es el árbol fusionado. **Si hay choques, para y cuéntaselo a Pablo.**
3. Comprueba que tus archivos están en ese árbol: `git ls-tree -r --name-only <árbol>`.
4. `git commit-tree <árbol> -p <mi commit> -p <punta remota> -F <mensaje>` y `git push origin <fusión>:refs/heads/<rama>`.

Sube hasta **tu** commit, no hasta `HEAD`: los posteriores son de otras sesiones. Di a Pablo que el resultado fusionado no se ha pasado por Godot.

Si GitHub contesta `fatal error in commit_refs`, el fallo es suyo y suele ser pasajero: espera y reintenta más tarde, sin insistir.
