# Instalación y uso, paso a paso

Todo se hace escribiendo comandos en una **terminal**. Copia cada comando tal cual y presiona Enter.

## 1. Preparar el computador (una sola vez)

**Windows 10 u 11.** El pipeline corre dentro de Linux usando WSL2.
1. Abre *PowerShell* como administrador (clic derecho → "Ejecutar como administrador") y escribe:
   ```
   wsl --install
   ```
2. Reinicia el computador. Al volver se abre "Ubuntu" y te pide crear un usuario y una contraseña de Linux
   (pueden ser distintos a los de Windows; anótalos).
3. En la ventana de Ubuntu escribe (te pedirá la contraseña de Linux):
   ```
   sudo apt update && sudo apt install -y git bc curl
   ```
   Desde ahora, "la terminal" es la ventana de **Ubuntu** (búscala en el menú Inicio).

**macOS.** Abre la app *Terminal* y escribe `xcode-select --install` (instala `git`; si ya está, lo avisa).

**Linux (Ubuntu).** Abre una terminal y escribe `sudo apt install -y git bc curl`.

## 2. Descargar e instalar (una sola vez)

En la terminal:
```
cd ~
git clone https://github.com/Matimages/alps-barisano.git
cd alps-barisano
./instalar.sh
```
`instalar.sh` descarga el script de Barisano y revisa que esté FSL. Si FSL no está, pregunta si quieres instalarlo:
responde `s`. FSL ocupa varios GB y la instalación puede tardar media hora o más. Cuando termine, **cierra la
terminal, ábrela de nuevo** y vuelve a correr:
```
cd ~/alps-barisano
./instalar.sh
```
Debe terminar con `Listo.`

> El repositorio debe quedar en una carpeta **sin espacios** en la ruta (por ejemplo `~/alps-barisano`).

## 3. Calcular el índice de un sujeto

```
cd ~/alps-barisano
./correr_alps.sh <entrada> <carpeta_salida>
```
- `<entrada>`: la carpeta con el **DICOM** de la secuencia de difusión, o el archivo `.nii.gz` del DWI con sus
  archivos `.bval` y `.bvec` al lado (mismo nombre).
- `<carpeta_salida>`: dónde guardar los resultados; **sin espacios** (por ejemplo `~/alps_salidas/paciente01`).

En Windows, el disco `C:` se ve desde Ubuntu como `/mnt/c`. Si la ruta tiene espacios, ponla entre comillas:
```
./correr_alps.sh "/mnt/c/Users/yo/Desktop/DICOM paciente01" ~/alps_salidas/paciente01
```
Con un NIfTI:
```
./correr_alps.sh /ruta/sub-01_dwi.nii.gz ~/alps_salidas/sub-01_dwi
```
Al terminar, la terminal muestra el resultado. La última columna, `alps`, es el índice (promedio de izquierda y
derecha).

## 4. Varios sujetos y un solo CSV

```
./correr_lote.sh ~/alps_salidas /ruta/dicoms/*/
```
o, con datos en formato BIDS:
```
./correr_lote.sh ~/alps_salidas /ruta/bids/sub-*/ses-*/dwi/*_dwi.nii.gz
```
Cada sujeto queda en `~/alps_salidas/<id>/` y la tabla con todos en `~/alps_salidas/alps_todos.csv` (se abre con
Excel). Si alguno falla, aparece en `~/alps_salidas/fallidos.txt` y su detalle en `~/alps_salidas/<id>/log.txt`.
Si se interrumpe, se puede volver a correr el mismo comando: los sujetos ya calculados se saltan.

## 5. Dónde están los resultados

Para cada sujeto, en `<carpeta_salida>/alps/`:
- `alps.stat/alps.csv`: el índice (columnas en el [README](../README.md#salidas)).
- `dti_FA_to_JHU-FA.nii.gz` y `all_ROIs_in_JHU-FA.nii.gz`: el FA del sujeto llevado al template y las 4 ROIs, para
  revisar a ojo que las esferas caigan en la sustancia blanca correcta. Se pueden ver con FSLeyes (viene con FSL):
  ```
  fsleyes <carpeta_salida>/alps/dti_FA_to_JHU-FA.nii.gz <carpeta_salida>/alps/all_ROIs_in_JHU-FA.nii.gz -cm red
  ```
- `alps_<fecha>_log.txt`: el registro de todo lo que hizo `alps.sh`.

En Windows, para abrir la carpeta de resultados en el Explorador, escribe en Ubuntu `explorer.exe ~/alps_salidas`.

## 6. Problemas frecuentes

| Mensaje | Qué hacer |
|---|---|
| `la carpeta de salida no puede tener espacios` | Usa una carpeta sin espacios, por ejemplo `~/alps_salidas/<id>` |
| `Ya existe .../alps.csv` | Ese sujeto ya está calculado. Para repetirlo, borra su carpeta de salida |
| `el primer volumen tiene b = ...` | `alps.sh` necesita que el primer volumen sea un b0; revisa el `.bval` |
| `el DICOM produjo N series con .bval` | La carpeta tiene más de una serie de difusión: revisa `<salida>/entrada/dcm2niix/` y entrega el `.nii.gz` correcto |
| `no encuentro ....bval` | El `.bval` y el `.bvec` deben estar junto al `.nii.gz` y llamarse igual |
| `no encuentro FSL en ...` | FSL no está instalado o no está en `~/fsl`: corre `./instalar.sh` |
