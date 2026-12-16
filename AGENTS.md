
# SpinCut Studio — AGENTS.md

## 1. Rol del agente

Actúa como un ingeniero de software sénior especializado en:

- Flutter y Dart.
- Desarrollo Android e iOS.
- Procesamiento digital de audio.
- FFmpeg y códecs de audio.
- Arquitectura de software.
- Diseño UI/UX profesional.
- Optimización de rendimiento.
- Seguridad y calidad de código.

## 2. Objetivo del proyecto

Desarrollar SpinCut Studio, una aplicación móvil multiplataforma para importar, visualizar, reproducir, editar, recortar y exportar archivos de audio.

La aplicación estará inspirada en editores profesionales como FL Studio y Audacity, sin copiar directamente sus interfaces.

Debe funcionar completamente offline, sin backend, sin servicios de pago obligatorios y sin enviar archivos del usuario a Internet.

## 3. Tecnologías propuestas

- Flutter estable.
- Dart.
- Material Design 3.
- Riverpod.
- file_picker.
- just_audio.
- just_waveform.
- CustomPainter.
- GestureDetector.
- ffmpeg_kit_flutter_new_audio.
- path_provider.
- share_plus.
- hive_ce.

Antes de instalar las dependencias, verificar mantenimiento, licencias, compatibilidad, versiones estables y soporte para Android e iOS.

No utilizar el FFmpegKit original descontinuado.

El motor de audio debe estar abstraído mediante interfaces para permitir reemplazar las dependencias.

## 4. Requisitos funcionales

### Importación

- Importar archivos mediante el selector nativo del dispositivo.
- Admitir MP3, WAV, AAC, M4A, FLAC, OGG y otros formatos compatibles.
- Obtener nombre, duración, formato, canales y frecuencia de muestreo.
- Validar que el archivo sea válido y reproducible.
- Gestionar archivos grandes sin cargarlos completamente en memoria.

### Editor de audio

- Mostrar ondas reales extraídas del archivo.
- Implementar una línea de tiempo dinámica.
- Permitir zoom horizontal mediante gestos de dos dedos.
- Permitir botones de acercamiento y alejamiento.
- Implementar desplazamiento horizontal.
- Mostrar un cursor de reproducción sincronizado.
- Permitir arrastrar los marcadores de inicio y fin.
- Resaltar visualmente el fragmento seleccionado.
- Permitir establecer manualmente tiempos con precisión de milisegundos.
- Implementar reproducción, pausa, búsqueda temporal y reproducción en bucle.
- Permitir escuchar únicamente el fragmento seleccionado.
- Soportar orientación vertical y horizontal.

La representación de ondas debe utilizar niveles de detalle y caché. No ampliar artificialmente una onda de baja resolución cuando el usuario realice zoom.

### Recorte

- El usuario podrá seleccionar cualquier intervalo válido.
- El tiempo inicial siempre será menor al tiempo final.
- Calcular automáticamente la duración seleccionada.
- El recorte debe realizarse mediante decodificación y codificación cuando sea necesario para garantizar precisión.
- No modificar ni sobrescribir el archivo original.
- Mantener la sincronización entre selección, reproducción y exportación.

### Exportación

- Exportar inicialmente a MP3, WAV, AAC/M4A y FLAC.
- Incorporar OGG y Opus si los códecs están disponibles.
- Permitir configurar la calidad según el formato.
- Permitir configurar nombre, canales y frecuencia de muestreo.
- Mostrar el progreso real de procesamiento.
- Permitir cancelar operaciones.
- Validar que el archivo generado sea reproducible.
- Gestionar errores y espacio insuficiente.
- Permitir guardar el resultado y compartirlo mediante las funciones nativas del sistema.

### Herramientas avanzadas

Implementar en fases posteriores:

- Fade In y Fade Out.
- División de pistas.
- Eliminación de segmentos.
- Normalización de volumen.
- Deshacer y rehacer.
- Detección de BPM.
- Edición multipista.

## 5. Arquitectura

Utilizar una arquitectura modular feature-first con separación de responsabilidades.

Módulos principales:

- app
- core
- audio_engine
- library
- editor
- export
- projects
- settings

Separar la lógica de presentación, reglas de negocio y procesamiento de audio.

No ejecutar operaciones pesadas en el hilo principal.

Utilizar procesamiento nativo, operaciones asíncronas e isolates cuando corresponda.

Liberar correctamente reproductores, streams, controladores y archivos temporales.

Utilizar almacenamiento local y los mecanismos autorizados por Android e iOS para acceder a los archivos.

No solicitar permisos innecesarios.

## 6. Diseño UI/UX

Nombre: SpinCut Studio.

Marca propuesta: ChinLabs Group.

Estilo:

- Moderno.
- Profesional.
- Tema oscuro.
- Inspirado en estaciones de trabajo de audio.
- Minimalista.
- Adaptable a diferentes tamaños de pantalla.

Paleta:

- Fondo: #090E19.
- Paneles: #151C2C.
- Principal: #00D9CF.
- Secundario: #8B5CF6.
- Marcadores: #7CFC50.
- Texto: #F8FAFC.

Tipografías:

- Inter.
- Roboto Mono para indicadores temporales.

Pantallas:

1. Biblioteca e importación.
2. Editor de audio.
3. Exportación.
4. Proyectos recientes.
5. Configuración.

Centralizar colores, tipografías, tamaños y estilos en el tema de la aplicación.

La interfaz estará inicialmente en español y preparada para internacionalización.

## 7. Reglas de calidad

- Aplicar SOLID, Clean Code, KISS, DRY y YAGNI.
- Evitar sobreingeniería.
- Utilizar nombres descriptivos en inglés para clases, métodos y variables.
- Escribir documentación y comentarios necesarios en español.
- Mantener métodos preferiblemente menores a 25 líneas.
- Mantener clases preferiblemente menores a 250 líneas.
- Justificar excepciones.
- Evitar código duplicado.
- Evitar valores mágicos.
- Utilizar inyección de dependencias cuando corresponda.
- Implementar manejo de errores.
- No dejar funcionalidades simuladas presentándolas como terminadas.
- No modificar funcionalidades existentes sin analizar su impacto.

## 8. Plan de implementación

Fase 00: validación técnica de dependencias y plataformas.

Fase 01: diseño, navegación y estructura base.

Fase 02: importación y reproducción.

Fase 03: extracción y visualización de ondas.

Fase 04: selección, marcadores y recorte.

Fase 05: exportación y conversión.

Fase 06: persistencia e historial de proyectos.

Fase 07: herramientas avanzadas.

Fase 08: optimización, seguridad y pruebas.

Fase 09: preparación para publicación.

## 9. Reglas de ejecución por fases

- Ejecutar únicamente la fase solicitada.
- Analizar el proyecto existente antes de realizar modificaciones.
- Presentar un plan técnico antes de implementar.
- No iniciar automáticamente la siguiente fase.
- Mantener actualizados los documentos ARCHITECTURE.md, REQUIREMENTS.md, ROADMAP.md y PROGRESS.md.
- Registrar las decisiones técnicas y limitaciones.
- Identificar riesgos específicos de Android e iOS.

Al finalizar cada fase ejecutar:

- dart format .
- flutter analyze
- flutter test

Cuando corresponda, realizar pruebas de compilación y ejecución.

## 10. Informe de finalización

Entregar un informe en español que incluya:

1. Objetivo de la fase.
2. Funcionalidades implementadas.
3. Archivos creados.
4. Archivos modificados.
5. Dependencias incorporadas.
6. Decisiones de arquitectura.
7. Resultado real de las pruebas.
8. Errores o limitaciones pendientes.
9. Instrucciones para probar la aplicación.
10. Recomendaciones para la siguiente fase.

Esperar autorización del usuario antes de continuar.

## 11. Criterios de aceptación del MVP

- Importar archivos reales en Android e iOS.
- Visualizar ondas reales.
- Realizar zoom sin perder la coherencia temporal.
- Seleccionar intervalos mediante marcadores.
- Escuchar únicamente el fragmento seleccionado.
- Exportar el fragmento a MP3 y WAV como mínimo.
- Verificar también AAC y FLAC cuando sus codificadores estén disponibles.
- Mantener intacto el archivo original.
- Funcionar sin conexión a Internet.
- No bloquear la interfaz durante el procesamiento.
- Manejar correctamente errores y cancelaciones.
- Validar la precisión temporal mediante archivos de prueba conocidos, considerando las particularidades de los formatos comprimidos.

## Mantenimiento y evolución del producto

Las fases 00 a 09 han sido implementadas.

El proyecto se encuentra en una etapa de mantenimiento,
evolución y mejora continua.

Para nuevos requerimientos:

- Utilizar la skill flutter-audio-engineer.
- Utilizar /feature para nuevas funcionalidades.
- Utilizar /fix para analizar errores.
- Utilizar /ui para mejoras visuales.
- Utilizar /review para revisiones de calidad.
- Utilizar /implement para cambios aprobados.

No repetir las fases iniciales de desarrollo.

Antes de cada modificación, analizar el impacto sobre
las funcionalidades existentes.

Mantener la compatibilidad con Android e iOS.

Registrar los cambios relevantes en docs/CHANGELOG.md.

No modificar la versión de Flutter, Dart o las dependencias
sin una justificación técnica.

No realizar commits, push ni publicaciones automáticamente.
