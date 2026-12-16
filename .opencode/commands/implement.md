
---
description: Implementar un cambio previamente aprobado
agent: build
---

Lee AGENTS.md y utiliza la skill flutter-audio-engineer.

Implementación autorizada:

$ARGUMENTS

Utiliza el plan previamente aprobado en esta conversación.

Si no existe un plan aprobado, no implementar y solicitar
primero la planificación del cambio.

Reglas:

- Implementar exclusivamente el cambio autorizado.
- No afectar funcionalidades existentes.
- Respetar la arquitectura actual.
- No agregar dependencias innecesarias.
- Mantener la identidad visual.
- Implementar las pruebas correspondientes.
- No revertir cambios del usuario.
- No realizar commits ni push automáticamente.

Al finalizar:

1. Formatear los archivos modificados.
2. Ejecutar flutter analyze.
3. Ejecutar flutter test.
4. Actualizar la documentación correspondiente.
5. Actualizar docs/CHANGELOG.md.
6. Entregar el informe de implementación.
7. Indicar cómo probar el cambio.

No implementar funcionalidades adicionales.
