# AGENTS.md · Distrito Cero

## Proyecto

Distrito Cero 1.0.0 es un juego de supervivencia sin conexión, con cámara cenital, oleadas de infectados y mandos táctiles de doble palanca. Se recuperó con GDRE Tools y se edita con Godot 4.7.2 estable, GDScript y GL Compatibility.

## Dónde trabajar

- `project.godot` y `main.tscn` abren el proyecto. `src/main.gd` monta los menús, los mandos y la ciudad en ejecución.
- `src/game/` gestiona oleadas, combate, botín y perfiles. `src/ui/` contiene HUD, menús y entrada. `src/city/` renderiza la ciudad.
- El mapa que usa el juego es `assets/world/map.json`. Para editarlo visualmente usa `taller/Ciudad.tscn` y `tools/ciudad.gd`. Revisa el JSON generado antes de aplicarlo.
- Conserva UID, ajustes de importación y licencias. Mantén fuera de Git la caché, las claves de firma y los binarios de prueba.

## Verificar y compilar

Desde la raíz, ejecuta `godot --headless --path . --import` y abre el juego con F5 en el editor. Ejecuta `python3 tools/verificar.py` para las pruebas de lógica y añade `--visual` si hay pantalla. Para compilar localmente usa `python3 tools/compilar.py build/mi-prueba.apk --debug --paralela`. La compilación de publicación utiliza el preset Android y configuración de firma externa. Consulta [README.md](README.md) para el SDK y los comandos completos.

## Descarga del juego

El único archivo para jugadores en la rama principal es `build/DistritoCero-1.0.0-arm64.apk`. Para una ficha de descarga, muestra **Distrito Cero 1.0.0**, **Android ARM64**, **40,8 MB**, **Android 7.0 o posterior** y un botón para ese APK. El repositorio es privado y GitHub requiere acceso. Para distribuirlo a personas sin acceso, acuerda primero dónde alojar la APK.

El paquete es `com.distritocero.supervivencia`. Esta compilación tiene una firma de prueba distinta de la original y Android exige la misma firma para conservar datos en una actualización. No recomiendes desinstalar el original como parte de la descarga. Al reemplazar la APK publicada, comprueba el identificador, la versión, la firma y la suma SHA-256. Actualiza el README y `docs/verificacion/sha256-apk.txt` en el mismo cambio.

La recuperación superó 342 comprobaciones por variante en Godot. Los fallos del emulador impidieron completar una partida en Android. Usa [el informe](docs/VERIFICACION.md) para distinguir la evidencia histórica de las pruebas de una versión nueva.
