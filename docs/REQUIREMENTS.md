# Requisitos

`AGENTS.md` mantiene la especificación funcional del producto.

## Fase 00: validación técnica

| Validación | Comprobación |
| --- | --- |
| Plataformas | Base configurada: Android API 24 e iOS 15. Validar en dispositivos y comprobar los artefactos de distribución de ambas plataformas. |
| Entrada | Selector del sistema, copia por flujo, metadatos y decodificación de WAV, MP3 VBR, AAC ADTS/M4A, FLAC y OGG/Vorbis. Mantener el original intacto. |
| Editor de prueba | Dos niveles de onda PCM con picos reproducibles, zoom, intervalo de milisegundos y bucle nativo. |
| Exportación | MP3, WAV, AAC/M4A, FLAC. Publicar solo tras decodificar el resultado. Limpiar parciales en caso de fallo o cancelación. |
| Precisión | Fixture estéreo de 48 kHz: corte de 1,237 a 4,863 s, 174 048 muestras por canal. Identidad PCM para WAV/FLAC; duración y correlación de dos marcas para MP3/AAC. |
| Operación local | Probar sin red con un documento disponible localmente. Medir onda inicial, recorte tardío, consumo de memoria y uso temporal. |

La precisión acústica del reproductor, el selector y los formatos admitidos
por el sistema se comprueban por plataforma: que FFmpeg pueda decodificar un
formato no garantiza que lo haga el reproductor nativo.

## Fase 01: diseño y navegación

- `flutter run` abre la Biblioteca con el tema oscuro de SpinCut Studio.
  Se puede navegar a Proyectos y Ajustes; la barra se adapta al ancho de la
  ventana y conserva la sección al rotar.
- Desde Biblioteca se abren Editor y Exportación. El botón de retroceso de
  la pantalla o del sistema devuelve a Biblioteca.
- Los textos de la aplicación se mantienen en el catálogo español; Material
  usa también sus traducciones españolas. Inter y Roboto Mono se empaquetan
  con sus avisos OFL y están disponibles sin conexión.
- Las pantallas de base informan qué funciones siguen pendientes. La
  importación y la reproducción de producto corresponden a la fase 02. La
  PoC anterior conserva su propia entrada para repetir la validación técnica.
