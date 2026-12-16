# Hoja de ruta

## Mantenimiento: cuadrícula rítmica

- Implementados el análisis local por revisión, la cuadrícula y el ajuste
  magnético, los controles de BPM y fase, y los bucles rítmicos.
- Pendientes la medición con un corpus musical anotado y la validación
  física en iPhone e iPad.

## Mantenimiento: editor horizontal

- Orientación por ruta, editor de ancho completo y minimapa de pista:
  implementados. Validación de orientación física en iPhone e iPad pendiente.

## Mantenimiento: rediseño visual

1. Base visual y Biblioteca: implementadas.
2. Editor, onda y herramientas: implementados.
3. Rediseño de Exportación: implementado.
4. Revisión visual conjunta: comprobada en Android, con etiquetas y acciones
   de accesibilidad verificadas. Quedan pendientes TalkBack en un dispositivo
   compatible y la revisión en iOS con VoiceOver.

## Fases de desarrollo inicial

| Fase | Entrega | Salida esperada |
| --- | --- | --- |
| 00 | Validación técnica | PoC reproducible y matriz de dispositivos, formatos y precisión. Aprobación de mínimos, binarios y distribución. |
| 01 | Base y navegación | Arquitectura feature-first, navegación, tema oscuro y textos en español preparados para localización. |
| 02 | Importación y reproducción | Selección local, metadatos, errores, búsqueda y reproducción en Android e iOS. |
| 03 | Ondas y línea temporal | Onda incremental, varios niveles, caché, desplazamiento y zoom medidos con archivos largos. |
| 04 | Selección y recorte | Marcadores, tiempos manuales y escucha del recorte WAV temporal, también en bucle. |
| 05 | Exportación | MP3, WAV, AAC/M4A y FLAC; calidad, progreso, cancelación, guardado y compartir. Vorbis y Opus sujetos a capacidades. |
| 06 | Persistencia | Reapertura, historial y gestión de archivos locales. |
| 07 | Herramientas avanzadas | Fades, división, eliminación, normalización y deshacer/rehacer; después BPM y multipista. |
| 08 | Optimización | Rendimiento, tamaños grandes, interrupciones, auditoría de dependencias y regresiones. |
| 09 | Publicación | Compilaciones firmadas, cumplimiento de licencias y revisión de tiendas. |

La preparación de la fase 09 está en el repositorio. El cierre de
distribución depende de la firma oficial, las comprobaciones físicas,
las licencias nativas y la revisión en tiendas. Véanse
[PROGRESS.md](PROGRESS.md) y [RELEASE.md](RELEASE.md).
