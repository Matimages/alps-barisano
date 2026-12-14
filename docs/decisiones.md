# Decisiones

Cada fila: qué se decidió, de qué fuente sale y qué alternativa se descartó.
Lo que no tiene fuente directa se marca **SUPUESTO**; lo que decidió el autor sin fuente bibliográfica se marca
**Decisión del autor**.

Fuentes:
- **[Liu]** Liu X, Barisano G, et al. *Cross-Vendor Test-Retest Validation of Diffusion Tensor Image Analysis along
  the Perivascular Space (DTI-ALPS) for Evaluating Glymphatic System Function.* Aging Dis 2024;15(4):1885-98.
  DOI 10.14336/AD.2023.0321-2.
- **[alps.sh]** github.com/gbarisano/alps, script `alps.sh`, commit `32b67b9` (2025-09-12), licencia MIT.
  Se usa sin modificar (submódulo `vendor/alps`). Los números de línea citados son de ese commit.
- **[README-B]** README del mismo commit de github.com/gbarisano/alps.
- **[Taoka]** Taoka T, et al. Jpn J Radiol 2017;35(4):172-8. Definición del índice ALPS.
- **[ds001378]** README del dataset OpenNeuro ds001378 (Philips Intera 1.5T, DWI con b = 0 y 15 direcciones con
  b = 1000). Los DWI no traen JSON BIDS (solo los T1).
- **[Autor]** Decisiones de Matimages, 2026-12-14.

## Pipeline

Lo que hace `alps.sh` con las opciones que fija `correr_alps.sh`
(`-d 0 -e 3 -r 2.5 -t 1 -w 0 -f 1`):

| Decisión | Fuente | Alternativa descartada |
|---|---|---|
| Usar `alps.sh` tal cual, como submódulo git fijado en el commit `32b67b9` | [alps.sh] (MIT); [Autor] eligió submódulo | Copiar el script al repo; descargarlo al instalar; reimplementarlo |
| Sin denoising ni unringing (`-d 0`). Por eso no se instala MRtrix3 | **Decisión del autor**: "a diferencia de Barisano, trabajamos con 1.5T". Sin fuente bibliográfica. [README-B] deja esta opción (ejemplo 5) | `-d 1` (por defecto en [alps.sh]: `dwidenoise` + `mrdegibbs` de MRtrix3) |
| Corrección de corrientes de Foucault con `eddy_correct` (`-e 3`): registro afín de cada volumen al primero (b0). No rota los bvecs: `dtifit` usa los bvecs originales ([alps.sh] l. 502-509) | [README-B]: opción para cuando no hay JSON (ejemplo 6); ds001378 no trae JSON de los DWI; [Autor] | `eddy_cpu` (`-e 1`, por defecto; necesita el JSON); un JSON fabricado con dirección de fase supuesta (inventa metadatos); sin corrección (`-e 0`, "not recommended" en [README-B]) |
| Sin TOPUP (una sola adquisición; no se usa `-i`) | [Autor]; [alps.sh] solo corre TOPUP con un segundo DWI de fase opuesta, que ds001378 no tiene | TOPUP |
| Máscara cerebral: `bet2` sobre el primer volumen (b0) | [alps.sh] l. 469-470 y 511-521 | — |
| Sin JSON, `correr_alps.sh` crea `b0` y `b0_brain_mask` en la carpeta de salida **antes** de llamar a `alps.sh`, con los mismos comandos (`fslroi dwi b0 0 1`; `bet2 b0 b0_brain -m`). Con `-e 3` y sin JSON, `alps.sh` corre `eddy_correct` (l. 495-497) pero nunca crea la máscara que después pide `dtifit` (l. 506); `dtifit` se cae y el CSV queda vacío (visto en la prueba con ds001378, 2026-12-14) | [alps.sh] l. 469-470 (comandos); error observado | Modificar `alps.sh`; fabricar un JSON; no corregir (`-e 0`) |
| Tensor en el espacio del sujeto con `dtifit` (FSL, mínimos cuadrados) | [alps.sh] l. 501-522; [Liu] | Tensor después de registrar el DWI (repo `dti-alps-atlas`) |
| Template: JHU-ICBM-FA-1mm de FSL (`-t 1`) | [alps.sh] por defecto; [Liu] | HCP1065 (repo `dti-alps-atlas`); T1 del sujeto + MNI con `fnirt` (`-v`) |
| Registro lineal del FA al template: `flirt`, 12 grados de libertad, `corratio` (`-w 0`) | [alps.sh] l. 618 (por defecto); [Liu] | `fnirt` (`-w 1` o `-w 2`) |
| El tensor se lleva al template con `flirt -applyxfm` (interpolación trilineal), sin reorientar (`-f 1`) | [alps.sh] l. 623 (por defecto); [README-B]: según los datos de Barisano el índice es más robusto así | `vecreg` (`-f 2`), que sí reorienta el tensor |
| ROIs: las 4 esferas de 2.5 mm de radio de Barisano sobre JHU-ICBM-FA-1mm: L_SCR, R_SCR (proyección), L_SLF, R_SLF (asociación) (`-r 2.5`) | [alps.sh] `ROIs_JHU_ALPS/`; [README-B] (actualización 2025-05-28: radio 2.5 mm para seguir a [Taoka]) | Esferas de 5 mm (`old_ROIs_JHU_ALPS_5mm_radius/`); ROIs dibujadas a mano |
| Fórmula: ALPS_lado = media(Dxx_proj, Dxx_asoc) / media(Dyy_proj, Dzz_asoc); `alps` = media(ALPS_L, ALPS_R) | [alps.sh] l. 732-734; [Taoka]; [Liu] | — |

## Uso

| Decisión | Fuente | Alternativa descartada |
|---|---|---|
| El script revisa que el primer volumen sea b0 y se detiene si no | [README-B]: "the first volume should be a B0 image" (`-a`) | — |
| DICOM → NIfTI con `dcm2niix` (viene con FSL), `-z y` | [README-B]: el JSON está probado con `dcm2niix` | Otros conversores |
| Si hay JSON (DICOM convertido o BIDS), se pasa con `-m`. Con `-e 3` no cambia la corrección (sigue siendo `eddy_correct`, [alps.sh] l. 434-436); solo llena la columna `scanner` | [alps.sh] l. 286-290 | — |
| Rutas de salida y del repositorio sin espacios (los scripts se detienen si los hay) | Observado en [alps.sh] l. 544: `for r in $(echo $rois ...)` separa las rutas de las ROIs en los espacios | — |
| El DWI se copia a `<salida>/entrada/<id>.nii.gz`: así el id del CSV es el nombre del archivo o de la carpeta DICOM, y las rutas de entrada con espacios no llegan a `alps.sh` | [alps.sh] l. 716-722 (el id sale del nombre del DWI) | Pasar la ruta original |
| Varios sujetos: se corre uno por uno y se concatenan las filas de cada `alps.csv` en `alps_todos.csv` | Formato de `alps.csv` de [alps.sh] l. 713 | — |
| FSL completo con el instalador oficial (`getfsl.sh`), versión ≥ 6.0.6 | [README-B] (FSL 6.0.6 o más nuevo) | Instalar solo algunos paquetes conda de FSL (como `dti-alps-atlas`): `alps.sh` llama muchos programas de FSL |

## Notas sobre `alps.sh`

- El ejemplo 5 de [README-B] usa `-r 1`. En el commit fijado, `-r 1` no significa "ROIs por defecto": es un número y
  genera esferas de **1 mm** de radio ([alps.sh] l. 163-167). Por eso `correr_alps.sh` pasa `-r 2.5` explícito.
- `alps.sh` necesita `bash` (no `sh`) y `bc`.
- En FSL 6.0.7 los comandos de FSL están en `$FSLDIR/share/fsl/bin` (lo que agrega el instalador de FSL al PATH).
  En `$FSLDIR/bin` hay otro `cluster` (de graphviz) que no acepta `-t` (falla el paso que numera las ROIs en
  `all_ROIs_in_JHU-FA.nii.gz`); por eso `correr_alps.sh` usa `share/fsl/bin` (y `$FSLDIR/bin/dcm2niix`, que solo
  está ahí).
