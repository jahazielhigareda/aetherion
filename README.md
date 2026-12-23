# AETHERION — Aldea Alba

MMORPG cooperativo HD-2D en **Godot 4.8** (GDScript), con interfaz en español. Escenario 3D con luces, clima y ciclo día/noche; personajes pixel-art de 8 direcciones; combate, equipo, inventario, botín, criaturas, economía en Aureus y multijugador por ENet (puerto 7777).

## Estado

**Implementado**: mundo HD-2D con día/noche y clima, héroe de 8 direcciones con aspecto y equipo visible, combate, muerte y reaparición, criaturas con IA y animaciones (reposo, caminar, correr, ataque, golpe y muerte), cadáveres con desvanecimiento y polvo, botín temporal con ventana propia, Aureus, **sistema completo de sonido** (efectos, música por prioridad con capas de clima/combate/fases de jefe, ambiente por zona con fuentes 3D y truenos, motivos de los Primordiales, stingers y opciones de volumen para efectos, música y ambiente; detalle en [`game/audio/LEEME.md`](game/audio/LEEME.md)), **efectos pixel-art (pixelfx)** (19 hojas de sprites: clic, tajos, impactos, crítico, botín, humo, desaparición, reaparición, braseros y los 7 círculos rúnicos de los Primordiales en la introducción; créditos a pixelfx y Hugo Duprez; detalle en la sección 9 sexdecies de [`docs/MECANICAS.md`](docs/MECANICAS.md)), **pasos por superficie y sonidos del personaje** (pisadas locales y 3D de los jugadores remotos según suelo, lluvia, charcos, montura y equipo pesado; catálogo de efectos con campanario, gruñidos y Ámbar; detalle en la sección 9 quaterdecies de [`docs/MECANICAS.md`](docs/MECANICAS.md)), **camino del clic y luces de área** (el clic traza una ruta con A* que rodea edificios, fuentes, props y el estanque; el personaje y Ámbar llevan un halo de luz suave en el suelo, sin foco quemado ni cola brillante; detalle en la sección 9 septdecies de [`docs/MECANICAS.md`](docs/MECANICAS.md)), **Fase 3 (versión mínima)**: 2 NPC con diálogo (Torvald y Maren), misión de caza "La amenaza de Grendar" con recompensa de 60 Aureus, tienda de herrero (compra y venta) e historias de Grendar y Brokhar, **Fase 4 (versión mínima)**: experiencia y niveles (1–10) que suben PV, ataque y defensa, barra de XP en el HUD y ventana de subida de nivel, **Fase 5 (versión mínima)**: guardado persistente local por perfil en una base SQLite 3 (`aetherion.db`; aspecto, inventario, equipo, Aureus, misiones, nivel y XP) con autoguardado cada 10 s y al cerrar, chat global y de grupo (`Y`; `/g ` para el grupo), grupos de hasta 4 jugadores (`P`), validación de movimiento en el anfitrión (velocidad, suelo pisable, correcciones y teletransportes solo autorizados), **cuentas de cliente** con guardado en el anfitrión/servidor (`--user`/`--pass`), **comercio seguro** entre jugadores (`I`), **servidor dedicado** sin ventana (`--server`), multijugador ENet autoritativo y build automático. El detalle está en [`docs/MECANICAS.md`](docs/MECANICAS.md) y la lista completa por fases en la sección 28 ("Estado de implementación") de [`docs/DISENO_MAESTRO.md`](docs/DISENO_MAESTRO.md).

**Pendiente**: más NPC, misiones y tiendas, clases, profesiones, fabricación y reputación, mazmorras y nuevas regiones, y mejoras de la Fase 5 (TLS y límite de intentos de contraseña, gestión de cuentas en el juego, registro de intercambios, amigos, reconexión y servicio de sistema para el servidor dedicado).

**Propuesta pendiente (sin implementar)**: **Asset Factory**, una fábrica de assets independiente del juego (ComfyUI local, Python/Pillow y Blender opcional) con carpetas separadas para originales, procesados y aprobados, validación automática y aprobación humana; primero se hace una auditoría (Fase 0). Documento completo en [`docs/ASSET_FACTORY_MASTER.md`](docs/ASSET_FACTORY_MASTER.md) y resumen en la sección 29 de [`docs/DISENO_MAESTRO.md`](docs/DISENO_MAESTRO.md).

## Documentación

- [`docs/MECANICAS.md`](docs/MECANICAS.md) — todas las mecánicas, fórmulas, datos y API interna.
- [`docs/DISENO_MAESTRO.md`](docs/DISENO_MAESTRO.md) — documento maestro de diseño, historia, mecánicas y hoja de ruta.
- [`docs/ASSET_FACTORY_MASTER.md`](docs/ASSET_FACTORY_MASTER.md) — propuesta de la fábrica de assets (Asset Factory), pendiente de auditoría y aprobación.
- [`HANDOFF.md`](HANDOFF.md) — estado de desarrollo y pendientes.
- [`AGENTS.md`](AGENTS.md) — contexto rápido para agentes.

## Ejecutar

Requiere Godot 4.8 (Forward+/Vulkan). Los ejecutables portables no se incluyen en el repo: descarga Godot 4.8 y coloca `Godot_v4.8-stable_win64.exe` y `Godot_v4.8-stable_win64_console.exe` en `tools/`.

```sh
# Un jugador
tools/Godot_v4.8-stable_win64_console.exe --path game

# Anfitrión (abre el puerto 7777)
tools/Godot_v4.8-stable_win64_console.exe --path game -- --host --name Ana

# Servidor dedicado sin ventana (acepta clientes con o sin cuenta)
tools/Godot_v4.8-stable_win64_console.exe --headless --path game -- --server

# Cliente con cuenta guardada en el anfitrión/servidor (se crea en el primer inicio de sesión)
tools/Godot_v4.8-stable_win64_console.exe --path game -- --join 127.0.0.1 --name Beto --user beto --pass clave1234

# Cliente invitado (solo pruebas; sin --user, sin guardado; se retirará en la versión final)
tools/Godot_v4.8-stable_win64_console.exe --path game -- --join 127.0.0.1 --name Beto
```

Teclas: WASD/flechas o clic en el suelo para mover, Shift correr, Espacio o J atacar, Enter o clic sobre un NPC para hablar, X botín, E personaje/equipo, O aspecto, Y chat (Enter envía; `/g ` escribe al grupo), P ventana de grupo, I ventana de comercio, Esc cerrar ventanas (o abrir la pausa en partida), H ocultar HUD. El ratón usa un cursor pixel-art propio. La lista completa está en `docs/MECANICAS.md`.

## Contenido

- `game/` — proyecto Godot (escena principal `preview.tscn`).
- `tools/` — pruebas (`test_systems.gd`, `test_net.gd`), capturas (`shot.gd`) y generadores de arte en Python (`make_*.py`).
- `docs/` — documentación y capturas.

## Build automático

`.github/workflows/build.yml` compila el juego en GitHub Actions al hacer push a `main`, en cada pull request o a mano desde la pestaña Actions. Descarga Godot 4.8 y sus plantillas, importa `game/` y exporta con los presets de `game/export_presets.cfg`. Los artefactos `AETHERION-windows` y `AETHERION-linux` quedan en la ejecución del workflow.

## Pruebas

`tools/test_systems.gd` y `tools/test_net.gd` se copian a `game/` y se ejecutan con Godot en modo headless; `tools/test_server.gd` prueba el servidor dedicado en 2 procesos headless (`--server` + cliente con cuenta); `tools/live_two_clients_check.gd` prueba un anfitrión headless con 2 clientes con ventana real a la vez (chat, compra, comercio entre los dos clientes y guardado de ambas cuentas). `tools/live_npc_check.gd` se ejecuta con ventana real (sin `--headless`) para probar la Fase 3 en vivo con teclado y ratón inyectados y capturas; `tools/live_net_check.gd` prueba un anfitrión headless con un cliente de red con ventana real (teletransporte autorizado, caminata legal, tienda, chat, grupo y comercio seguro con su ventana); `tools/live_levelup_check.gd` comprueba en ventana real el HUD con XP y la ventana de subida de nivel; `tools/test_save.gd` prueba el guardado persistente en base SQLite en 2 procesos (`SAVE_PHASE=write|read` con `AETHERION_SAVE_DIR`) y `tools/live_save_check.gd` lo comprueba en ventana real con capturas; `tools/test_footsteps.gd` prueba las Fases A–E de pasos y sonidos del personaje y `tools/live_footsteps_check.gd` las verifica con 2 procesos (un anfitrión que escucha y un cliente que camina y corre, en ventana real o headless); `tools/test_fx.gd` prueba el catálogo y el gestor de efectos pixelfx y `tools/live_fx_check.gd` verifica con 2 procesos (anfitrión y cliente) el golpe, la muerte de una criatura con humo y moneda, la muerte del jugador con desintegración y el rayo de reaparición en ambos. Las instrucciones están en `HANDOFF.md` y `docs/MECANICAS.md`.

## Arte

Los sprites, texturas e iconos se generan con los scripts `tools/make_*.py` y se importan después con `--headless --import --path game`. Los efectos pixel-art vienen de [pixelfx](https://github.com/patch-gg/pixelfx) (MIT, © 2026 Patch y Hugo Duprez; créditos en el juego y en `licenses/pixelfx/`); las hojas PNG+JSON se exportan en desarrollo con Node (`tools/render.mjs` del repo pixelfx, sin dependencia en el juego) y viven en `game/assets/fx/pixelfx/`. La **Asset Factory** propuesta (aún no implementada) sustituirá este flujo por una fábrica en `tools/asset_factory/` con `art/source/`, `art/processed/`, `art/approved/` y `art/manifests/`, usando ComfyUI local y aprobación humana; ver `docs/ASSET_FACTORY_MASTER.md`.
