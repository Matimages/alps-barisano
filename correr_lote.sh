#!/usr/bin/env bash
# Corre correr_alps.sh sobre varios sujetos y junta los resultados en un solo CSV.
#
# Uso:   ./correr_lote.sh <carpeta_salida> <entrada1> [<entrada2> ...]
#
# Cada <entrada> es lo mismo que acepta correr_alps.sh (carpeta DICOM o .nii.gz con .bval/.bvec).
# Ejemplos:
#   ./correr_lote.sh ~/alps_salidas /ruta/dicoms/*/
#   ./correr_lote.sh ~/alps_salidas /ruta/bids/sub-*/ses-*/dwi/*_dwi.nii.gz
#
# Cada sujeto queda en <carpeta_salida>/<id>/. Los sujetos ya calculados se saltan.
# Al final: <carpeta_salida>/alps_todos.csv (una fila por sujeto, mismas columnas que alps.csv)
# y <carpeta_salida>/fallidos.txt si alguno falló (su detalle queda en <carpeta_salida>/<id>/log.txt).
set -uo pipefail

aqui="$(cd "$(dirname "$0")" && pwd)"
if [ $# -lt 2 ]; then
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi
salida="$1"; shift
mkdir -p "$salida"
rm -f "$salida/fallidos.txt"

for entrada in "$@"; do
  entrada="${entrada%/}"
  if [ -d "$entrada" ]; then id="$(basename "$entrada")"
  else id="$(basename "$entrada")"; id="${id%.gz}"; id="${id%.nii}"; fi
  if [ -f "$salida/$id/alps/alps.stat/alps.csv" ]; then
    echo "== $id: ya calculado, se salta"; continue
  fi
  echo "== $id"
  mkdir -p "$salida/$id"
  if ! "$aqui/correr_alps.sh" "$entrada" "$salida/$id" > "$salida/$id/log.txt" 2>&1; then
    echo "   FALLÓ (ver $salida/$id/log.txt)"
    echo "$entrada" >> "$salida/fallidos.txt"
  fi
done

# Consolidar: encabezado una vez + la fila de cada sujeto.
csvs=("$salida"/*/alps/alps.stat/alps.csv)
if [ -f "${csvs[0]}" ]; then
  head -n 1 "${csvs[0]}" > "$salida/alps_todos.csv"
  for c in "${csvs[@]}"; do tail -n +2 "$c" >> "$salida/alps_todos.csv"; done
  echo "Listo: $salida/alps_todos.csv ($(( $(wc -l < "$salida/alps_todos.csv") - 1 )) sujetos)"
fi
[ -f "$salida/fallidos.txt" ] && echo "Fallaron $(wc -l < "$salida/fallidos.txt") entradas: ver $salida/fallidos.txt"
exit 0
