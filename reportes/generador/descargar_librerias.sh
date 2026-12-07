#!/usr/bin/env bash
# Descarga en lib/ las librerías de librerias.txt (una sola vez).
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p lib
grep -v '^#' librerias.txt | grep -v '^\s*$' | while IFS=: read -r grupo artefacto version; do
  archivo="lib/$artefacto-$version.jar"
  [ -f "$archivo" ] && continue
  url="https://repo1.maven.org/maven2/${grupo//.//}/$artefacto/$version/$artefacto-$version.jar"
  echo "Descargando $artefacto-$version.jar"
  curl -fsSL -o "$archivo" "$url"
done
echo "Listo: $(ls lib | wc -l) librerías en reportes/generador/lib"
