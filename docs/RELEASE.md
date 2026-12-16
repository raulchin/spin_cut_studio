# Preparación de publicación

La versión inicial es `1.0.0+1`. Conserva los identificadores de aplicación
`com.chinlabsgroup.spin_cut_studio` (Android) y `com.chinlabsgroup.spinCutStudio`
(iOS). Confirma su disponibilidad en las cuentas de tienda antes del primer
envío. Incrementa el número de compilación para cada carga.

## Android: generar y comprobar el AAB

1. Usa la clave de carga de la cuenta de Google Play. Copia
   `android/key.properties.example` a `android/key.properties` y configura
   el almacén, los dos secretos y el alias. También se puede definir
   `SPINCUT_SIGNING_PROPERTIES` con la ruta a un archivo privado, por ejemplo
   en CI. Las rutas relativas de `storeFile` parten de ese archivo. Guarda
   la clave y las credenciales fuera del repositorio.
2. Ejecuta:

   ```sh
   flutter pub get
   flutter build appbundle --release
   jarsigner -verify build/app/outputs/bundle/release/app-release.aab
   keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
   ```

   Comprueba que la huella SHA-256 coincide con el certificado de carga
   registrado. Play App Signing firma los APK que entrega a los dispositivos.
   Ejecuta las pruebas y la compilación de manera secuencial en el mismo
   directorio: ambas pueden regenerar el registro de plugins de Flutter.
3. Con [bundletool](https://developer.android.com/tools/bundletool),
   comprueba `validate --bundle=<AAB>` y que `dump config --bundle=<AAB>`
   indique `PAGE_ALIGNMENT_16K`. Genera APK para arm64 y x86_64, verifica
   los segmentos ELF de las arquitecturas de 64 bits y ejecuta
   `zipalign -c -P 16 -v 4 <APK>` en los APK
   con bibliotecas nativas. Prueba en un dispositivo de 16 KiB y confirma
   `adb shell getconf PAGE_SIZE` = `16384`. Revisa el AAB también en la
   pista interna de Play tras resolver las condiciones de distribución.

Google Play exige `targetSdk` 36 para nuevas apps y actualizaciones móviles
desde el 31 de agosto de 2026. El mínimo del proyecto sigue siendo API 24.
Comprueba el [requisito actual de API](https://support.google.com/googleplay/android-developer/answer/11926878)
y el de [páginas de 16 KiB](https://developer.android.com/guide/practices/page-sizes)
al enviar.

## iOS: archivar y verificar

1. En macOS con Xcode 26 o posterior y el SDK exigido por
   [App Store Connect](https://developer.apple.com/support/upcoming-requirements/),
   ejecuta `flutter pub get`, abre `ios/Runner.xcworkspace` y asigna al
   target Runner el equipo autorizado, la firma y el perfil. El mínimo
   de ejecución del proyecto es iOS 15.
2. Ejecuta `flutter build ipa --release`. En Organizer inspecciona y valida
   el archivo. Comprueba firma, frameworks FFmpeg embebidos y manifiestos
   de privacidad en el archivo final. Genera el informe de privacidad de
   Xcode y resuelve cualquier API de motivo obligatorio o SDK pendiente.
   El manifiesto de Runner declara el acceso a metadatos de archivos de
   su contenedor (`C617.1`); los SDK deben declarar sus propios motivos.
   Revisa también el registro nativo de plugins: el SDK Flutter usado
   actualmente no excluye automáticamente los plugins de pruebas en iOS
   ([seguimiento](https://github.com/flutter/flutter/issues/163874)).
3. Prueba en un iPhone y, si se distribuye para iPad, en un iPad. Valida
   TestFlight tras resolver las condiciones de distribución.

Prueba común de revisión: en modo avión, usa un WAV local de al menos cinco
segundos; impórtalo, abre el Editor, busca en la onda, escucha un tramo en
bucle, guárdalo como proyecto, cierra y reabre, y exporta a MP3 y WAV.
Comprueba que el original permanece intacto y que Guardar y Compartir abren
los destinos del sistema. Prueba también AAC/M4A y FLAC, y repite la prueba
tras actualizar desde la compilación anterior si ya existe una distribución.

## Licencias y dependencias nativas

- La app muestra los avisos Dart/Flutter y los de Inter y Roboto Mono
  (SIL OFL 1.1) en **Ajustes → Licencias de código abierto**.
- Android usa el AAR `com.antonkarpenko:ffmpeg-kit-audio:2.3.0`, SHA-256
  `509d1613946c4e33401ddcc5038b07a0b5775194ba99b6cf5259a3872ee4adf6`.
  Su directorio `LICENSES/` inventaría el código y las modificaciones:
  FFmpeg `n8.1.3`, FFmpegKit del
  [commit `a39f915074dc`](https://github.com/sk3llo/ffmpeg-kit/tree/a39f915074dca7cda8b6e01ddd775f76971721ca),
  LAME 3.100 y el
  resto de bibliotecas. Conserva el directorio completo para distribuir
  los avisos, no solo su `NOTICE.txt`: `unzip "$AAR" 'LICENSES/*' -d "$ENTREGA"`.
  El AAB de prueba no los incorporó automáticamente.
- iOS fija los XCFramework de la variante
  [`8.1.3-audio`](https://github.com/sk3llo/ffmpeg_kit_flutter/releases/tag/8.1.3-audio)
  con hashes en el `Package.swift` del plugin. Extrae el inventario del
  binario utilizado en el archivo final; el inventario Android no lo sustituye.
- Antes de distribuir: guarda hashes y salida `-buildconf` por plataforma,
  confirma la configuración LGPL y archiva las fuentes correspondientes
  exactas, incluidas dependencias, modificaciones y scripts de construcción.
  Proporciona acceso a esas fuentes y a los avisos desde la distribución,
  y valida en cada canal una vía de sustitución o reenlace que cumpla la
  LGPL y su compatibilidad con la firma y los términos de la tienda.
  Revisa también AAC según mercado y las actualizaciones del FFmpeg nativo.
  Referencia: [FFmpeg Legal](https://ffmpeg.org/legal.html).

## Fichas y privacidad

- **Nombre:** SpinCut Studio. **Categoría propuesta:** Música y audio.
  **Descripción corta:** «Edita, recorta y convierte audio en tu dispositivo.»
  **Descripción:** «Importa audio, explora su forma de onda y selecciona
  fragmentos con precisión de milisegundos. Aplica fades, normaliza el volumen
  o mezcla pistas. Guarda tus proyectos en el dispositivo y exporta en MP3,
  WAV, AAC/M4A o FLAC. Trabaja sin conexión y sin cuenta.»
- Usa el [icono de Google Play de 512 px](play-icon.png) y prepara capturas reales de Biblioteca, Editor
  y Exportación en los tamaños de cada tienda; Google Play requiere además
  su gráfico de funciones. Completa contacto y URL de soporte, clasificación
  por edades, territorios y, si corresponde, el estado de comerciante de la UE.
- Publica la [política de privacidad](PRIVACY.md) en una URL pública y añade
  un contacto operativo del titular antes de enviarla. La aplicación incluye
  un resumen local en **Ajustes → Privacidad**.
- Completa [Seguridad de los datos de Google Play](https://support.google.com/googleplay/android-developer/answer/10787469)
  y [Privacidad de la app de Apple](https://developer.apple.com/app-store/app-privacy-details/)
  tras comprobar la versión final y sus SDK. El comportamiento previsto es
  procesamiento local sin cuenta, anuncios, analítica ni seguimiento.
  El selector y la hoja de compartir pueden entregar archivos a proveedores
  elegidos por el usuario. Añade las instrucciones de la prueba común a
  las notas de revisión; no se necesitan credenciales de prueba.
