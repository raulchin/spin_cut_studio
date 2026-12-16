
---
description: Revisar calidad, rendimiento y seguridad del código
agent: plan
---

Lee AGENTS.md y utiliza la skill flutter-audio-engineer.

Alcance de la revisión:

$ARGUMENTS

Si no se especifica un alcance, revisar prioritariamente
los cambios locales mediante git diff y git status.

Analiza:

- Calidad de código.
- Principios SOLID.
- Código duplicado.
- Métodos mayores a 25 líneas.
- Clases mayores a 250 líneas.
- Manejo de excepciones.
- Gestión de memoria.
- Fugas de recursos.
- Rendimiento de widgets.
- Gestión de estados.
- Seguridad de archivos locales.
- Compatibilidad Android e iOS.
- Posibles regresiones.

Clasificar los hallazgos en:

- Crítico.
- Alto.
- Medio.
- Bajo.

Por cada hallazgo indicar:

1. Archivo y línea.
2. Problema identificado.
3. Explicación técnica.
4. Solución recomendada.
5. Ejemplo de código corregido.

Generar únicamente el informe.
No modificar ningún archivo.
