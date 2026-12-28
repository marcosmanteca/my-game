# Verificación de Distrito Cero 1.0.0

La rama principal ofrece una única APK, la [compilación principal](../build/DistritoCero-1.0.0-arm64.apk). Las referencias a la variante paralela documentan pruebas históricas de la recuperación.

## Resultado

La compilación principal conserva **las 113 entradas de `assets/` y las 197 entradas ajenas a la firma** de la APK de referencia. Se compararon el tamaño y el SHA-256 de cada archivo descomprimido. También se confirmó su igualdad leyendo los bytes. Las dos APK tienen 200 entradas en el mismo orden y miden 40 781 127 bytes cada una. Los archivos APK completos tienen hashes diferentes.

| Medida | Referencia y principal |
| --- | --- |
| Entradas iguales | 199 de 200 |
| Entradas añadidas o ausentes | 0 |
| Única entrada con contenido diferente | `META-INF/DISTRITO.RSA` |
| Contenido de `assets/` | 113 de 113 idénticas |
| Scripts recompilados y shader | 14 GDScript compilados y 1 shader idénticos |
| Escenas compiladas | Principal y kit 3D idénticos |
| Audio | 15 efectos y 1 ambiente idénticos |
| Texturas y originales de arranque | 17 entradas idénticas |
| Código y motor Android | DEX y las dos bibliotecas ARM64 idénticos |
| Manifiesto y recursos Android | Los mismos bytes |
| Firma y alineación | `apksigner verify` reconoce v2 y v3. `zipalign -c -P 16 4` valida las nuevas APK. |

Las firmas v2 y v3 residen en un bloque del contenedor situado fuera de las entradas ZIP. También cambian las marcas de tiempo ZIP. La nueva clave explica que Android no permita instalar la compilación principal encima de la original. El tamaño idéntico no demuestra por sí solo la equivalencia del juego.

La variante **Distrito Cero Prueba** usa un identificador y nombre independientes. Conserva todos los recursos de Godot. Coinciden 195 de las 200 entradas. Las cinco diferencias previstas están en `AndroidManifest.xml`, `resources.arsc`, `META-INF/DISTRITO.RSA`, `META-INF/DISTRITO.SF` y `META-INF/MANIFEST.MF`.

## Identificación de las copias

| APK | SHA-256 |
| --- | --- |
| Original del propietario | `2e5ce951615504936be15132065eb4eddc8858a51d59e353b6d1a93f71a2ef27` |
| Principal recuperada | `3dbf4cb9b22ae66f3773159cf5c11e050669372bc84768c2f9491768cae5e34a` |
| Prueba paralela | `081d92ceec67f79e77d84d3f834e3c1cc21a12507a53f3ba5210dc768ed11abc` |

El certificado original tiene la huella SHA-256 `fb8f1bd1bdc9e1c7069a4e5a58160e23ae1d130a7aafdd351bf6a78430d09721`. Ambas compilaciones nuevas usan el certificado local de prueba con huella `7b0c1b7e6e11730be5991c0d9b2697e5cd835e29fc242518ae0d1f4bb329314d`.

## Pruebas ejecutadas sobre el contenido del juego

Se ensayaron cuatro variantes en el mismo equipo y con la misma versión de Godot. Se importó desde los archivos editables y se ejecutaron también los recursos extraídos de la APK original, la APK recuperada y la paralela. Para las APK, [verificar.py](../tools/verificar.py) prepara archivos temporales con los 109 recursos en sus rutas `res://` y los abre con `--main-pack`. Los dos perfiles DEX, los argumentos de arranque y el índice de montaje disperso se comparan como archivos de la APK y quedan fuera de ese paquete de pruebas.

**Las cuatro variantes superaron 342 comprobaciones cada una.** El informe detallado contiene las huellas de estado y las huellas de los PNG de cada ejecución.

- [245 comprobaciones de lógica](../test/partidas.gd) cubren mapa, rutas, visibilidad, 75 mallas, 64 098 vértices con color, 34 296 triángulos, salud, armadura, armas, munición, explosivos, consumibles, rachas, ataques de los once infectados, eventos, jefes, mejoras y perfiles. Se ejercitó el respaldo tras truncar un JSON de prueba.
- [97 comprobaciones de interfaz](../test/controles.gd) cubren carga, menús, las cuatro pestañas de la guía, mandos simultáneos, mapa y baliza, pausa al perder el foco, opciones, mejoras, resultados, oleadas avanzadas, modo zurdo, lanzamiento por arrastre, toque cancelado y salida. Se inicializaron los sonidos y se comprobó la pausa del ambiente con salida de audio simulada.
- **21 capturas por variante** coinciden byte a byte en PNG. Se usó un reloj controlado, escenas de prueba con semilla fija, resolución 1280 × 720 y el mismo renderizador. En otros equipos, los controladores, la escala de la pantalla y las fuentes pueden modificar el resultado. La prueba compara las variantes entre sí en una sola ejecución.
- **Tres partidas simuladas por variante** usaron 3 600 pasos de 1/60 s cada una. Se tomaron muestras cada 30 pasos del estado aleatorio, posición, dirección, vida, tiempo, enemigos, botín, proyectiles, barriles, zonas, efectos, fase, oleada, bajas, puntos y munición. Coincidieron los resúmenes SHA-256 para cada semilla.

| Semilla | Pasos | Puntos | Bajas | Vida | Oleada |
| --- | ---: | ---: | ---: | ---: | ---: |
| 17 | 3 600 | 1 210 | 24 | 81 | 2 |
| 103 | 3 600 | 1 240 | 26 | 100 | 2 |
| 2026 | 3 600 | 1 240 | 28 | 81 | 2 |

![Combate de prueba con la Matriarca en la oleada 10](imagenes/matriarca.png)

Otras capturas de la serie muestran el [menú](imagenes/inicio.png), el [combate](imagenes/combate.png), el [mapa táctico](imagenes/mapa.png) y el [modo zurdo](imagenes/zurdo.png). La prueba de escritorio verifica la implementación del juego y las imágenes bajo condiciones reproducibles. La capa de Android, los toques físicos, la vibración y la calidad percibida del sonido requieren pruebas específicas.

## Prueba en Android

Se confirmó la instalación de la APK original en un emulador Android 8.1 ARM64 y el inicio de su motor Godot 4.7.2. El controlador SwiftShader de esa instancia rechazó shaders del motor por su límite de uniformes de fragmento. La prueba con Mesa detectó el gestor de paquetes de Android, pero los bloqueos del sistema durante el arranque y la instalación impidieron completar la comparación de una partida dentro del emulador.

Las dos APK entregadas se exportaron con la plantilla de publicación de Android. Se comprobaron su firma, alineación, manifiesto, bibliotecas y contenido. Las pruebas de lógica e interfaz se completaron en Godot de escritorio, incluidas las pruebas de lógica desde el ZIP extraído. Queda por confirmar en un teléfono ARM64 la instalación, una partida y los efectos propios del dispositivo como la vibración.

## Edición y compilación

- Se importaron los recursos partiendo de una carpeta sin `.godot`. El paquete generado contenía los mismos 109 archivos en el mismo orden que el original, sin recursos adicionales de pruebas o documentación.
- Una nueva exportación desde los archivos preparados para Git reprodujo la coincidencia de 199 entradas con la APK del propietario. Se verificó también la compilación de depuración firmada con su propio certificado.
- Se probaron por separado un cambio de nombre en el GLB y un cambio en el nombre de la raíz importada. Ambos se conservaron y se siguieron cargando las 75 piezas.
- Se renderizó el [taller](imagenes/ciudad.png) y se comprobó que la conversión de vuelta sin cambios produce un JSON idéntico. En una copia se desplazó y giró un edificio. Se intercambiaron las dimensiones de su colisión y se mantuvieron los otros 120 registros. La herramienta rechazó una posición superpuesta al punto inicial.

## Evidencias y repetición

| Archivo | Contenido |
| --- | --- |
| [Extracción](verificacion/gdre.txt) | Informe de GDRE Tools |
| [Inventario](verificacion/inventario-original.json) | Tamaños y SHA-256 de las 200 entradas originales |
| [APK principal](verificacion/apk.json) | Totales, grupos y detalle de la diferencia |
| [APK paralela](verificacion/paralela.json) | Diferencias por cambio de identificador y nombre |
| [Pruebas](verificacion/pruebas.json) | Las cuatro ejecuciones, las simulaciones, los PNG y las comparaciones de APK |
| [Manifiesto](verificacion/manifiesto.txt) | Salida de `aapt dump xmltree` común a la referencia y la compilación principal |
| [Sumas de control](verificacion/sha256-apk.txt) | Verificación de las copias en `build/` con `sha256sum -c docs/verificacion/sha256-apk.txt` desde la raíz |

Consulta los [comandos del README](../README.md#pruebas-y-compilación) para repetir la comparación. Cuando cambie el juego, los informes incluidos seguirán representando la recuperación 1.0.0. Guarda los resultados nuevos aparte.
