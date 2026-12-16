# Requisitos

`AGENTS.md` mantiene la especificación funcional del producto.

## Mantenimiento: cuadrícula rítmica

- Detectar pulsos en toda la pista de forma local, cancelable y en segundo
  plano, con origen independiente de cero y seguimiento del tempo local.
- Mostrar u ocultar el mapa sobre la onda sin alterar la selección, el zoom
  ni la reproducción. Distinguir los inicios de compás solo si hay evidencia.
- Ajustar ambos marcadores a ¼, ½, 1, 2 o 4 beats con el imán; conservar la
  edición libre y los tiempos numéricos. Permitir BPM y origen manuales.
- Mostrar la duración musical y crear bucles de 4, 8, 16 o 32 beats sin
  alterar el original. Si no hay una secuencia fiable o no cabe, conservar
  la selección. Exportar el mismo intervalo que usa la escucha.

## Mantenimiento: orientación del Editor

- Solicitar ambos sentidos de orientación horizontal mientras el Editor sea
  la página activa. Restaurar la política habitual de orientación fuera de
  la ruta, respetando los ajustes del dispositivo.
- Mantener un editor vertical usable si el sistema ignora la solicitud.
  Conservar la pista, los tiempos, la ventana temporal y las ediciones
  cuando cambian las dimensiones.
- En un teléfono horizontal, mantener visibles el transporte y los tiempos
  junto a la onda. Permitir saltar al inicio y al fin de la selección y
  mover solo la vista desde el minimapa.

## Mantenimiento: Exportación

- Distinguir pista completa y recorte y mostrar duración; el recorte
  incluye inicio y fin en milisegundos.
- Presentar en tarjetas únicamente los formatos detectados. Mantener
  edición de nombre, calidad, número de canales y frecuencia de salida.
- Mostrar progreso real y validación, permitir cancelar cuando proceda
  y habilitar guardar o compartir solo cuando exista un archivo verificado.

## Mantenimiento: Editor

- Distinguir datos de la onda, selección, marcadores, divisiones y cursor.
  Los tiradores deben poder manipularse por separado incluso en un intervalo
  corto. Cada tirador anuncia su tiempo y permite abrir la edición manual
  en milisegundos, también accesible desde las tarjetas de tiempo.
- El zoom indica la ampliación actual y permite volver a la pista completa.
  Al rotar se conserva la ventana en la medida permitida por el nuevo
  ancho, junto con la selección y el reproductor activo.
- La barra de herramientas debe mantener accesibles las operaciones
  existentes, y mostrar progreso, errores y cancelación cuando proceda.
  Con texto ampliado, las etiquetas deben caber completas en sus botones.
  Identificar si el transporte controla la pista o el fragmento.

## Mantenimiento: Biblioteca

- Importar o reemplazar mediante una acción principal visible, con estados
  de preparación y error. Cancelar o fallar la sustitución debe conservar
  la pista activa.
- Mostrar nombre, formato, duración y transporte en la ficha principal.
  Códec, canales, frecuencia de muestreo y aviso de copia temporal deben
  seguir disponibles en los detalles de la pista.
- Los accesos al Editor y a Exportación deben seguir disponibles con lector
  de pantalla y texto ampliado, en orientación vertical u horizontal.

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

## Fase 02: importación y reproducción

- Desde Biblioteca se selecciona un archivo local. El motor reconoce WAV,
  MP3, AAC/ADTS, M4A/MP4, FLAC y OGG a partir de su contenido, con los
  códecs admitidos por la compilación integrada.
- Se muestran nombre, contenedor, códec, duración, canales y frecuencia de
  muestreo. La pista permite reproducir, pausar, recomenzar y buscar con
  el control de posición. Un WAV temporal permite escuchar un formato
  que el reproductor nativo no pueda abrir.
- Cancelar el selector o elegir un archivo defectuoso mantiene la pista
  anterior pausada, en su posición. Se comunica el fallo de lectura,
  formato, reproducción o espacio insuficiente cuando sea identificable.
- El archivo original permanece intacto. Se evita cargar documentos
  completos en memoria y se limpian los temporales propios al retirar,
  sustituir o cerrar una pista.

## Fase 03: forma de onda y línea de tiempo

- Abrir en el Editor la pista activa de Biblioteca y mostrar su forma de onda
  real de manera incremental, con un carril por canal. El análisis abarca el
  archivo completo y conserva un caché a distintas escalas durante la sesión.
- La regla adapta las marcas al zoom y muestra fracciones de segundo cuando
  corresponde. El usuario puede acercar o alejar con dos dedos o con botones,
  y desplazarse arrastrando horizontalmente.
- El cursor sigue la posición del reproductor. Tocar la onda busca ese punto;
  el Editor puede reproducir o pausar la misma pista que Biblioteca.
- La extracción trabaja en segundo plano. Un error de onda informa al usuario
  y deja disponible el transporte de audio.

## Fase 04: selección, marcadores y recorte

- Arrastrar inicio y fin sobre la onda, o introducir ambos tiempos en
  milisegundos. La selección se resalta y muestra su duración. Los límites
  deben estar dentro del audio y abarcar al menos una muestra.
- Preparar un WAV temporal con exactamente las muestras del intervalo
  `[inicio, fin)`, verificando que puede decodificarse y reproduciéndose
  desde el Editor. El original no se modifica.
- Reproducir, pausar y buscar dentro del fragmento; opcionalmente repetirlo
  en bucle. Al volver a la pista completa se recupera la posición anterior.
- Poder cancelar la preparación y limpiar los archivos temporales. El
  guardado, la elección de códec y el uso compartido corresponden a
  la fase 05.

## Fase 05: exportación y conversión

- Exportar la selección del Editor o convertir la pista completa desde
  Biblioteca. Elegir nombre, formato, canales, frecuencia y calidad:
  bitrate, profundidad PCM, compresión FLAC o nivel Vorbis según el formato.
- Ofrecer MP3, WAV, AAC/M4A y FLAC. Mostrar OGG/Vorbis y Opus cuando se
  detecten sus codificadores y el contenedor.
- Mostrar el progreso de codificación medido por FFmpeg y una etapa
  separada de verificación. Permitir cancelar, informar sobre errores de
  espacio o procesamiento y habilitar guardar y compartir solo tras
  verificar la salida.
- Guardar por bloques sin sobrescribir el origen: selector de documentos
  en Android y carpeta local de Archivos en iOS. Compartir mediante el
  menú nativo.

## Fase 06: persistencia e historial

- Guardar desde el Editor el audio del proyecto, la selección y la posición
  de la pista completa. Actualizar el mismo proyecto al volver a guardarlo
  desde esa pista. El archivo de origen no se modifica.
- Ordenar Proyectos recientes por último guardado o reapertura. Reabrir
  un proyecto sin conexión y tras perder el caché, restaurando el intervalo
  y la posición en pausa.
- Informar de fuentes ausentes, metadatos ilegibles y fallos de lectura,
  guardado o espacio. Eliminar proyectos con confirmación conservando los
  archivos de origen y las exportaciones.

## Fase 07: herramientas avanzadas

- Aplicar fades al intervalo seleccionado, dividir en el cursor para
  seleccionar segmentos y eliminar un intervalo sin vaciar la pista.
  Normalizar el pico de la pista activa a −1 dBFS.
- Deshacer y rehacer cambios durante la sesión; reproducir y exportar
  desde la versión que se está editando. Guardar el resultado y las
  divisiones sin modificar el origen y reabrir proyectos de la fase 06.
- Estimar BPM sin red e indicar cuando no se obtiene un resultado fiable.
  Mezclar una pista base con pistas adicionales, ajustando el nivel y la
  entrada de cada pista añadida antes de aplicar la mezcla estéreo.

## Fase 08: optimización, seguridad y pruebas

- Verificar que el recorte tardío optimizado de un WAV PCM conserva las
  mismas muestras que el recorte de referencia. Comprobar que la onda de
  una grabación larga puede cancelarse y volver a generarse.
- Conservar la posición al ocultar la app y requerir una acción explícita
  para volver a reproducir. Recuperar temporales propios abandonados sin
  tocar proyectos publicados ni archivos ajenos.
- Excluir el almacén privado de proyectos de las copias automáticas del
  sistema y revisar los avisos de las dependencias Dart y FFmpeg nativo.

## Fase 09: preparación de publicación

- Generar un AAB con firma separada de depuración y verificar los
  artefactos Android con páginas de 16 KiB. Archivar y validar el IPA
  de distribución con el equipo de firma autorizado.
- Preparar iconos, privacidad y ficha de tiendas. Verificar los avisos,
  las fuentes correspondientes y las condiciones de sustitución o
  reenlace de las bibliotecas nativas antes de distribuir.
- Validar el flujo offline en los artefactos finales y completar la
  revisión de tienda con las cuentas del titular.
