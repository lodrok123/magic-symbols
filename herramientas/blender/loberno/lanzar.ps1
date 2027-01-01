# Lanza Blender en segundo plano y devuelve su salida (la consola de Blender no llega por la tubería normal).
#   herramientas\blender\loberno\lanzar.ps1 <guion.py> [-Blend archivo.blend] [-Argumentos "a b"] [-Filtro regex]
param([Parameter(Mandatory)][string]$Guion, [string]$Blend = "", [string]$Argumentos = "", [string]$Filtro = "", [int]$Ultimas = 60)
$b = "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
$log = Join-Path $env:TEMP ("loberno_{0}.txt" -f [guid]::NewGuid().ToString("N"))
$a = "-b "
if ($Blend) { $a += "`"$Blend`" " }
$a += "--python-exit-code 7 --python `"$Guion`""
if ($Argumentos) { $a += " -- $Argumentos" }
# Turno: como mucho tres Blender a la vez entre todos los agentes (memoria del portátil).
$turnos = 1..3 | ForEach-Object { New-Object System.Threading.Mutex($false, "Local\loberno_blender_$_") }
try { $turno = [System.Threading.WaitHandle]::WaitAny([System.Threading.WaitHandle[]]$turnos) }
catch [System.Threading.AbandonedMutexException] { $turno = $_.Exception.MutexIndex }
$p = Start-Process -FilePath $b -ArgumentList $a -Wait -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$turnos[$turno].ReleaseMutex()
$t = @(Get-Content $log -Encoding UTF8) + @(Get-Content "$log.err" -Encoding UTF8) | Where-Object { $_ -notmatch "HIPEW|^Blender quit|^$" }
if ($Filtro) { $t = $t | Where-Object { $_ -match $Filtro -or $_ -match "Error|Traceback|line \d+" } }
$t | Select-Object -Last $Ultimas
Remove-Item $log, "$log.err" -ErrorAction SilentlyContinue
"SALIDA " + $p.ExitCode
exit $p.ExitCode

