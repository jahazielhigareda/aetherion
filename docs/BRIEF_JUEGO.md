# Aldea Alba — Descripción del juego (para diseño de historia y mecánicas)

> **Nota (22/12/2026):** este documento es antiguo y no incluye combate, inventario, botín, Aureus ni red autoritativa. Para el estado real y completo usa **`docs/MECANICAS.md`**.

Copia este texto en otra IA para pedir historia, misiones y mecánicas.

## Resumen
MMORPG pequeño en HD-2D (estilo Octopath Traveler) hecho en Godot 4.8. El mundo se ve como 3D con iluminación, niebla y profundidad de campo, pero los personajes son sprites pixel-art en 8 direcciones. Tono: fantasía clásica, pueblo rural, exploración tranquila con toques de peligro (un orco y un trol rondan los campos). Multijugador en línea por red local o IP, sin combate todavía.

## Ambientación actual
- **Aldea Alba**: pueblo amurallado. Puerta sur, plaza con fuente, tienda, posada, herrería, taberna, mercado, casa del panadero, escalera norte y terraza con campanario y dos casas.
- **Camino Sur**: calle de 8 m entre muros que sale por la puerta sur.
- **Campos del Sur**: pradera abierta de 60 x 44 m con molino, torre vigía, parcelas de cultivo, espantapájaros, rocas y 19 pinos.
- **Criaturas**: Grendar, antes Orco Skarr (ronda cerca del molino), y Brokhar, antes Trol Grukk (ronda cerca de la torre vigía). No atacan ni se sincronizan por red.
- Hay un ciclo de día y noche (un día dura 6 minutos reales; amanece a las 8:00) y clima (soleado, nublado, lluvia) que cambia solo. De noche salen luciérnagas.

## Lo que existe como mecánica
- Movimiento en 8 direcciones, caminar y correr.
- Cámara 3D que se gira arrastrando con el botón derecho.
- 10 puntos de aparición en el mapa.
- Multijugador mínimo: un anfitrión y varios clientes ven a los demás con su héroe y su nombre. Los clientes deciden su posición (sin servidor autoritativo).
- Tiempo y clima controlables con teclas, 7 ajustes de luz.
- HUD con estado de red, reloj, clima y controles.
- Sin combate, inventario, misiones, chat, cuentas, guardado ni sonido.

## Lo que falta (a diseñar)
- Historia principal y trasfondo del mundo.
- Misiones: principales y secundarias (recolección, escolta, exploración, artesanía, eventos del clima/hora).
- Mecánicas de juego: combate, inventario, comercio, oficios, habilidades.
- Progresión del personaje y roles.
- Interacción de las criaturas (hoy solo de adorno) y élites/jefes.
- Uso del ciclo día/noche y clima en misiones (p. ej. algo que aparece solo de noche o con lluvia).
- Economía, reputación, facciones.
- Servidor dedicado, cuentas y guardado antes de abrirlo a internet.

## Límites técnicos
- Mapas exteriores con bloques simples (sin interiores ni texturas del entorno todavía).
- Sprites 32x32 por celda, 10 columnas (reposo, caminar, correr) x 8 filas de dirección.
- Sin dependencias externas; red con ENet integrado de Godot.
