# Audio de AETHERION

Carpeta de música, ambiente y motivos. El gestor central es `game/audio_manager.gd`
(autoload `AudioManager`) y lee la tabla `audio` de `game/data.json`.

## Formato final vs. marcadores

- **Archivos finales**: OGG Vorbis, **44,1 kHz**, estéreo, bucles de **2 a 4 minutos**
  sin silencio al final (el último sample enlaza con el primero). Nombres sin sufijo:
  `music/<id>.ogg` y `ambience/<id>.ogg`. Son los que usa `"file"` en `data.json`.
- **Marcadores**: WAV mono 16 bits 22050 Hz generados con `tools/make_sounds.py`.
  Sufijo `_marcador`. Sirven para probar el sistema completo mientras no existan los
  OGG finales: `AudioManager` usa `"file"` si existe y cae a `"marker"` si falta.
- La percusión de combate es una capa aparte (`audio/music/combate.ogg`): mismo tempo
  y misma duración que el tema base de la zona sobre el que suena; nunca corta la melodía.
- Las capas de clima (`clima_lluvia`, `clima_tormenta`) y de fase de jefe
  (`jefe_fase_1/2/3`) también son bucles independientes que se superponen al tema base.
- **No hay RPC nuevas**: la música y el ambiente son locales; cada cliente lee su zona,
  hora, clima y combate ya sincronizados.

## Música (`audio/music/`)

| Marcador | Duración | Tipo | Dónde / uso |
|---|---:|---|---|
| `menu_principal_marcador.wav` | 24,0 s | Base (bucle) | Menú principal (`state: menu`) |
| `personajes_marcador.wav` | 21,3 s | Base (bucle) | Selección y creación de personajes |
| `intro_historia_marcador.wav` | 24,0 s | Base (bucle) | Intro narrativa |
| `tutorial_marcador.wav` | 24,0 s | Base (bucle) | Tutorial de Valdoria |
| `valdoria_dia_marcador.wav` | 20,0 s | Base (bucle) | Valdoria, día (`zone: valdoria`, `time: day`) |
| `valdoria_noche_marcador.wav` | 24,0 s | Base (bucle) | Valdoria, noche |
| `verdan_dia_marcador.wav` | 20,0 s | Base (bucle) | Campos de Verdan, día |
| `verdan_noche_marcador.wav` | 24,0 s | Base (bucle) | Campos de Verdan, noche |
| `pinar_dia_marcador.wav` | 20,0 s | Base (bucle) | Pinar (linde norte), día |
| `pinar_noche_marcador.wav` | 24,0 s | Base (bucle) | Pinar, noche |
| `bruma_nihkar_marcador.wav` | 24,0 s | Base (bucle, `exploration: false`) | Bruma de Nihkar (rincón noroeste); sustituye a la zona y suprime clima |
| `jefe_korrath_marcador.wav` | 21,3 s | Base (bucle) | Jefe Korrath (`state: boss`); prioridad máxima |
| `combate_marcador.wav` | 20,0 s | Capa (`layer_group: combat`) | Percusión de combate sobre zona/Bruma, sin cortar melodía; fundido de salida de 4 s |
| `clima_lluvia_marcador.wav` | 20,0 s | Capa (`layer_group: weather`) | Lluvia sobre zona |
| `clima_tormenta_marcador.wav` | 20,0 s | Capa (`layer_group: weather`) | Tormenta sobre zona |
| `jefe_fase_1_marcador.wav` | 20,0 s | Capa (`layer_group: boss_phase`) | Jefe con vida > 66 % |
| `jefe_fase_2_marcador.wav` | 20,0 s | Capa (`layer_group: boss_phase`) | Jefe con vida entre 66 % y 33 % |
| `jefe_fase_3_marcador.wav` | 20,0 s | Capa (`layer_group: boss_phase`) | Jefe con vida < 33 % |
| `victoria_marcador.wav` | 5,0 s | Stinger (sin bucle) | Al derrotar a un jefe; suena encima del tema sin cortarlo |
| `derrota_marcador.wav` | 3,0 s | Stinger (sin bucle) | Al morir el jugador; suena encima del tema sin cortarlo |

Cada tema base de zona es de exploración (`exploration: true`): al terminar una pasada
entra un silencio aleatorio de 30 a 90 s y luego vuelve. Las capas no se aplican durante
ese silencio, salvo la percusión de combate si hay combate activo.

## Ambiente (`audio/ambience/`)

Todo suena en el bus `Ambience` (independiente de `Music`).

### Fuentes 3D fijas (`sources`)

| Marcador | Duración | Posición (x,y,z) | Uso |
|---|---:|---|---|
| `fuente_marcador.wav` | 8,0 s | `[0.0, 1.5, 1.0]` | Fuente de Valdoria; atenuación por distancia (`max_distance` 24) |
| `herreria_marcador.wav` | 8,0 s | `[-11.5, 1.6, -5.8]` | Herrería de Torvald; martilleos; `max_distance` 22 |
| `molino_marcador.wav` | 8,0 s | `[14.5, 4.0, 42.5]` | Molino de los Campos; `max_distance` 34 |

### Loops mezclados por zona/hora/clima

| Marcador | Duración | Ambiente / condiciones | Uso |
|---|---:|---|---|
| `valdoria_voces_marcador.wav` | 8,0 s | Valdoria, cualquier hora | Voces lejanas del pueblo |
| `valdoria_campana_marcador.wav` | 10,0 s | Valdoria, amanecer (`dawn: 1`, 06:00–08:00) | Campana al amanecer |
| `campos_viento_marcador.wav` | 8,0 s | Campos de Verdan | Viento en las llanuras |
| `campos_aves_marcador.wav` | 8,0 s | Campos, día sin lluvia/tormenta | Aves |
| `campos_grillos_marcador.wav` | 8,0 s | Campos, noche sin lluvia/tormenta | Grillos |
| `pinar_hojas_marcador.wav` | 8,0 s | Pinar | Hojas y follaje |
| `pinar_crujidos_marcador.wav` | 8,0 s | Pinar | Crujidos de ramas |
| `pinar_buhos_marcador.wav` | 8,0 s | Pinar, noche sin lluvia/tormenta | Búhos |
| `lluvia_gotas_marcador.wav` | 8,0 s | Lluvia o tormenta (Valdoria/Campos/Pinar) | Gotas de lluvia |
| `lluvia_charcos_marcador.wav` | 8,0 s | Lluvia o tormenta (Valdoria/Campos/Pinar) | Charcos |
| `bruma_silencio_marcador.wav` | 8,0 s | Bruma de Nihkar | Silencio extraño (drone grave) |
| `bruma_susurros_marcador.wav` | 8,0 s | Bruma de Nihkar | Susurros |
| `trueno_marcador.wav` | 4,5 s | Tormenta, por evento | Trueno lejano; `life.gd` emite `lightning_struck` al lanzar el rayo visual y suena con `delay_sec` 0,25 s |

Los bucles de ambiente no son de exploración: suenan siempre que se cumpla su condición
de zona/hora/clima, con fundido de 1,5 s. En Bruma los loops de otras zonas no suenan.

## Motivos de los Primordiales (`audio/motifs/`)

7 motivos de 4 notas (instrumento sencillo sintetizado; bus `Music`). `AudioManager`
los reproduce desde `notes` (Hz) de `data.json` con `play_motif(id)`; los WAV son
referencia del mismo motivo.

| Archivo | Primordial | Elemento | Notas | Duración |
|---|---|---|---|---:|
| `solkar.wav` | Solkar | Luz | C5 E5 G5 C6 | 1,68 s |
| `sylvara.wav` | Sylvara | Naturaleza | D5 F#5 A5 D6 | 1,68 s |
| `ignath.wav` | Ignath | Fuego | A4 C#5 E5 A5 | 1,68 s |
| `thalassa.wav` | Thalassa | Agua | E5 G#5 B5 E6 | 1,68 s |
| `chronar.wav` | Chronar | Tiempo | G4 D5 G5 B5 | 1,68 s |
| `aeralis.wav` | Aeralis | Viento | F5 A5 C6 F6 | 1,68 s |
| `umbros.wav` | Umbros | Sombra | B4 D5 F#5 B5 | 1,68 s |

## Regenerar marcadores y efectos

```
python tools/make_sounds.py
tools/Godot_v4.8-stable_win64_console.exe --headless --import --path game
```

`make_sounds.py` regenera los WAV de `game/assets/sfx/` y los marcadores de
`game/audio/{music,ambience,motifs}/`. No genera los OGG finales.

## Fichas de compositor

Ver `audio/fichas_compositor.md` para las cinco piezas con encargo de compositor
(tema principal, Valdoria día, Valdoria noche, combate y Bruma): referencia, duración,
instrumentos y emoción.
