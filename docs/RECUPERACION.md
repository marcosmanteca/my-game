# Cómo se reconstruyó Distrito Cero

El punto de partida fue la APK ARM64 de Distrito Cero facilitada por su propietario. El juego recuperado conserva el número 1.0.0 de Android. Se mantuvo una copia intacta para comparar cada nueva exportación. La [lista de entradas de referencia](verificacion/inventario-original.json) incluye el tamaño y SHA-256 de cada archivo descomprimido. En [el informe de pruebas](VERIFICACION.md) se detallan los resultados.

## Herramientas utilizadas

| Herramienta | Versión o identificación |
| --- | --- |
| [GDRE Tools](https://github.com/GDRETools/gdsdecomp/releases/tag/v2.7.4) | 2.7.4, Linux x86_64 |
| [Godot estándar](https://godotengine.org/download/archive/4.7.2-stable/) | 4.7.2.stable.official.ed1daf0bf |
| Plantillas Android | Oficiales 4.7.2.stable, APK estándar |
| Java y Android | OpenJDK 21, Build Tools 36.0.0, Platform Tools |
| Comprobaciones automatizadas | Python 3.12 y GDScript. Linux con OpenGL mediante Mesa llvmpipe y Xvfb para las pruebas visuales |

El ejecutable de GDRE usado tiene SHA-256 `b6f75a4509af3f23f963b6d8533b6c4627714fd786d1dfc343649bac135f670b`. La plantilla oficial `android_release.apk` utilizada para ambas compilaciones tiene SHA-256 `6d1bb2cfa126a1b1c87e064a35b3cbd181bef0ec784dec1efd1d64dffa8be6cb`.

## Extracción inicial

Con la APK en una carpeta de trabajo separada y el binario de GDRE en el PATH, este comando reproduce la extracción inicial. Elige un directorio de salida vacío distinto de la copia editable.

```bash
gdre_tools.x86_64 --headless --recover="$PWD/DistritoCero-arm64.apk" --output="$PWD/extraccion-inicial"
```

El [registro de GDRE](verificacion/gdre.txt) conserva el recuento y la revisión detectada, con la ruta de trabajo local eliminada. Se extrajeron 113 archivos. GDRE verificó 109 y omitió la comprobación MD5 interna de cuatro entradas sin ese dato. Se validó después el contenido completo por SHA-256. Se descompilaron los 14 scripts y se convirtieron los 50 recursos, sin conversiones fallidas. El informe marcó 18 conversiones con pérdida en la extracción inicial. La revisión de formato de bytecode `4.5.0-stable (ebc36a7)` identificada por la herramienta es compatible con los scripts de este juego. El motor identificado por el paquete es 4.7.2.

## Trabajo posterior

1. **Configuración y código.** Se reconstruyó el archivo editable de proyecto, se eliminaron ajustes de editor generados durante la extracción y se conservaron el nombre, icono, pantalla de arranque, tamaño, renderizador, escena inicial y UID. Se recompilaron los scripts en Godot 4.7.2. Los 14 archivos de código compilado coinciden con la APK. Se conservó la distribución de líneas relevante para esa comparación.
2. **Escenas.** La escena inicial consta de un nodo con el script principal. La ciudad se genera en ejecución. La otra escena compilada es el kit 3D importado. El taller y las pruebas añadidas son herramientas de desarrollo y quedan fuera de la compilación Android.
3. **Mallas.** La conversión inicial a glTF perdía colores de vértice. Se instanció el recurso importado del paquete con Godot, se habilitó el uso del color por vértice al exportar mediante `GLTFDocument` y se normalizaron los nombres de las mallas. El GLB editable conserva las 75 piezas. Se guardó además el recurso de alta fidelidad en texto Godot para conservar los búferes exactos, mallas de sombra y niveles de detalle. Al reimportar un GLB ya cuantizado pueden cambiar esos valores. El posprocesador de [importación](../tools/fidelidad/importar_kit.gd) recupera los subrecursos originales y permite que Godot reasigne sus identificadores locales cuando el GLB y sus parámetros siguen intactos. Se comprobó el camino de edición cambiando un nombre en el GLB y, por separado, la raíz de la importación.
4. **Imágenes y fuentes.** Se recuperaron las texturas de la calle, el arte de interfaz y los tres pesos de Barlow Condensed. Se reutilizó el SVG de icono que la propia APK incluye sin convertir. Para el icono adaptativo se separaron fondo y figura, se restituyeron la transformación del dibujo y los parámetros de transparencia e importación. Se contrastaron tanto las texturas generadas por Godot como los iconos que utiliza Android.
5. **Audio.** Se recuperaron las muestras QOA de los 15 efectos y se prepararon WAV PCM mono a 24 000 Hz y 16 bits. Se compensó el redondeo de la importación con pequeños ajustes de amplitud, preservando la información de formato necesaria para volver a obtener los mismos recursos `.sample`. El ambiente se recuperó en Ogg Vorbis. Los 16 recursos de sonido exportados coinciden byte por byte.
6. **Android.** Se reconstruyó el preset a partir del manifiesto, las bibliotecas, los recursos de Android, el formato de scripts y la configuración del juego. Se incluyeron explícitamente el mapa JSON y los dos avisos de licencia. Se conservan `android:isGame=false` y `android:appCategory=8` porque así aparecen en el manifiesto original. Revisa esa categoría antes de una futura publicación. El lanzador es el alias `com.godot.game.GodotAppLauncher`.
7. **Iteración.** En cada exportación se cotejaron los recursos, el índice de montaje `assets.sparsepck`, el manifiesto, DEX, bibliotecas y firma. El orden de recorrido de archivos en algunos sistemas puede variar la representación del índice aunque los recursos individuales sean equivalentes. Las comprobaciones estrictas lo señalan. Para reproducir la referencia usa Godot 4.7.2 con las plantillas oficiales y sin caché previa.

## Qué partes no existían como archivos originales recuperables

Las herramientas no restituyen los archivos de trabajo del artista anteriores al GLB, los másteres de sonido antes de su compresión, los comentarios descartados al compilar, los archivos excluidos de la exportación, el historial de versiones ni la clave privada. El preset, los scripts del taller, los informes y la documentación se generaron durante la recuperación. El kit de precisión proviene de la escena compilada incluida en la APK.

El juego no necesita la APK original para funcionar ni para exportarse. Puede conservarse aparte para auditoría. La [APK de referencia](../build/DistritoCero-1.0.0-arm64.apk) es la descarga vigente. La variante paralela se conserva como antecedente de las pruebas documentadas.

## Firma para futuras versiones

La firma usada para las dos copias es local de prueba. Los certificados públicos aparecen en el informe. Las credenciales y los almacenes privados no forman parte del proyecto. Para actualizar la instalación original con el mismo identificador hay que disponer de la clave de firma que corresponda a esa instalación o del canal de firma original. Si existe una cuenta de distribución con firma administrada, revisa allí los certificados y el procedimiento del proveedor.

Para una línea propia de desarrollo, crea una clave independiente y usa un identificador de aplicación que no entre en conflicto con tus instalaciones. Este ejemplo para Bash crea un archivo fuera del repositorio. Usa un nombre que aún no exista. `keytool` pedirá la contraseña por consola.

```bash
mkdir -p "$HOME/claves"
keytool -genkeypair -storetype PKCS12 -keystore "$HOME/claves/distrito.p12" -alias distrito -keyalg RSA -keysize 3072 -validity 10000
```

Guarda una copia segura de la clave y su contraseña por separado. Utiliza las variables del [README](../README.md#pruebas-y-compilación) y no publiques credenciales ni registros que las contengan. Para comprobar un APK producido localmente, añade la carpeta de Build Tools al PATH y ejecuta estos comandos.

```bash
apksigner verify --verbose --print-certs build/mi-version.apk
zipalign -c -P 16 4 build/mi-version.apk
aapt dump badging build/mi-version.apk
```
