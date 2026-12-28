# Distrito Cero · 1.0.0

Proyecto editable de supervivencia en tercera persona con cámara cenital, oleadas de infectados y controles de doble palanca. Se recuperó de `DistritoCero-arm64.apk` con **GDRE Tools 2.7.4** y **Godot 4.7.2 estable**. El manifiesto de Android identifica la versión 1.0.0, código 1. El juego es local, está en español y no requiere conexión.

![Combate en la primera oleada, capturado en el proyecto recuperado](docs/imagenes/combate.png)

## Para empezar

1. Descomprime el ZIP completo o clona este repositorio privado. Conserva los archivos ocultos, incluidos los `.gdignore`.
2. Instala [Godot 4.7.2 estándar](https://godotengine.org/download/archive/4.7.2-stable/) y abre el gestor de proyectos. Pulsa **Importar**, selecciona [project.godot](project.godot) y espera a que se importen los recursos. Para jugar en el ordenador basta el editor estándar con GDScript.
3. Pulsa **F5**. Pulsa **Jugar** o Intro. En [main.tscn](main.tscn) solo hay un nodo raíz. [src/main.gd](src/main.gd) monta la interfaz en ejecución y crea la ciudad al iniciar la partida.
4. Si quieres mover piezas del escenario, abre [taller/Ciudad.tscn](taller/Ciudad.tscn) en el editor 3D. La cámara `VistaGeneral` permite ver el conjunto. Esta escena auxiliar se añadió durante la recuperación. El apartado [Edición del mapa](#edición-del-mapa) explica cómo llevar los cambios a la partida.

El renderizador es **GL Compatibility**. La ventana lógica mide 1280 × 720, con `canvas_items` y aspecto `expand`. Para abrir desde la terminal, ejecuta en la raíz los siguientes comandos. Cambia `godot` por la ruta del ejecutable si hace falta.

```bash
godot --version
godot --headless --path . --import
godot --path .
```

## Qué APK instalar

| Archivo | Identificador | Uso |
| --- | --- | --- |
| [Distrito Cero Prueba](build/DistritoCero-1.0.0-paralela-arm64.apk) | `com.distritocero.supervivencia.prueba` | Recomendada para tener el original y la copia en el mismo teléfono. Empieza con perfil independiente. |
| [Distrito Cero 1.0.0](build/DistritoCero-1.0.0-arm64.apk) | `com.distritocero.supervivencia` | Compilación de referencia con el identificador original. Úsala en un dispositivo o emulador sin el original instalado. |

Ambas se generaron con la plantilla de publicación de Godot y una **firma local de prueba nueva**. La clave privada del autor no se puede recuperar de la APK. Android rechazará instalar la principal sobre la original con una firma distinta. **Conserva tu instalación original**. Desinstalarla puede eliminar tus récords y ajustes. El manifiesto lleva `allowBackup=false`. La variante paralela tiene su propio almacenamiento y no migra datos.

Requisitos declarados por la APK original y la principal recuperada — ARM64 (`arm64-v8a`), Android 7.0 o posterior (API 24), OpenGL ES 3.0 y orientación horizontal. El SDK de destino es 36. Solo se solicita el permiso de vibración. Los datos de firma y las comprobaciones están en [Verificación](docs/VERIFICACION.md).

## Qué se recuperó

| Contenido | Dónde está |
| --- | --- |
| Escena principal y configuración de ejecución | [main.tscn](main.tscn), [project.godot](project.godot) |
| 14 scripts de juego con sus UID y un shader | [src](src) |
| 75 mallas, colores por vértice, materiales, índices y niveles de detalle | [kit.glb](assets/models/kit.glb) y [referencia de precisión](tools/fidelidad/kit_1_0.tscn) |
| 121 objetos de mapa y cuatro texturas de suelo | [assets/world](assets/world) |
| Ocho PNG, tres SVG, portada, logotipo, iconos y efectos | [assets/ui](assets/ui) |
| 15 efectos WAV y el ambiente Ogg | [assets/audio](assets/audio) |
| Tres pesos de Barlow Condensed y licencia OFL | [assets/fonts](assets/fonts) |
| Preset de Android reconstruido | [export_presets.cfg](export_presets.cfg) |

El código se descompiló y después se volvió a compilar. Los 14 scripts compilados coinciden byte a byte con los del juego entregado. También coinciden las escenas y recursos exportados. La APK no conserva el historial de Git, los comentarios y formato originales de los scripts, los archivos de autoría previos a la compresión ni el almacén de claves. [Recuperación](docs/RECUPERACION.md) detalla cómo se trataron esos límites, los iconos, el audio y el kit 3D.

## Controles

| Acción | Android | Ordenador |
| --- | --- | --- |
| Caminar | Arrastrar en el lado izquierdo | WASD o flechas |
| Apuntar y disparar | Arrastrar en el lado derecho. Al alejar el pulgar se abre fuego | Ratón y botón izquierdo mantenido |
| Recargar | Tocar el área de munición | R |
| Cambiar de arma | Botón de cambio | Q, Tab, rueda o teclas 1, 2 y 3 |
| Recoger arma cercana | Botón contextual | E |
| Esquivar | Botón de esquiva | Espacio o Mayús |
| Cambiar arrojable | Botón de tipo | F |
| Lanzar o colocar | Arrastrar desde el botón y soltar | G o botón derecho |
| Mapa y marca | Pausa → Mapa o radar durante el descanso. Tocar el punto o el botín | M, después clic en el mapa |
| Pausa y vuelta | Pausa o Atrás de Android | P o Esc. Intro para continuar |
| Elegir mejora | Tocar una de las tres tarjetas | 1, 2 o 3 |

El modo zurdo intercambia los lados. Ajustes también controla calidad, volumen, asistencia al apuntar, vibración, temblor, tamaño de mandos, cifras de daño y sangre. La guía dentro del juego recoge armas, infectados y consejos.

## Arquitectura

### Ciclo de una partida

- [main.gd](src/main.gd) coordina `Perfil`, `Mandos`, `Sonido`, `Escena` y una `Interfaz` en un `CanvasLayer`. Controla los paneles de inicio, carga, juego, pausa, guía, ajustes, récords, mapa, confirmaciones, mejoras y fin. Tras dos fotogramas de carga, crea una `Partida` y conecta sonido y vibración.
- `_physics_process` pasa la entrada a `Mandos.procesar` y después a `Partida.siguiente`. `_process` actualiza la cámara, la presentación y la interfaz. El límite es de 60 FPS en juego y 30 en paneles. Al perder el foco suelta los controles y pausa. Recuperar el foco no reanuda automáticamente el combate.
- [partida.gd](src/game/partida.gd) concentra el estado mutable. Sus fases son `accion`, `respiro`, `mejora` y `fin`. Cada partida usa un generador aleatorio propio. La semilla cero activa el azar normal. Una semilla explícita permite repetir simulaciones. El barrio se puede reutilizar entre partidas.
- La oleada tiene una duración mínima de 40 segundos y exige eliminar a los enemigos pendientes. El cupo básico es `min(100, 24 + 6 × (ronda − 1))`. Hay un máximo de 48 infectados activos y pueden llegar refuerzos. Cada cinco rondas se alternan tres jefes. Desde la sexta, cada múltiplo de tres que no sea ronda de jefe activa un evento. Las mejoras se ofrecen al completar rondas cuyo resto al dividir por cinco es 3 o 0. El descanso dura ocho segundos.
- La puntuación suma 10 puntos por segundo de acción, bajas con multiplicador de racha y 100 por el número de la ronda completada. La racha dura tres segundos, con multiplicador 1,5 desde cinco bajas y 2 desde diez.

### Módulos y contratos

| Código | Responsabilidad y precauciones |
| --- | --- |
| [catalogo.gd](src/game/catalogo.gd) | Define ocho armas, siete tipos de munición, tres arrojables, once tipos de infectado, siete mejoras, botín y pesos de aparición. Los índices son identificadores compartidos entre lógica, perfil, modelos e interfaz. |
| [horda.gd](src/game/horda.gd) | Generación, rutas, estados de ataque, separación, comportamiento de cada infectado y habilidades de los jefes. |
| [balistica.gd](src/game/balistica.gd) | Asistencia al apuntar, rayos, penetración, impactos, explosiones, proyectiles, minas, fuego y ácido. |
| [calles.gd](src/game/calles.gd) | Interpreta el plano X/Z como `Vector2`. Crea 74 colisiones interiores, una partición espacial de 16 × 16 y un campo de distancias por búsqueda en anchura en 81 × 81 celdas. Resuelve movimiento, visibilidad y rayos. |
| [escena.gd](src/city/escena.gd) | Cámara ortográfica inclinada 76,5°, suelo en cuatro planos de 44 × 44, objetos estáticos y lotes `MultiMesh` para actores y efectos. Las extremidades se animan con transformaciones en código. [pintura.gdshader](src/city/pintura.gdshader) usa los colores de vértice. |
| [interfaz.gd](src/ui/interfaz.gd) | Paneles, mapa, guía y resultados. Hereda de [hud.gd](src/ui/hud.gd), [efectos.gd](src/ui/efectos.gd) y [trazo.gd](src/ui/trazo.gd). Se dibuja con `Control._draw()`. Cada redibujado registra áreas de interacción. |
| [mandos.gd](src/ui/mandos.gd) | Identifica dedos y zonas, distingue botones y palancas, traduce el ratón al plano del juego y maneja la disposición para zurdos. Los atajos de teclado están repartidos entre esta clase y `main._input`. |
| [sonido.gd](src/game/sonido.gd) | Banco de 15 efectos, 14 reproductores y ambiente continuo. Las señales salen de la simulación. |
| [perfil.gd](src/game/perfil.gd) | Valida y escribe `user://distrito.json` con versión 1, ajustes y récords. Usa `.tmp` y `.bak`. Conserva acumulados por tipo y por arma. Una partida en curso solo vive en memoria. |

Para inspeccionar el perfil de escritorio usa **Proyecto → Abrir carpeta de datos de usuario**. Haz una copia antes de cambiar el esquema. Las pruebas utilizan nombres de archivo temporales aislados y limpian sus propios datos.

## Edición del mapa

![Vista general de los 121 objetos de la ciudad](docs/imagenes/ciudad.png)

El mapa que usa la partida está en [assets/world/map.json](assets/world/map.json). Cada registro incluye `model`, `style`, posición `x` y `z`, giro `yaw` en grados, dimensiones de colisión `w` y `h`, un dato de altura `y` y la marca `solid`. La pieza se busca por `model + str(int(style))`. La posición vertical de los objetos estáticos se fija a 0,012 en el renderizador. Las colisiones son rectángulos alineados con los ejes. `perimeter` se representa visualmente y el límite de movimiento se controla con `Calles.BORDE`.

1. Abre `taller/Ciudad.tscn`, selecciona un nodo bajo `Objetos` y desplázalo en X/Z con los controles de Godot. Puedes girarlo en Y en múltiplos de 90°. Conserva los índices de los objetos, la altura y la escala. Guarda la escena.
2. Genera un candidato en `build/map.editado.json` con el comando siguiente. La herramienta ajusta los rectángulos al girar y detecta si una pieza sólida tapa el inicio. Si ya hay un candidato, elige otro destino para tu copia anterior o añade `--reemplazar` al final.

```bash
godot --headless --path . --script tools/ciudad.gd -- extraer
```

3. Compara el candidato con el JSON de `assets/world`. Comprueba los accesos, el botín y los barriles. Si es correcto, reemplaza el JSON del juego con la copia revisada, ejecuta F5 y comprueba las rutas. La utilidad nunca sobrescribe el JSON del juego por sí sola.
4. Si has modificado el JSON, los modelos o la presentación, regenera la escena con el siguiente comando. Guarda antes cualquier edición pendiente del taller. Para añadir o retirar objetos, cambiar la variante de una malla o ajustar el tamaño de las colisiones, edita el JSON directamente.

```bash
godot --headless --path . --script tools/ciudad.gd -- crear --reemplazar
```

La vista 3D es una instantánea del suelo y los objetos fijos. Los enemigos, el jugador, los barriles y los objetos recogibles se crean al jugar. El taller guarda la huella del mapa y detecta cambios simultáneos para evitar mezclar dos versiones. Solo traslada posiciones y giros de piezas existentes. No traslada cambios de malla ni de material hechos en la instantánea.

## Edición de modelos y recursos

- Para editar la geometría importa `assets/models/kit.glb` en Blender u otro editor glTF. Conserva los nombres de nodos, los colores de vértice, los ejes, los orígenes y la escala. Guarda como GLB y reimporta en Godot. Para arreglar materiales de edificios revisa además `src/city/pintura.gdshader`.
- El [posprocesador del kit](tools/fidelidad/importar_kit.gd) consulta el SHA-256 del GLB y de su archivo de opciones. Con las copias recuperadas usa los datos de precisión de [kit_1_0.tscn](tools/fidelidad/kit_1_0.tscn). Si editas el GLB o el archivo de importación se mantiene el modelo recién importado. Si cambias opciones desde el editor, guarda y reimporta de nuevo o vacía **Import Script** para trabajar siempre con el GLB. No actualices las huellas para hacerlas corresponder con un modelo distinto.
- La interfaz se modifica en los cuatro scripts de dibujo. Cada botón necesita una zona registrada y una acción en `main.gd` o `mandos.gd`. Las imágenes proceden de `assets/ui`. Comprueba que ninguna zona se solapa en modo zurdo, en pantallas alargadas y con áreas seguras.
- Los efectos WAV se importan en QOA. Conserva los nombres usados por `Sonido._ready` y revisa volumen, tono y reproducción simultánea. El ambiente se reproduce en bucle.

## Pruebas y compilación

Los programas de [tools](tools) requieren Python 3.10 o posterior y solo la biblioteca estándar. Funcionan con `godot` en el PATH, con la variable `GODOT` o con el parámetro `--godot`. El comando de verificación importa el proyecto, por lo que es preferible cerrar el editor antes. Ejecuta las pruebas únicamente sobre APK de confianza. El verificador carga código del juego localmente.

```bash
python3 tools/verificar.py
python3 tools/verificar.py --visual --capturas build/capturas --informe build/pruebas.json
```

Para comparar con la copia original, mantenla fuera de la raíz del proyecto. El siguiente ejemplo usa el nombre con el que se entregó. En Windows, usa `py -3` si es necesario. Para un entorno Linux sin pantalla, antepón `xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp"` al comando con `--visual`.

```bash
python3 tools/comparar_apk.py ../DistritoCero-arm64.apk build/DistritoCero-1.0.0-arm64.apk --estricto --json build/comparacion.json
python3 tools/verificar.py --original ../DistritoCero-arm64.apk --nueva build/DistritoCero-1.0.0-arm64.apk --paralela build/DistritoCero-1.0.0-paralela-arm64.apk --visual --capturas build/capturas --informe build/repeticion.json
```

La exportación requiere las **plantillas oficiales 4.7.2** instaladas desde **Editor → Administrar plantillas de exportación**, un JDK y un SDK Android. En la recuperación se usaron OpenJDK 21, Android Build Tools 36.0.0 y Platform Tools. Configura las rutas **Java SDK Path** y **Android SDK Path** en los ajustes del editor, sección Exportación → Android. El preset `Android` usa la plantilla APK estándar, sin compilación Gradle personalizada. En el editor puedes usar **Proyecto → Exportar → Android** y seleccionar la casilla de depuración para pruebas locales.

Para generar una APK de desarrollo con identificador independiente, ejecuta este comando. El script trabaja sobre una copia temporal sin caché, deja intacto el preset compartido y exige que el destino sea nuevo.

```bash
python3 tools/compilar.py build/mi-prueba.apk --debug --paralela
```

Para usar la plantilla de publicación proporciona tu propio almacén de claves fuera de este repositorio. Usa las variables que reconoce Godot. El ejemplo para Bash pide la contraseña sin mostrarla. En un flujo de publicación usa un gestor de secretos. Si no tienes una clave, [estas instrucciones](docs/RECUPERACION.md#firma-para-futuras-versiones) explican cómo crear una para tu propia línea de pruebas.

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/claves/distrito.p12"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="distrito"
read -rs -p "Contraseña de firma " GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
python3 tools/compilar.py build/mi-version.apk
python3 tools/compilar.py build/mi-version-paralela.apk --paralela
unset GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
```

La firma de depuración también es diferente de la de los APK entregados. Si ya instalaste la variante paralela y quieres conservar sus datos, usa otro identificador para compilar con tu propia clave. Guarda esa clave de forma segura para futuras actualizaciones.

## Para el siguiente agente

1. Reproduce el estado de referencia antes de cambiar nada. Lee [las pruebas y sus límites](docs/VERIFICACION.md), ejecuta `tools/verificar.py` y usa una rama para las modificaciones. Los archivos de prueba fijan el comportamiento de 1.0.0. Si cambias deliberadamente la jugabilidad o el mapa, revisa las expectativas afectadas y conserva los informes históricos.
2. Empieza por `src/main.gd` para navegación y ciclo de vida, por `src/game/partida.gd` para mecánicas, y por `src/city/escena.gd` y `src/ui/interfaz.gd` para representación. Distingue la fase de simulación del panel activo antes de modificar las pausas.
3. Al añadir armas o enemigos, revisa los índices, las tablas de pesos, las dimensiones de los arrays del perfil, las mallas, las ilustraciones de la guía y los controles. Planifica una migración si cambia el tamaño de las estadísticas persistentes.
4. Conserva los `.uid`, `.import`, `.gdignore` y los avisos de licencia. Godot reconstruye `.godot/` en la primera importación. Las carpetas `taller`, `test`, `docs`, `tools` y `build` quedan fuera del juego. Comprueba los filtros del preset cuando agregues recursos que deban cargarse desde archivos no importados.
5. Antes de publicar, revisa nombre, categoría, SDK, iconos, código de versión, firma y funcionamiento en un teléfono ARM64. Prueba interrupción y reanudación, audio, vibración, seguridad de los controles junto a bordes y persistencia de récords.

El proyecto incluye el [aviso de Godot](avisos/Godot.txt) y la [licencia OFL de las fuentes](assets/fonts/OFL.txt). Conserva el carácter privado del material del juego y revisa los derechos de distribución antes de publicarlo.
