# Asset Factory — Auditoría Fase 0

Fecha: 26/12/2026. Estado: **informe de auditoría entregado; Fase 1 pendiente de aprobación explícita**. No se ha creado `art/`, `tools/asset_factory/` ni `.agents/skills/`, no se ha instalado nada y no se ha tocado `game/`. Documento maestro: `docs/ASSET_FACTORY_MASTER.md`; resumen: `docs/DISENO_MAESTRO.md` (sección 29).

## 1. Objeto y método

Inspección de solo lectura del repositorio y del entorno para adaptar la propuesta de fábrica de assets a la estructura real. Comprobaciones hechas con `git`, `du`/listado de archivos, `python`, `nvidia-smi`, `where blender` y una petición HTTP a ComfyUI en `127.0.0.1:8188` (`/system_stats`). Sin descargas, sin instalaciones y sin cambios en gameplay.

## 2. Estructura real del proyecto

- Repositorio local `/c/git/2dGame` (Godot 4.8), rama `main`, remoto `origin` = `https://github.com/jahazielhigareda/aetherion.git`. Disco: 142 GB libres de 476 GB.
- Proyecto del juego en **`game/`** (no existe `godot/`): `project.godot` (AETHERION, Forward+, MSAA 2×, oclusión activada), escena principal `game/preview.tscn` con script `game/preview.gd`; ciudad nueva generada en `game/city/city.tscn` (1.393 nodos, 100 mallas fusionadas + 16 de árboles/macetas, 632.824 tris; `game/city/` ocupa 47,06 MB: 46,58 MB en 116 `.res`, 0,47 MB `city.tscn`, 4 KB `samples.tscn`).
- Arte actual en `game/assets/`: hojas de personajes (`hero_sheet.png`, `villager_blue/red/purple/cream/gray.png`, `ambar_sheet.png`, `orc_sheet.png`, `goblin_sheet.png`, `lobo_sheet.png`, `troll_sheet.png`), `wardrobe/` (420 archivos: aspecto y equipo), `tex/` (texturas de terreno/ciudad: `plaster`, `stone`, `cobble`, `roof`, `wood`, `grass`, `dirt`, `rock`, `sand`, `snow`, etc.), `fx/` (pixelfx y hojas propias), `ui/`, `sfx/` y `audio/` (marcadores WAV de música/ambiente).
- Generadores propios en `tools/`: `make_char.py`, `make_hero.py`, `make_monsters.py`, `make_equipment.py`, `make_mounts.py`, `make_wardrobe.py`, `make_ui.py`, `make_ambar.py`, `make_sounds.py`, `make_textures.py`, `make_villagers.py`, `make_cursor.py`, `make_poof.py`; ciudad con `tools/city_gen.sh`/`.cmd` (GDScript); sondas y pruebas `tools/test_*.gd`, `tools/measure_*.gd`, `tools/shot_*.gd`.
- Documentación: `HANDOFF.md`, `AGENTS.md`, `docs/DISENO_MAESTRO.md`, `docs/MECANICAS.md`, `docs/VALDORIA_*.md`, este informe.

## 3. Convenciones de sprites, animación y escala

- Personajes y vecinos: celdas pixel-art de **32×32 px**, 8 direcciones (S, SE, E, NE, N, NW, W, SW), hojas de villager de 20 columnas × 8 filas (640×256); armas, ropa y equipo con hojas propias en `game/assets/wardrobe/`; montado con celdas de 48 px (672×384).
- Criaturas: hojas de 20 columnas × 8 filas (640×256): reposo 0–1, caminar 2–5, correr 6–9, muerte 10–13, ataque 14–17, golpe 18–19; 8 direcciones.
- Render en Godot: `AnimatedSprite3D` tipo billboard, filtro `NEAREST`, sin sombra propia en muchas piezas, shader de paleta `game/shaders/char_palette.gdshader` (3 tonos); importación con `tools/Godot_v4.8-stable_win64_console.exe --headless --import --path game`; el juego está en 3D HD-2D con cámara en tercera persona a 26,5 m y vista aérea (`B`).
- Nombres visibles del juego: **AETHERION**; criaturas **Grendar** (clave interna `orc`) y **Brokhar** (clave interna `troll`); no cambiar claves internas.

## 4. Sistemas y archivos protegidos (no tocar desde la fábrica)

- Gameplay y red: `game/preview.gd`, `game/town.gd`, `game/life.gd`, `game/combat.gd`, `game/save_game.gd`, `game/game_db.gd`, `game/auth_store.gd`, `game/quests.gd`, `game/npc_window.gd`, `game/hud.gd`, `game/hud_static.gd`, `game/house_interior.gd`, `game/login_ui.gd`.
- Datos y arte generado del juego: `game/world.json`, `game/data.json`, `game/city/`, `game/city_meta.json`, `game/city_config.json`, `game/city_config.json`, `game/shaders/city_detail.gdshader`, `game/neighbors.json`.
- Regla de trabajo vigente: sin RPC nuevas; sin commit/push salvo petición; no tocar `world.json` ni `data.json` sin pedirlo.
- La fábrica solo preparará recursos en `art/` y, en una fase posterior aprobada, una escena aislada de prueba; nunca escenas ni scripts de gameplay.

## 5. Git y `.gitignore`

- `.gitignore` actual: `game/.godot/`, `*.translation`, binarios `tools/Godot_v4.8-stable_win64*.exe`, `__pycache__/`, `*.pyc`, `build/`, `*.log`, `game/_live_out/`, `.claude/` y `/backups/`.
- **No hay aún entradas** para `.venv/`, `art/` (temporales/pesos) ni `tools/asset_factory/config` local; en Fase 1 habrá que añadir `.venv/`, pesos/cachés/temporales grandes y copias locales antes de generar nada.
- Estado de Git al auditar: rama `main` con cambios de las sesiones recientes de Valdoria sin commitear (no relacionados con la fábrica); la fábrica no añade archivos en esta fase.

## 6. Entorno de desarrollo

- **Python**: 3.14.3 en PATH (cumple ≥ 3.11). Pillow 12.3.0 y requests 2.33.1 instalados en el Python global. `websocket-client` (**WebSocket Client**) **no está instalado** (`ModuleNotFoundError: No module named 'websocket'`). No hay `.venv` en el repositorio.
- **Propuesta**: crear `tools/asset_factory/.venv` (ignorado por Git) en Fase 1 e instalar allí `Pillow`, `requests` y `websocket-client` con aprobación; no usar el Python global para la fábrica.
- **Blender**: `where blender` sin resultados (no está en PATH); es opcional y no bloquea las fases 0–3.
- **Hardware**: Windows, NVIDIA GeForce RTX 3060 Laptop GPU con 6.144 MiB de VRAM (objetivo: batch 1, workflows pequeños).

## 7. ComfyUI

- En la comprobación del 26/12/2026, `http://127.0.0.1:8188/system_stats` **no responde** (sin servicio escuchando). No se localizó una instalación de ComfyUI dentro del repositorio ni se descargó nada.
- **Decisión pendiente del usuario**: indicar si ComfyUI ya está instalado en otra ruta/puerto (y su versión y modelos disponibles) o si se instalará más adelante. Hasta confirmarlo no se puede implementar la conexión ni enviar un workflow real; no se inventarán endpoints, IDs de nodos ni modelos.
- Los workflows deberán exportarse y probarse desde el ComfyUI real antes de usarse; los pesos y cachés quedarán fuera de Git.

## 8. Decisiones pendientes (§19 del documento maestro)

| Punto | Estado en la auditoría |
|---|---|
| Ubicación y estructura del proyecto | Confirmada: `game/` (Godot 4.8), arte en `game/assets/`, generadores en `tools/` |
| Git | Local + remoto GitHub `jahazielhigareda/aetherion` (rama `main`) |
| Editor principal | Godot 4.8 (`tools/Godot_v4.8-stable_win64_console.exe`); arte por scripts Python; sin Blender en PATH |
| Instalación de ComfyUI | **Por confirmar**: no responde en `127.0.0.1:8188` |
| Modelos disponibles y espacio en disco | **Por confirmar** con la instalación de ComfyUI; disco con 142 GB libres |
| Convenciones de sprites y animación | 32 px (48 px montado), 8 direcciones, hojas de 20×8 para criaturas y villagers; ver §3 |
| Escala y cámara | Personajes ~1,8 m (`body_height`), cámara 3D a 26,5 m; HD-2D con billboards `NEAREST` |
| Importación de assets | `--headless --import --path game`; destino de assets aprobados decidido en Fase 1 |
| Licencias y uso comercial de modelos | **Por confirmar** antes de elegir modelo (no se elige ninguno en Fase 0) |

## 9. Propuesta adaptada de Fase 1 (solo si se aprueba)

1. Crear `art/{source,processed,approved,manifests,art_bible,references}` con `source/` inmutable y `approved/` solo por aprobación humana; `art/source/<familia>/` para `characters`, `creatures`, `environments`, `items`, `vfx`, `ui`.
2. Crear `tools/asset_factory/` con `main.py`, `config/`, `comfy_client.py`, `workflow_manager.py`, `processor.py`, `spritesheet.py`, `validator.py`, `manifest.py`, `importer.py`, `workflows/` y `tests/`; `.venv` local ignorado por Git.
3. Añadir a `.gitignore` `.venv/`, pesos/cachés/temporales del modelo y logs/fotos locales de la fábrica.
4. Configuración local sin secretos: host/puerto de ComfyUI (por defecto `127.0.0.1:8188`, configurable), rutas y tiempos.
5. Comprobación de conexión (`/system_stats`) y envío de un workflow real de prueba al ComfyUI del usuario; guardar el resultado en `art/source/` y un manifiesto `pending_review`.
6. Pruebas básicas (cliente simulado y validación de manifiesto) y criterios de aceptación de `docs/ASSET_FACTORY_MASTER.md` §16.
7. No aprobar nada automáticamente; no descargar modelos grandes ni contratar servicios; no tocar `game/`.

## 10. Riesgos y límites

- Sin ComfyUI confirmado no hay Fase 1 real; instalar o configurar ComfyUI y modelos requiere decisión y aprobación del usuario.
- `websocket-client` falta en el entorno actual; se resolverá en el `.venv` de la fábrica.
- La VRAM de 6 GB limita tamaño de imagen y modelo: batch 1 y workflows pequeños.
- Los sprites actuales son pixel-art generado por scripts; la fábrica debe respetar rejillas, pivotes, paleta y filtro `NEAREST` para que un asset aprobado sea importable sin retoques de gameplay.
- La fábrica no sustituye a los generadores actuales mientras no haya aprobación; este informe no cambia nada del juego.
