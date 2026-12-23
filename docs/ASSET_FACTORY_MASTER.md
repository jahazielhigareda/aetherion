# AETHERION --- Asset Factory & Sistema de Agentes

## Documento maestro de arquitectura, arte y desarrollo

> **Estado en este repositorio (23/12/2026):** documento recibido como propuesta.
> La Fase 0 (auditoría) es el siguiente paso y todavía no hay nada implementado.
> Resumen adaptado al repositorio real: `docs/DISENO_MAESTRO.md` (sección 29);
> reglas permanentes para agentes: `AGENTS.md`.

**Proyecto:** AETHERION --- Los siete Vínculos\
**Motor:** Godot 4.8\
**Lenguaje de juego:** GDScript\
**Sistema de generación:** ComfyUI local + Python\
**Agente de desarrollo:** Freebuff CLI + modelo configurado (actualmente
DeepSeek)\
**Herramientas artísticas:** Blender, Pillow y ComfyUI\
**Hardware de referencia:** Windows, NVIDIA RTX 3060 6 GB VRAM\
**Objetivo:** construir una fábrica de assets reproducible, validable y
segura que produzca recursos coherentes con la dirección artística de
AETHERION sin poner en riesgo los sistemas actuales del juego.

> Este documento define la propuesta de arquitectura y las reglas de
> trabajo. Antes de modificar el proyecto existente, el agente debe
> inspeccionar su estructura y presentar un plan. No debe reescribir
> sistemas de gameplay, red, movimiento, mapas o escenas existentes sin
> autorización explícita.

------------------------------------------------------------------------

# 1. Visión general

AETHERION es un MMORPG de fantasía medieval, aventura, exploración y
acción. Su identidad visual busca un enfoque **HD-2D**: personajes y
elementos 2D con estética pixel-art cuidada, integrados en escenarios
con profundidad, iluminación y composición más modernas.

La fábrica de assets debe permitir crear y mantener:

-   Personajes y NPC.
-   Animaciones y spritesheets.
-   Criaturas y enemigos.
-   Tilesets, props y elementos del mundo.
-   Entornos y fondos.
-   Objetos, armas, armaduras e iconos.
-   Efectos visuales (VFX).
-   Elementos de interfaz (UI).
-   Variantes regionales y cosméticas.

La prioridad no es generar cientos de imágenes rápidamente. La prioridad
es conseguir un pipeline pequeño que produzca **un asset completo,
consistente, validado e importable en Godot**. Una vez demostrado, se
amplía por familias de recursos.

## Principios fundamentales

1.  **Preservar el juego existente.** No reemplazar ni reescribir
    sistemas funcionales.
2.  **Inspeccionar antes de actuar.** Analizar repositorio,
    convenciones, escenas y recursos existentes.
3.  **Separar arte de gameplay.** La fábrica vive como subsistema
    independiente.
4.  **No sobrescribir originales.** Los archivos fuente son inmutables.
5.  **Aprobación humana.** Ningún asset pasa automáticamente a
    producción.
6.  **Reproducibilidad.** Guardar prompts, seeds, modelos, workflows y
    parámetros.
7.  **Validación automatizada.** Revisar dimensiones, transparencia,
    pivotes, frames y nombres.
8.  **Escalado gradual.** Probar primero con un personaje y un workflow
    ligero.
9.  **No inventar configuraciones.** No asumir IDs de nodos, nombres de
    modelos o endpoints no comprobados.
10. **Control de costes.** No descargar modelos enormes ni contratar
    servicios antes de validar el benchmark.

------------------------------------------------------------------------

# 2. Arquitectura general

``` text
                    DESARROLLADOR
                         |
                         v
                  FREEBUFF CLI
              Arquitecto / coordinador
                         |
             AGENTS.md + Skills del proyecto
                         |
          +--------------+---------------+
          |              |               |
          v              v               v
    Art Director   Asset Pipeline    QA / Reviewer
      (skill)         (skill)           (skill)
          |              |               |
          +--------------+---------------+
                         |
                         v
                 PYTHON ASSET FACTORY
                         |
             +-----------+-----------+
             |           |           |
             v           v           v
         ComfyUI      Pillow       Blender
         API local    processing   3D scenes
             |           |           |
             +-----------+-----------+
                         |
                         v
                VALIDATION PIPELINE
                         |
                         v
                 HUMAN APPROVAL
                         |
                         v
                APPROVED ASSETS
                         |
                         v
                 GODOT 4.8 IMPORT
```

## Responsabilidades

### Freebuff CLI

Freebuff CLI es el agente interactivo que ayuda a analizar el
repositorio, diseñar la arquitectura, crear código, mantener
documentación, preparar workflows y revisar resultados.

No debe ser el motor de generación de imágenes ni el proceso automático
que mantiene una cola de trabajos de producción. La automatización
repetible corresponde a Python y a la API de ComfyUI.

La CLI es interactiva. No diseñar el pipeline suponiendo que puede
ejecutarse como un servicio headless o como un proceso CI no
interactivo.

### Skills del proyecto

Las skills son instrucciones especializadas que orientan al agente según
la tarea. No deben describirse como trabajadores autónomos ilimitados ni
como agentes paralelos personalizados si la CLI no ofrece esa capacidad.

### ComfyUI

ComfyUI es el motor local de generación de imágenes. Python se comunica
con su API HTTP y WebSocket. La integración debe usar workflows reales
exportados desde ComfyUI; no inventar nodos, clases, IDs o parámetros.

### Python Asset Factory

Python coordina las operaciones reproducibles:

-   Enviar workflows.
-   Consultar el estado de la cola.
-   Recuperar resultados.
-   Procesar imágenes.
-   Construir spritesheets.
-   Validar archivos.
-   Crear manifiestos.
-   Preparar recursos para Godot.

### Blender

Blender se utiliza cuando convenga crear geometría, escenarios, props,
cámaras ortográficas, iluminación o renders que formen parte del
lenguaje HD-2D.

### Godot

Godot 4.8 sigue siendo el motor del juego. La fábrica prepara recursos
para importarlos; no debe cambiar escenas o scripts de gameplay
automáticamente.

------------------------------------------------------------------------

# 3. Estructura propuesta del repositorio

La estructura final debe adaptarse a lo que ya exista. No crear
duplicados si el proyecto ya tiene convenciones equivalentes.

``` text
AETHERION/
├── AGENTS.md
├── ART_DIRECTION.md
├── FACTORY_ARCHITECTURE.md
├── ASSET_PIPELINE.md
├── MODEL_COMPATIBILITY.md
├── ASSET_SCHEMA.json
│
├── .agents/
│   └── skills/
│       ├── art-director/
│       │   └── SKILL.md
│       ├── generate-character/
│       │   └── SKILL.md
│       ├── generate-environment/
│       │   └── SKILL.md
│       ├── generate-items/
│       │   └── SKILL.md
│       ├── generate-vfx/
│       │   └── SKILL.md
│       └── asset-qa/
│           └── SKILL.md
│
├── art/
│   ├── art_bible/
│   ├── references/
│   ├── source/
│   │   ├── characters/
│   │   ├── creatures/
│   │   ├── environments/
│   │   ├── items/
│   │   ├── vfx/
│   │   └── ui/
│   ├── processed/
│   ├── approved/
│   └── manifests/
│
├── tools/
│   └── asset_factory/
│       ├── main.py
│       ├── config/
│       ├── comfy_client.py
│       ├── workflow_manager.py
│       ├── processor.py
│       ├── spritesheet.py
│       ├── validator.py
│       ├── manifest.py
│       ├── importer.py
│       ├── workflows/
│       └── tests/
│
└── game/                 Proyecto Godot 4.8 real (ya existe; no se mueve ni se renombra)
    ├── project.godot     config/version 0.7.0; escena principal preview.tscn
    ├── assets/           fx/, sfx/, tex/, ui/, wardrobe/
    ├── audio/            marcadores WAV de música y ambiente
    └── *.gd / *.tscn     scripts y escenas del juego
```

## Reglas para los directorios

  -----------------------------------------------------------------------
  Directorio              Uso                     Regla
  ----------------------- ----------------------- -----------------------
  `source/`               Resultados originales   No sobrescribir
                          de IA, renders y        
                          fuentes                 

  `processed/`            Imágenes limpiadas,     Se pueden regenerar
                          recortadas o            
                          ensambladas             

  `approved/`             Assets aprobados por    Solo promoción
                          una persona             explícita

  `manifests/`            Metadatos de cada asset Mantener sincronizados

  `workflows/`            Workflows exportados de Versionar los workflows
                          ComfyUI                 ligeros

  `art_bible/`            Referencias y reglas    Fuente de verdad
                          visuales                artística
  -----------------------------------------------------------------------

Los pesos de modelos, cachés y resultados temporales grandes de ComfyUI
deben mantenerse fuera del repositorio Git. Añadir reglas adecuadas al
`.gitignore` después de inspeccionar el existente.

------------------------------------------------------------------------

# 4. Dirección artística de AETHERION

## 4.1 Identidad visual

La meta es una fantasía medieval con personalidad propia. No se debe
limitar a aplicar un filtro pixel-art a imágenes genéricas.

El lenguaje visual debe combinar:

-   Personajes 2D pixel-art con siluetas legibles.
-   Materiales distinguibles: metal, cuero, tela, madera, piedra,
    cristal y magia.
-   Escenarios con profundidad y composición cinematográfica.
-   Iluminación ambiental y efectos controlados.
-   Paletas de color coherentes por región.
-   Animaciones legibles incluso a escala de juego.
-   Detalle suficiente para HD-2D sin perder claridad visual.

## 4.2 Reglas de consistencia

Cada familia de assets debe compartir:

1.  Escala y proporciones.
2.  Perspectiva y orientación de cámara.
3.  Nivel de detalle.
4.  Tratamiento de contornos.
5.  Paleta y contraste.
6.  Dirección de luz.
7.  Sombras y oclusión.
8.  Convenciones de animación.
9.  Reglas de transparencia y composición.

No mezclar sin control sprites con perspectivas, tamaños o densidades de
píxel incompatibles.

## 4.3 Personajes

Los personajes deben tener:

-   Silueta reconocible.
-   Cabeza, torso, brazos y piernas con proporciones coherentes.
-   Equipamiento legible.
-   Pivote estable en los pies.
-   Direcciones consistentes.
-   Variantes que respeten el diseño base.
-   Animaciones que no alteren accidentalmente la escala o posición.

Direcciones previstas:

-   Norte.
-   Sur.
-   Este.
-   Oeste.

Animaciones iniciales:

-   Idle.
-   Walk.

Animaciones posteriores:

-   Attack.
-   Hit.
-   Death.
-   Cast / Skill, si el diseño del juego lo requiere.

La cantidad de frames, tamaño final y FPS se decidirán tras comprobar la
escala real del juego. `64x64` y `8 FPS` pueden utilizarse como valores
iniciales de prueba, no como requisitos universales.

## 4.4 Entornos

El mundo puede combinar:

-   Geometría 3D sencilla.
-   Cámaras ortográficas o con perspectiva controlada.
-   Texturas y detalles pixel-art.
-   Elementos 2D en primer plano.
-   Capas de profundidad.
-   Iluminación y niebla ambiental.
-   Props reutilizables.

Los tilesets deben mantener reglas de conexión, bordes y transiciones.
No producir tiles aislados sin comprobar cómo encajan en el mapa.

## 4.5 Art Bible

Crear un documento vivo en `art/art_bible/` que incluya:

-   Referencias visuales aprobadas.
-   Paletas por región.
-   Escala de personajes y objetos.
-   Perspectiva y cámara.
-   Reglas de iluminación.
-   Materiales y superficies.
-   Estilo de VFX.
-   Estilo de iconos y UI.
-   Ejemplos aprobados y ejemplos que deben evitarse.

------------------------------------------------------------------------

# 5. Sistema de skills

Las skills deben ser cortas, concretas y operativas. Cada una debe
indicar objetivo, entradas, restricciones, proceso y entregables.

## 5.1 `art-director`

Responsabilidad:

-   Mantener la coherencia artística.
-   Consultar la Art Bible.
-   Detectar contradicciones entre assets.
-   Definir prompts y criterios visuales.
-   Proponer referencias y paletas.
-   No aprobar automáticamente los resultados.

Debe rechazar resultados que rompan escala, perspectiva, iluminación,
silueta o identidad visual.

## 5.2 `generate-character`

Responsabilidad:

-   Crear el diseño base del personaje.
-   Definir silueta, equipamiento y paleta.
-   Preparar vistas/direcciones.
-   Preparar animaciones.
-   Mantener pivote y escala.
-   Guardar prompts, seeds y metadatos.

No debe inventar dimensiones definitivas sin consultar el proyecto.

## 5.3 `generate-environment`

Responsabilidad:

-   Crear conceptos de regiones, escenarios y props.
-   Respetar cámara, perspectiva y paleta.
-   Preparar elementos modulares.
-   Comprobar continuidad entre tiles y piezas.
-   Separar fondos, capas y elementos interactivos cuando proceda.

## 5.4 `generate-items`

Responsabilidad:

-   Crear armas, armaduras, consumibles, recursos y objetos.
-   Mantener escala y perspectiva.
-   Diferenciar materiales.
-   Preparar iconos y variantes.
-   Evitar fondos no transparentes cuando el recurso lo requiera.

## 5.5 `generate-vfx`

Responsabilidad:

-   Crear efectos de magia, impactos, partículas, auras y habilidades.
-   Definir duración, lectura visual y centro de origen.
-   Mantener transparencia.
-   Evitar exceso de brillo que oculte personajes o interfaz.

## 5.6 `asset-qa`

Responsabilidad:

-   Validar archivos y manifiestos.
-   Comprobar transparencia y dimensiones.
-   Revisar frames y pivotes.
-   Detectar nombres incorrectos y duplicados.
-   Generar un informe.
-   Marcar el asset como `pending_review` o `rejected`.

No puede promover un asset a `approved` sin aprobación humana.

------------------------------------------------------------------------

# 6. Pipeline de generación

## Fase A --- Definición

1.  Identificar la familia del asset.
2.  Consultar Art Bible y referencias aprobadas.
3.  Definir escala, orientación y formato.
4.  Definir qué debe permanecer constante.
5.  Preparar prompt y negative prompt.
6.  Elegir workflow y modelo compatible.

## Fase B --- Generación

1.  Verificar que ComfyUI está disponible.
2.  Verificar que el workflow existe y es válido.
3.  Enviar el workflow por API.
4.  Registrar el ID de trabajo.
5.  Consultar estado mediante WebSocket o historial.
6.  Recuperar la imagen.
7.  Guardar resultado original en `source/`.

No iniciar lotes masivos en la primera fase.

## Fase C --- Procesamiento

Según el tipo de asset:

-   Eliminar o limpiar fondos.
-   Normalizar transparencia.
-   Recortar márgenes.
-   Ajustar tamaño sin deformar.
-   Mantener pivote.
-   Separar frames.
-   Construir spritesheet.
-   Crear preview.
-   Guardar versión procesada en `processed/`.

No modificar el original.

## Fase D --- Validación

Ejecutar validaciones técnicas y visuales. Si una regla falla, el asset
no se aprueba.

## Fase E --- Revisión humana

Mostrar:

-   Imagen original.
-   Imagen procesada.
-   Spritesheet.
-   Animación preview.
-   Manifiesto.
-   Informe de validación.

El usuario decide si se aprueba, se corrige o se descarta.

## Fase F --- Integración

Solo después de la aprobación:

1.  Copiar/promover a `approved/`.
2.  Preparar importación para Godot.
3.  Crear o actualizar el recurso de importación si procede.
4.  Probar en una escena de test aislada.
5.  Confirmar que no se alteraron sistemas existentes.

------------------------------------------------------------------------

# 7. API de ComfyUI

ComfyUI expone una API que puede utilizar Python. El diseño previsto
utiliza:

-   `POST /prompt` para enviar un workflow.
-   WebSocket `/ws` para observar progreso.
-   Endpoints de historial para recuperar el resultado.
-   Endpoints de cola para consultar trabajos pendientes.

La implementación exacta debe verificarse contra la versión instalada de
ComfyUI y su documentación actual.

## Módulos previstos

### `comfy_client.py`

Debe encargarse de:

-   Comprobar disponibilidad.
-   Enviar workflow.
-   Recibir identificador de ejecución.
-   Escuchar progreso.
-   Consultar historial.
-   Descargar/guardar resultados.
-   Gestionar errores y timeout.

### `workflow_manager.py`

Debe:

-   Cargar workflows exportados.
-   Validar que el JSON es legible.
-   Comprobar campos requeridos.
-   Aplicar parámetros solo a nodos identificados de forma real.
-   No inventar IDs ni estructura de nodos.

### `config/`

Debe contener configuración local, como host, puerto, rutas y
preferencias. No incluir secretos ni datos privados en Git.

## Ejemplo conceptual de configuración

``` json
{
  "comfyui": {
    "host": "127.0.0.1",
    "port": 8188,
    "timeout_seconds": 300
  },
  "assets": {
    "source_dir": "art/source",
    "processed_dir": "art/processed",
    "approved_dir": "art/approved",
    "manifest_dir": "art/manifests"
  }
}
```

Es un ejemplo inicial; adaptar rutas y nombres al repositorio real.

------------------------------------------------------------------------

# 8. Procesamiento de imágenes y spritesheets

Usar Python y Pillow para tareas deterministas:

-   Inspección de dimensiones.
-   Conversión de formatos.
-   Tratamiento de canal alfa.
-   Recorte.
-   Escalado controlado.
-   Extracción de frames.
-   Composición de spritesheets.
-   Generación de previews.
-   Cálculo de hashes para detectar duplicados.

## Reglas

-   No escalar sprites con interpolación que difumine los píxeles, salvo
    que el estilo lo requiera.
-   No cambiar la proporción del personaje.
-   No desplazar el pivote entre frames.
-   No asumir que todos los sprites tienen el mismo tamaño.
-   No eliminar sombras o elementos semitransparentes sin revisar el
    resultado.
-   Guardar el original siempre.

## Validaciones automáticas

  Validación    Criterio
  ------------- -------------------------------------------
  Archivo       Existe y se puede abrir
  Dimensiones   Coinciden con el perfil del asset
  Alfa          Transparencia correcta cuando se requiere
  Frames        Cantidad esperada
  Pivote        Posición coherente entre frames
  Recorte       No corta partes del personaje
  Nombres       Cumplen convención
  Manifiesto    JSON válido y completo
  Duplicados    Hash y comparación de archivos
  Preview       Se puede visualizar antes de aprobar

Las comprobaciones automáticas no sustituyen la revisión visual.

------------------------------------------------------------------------

# 9. Esquema de manifiesto de assets

Cada asset debe tener un manifiesto JSON. Ejemplo orientativo para un
personaje:

``` json
{
  "id": "forest_guardian",
  "name": "Forest Guardian",
  "type": "character",
  "style": "aetherion_hd2d",
  "source": {
    "kind": "ai_generated",
    "tool": "comfyui",
    "model": "MODEL_NAME_TO_BE_CONFIRMED",
    "workflow": "character_create",
    "seed": 123456789,
    "prompt_file": "forest_guardian_prompt.md"
  },
  "technical": {
    "frame_size": [64, 64],
    "fps": 8,
    "pivot": "feet",
    "transparent": true
  },
  "directions": [
    "north",
    "south",
    "east",
    "west"
  ],
  "animations": [
    "idle",
    "walk"
  ],
  "files": {
    "source": [],
    "processed": [],
    "spritesheets": []
  },
  "validation": {
    "status": "pending",
    "report": null
  },
  "approval": {
    "status": "pending_review",
    "approved_by": null,
    "approved_at": null
  }
}
```

Los valores de ejemplo deben ajustarse a las dimensiones, FPS y
convenciones reales del juego. No inventar nombres de modelos ni afirmar
que se utilizó un modelo que no se haya registrado.

------------------------------------------------------------------------

# 10. Workflows iniciales

Crear y validar workflows separados. No intentar un único workflow
universal.

  Workflow                 Objetivo
  ------------------------ -----------------------------------
  `character_create`       Concepto/diseño base de personaje
  `character_turnaround`   Vistas coherentes del personaje
  `character_animation`    Frames de animación
  `environment_create`     Concepto de escenario
  `tileset_create`         Piezas modulares y transiciones
  `item_create`            Objetos y equipamiento
  `icon_batch`             Iconos de inventario/UI
  `vfx_create`             Efectos visuales
  `ui_create`              Elementos gráficos de interfaz
  `asset_validate`         Preparación de recursos para QA

Los nombres son convenciones propuestas. Los workflows deben exportarse
desde una instalación real de ComfyUI y probarse antes de usarlos.

------------------------------------------------------------------------

# 11. Hardware y estrategia de modelos

## Equipo de referencia

-   Windows.
-   NVIDIA RTX 3060.
-   6 GB de VRAM.

Este hardware permite experimentar con generación de imágenes local
mediante workflows modestos, pero impone límites. La compatibilidad
depende del modelo, resolución, nodos, precisión, memoria del sistema y
configuración.

## Estrategia inicial

-   Comenzar con modelos y workflows ligeros.
-   Resolución inicial moderada, por ejemplo 512×512.
-   Batch size 1.
-   Probar FP16/FP8 únicamente cuando el modelo y los nodos lo soporten.
-   Usar opciones de ahorro de VRAM cuando sean compatibles.
-   Generar una imagen o pose por ejecución.
-   Construir spritesheets mediante procesamiento controlado.
-   Evitar modelos grandes de generación de vídeo en local.
-   No descargar checkpoints enormes hasta tener un caso de uso y
    compatibilidad confirmados.

No se garantiza que un modelo concreto funcione solo por tener 6 GB de
VRAM. Hacer una prueba de memoria antes de comprometerse con un
workflow.

## Modelos y servicios externos

La generación remota puede ser una alternativa para tareas que excedan
la GPU local, pero debe evaluarse por:

-   Coste por imagen o ejecución.
-   Privacidad del código y los prompts.
-   Licencia y uso comercial.
-   Consistencia entre generaciones.
-   Capacidad de producir transparencias y animaciones.
-   Facilidad de automatización.

No contratar ni comprar modelos antes de validar el primer benchmark.

------------------------------------------------------------------------

# 12. Presupuesto

La estrategia recomendada es mantener el gasto adicional inicial bajo.

  -----------------------------------------------------------------------
  Elemento                            Estrategia
  ----------------------------------- -----------------------------------
  Freebuff                            Ya contratado por el usuario;
                                      verificar límites y uso en su panel

  ComfyUI                             Local y gratuito

  Blender                             Gratuito

  Godot                               Gratuito

  Python / Pillow                     Gratuito

  Generación cloud                    Solo si el benchmark lo justifica

  Almacenamiento                      Usar almacenamiento local al inicio
  -----------------------------------------------------------------------

Como referencia, se puede comenzar con **0--20 € adicionales al mes** y
reservar un margen de **15--30 €** para pruebas remotas solo si la GPU
no alcanza. No es necesario gastar todo el presupuesto disponible.

Los precios, límites de uso y beneficios de Freebuff pueden cambiar.
Confirmarlos en el panel de la cuenta y en la documentación vigente. No
asumir que una suscripción de ChatGPT habilita modelos o créditos dentro
de Freebuff.

------------------------------------------------------------------------

# 13. Privacidad y seguridad

-   Revisar las condiciones de privacidad del proveedor y del modelo
    seleccionado.
-   No enviar secretos, claves, tokens, contraseñas ni datos personales.
-   No asumir que el código enviado a un proveedor externo es privado.
-   Revisar el modo de retención/entrenamiento indicado por el modelo.
-   No instalar MCP servers desconocidos sin revisar su configuración.
-   No ejecutar scripts descargados sin inspeccionarlos.
-   No permitir que el agente borre o sobrescriba carpetas de assets.
-   No incluir modelos pesados ni cachés en Git.
-   No guardar credenciales en archivos versionados.

Los servidores MCP pueden ejecutar procesos o acceder a recursos locales
según sus permisos. No son necesarios para la primera versión de la
Asset Factory.

------------------------------------------------------------------------

# 14. Reglas de `AGENTS.md`

El archivo `AGENTS.md` en la raíz debe establecer las reglas permanentes
del proyecto.

Contenido base recomendado:

``` markdown
# AETHERION — Agent Instructions

## Project
- AETHERION is a fantasy MMORPG built with Godot 4.8 and GDScript.
- The visual direction is HD-2D: detailed pixel-art characters with modern depth and lighting.
- Inspect the repository before proposing or changing architecture.

## Preserve existing systems
- Do not rewrite or replace existing gameplay, movement, networking, map, persistence, or scene systems without explicit approval.
- Do not rename or move existing files without approval.
- Prefer isolated modules and additive changes.
- Identify dependencies before changing shared code.

## Asset Factory
- Keep the asset factory independent from gameplay.
- Use ComfyUI through its real, tested API.
- Never invent ComfyUI node IDs, model names, or workflow parameters.
- Store original outputs in art/source/.
- Store generated/cleaned results in art/processed/.
- Only place human-approved assets in art/approved/.
- Never overwrite original assets.
- Record prompts, seeds, model names, workflow versions, and processing settings.

## Quality
- Validate dimensions, alpha, frame count, pivot, naming, and manifest.
- Generate previews and QA reports.
- Use pending_review until a human approves the asset.
- Never auto-approve or silently import unreviewed assets.

## Hardware
- Target Windows with NVIDIA RTX 3060 6 GB VRAM.
- Prefer small workflows and batch size 1.
- Do not download large models without explaining disk, VRAM, and license requirements and receiving approval.

## Workflow
- First inspect, then report findings, then propose a plan.
- Separate analysis from implementation.
- Ask before destructive operations, large downloads, paid services, or changes to gameplay.
- Run relevant tests after changes.
- Report changed files, commands, results, and remaining risks.
```

------------------------------------------------------------------------

# 15. Plan de implementación por fases

## Fase 0 --- Auditoría del proyecto

Objetivo: entender el proyecto real antes de construir encima.

Tareas:

1.  Inspeccionar carpetas y archivos.
2.  Identificar versión real de Godot.
3.  Identificar estructura de escenas y recursos.
4.  Localizar convenciones de sprites, animaciones y assets.
5.  Identificar sistemas que no deben tocarse.
6.  Revisar `.gitignore` y estado de Git.
7.  Identificar Python instalado y entorno de desarrollo.
8.  Confirmar instalación y versión de ComfyUI.

Entregable: informe de auditoría y propuesta adaptada a la estructura
real.

**No modificar gameplay en esta fase.**

## Fase 1 --- Esqueleto de Asset Factory

Tareas:

1.  Crear la estructura mínima aprobada.
2.  Crear entorno virtual Python.
3.  Instalar Pillow, Requests y WebSocket Client.
4.  Crear configuración local.
5.  Implementar comprobación de conexión a ComfyUI.
6.  Implementar envío de un workflow de prueba.
7.  Guardar un resultado en `art/source/`.
8.  Añadir pruebas básicas.

Entregable: una imagen generada y recuperada automáticamente desde
ComfyUI.

## Fase 2 --- Procesamiento y QA

Tareas:

1.  Procesar una imagen.
2.  Mantener el original.
3.  Crear preview.
4.  Validar formato, dimensiones y alfa.
5.  Crear manifiesto.
6.  Generar informe QA.
7.  Marcar resultado como `pending_review`.

Entregable: asset procesado y validado técnicamente, pendiente de
aprobación.

## Fase 3 --- Primer personaje benchmark

**Asset de prueba: Forest Guardian.**

Objetivo: demostrar el ciclo completo antes de producir contenido en
masa.

Pasos:

1.  Definir concepto y silueta.
2.  Aprobar diseño base.
3.  Generar las cuatro direcciones.
4.  Generar idle.
5.  Generar walk.
6.  Alinear pivotes y frames.
7.  Construir spritesheets.
8.  Crear manifiesto.
9.  Ejecutar QA.
10. Revisar visualmente.
11. Aprobar manualmente.
12. Importar en una escena de prueba aislada de Godot.
13. Comprobar escala, animación y lectura en movimiento.

No empezar con attack, hit y death hasta que idle y walk funcionen
correctamente.

## Fase 4 --- Ampliación

Después de validar Forest Guardian:

-   NPC.
-   Criaturas.
-   Enemigos.
-   Items.
-   Props.
-   Tilesets.
-   VFX.
-   UI.
-   Entornos.

Ampliar una familia de assets por vez y mantener el mismo proceso de QA.

## Fase 5 --- Automatización avanzada

Solo después de tener estabilidad:

-   Cola de trabajos.
-   Versionado de workflows.
-   Comparación entre variantes.
-   Dashboard local.
-   Generación por lotes limitada.
-   Reportes de coste/tiempo.
-   Integración de importación más automatizada.
-   Herramientas de revisión visual.

La aprobación humana debe mantenerse.

------------------------------------------------------------------------

# 16. Pruebas de aceptación

La primera versión de la fábrica se considera funcional cuando:

-   [ ] Puede comprobar si ComfyUI está activo.
-   [ ] Puede enviar un workflow exportado y probado.
-   [ ] Puede recuperar el resultado de ComfyUI.
-   [ ] Guarda el resultado original sin sobrescribirlo.
-   [ ] Puede procesar una imagen.
-   [ ] Puede crear un manifiesto válido.
-   [ ] Puede validar dimensiones y transparencia.
-   [ ] Puede producir un preview.
-   [ ] Puede construir un spritesheet de prueba.
-   [ ] Puede emitir un informe QA.
-   [ ] Mantiene el estado `pending_review`.
-   [ ] No modifica gameplay ni escenas existentes.
-   [ ] El primer personaje se visualiza correctamente en una escena
    aislada de Godot.

------------------------------------------------------------------------

# 17. Prompt maestro para Freebuff CLI

Utilizar este prompt desde la raíz del repositorio AETHERION. El agente
debe leer primero `AGENTS.md` y respetar sus reglas.

``` text
You are the technical architect responsible for building the AETHERION Asset Factory.

PROJECT CONTEXT
- Game: AETHERION — The Seven Bonds.
- Engine: Godot 4.8.
- Game language: GDScript.
- Art direction: HD-2D, detailed pixel-art characters combined with modern depth, lighting and environments.
- Development environment: Windows.
- GPU: NVIDIA RTX 3060 with 6 GB VRAM.
- AI coding agent: Freebuff CLI using the model configured by the user.
- Image generation: local ComfyUI through its HTTP/WebSocket API.
- Image processing: Python 3.11+ and Pillow.
- Optional 3D tool: Blender.

PRIMARY OBJECTIVE
Build an independent, reproducible and safe asset-generation pipeline for AETHERION. The pipeline must generate, process, validate, document and prepare game assets without damaging or rewriting existing gameplay systems.

FIRST ACTION — AUDIT
1. Read AGENTS.md and all relevant project instructions.
2. Inspect the repository structure and Git status.
3. Identify the existing Godot project, scenes, asset conventions and import settings.
4. Identify existing character sizes, animation conventions, pivots and sprite formats.
5. Identify systems that must remain untouched.
6. Check the installed Python version and whether ComfyUI is installed and reachable.
7. Do not assume a directory structure or workflow that has not been verified.

PROPOSED MODULES
- ComfyUI API client.
- Workflow manager.
- Character generation workflow.
- Environment and tileset workflow.
- Item and icon workflow.
- VFX workflow.
- Image processing.
- Spritesheet construction.
- Asset manifest generation.
- Automated QA and validation.
- Godot import preparation.

NON-NEGOTIABLE RULES
- Do not rewrite gameplay, movement, networking, maps, persistence or existing scenes.
- Do not rename or move existing project files without approval.
- Do not overwrite source assets.
- Keep source, processed and approved assets separate.
- Never auto-approve an asset.
- Never invent ComfyUI node IDs, workflow structures, model names or parameters.
- Use workflows exported from the actual installed ComfyUI instance.
- Save prompts, seeds, model identifiers and workflow metadata.
- Do not download large models or install paid services without explicit approval.
- Optimize for the 6 GB VRAM limit.
- Prefer batch size 1 and small test workflows.
- Keep large model files and caches out of Git.
- Ask before destructive operations or changes to gameplay.

DELIVERABLES
1. Repository audit report.
2. ART_DIRECTION.md.
3. FACTORY_ARCHITECTURE.md.
4. MODEL_COMPATIBILITY.md.
5. ASSET_PIPELINE.md.
6. ASSET_SCHEMA.json.
7. Minimal Python asset factory structure.
8. ComfyUI connection test.
9. One lightweight workflow test.
10. Basic image validation and manifest generation.

IMPLEMENTATION APPROACH
Work in small, reviewable phases:
Phase 0: audit only.
Phase 1: minimal factory skeleton and ComfyUI connectivity.
Phase 2: image processing, manifests and QA.
Phase 3: Forest Guardian benchmark character.
Phase 4: expand to other asset families.

IMPORTANT
For the first response, do not implement changes. Present:
- What you found in the repository.
- What already exists and can be reused.
- Risks and compatibility issues.
- The proposed file structure adapted to the real project.
- A phased implementation plan.
- Any information you need from the user.

Wait for explicit approval before implementing changes, downloading models, installing large dependencies, or modifying existing game systems.
```

------------------------------------------------------------------------

# 18. Comandos iniciales de referencia

Los comandos concretos dependen de la instalación real de Python,
Freebuff y ComfyUI. No ejecutarlos a ciegas: primero comprobar versiones
y rutas.

## Python

En Windows, si Python 3.11 está instalado:

``` powershell
py -3.11 --version
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install pillow requests websocket-client
```

Si `py -3.11` no existe, comprobar qué versiones de Python están
instaladas antes de continuar.

## Freebuff CLI

Desde la raíz del repositorio, seguir la instalación y autenticación
indicadas por la documentación oficial vigente. La CLI debe ejecutarse
en modo interactivo. Verificar el modelo activo y sus condiciones de
privacidad antes de enviar código privado.

## ComfyUI

Comprobar primero cómo está instalado (portable o clon Git), la versión,
el puerto y si el servidor inicia correctamente. No asumir que un
comando de arranque concreto sirve para todas las distribuciones.

------------------------------------------------------------------------

# 19. Decisiones pendientes que deben resolverse durante la auditoría

No bloquear la arquitectura con supuestos. Confirmar:

-   Ubicación y estructura real del proyecto.
-   Si el proyecto está en Git local, GitHub o ambos.
-   Editor principal utilizado.
-   Instalación actual de ComfyUI: portable o Git.
-   Modelos disponibles y espacio en disco.
-   Convenciones actuales de sprites y animaciones.
-   Escala real de personajes y tiles.
-   Cámara y perspectiva utilizadas en Godot.
-   Estructura de importación de assets.
-   Licencias y condiciones de uso comercial de los modelos elegidos.

------------------------------------------------------------------------

# 20. Referencias oficiales

Consultar siempre la documentación vigente antes de instalar, configurar
o automatizar:

-   Freebuff CLI y documentación: https://freebuff.ai/ (verificar la
    dirección/documentación oficial vigente desde el producto).
-   ComfyUI: https://github.com/comfyanonymous/ComfyUI
-   Documentación/API de ComfyUI: https://docs.comfy.org/
-   Blender: https://www.blender.org/
-   Godot Engine: https://godotengine.org/
-   Pillow: https://pillow.readthedocs.io/

Las capacidades, precios, modelos y límites de Freebuff pueden cambiar.
Confirmar los detalles en el panel de cuenta y la documentación actual.

------------------------------------------------------------------------

# 21. Resultado esperado

Al completar las primeras fases, AETHERION tendrá una fábrica de assets
independiente que puede:

1.  Recibir una especificación de arte.
2.  Ejecutar un workflow real en ComfyUI.
3.  Recuperar el resultado.
4.  Procesar la imagen sin destruir el original.
5.  Construir spritesheets y manifiestos.
6.  Validar técnicamente los recursos.
7.  Presentar previews para revisión.
8.  Esperar aprobación humana.
9.  Preparar los recursos aprobados para Godot.

La meta no es reemplazar el criterio artístico ni la arquitectura del
juego con IA. La meta es convertir la generación de contenido en un
proceso **controlado, consistente, reproducible y escalable**,
manteniendo AETHERION estable mientras crece su mundo.
