#!/usr/bin/env bash
# Calcula el índice DTI-ALPS de UN sujeto con alps.sh de Barisano (vendor/alps, sin modificar).
#
# Uso:   ./correr_alps.sh <entrada> <carpeta_salida>
#
# <entrada> puede ser:
#   - una carpeta con el DICOM del DWI (se convierte con dcm2niix, incluido en FSL), o
#   - un archivo .nii o .nii.gz con su .bval y .bvec al lado, con el mismo nombre
#     (si además hay un .json con ese nombre, alps.sh lo usa para la columna "scanner").
#
# Opciones de alps.sh que se fijan aquí (fuente de cada una en docs/decisiones.md):
#   -d 0    sin denoising ni unringing
#   -e 3    corrección de corrientes de Foucault con eddy_correct (no necesita el .json)
#   -r 2.5  esferas de 2.5 mm de Barisano (L/R SCR y L/R SLF)
#   -t 1    template JHU-ICBM-FA-1mm de FSL
#   -w 0    registro lineal (flirt, 12 grados de libertad)
#   -f 1    el tensor se lleva al template con flirt -applyxfm (sin reorientar)

aqui="$(cd "$(dirname "$0")" && pwd)"
export FSLDIR="${FSLDIR:-$HOME/fsl}"
[ -f "$FSLDIR/etc/fslconf/fsl.sh" ] || { echo "ERROR: no encuentro FSL en $FSLDIR. Corre ./instalar.sh"; exit 1; }
source "$FSLDIR/etc/fslconf/fsl.sh"
# share/fsl/bin tiene solo los comandos de FSL; en $FSLDIR/bin hay otro "cluster" (de graphviz) que no sirve.
export PATH="$FSLDIR/share/fsl/bin:$PATH"
set -euo pipefail

if [ $# -ne 2 ]; then
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi
entrada="${1%/}"
salida="$2"
case "$salida" in *" "*)
  echo "ERROR: la carpeta de salida no puede tener espacios (alps.sh falla con ellos): $salida"; exit 1 ;;
esac
if [ -f "$salida/alps/alps.stat/alps.csv" ]; then
  echo "Ya existe $salida/alps/alps.stat/alps.csv: borra o renombra $salida para volver a calcular."; exit 1
fi
mkdir -p "$salida/entrada"
salida="$(cd "$salida" && pwd)"

# 1. Dejar el DWI como <id>.nii.gz + .bval + .bvec (+ .json) en salida/entrada.
#    alps.sh toma el id (primera columna del CSV) del nombre del DWI.
if [ -d "$entrada" ]; then
  id="$(basename "$entrada")"
  tmp="$salida/entrada/dcm2niix"
  mkdir -p "$tmp"
  "$FSLDIR/bin/dcm2niix" -z y -f "%p_%s" -o "$tmp" "$entrada" > "$tmp/dcm2niix.log"
  shopt -s nullglob
  bvals=("$tmp"/*.bval)
  if [ ${#bvals[@]} -ne 1 ]; then
    echo "ERROR: el DICOM produjo ${#bvals[@]} series con .bval (se espera 1). Revisa $tmp y entrega el .nii.gz del DWI."
    exit 1
  fi
  origen="${bvals[0]%.bval}"
  nii="$origen.nii.gz"
else
  nii="$entrada"
  origen="${entrada%.gz}"; origen="${origen%.nii}"
  id="$(basename "$origen")"
fi
for ext in bval bvec; do
  [ -f "$origen.$ext" ] || { echo "ERROR: no encuentro $origen.$ext"; exit 1; }
done
e="$salida/entrada/$id"
cp "$nii" "$e.nii${nii##*.nii}"
cp "$origen.bval" "$e.bval"
cp "$origen.bvec" "$e.bvec"
[ -f "$origen.json" ] && cp "$origen.json" "$e.json"

# 2. Requisito de alps.sh: el primer volumen debe ser un b0.
read -r b_primero _ < "$e.bval"
if [ "$b_primero" != "0" ]; then
  echo "ERROR: el primer volumen tiene b = $b_primero; alps.sh necesita que sea un b0."; exit 1
fi

# 3. Correr alps.sh de Barisano.
opciones=(-a "$e.nii${nii##*.nii}" -b "$e.bval" -c "$e.bvec" -d 0 -e 3 -r 2.5 -t 1 -w 0 -f 1 -o "$salida/alps")
if [ -f "$e.json" ]; then
  opciones+=(-m "$e.json")
else
  # Error de alps.sh (commit 32b67b9): con -e 3 y sin JSON no crea la máscara b0_brain_mask que después pide
  # dtifit (l. 495-506), y dtifit se cae. Se crea antes con los mismos comandos que alps.sh usa en sus otras
  # ramas (l. 469-470). Ver docs/decisiones.md.
  mkdir -p "$salida/alps"
  fslroi "$e.nii${nii##*.nii}" "$salida/alps/b0" 0 1
  bet2 "$salida/alps/b0" "$salida/alps/b0_brain" -m
fi
bash "$aqui/vendor/alps/alps.sh" "${opciones[@]}"

echo
echo "Resultado ($salida/alps/alps.stat/alps.csv):"
cat "$salida/alps/alps.stat/alps.csv"
