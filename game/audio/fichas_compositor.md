# Fichas de compositor — AETHERION

Cinco encargos de música original para el formato final: OGG Vorbis 44,1 kHz estéreo,
bucle de 2 a 4 min sin silencio al final. Entre paréntesis, el marcador WAV que ya
existe en `audio/music/` y sirve de guía de duración y carácter (no es la pieza final).

---

## 1. Tema principal — «Ecos de Aetherion»

- **Archivo final**: `audio/music/menu_principal.ogg`
- **Marcador de referencia**: `menu_principal_marcador.wav` (24,0 s, bucle)
- **Uso**: menú principal y pantallas de estado (prioridad 60).
- **Duración**: 2:30–3:30 (bucle sin silencio).
- **Instrumentos**: piano suave, pad de cuerdas, arpa/laúd, flauta de madera,
  campanillas lejanas y un coro muy etéreo al fondo.
- **Emoción**: esperanza serena y asombro contenido; tema-recuerdo del mundo que
  invita a entrar sin épica agresiva.
- **Referencias**: sintonías de fantasía clásica (arpa + flauta), baladas de aventura
  con progresión mayor luminosa.
- **Notas de producción**: tema base, sin percusión fuerte; estéreo amplio, sin
  frecuencias que enmascaren los efectos de UI.

## 2. Valdoria de día — «La plaza despierta»

- **Archivo final**: `audio/music/valdoria_dia.ogg`
- **Marcador de referencia**: `valdoria_dia_marcador.wav` (20,0 s, bucle)
- **Uso**: exploración en Valdoria de día (`exploration: true`, silencios de 30–90 s).
- **Duración**: 2:00–3:00.
- **Instrumentos**: laúd/clásica pizzicato, flauta, violín travieso, bajo suave,
  pandereta ligera y campanas de herrería muy sutiles.
- **Emoción**: calidez aldeana, rutina amable, seguridad; ritmo moderado de paseo.
- **Referencias**: música de pueblo de fantasía con aire celta-mediterráneo.
- **Notas de producción**: debe dejar huecos para la fuente, la herrería y las voces
  del ambiente; percusión discreta para no chocar con la capa de combate (96 bpm).

## 3. Valdoria de noche — «Faroles y estrellas»

- **Archivo final**: `audio/music/valdoria_noche.ogg`
- **Marcador de referencia**: `valdoria_noche_marcador.wav` (24,0 s, bucle)
- **Uso**: exploración en Valdoria de noche (`exploration: true`).
- **Duración**: 2:00–3:00.
- **Instrumentos**: arpa, piano en registro grave, cuerdas con sordina, flauta baja,
  clave o celesta muy tenue, bajo profundo sin percusión.
- **Emoción**: recogimiento, nostalgia dulce, misterio suave; más lenta y oscura que
  la versión diurna sin llegar a tensión.
- **Referencias**: nocturnos de piano, música de pueblo dormido.
- **Notas de producción**: dinámica baja-media; compatible con campana al amanecer
  (transición de 2 s) y con la capa de tormenta.

## 4. Combate — «Acero en el Camino»

- **Archivo final**: `audio/music/combate.ogg`
- **Marcador de referencia**: `combate_marcador.wav` (20,0 s, bucle)
- **Uso**: **capa** de percusión (`layer_group: combat`) que se superpone al tema de
  zona o Bruma cuando hay criaturas en aggro; no sustituye la melodía.
- **Duración**: 2:00–3:00, mismo tempo que los temas base de zona (96 bpm) y misma
  longitud de bucle que `valdoria_dia`, `verdan_dia` y `pinar_dia`.
- **Instrumentos**: tambor de guerra grave, caja/tom, yunque metálico, palmas y
  cuerdas graves en ostinato percusivo; sin melodía principal propia.
- **Emoción**: urgencia y pulso firme, adrenalina controlada; deja respirar la melodía
  de fondo.
- **Referencias**: percusión cinematográfica de aventura, tambores de marcha.
- **Notas de producción**: debe encajar a compás con los bucles de zona; arranca y
  se retira con fundidos (entrada 2 s, salida 4 s).

## 5. Bruma de Nihkar — «Lo que susurra la niebla»

- **Archivo final**: `audio/music/bruma_nihkar.ogg`
- **Marcador de referencia**: `bruma_nihkar_marcador.wav` (24,0 s, bucle)
- **Uso**: tema base de la Bruma de Nihkar (rincón noroeste); sustituye a la música de
  zona y suprime las capas de clima.
- **Duración**: 2:00–3:30.
- **Instrumentos**: drone de cuerdas graves, coro sin palabras, armónicos de cristal,
  piano preparado con disonancias suaves, percusión nula o casi inaudible.
- **Emoción**: extrañeza, inquietud hipnótica, silencio que pesa; no terror agresivo.
- **Referencias**: ambient oscuro, drones modales con intervalo de tritono.
- **Notas de producción**: fondo continuo sin golpes fuertes; debe convivir con el
  ambiente `bruma_silencio` + `bruma_susurros` y con la capa de combate si atacan.

---

## Otros temas con encargo (resumen, mismo formato final)

`personajes`, `intro_historia`, `tutorial`, `verdan_dia`, `verdan_noche`,
`pinar_dia`, `pinar_noche`, `jefe_korrath` (y sus capas `jefe_fase_1/2/3`),
`clima_lluvia`, `clima_tormenta`, `victoria` (5 s), `derrota` (3 s). Las condiciones,
prioridades y duraciones de marcador están en `data.json` y en `audio/LEEME.md`.
