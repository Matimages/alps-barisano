# alps-barisano

Cálculo del índice **DTI-ALPS** con el pipeline original de Liu, Barisano et al. (2024), usando el script
[`alps.sh`](https://github.com/gbarisano/alps) de Giuseppe Barisano **sin modificarlo**. Este repositorio solo agrega
un instalador, dos scripts para correrlo sobre uno o varios sujetos (DICOM o NIfTI) y la documentación en español.

Es la alternativa "estándar publicada" al repositorio propio `Matimages/dti-alps-atlas` (privado; proyecto de
magíster BME423, UV), para MRI clínica de 1.5T.

## De dónde viene

- Pipeline y ROIs: Liu X, Barisano G, et al. *Cross-Vendor Test-Retest Validation of Diffusion Tensor Image Analysis
  along the Perivascular Space (DTI-ALPS) for Evaluating Glymphatic System Function.* Aging Dis 2024;15(4):1885-98.
  DOI [10.14336/AD.2023.0321-2](https://doi.org/10.14336/AD.2023.0321-2).
- Código: https://github.com/gbarisano/alps (licencia MIT, © 2023 Giuseppe Barisano), incluido como submódulo en
  `vendor/alps`, fijado en el commit `32b67b9` (2025-09-12).
- Índice ALPS: Taoka T, et al. Jpn J Radiol 2017;35(4):172-8.

Si se usa, Barisano pide citar el paper **y** el enlace a su repositorio.

## Qué hace

`correr_alps.sh` llama a `alps.sh` con `-d 0 -e 3 -r 2.5 -t 1 -w 0 -f 1`. Para cada sujeto:

1. (Si la entrada es DICOM) conversión a NIfTI con `dcm2niix`.
2. Máscara cerebral con `bet2` sobre el b0 y corrección de corrientes de Foucault y movimiento con `eddy_correct`
   (FSL). Sin denoising y sin TOPUP.
3. Tensor en el espacio del sujeto con `dtifit` (FSL).
4. Registro lineal (12 grados de libertad) del FA al template JHU-ICBM-FA-1mm de FSL con `flirt`.
5. El tensor se lleva al template con la misma matriz (`flirt -applyxfm`, sin reorientar) y se extraen Dxx, Dyy, Dzz.
6. Promedios en 4 esferas de 2.5 mm de radio (corona radiata superior = proyección, fascículo longitudinal superior
   = asociación, a cada lado) y
   ALPS_lado = media(Dxx_proj, Dxx_asoc) / media(Dyy_proj, Dzz_asoc); **alps = media(ALPS_izq, ALPS_der)**.

Cada opción, con su fuente y la alternativa descartada, está en [`docs/decisiones.md`](docs/decisiones.md).

## En qué se diferencia de `dti-alps-atlas`

| | alps-barisano (este repo) | dti-alps-atlas (v1.0) |
|---|---|---|
| Implementación | `alps.sh` de Barisano, sin cambios | Propia (Python + FSL + DSI Studio) |
| Denoising | No (`-d 0`) | No |
| Corrección de movimiento | `eddy_correct` (afín por volumen) | `eddy_cpu` |
| Cuándo se calcula el tensor | **Antes** del registro, en el sujeto (`dtifit`) | **Después**: el DWI se lleva al atlas con los bvecs rotados y el tensor se calcula ahí (DSI Studio) |
| Template / atlas | JHU-ICBM-FA-1mm (FSL) | HCP1065 1 mm (FSL) |
| Paso al atlas | `flirt` afín 12 gdl; tensor con `-applyxfm`, sin reorientar | Registro afín (DIPY) del FA; DWI al atlas |
| ROIs | Esferas de 2.5 mm de Barisano | Las mismas esferas (Liu et al.) |
| Fórmula | media(L, R) | media(L, R) |
| Control de calidad | Los archivos para revisar a ojo (FA en el template + ROIs) | Semáforo (movimiento, registro, orientación en las ROIs) |
| Interfaz | Línea de comandos | App |

## Instalación y uso

Instructivo completo, pensado para alguien no técnico: [`docs/instalacion_y_uso.md`](docs/instalacion_y_uso.md).
Resumen (macOS, Linux o Windows con WSL2/Ubuntu):

```bash
cd ~
git clone https://github.com/Matimages/alps-barisano.git
cd alps-barisano
./instalar.sh                                                 # descarga alps.sh y revisa FSL (lo instala si falta)
./correr_alps.sh <carpeta DICOM o dwi.nii.gz> ~/alps_salidas/<id>           # un sujeto
./correr_lote.sh ~/alps_salidas <entrada1> <entrada2> ...                  # varios -> alps_todos.csv
```

Requisitos: FSL ≥ 6.0.6 (instalador oficial), `bash`, `bc`, `git`, `curl`. No necesita MRtrix3 (no hay denoising).

## Salidas

En `<carpeta_salida>/alps/alps.stat/alps.csv` (formato de `alps.sh`):

| Columna | Contenido |
|---|---|
| `id` | Nombre del archivo NIfTI o de la carpeta DICOM |
| `scanner` | Fabricante según el JSON (vacío si la entrada no trae JSON) |
| `x_proj_L`, `x_assoc_L`, `y_proj_L`, `z_assoc_L` | Dxx en proyección y asociación, Dyy en proyección, Dzz en asociación (izquierda) |
| `x_proj_R`, `x_assoc_R`, `y_proj_R`, `z_assoc_R` | Lo mismo a la derecha |
| `alps_L`, `alps_R`, `alps` | Índice izquierdo, derecho y su promedio |

`alps.sh` también deja `fa+md_alps.csv` (FA y MD en las mismas ROIs), los mapas `dti_*` de `dtifit`, el FA en el
template (`dti_FA_to_JHU-FA.nii.gz`), las ROIs (`all_ROIs_in_JHU-FA.nii.gz`) y un log.

## Prueba con ds001378

Probado el 2026-12-14 en Windows 11 + WSL2 (Ubuntu), FSL 6.0.7.23, con `correr_lote.sh` sobre los DWI ses-01 de
sub-control01 y sub-control02 de OpenNeuro ds001378 (Philips 1.5T, b = 1000, 15 direcciones, sin JSON).
Unos 3.5 minutos por sujeto.

| Sujeto | alps_L | alps_R | alps |
|---|---|---|---|
| sub-control01_ses-01 | 1.64 | 1.62 | 1.63 |
| sub-control02_ses-01 | 1.44 | 1.33 | 1.38 |

## Limitaciones

- Sin denoising: decisión del autor para 1.5T, sin fuente bibliográfica (ver `docs/decisiones.md`).
- `eddy_correct` es la corrección más simple de FSL y no rota los bvecs; `alps.sh` usa los originales.
- Sin TOPUP (una sola adquisición).
- Sin JSON, `alps.sh` (`-e 3`) no crea la máscara cerebral que necesita `dtifit` y el CSV queda vacío.
  `correr_alps.sh` la crea antes con los mismos comandos de `alps.sh` (`fslroi` + `bet2`); es lo único que se agrega
  al pipeline de Barisano.
- El tensor se lleva al template sin reorientarlo (opción por defecto de `alps.sh`).
- Las rutas de salida y del repositorio no pueden tener espacios (limitación de `alps.sh`).

## Licencias

`alps.sh` y las ROIs: MIT, © 2023 Giuseppe Barisano (ver `vendor/alps/LICENSE`). FSL tiene su propia licencia
(gratis para uso no comercial). Este repositorio no incluye datos de sujetos ni templates.
