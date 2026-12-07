# Descarga en lib\ las librerías de librerias.txt (una sola vez).
# Uso, desde la carpeta reportes\generador:  powershell -ExecutionPolicy Bypass -File descargar_librerias.ps1
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force lib | Out-Null
foreach ($linea in Get-Content librerias.txt -Encoding UTF8) {
    $linea = $linea.Trim()
    if ($linea -eq '' -or $linea.StartsWith('#')) { continue }
    $grupo, $artefacto, $version = $linea.Split(':')
    $archivo = "lib\$artefacto-$version.jar"
    if (Test-Path $archivo) { continue }
    $url = "https://repo1.maven.org/maven2/$($grupo.Replace('.', '/'))/$artefacto/$version/$artefacto-$version.jar"
    Write-Host "Descargando $artefacto-$version.jar"
    Invoke-WebRequest -Uri $url -OutFile $archivo -UseBasicParsing
}
Write-Host "Listo: $((Get-ChildItem lib -Filter *.jar).Count) librerias en reportes\generador\lib"
