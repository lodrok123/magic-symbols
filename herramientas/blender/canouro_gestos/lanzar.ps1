# 26/12/2026 - Gestos del Canouro en Blender (paso 2). Antes: herramientas/exportar_gestos_canouro.gd. Despues: herramientas/importar_gestos_canouro.gd
#   powershell -ExecutionPolicy Bypass -File herramientas\blender\canouro_gestos\lanzar.ps1                    (gestos nuevos + .blend)
#   powershell -ExecutionPolicy Bypass -File herramientas\blender\canouro_gestos\lanzar.ps1 -Modo ida_vuelta   (los 33 antiguos sin tocar, para medir el error)
param(
    [ValidateSet('gestos', 'ida_vuelta')] [string]$Modo = 'gestos',
    [string]$Blender = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
)
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$raiz = (Resolve-Path (Join-Path $aqui '..\..\..')).Path
$carpeta = Join-Path $raiz 'output\canouro_gestos'
if (-not (Test-Path (Join-Path $carpeta 'canouro_base.glb'))) {
    Write-Error "Falta $carpeta\canouro_base.glb: lanza antes herramientas/exportar_gestos_canouro.gd"
    exit 1
}
& $Blender --background --factory-startup --python-exit-code 1 --python (Join-Path $aqui 'gestos.py') -- --carpeta $carpeta --modo $Modo
exit $LASTEXITCODE
