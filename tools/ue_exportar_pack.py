# Exporta de Unreal (sin abrir el editor) las mallas estáticas de CUALQUIER pack que venga como proyecto, con sus recetas de material (2/12/2026).
# Es la versión general de ue_exportar_pure_nature.py: qué carpetas, dónde dejarlo y qué saltarse se le dicen por variables de entorno.
#   MS_UE_SALIDA  carpeta de salida (p. ej. E:\ue_proyectos\StylescapeNwiro_export)
#   MS_UE_RAICES  carpetas de /Game separadas por «;» (p. ej. /Game/StylescapeHD)
#   MS_UE_FUERA   trozos de ruta que se saltan, separados por «;» (opcional)
# En cmd:
#   set MS_UE_SALIDA=E:\ue_proyectos\StylescapeNwiro_export
#   set MS_UE_RAICES=/Game/StylescapeHD
#   "E:\UE_5.8\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "E:\ue_proyectos\StylescapeNwiro\StylescapeHD_56.uproject" -run=pythonscript -script="E:\magic-symbols\tools\ue_exportar_pack.py" -unattended -nop4 -nosplash -NullRHI
# (el .uproject necesita los plugins PythonScriptPlugin y EditorScriptingUtilities activados).
# Deja mallas/*.fbx, texturas/*.tga|png e informe.json (ver tools/ue_exportar_comun.py). Lo ya exportado no se repite.
# El informe se guarda cada 25 mallas, para no perderlo todo si Unreal se cae a medias.
# Después: python tools/preparar_pack_ue.py <pack>   (ver arte/fantasy_env/LEEME.md y arte/stylescape_hd/LEEME.md)
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import unreal
from ue_exportar_comun import Exportador

SALIDA = os.environ["MS_UE_SALIDA"]
RAICES = [r for r in os.environ["MS_UE_RAICES"].split(";") if r]
FUERA = tuple(f for f in os.environ.get("MS_UE_FUERA", "").split(";") if f)

reg = unreal.AssetRegistryHelpers.get_asset_registry()
ex = Exportador(SALIDA)
por_raiz = {}
otras = {}
hechas = 0
for raiz in RAICES:
    n = 0
    for d in reg.get_assets_by_path(raiz, recursive=True):
        clase = str(d.asset_class_path.asset_name)
        ruta = str(d.package_name)
        if clase != "StaticMesh":
            otras[clase] = otras.get(clase, 0) + 1
            continue
        if any(f in ruta for f in FUERA):
            continue
        try:
            ex.malla(unreal.load_asset(ruta), ruta)
        except Exception as e:
            ex.informe["errores"].append("malla " + ruta + ": " + str(e))
        n += 1
        hechas += 1
        if hechas % 25 == 0:
            ex.informe["packs"] = por_raiz
            ex.guardar()
            unreal.log("EXPORT_PACK_AVANCE %d %s" % (hechas, ruta))
    por_raiz[raiz] = n
ex.informe["packs"] = por_raiz
ex.informe["otras_clases"] = otras
ex.guardar()
i = ex.informe
unreal.log("EXPORT_PACK_FIN raices=%s mallas=%d materiales=%d texturas=%d errores=%d" % (por_raiz, len(i["mallas"]), len(i["materiales"]), len(i["texturas"]), len(i["errores"])))
