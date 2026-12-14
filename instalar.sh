#!/usr/bin/env bash
# Instalador mínimo (macOS, Linux y Windows con WSL2/Ubuntu).
#   1. Descarga alps.sh de Barisano en vendor/alps (submódulo fijado en un commit).
#   2. Revisa que FSL esté instalado; si no está, ofrece instalarlo con el instalador oficial de FSL.
#   3. Revisa que estén los programas que usa alps.sh.
# No instala MRtrix3: este repo no usa denoising (ver docs/decisiones.md).
set -e
cd "$(dirname "$0")"

case "$(pwd)" in *" "*)
  echo "ERROR: esta carpeta tiene espacios en su ruta ($(pwd))."
  echo "alps.sh falla con espacios. Mueve el repositorio a una ruta sin espacios (por ejemplo ~/alps-barisano)."
  exit 1 ;;
esac

echo "1/3  Descargando alps.sh de Barisano..."
git submodule update --init
chmod +x correr_alps.sh correr_lote.sh

echo "2/3  Buscando FSL..."
export FSLDIR="${FSLDIR:-$HOME/fsl}"
if [ ! -x "$FSLDIR/share/fsl/bin/dtifit" ]; then
  echo "No encontré FSL en $FSLDIR."
  echo "Se puede instalar con el instalador oficial (getfsl.sh): ocupa varios GB y tarda un rato."
  echo "FSL es gratis para uso no comercial; revisa su licencia en https://fsl.fmrib.ox.ac.uk/fsl/docs/license.html"
  read -r -p "¿Instalar FSL ahora en $FSLDIR? [s/N] " respuesta
  if [ "$respuesta" = "s" ] || [ "$respuesta" = "S" ]; then
    curl -Ls https://fsl.fmrib.ox.ac.uk/fsldownloads/fslconda/releases/getfsl.sh | sh -s -- "$FSLDIR"
  else
    echo "Sin FSL no se puede calcular el índice. Instálalo y vuelve a correr ./instalar.sh"; exit 1
  fi
fi

echo "3/3  Revisando programas..."
falta=0
for p in fslroi fslhd fslmaths fslstats bet2 eddy_correct dtifit flirt cluster; do
  [ -x "$FSLDIR/share/fsl/bin/$p" ] || { echo "  falta $p en $FSLDIR/share/fsl/bin"; falta=1; }
done
[ -x "$FSLDIR/bin/dcm2niix" ] || { echo "  falta dcm2niix en $FSLDIR/bin"; falta=1; }
[ -f "$FSLDIR/data/atlases/JHU/JHU-ICBM-FA-1mm.nii.gz" ] || { echo "  falta el template JHU-ICBM-FA-1mm de FSL"; falta=1; }
command -v bc > /dev/null || { echo "  falta bc (en Ubuntu/WSL: sudo apt install bc)"; falta=1; }
[ -f vendor/alps/alps.sh ] || { echo "  falta vendor/alps/alps.sh"; falta=1; }
if [ $falta -ne 0 ]; then echo "Instalación incompleta: revisa lo que falta arriba."; exit 1; fi

echo "Listo. FSL $(cat "$FSLDIR/etc/fslversion" 2>/dev/null) en $FSLDIR."
echo "Prueba:  ./correr_alps.sh <dwi.nii.gz o carpeta DICOM> <carpeta_salida>"
