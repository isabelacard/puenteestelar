# Puente Estelar - corre la app en un Android conectado por USB.
# Espera el telefono, redirige el puerto de la API (adb reverse) e instala/lanza la app con hot reload.
# Uso: powershell -ExecutionPolicy Bypass -File scripts/android-dev.ps1 [-Release]
param([switch]$Release)

$ErrorActionPreference = 'Stop'
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$adb = Join-Path $sdk 'platform-tools\adb.exe'
if (-not (Test-Path $adb)) { throw "No encuentro adb en $adb" }

Write-Host '[android] Esperando un telefono por USB (con depuracion USB activada)...'
& $adb start-server | Out-Null
$serial = $null
while (-not $serial) {
  $lines = & $adb devices | Select-Object -Skip 1 | Where-Object { $_.Trim() }
  foreach ($l in $lines) {
    $parts = $l -split '\s+'
    if ($parts[1] -eq 'device' -and $parts[0] -notlike 'emulator-*') { $serial = $parts[0]; break }
    if ($parts[1] -eq 'unauthorized') { Write-Host '[android] Acepta el aviso "Permitir depuracion USB" en el telefono.' }
  }
  if (-not $serial) { Start-Sleep -Seconds 2 }
}
$model = (& $adb -s $serial shell getprop ro.product.model).Trim()
Write-Host "[android] Conectado: $model ($serial)"

# El telefono vera la API del PC en su propio 127.0.0.1:8787
& $adb -s $serial reverse tcp:8787 tcp:8787 | Out-Null
Write-Host '[android] adb reverse tcp:8787 -> PC:8787 listo (levanta el Backend en spacew).'

Set-Location (Join-Path $PSScriptRoot '..\apps\mobile')
$mode = if ($Release) { '--release' } else { '--debug' }
flutter run -d $serial $mode --dart-define=API_URL=http://127.0.0.1:8787
