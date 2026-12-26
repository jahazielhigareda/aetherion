# AETHERION
## Los siete Vínculos
### Documento maestro de diseño, mecánicas y desarrollo

**Versión del documento: 1.0**

---

# 1. IDENTIDAD DEL PROYECTO

**Nombre:** AETHERION  
**Subtítulo:** Los siete Vínculos  
**Género:** MMORPG cooperativo de fantasía medieval, aventura, exploración y acción.  
**Motor:** Godot 4.8.  
**Lenguaje:** GDScript.  
**Estilo visual:** HD-2D.  
**Multijugador:** ENet.  
**Idioma del juego:** Español.

AETHERION es un mundo de fantasía medieval en el que los jugadores crean sus propios aventureros, exploran regiones, combaten criaturas, consiguen equipamiento, descubren ruinas, completan misiones y participan en una economía compartida.

El juego combina escenarios tridimensionales con personajes pixel-art, iluminación dinámica, efectos atmosféricos y animaciones en ocho direcciones.

La experiencia busca combinar:

- Exploración y secretos al estilo de los juegos clásicos de aventuras.
- Estética HD-2D inspirada en los RPG de escenarios tridimensionales y personajes pixel-art.
- Progresión, combate, botín y economía de MMORPG clásicos.
- Un mundo compartido donde los jugadores puedan encontrarse y colaborar.

---

# 2. ESTADO ACTUAL DEL PROYECTO

Este documento diferencia entre funcionalidades existentes, funcionalidades que necesitan mejoras y sistemas futuros.

## 2.1. Sistemas existentes

El proyecto ya dispone de:

- Motor Godot 4.8.
- Movimiento en ocho direcciones.
- Caminar y correr.
- Cámara tridimensional giratoria.
- Sistema de apariencia y personalización.
- Equipamiento y estadísticas.
- Inventario de 35 espacios.
- Ocho ranuras de equipamiento.
- Combate básico.
- Estadísticas de vida, ataque y defensa.
- Monstruos con inteligencia artificial básica.
- Estados de criaturas.
- Animaciones de muerte del jugador.
- Animaciones de muerte de monstruos.
- Sistema de reaparición del jugador.
- Protección temporal después de reaparecer.
- Sistema de reaparición de monstruos.
- Botín temporal en bolsas.
- Ventana de botín con slots.
- Recogida individual de objetos.
- Recogida mediante arrastrar y soltar.
- Botón TOMAR TODO.
- Sistema de caducidad del botín.
- Protección temporal del botín.
- Monedero de Aureus.
- Recompensas de monstruos.
- HUD y notificaciones.
- Multijugador ENet.
- Ciclo de día y noche.
- Sistema meteorológico.
- Siete configuraciones de iluminación.
- Chat global y chat de grupo.
- Grupos de hasta 4 jugadores.
- Validación de movimiento y velocidad en el anfitrión.
- Cuentas de cliente guardadas en el anfitrión/servidor.
- Comercio seguro entre jugadores.
- Servidor dedicado sin ventana.
- Menú de pausa en partida (`Esc`) con reanudar, cerrar sesión y salir del juego.

La documentación técnica existente registra pruebas de 223/223 comprobaciones correctas para sistemas individuales, pruebas de red con dos procesos (anfitrión 108/108 y cliente 158/158), prueba del servidor dedicado (servidor 13/13 y cliente 10/10), verificación en ventana real con cliente de red (37/37) y verificación con 2 clientes de ventana real simultáneos (host 16/16, ClienteA 20/20, ClienteB 21/21). Estos resultados deben volver a comprobarse después de realizar modificaciones.

## 2.2. Limitaciones actuales

Todavía existen aspectos que deben desarrollarse:

- Las cuentas del servidor usan PBKDF2-HMAC-SHA256 con sal, bloqueo por intentos y recuperación de clave (Fase A); siguen sin TLS (ENet en claro con aviso) y sin gestión de la cuenta dentro de la partida. El modo invitado de cliente (`--join` sin `--user`) es solo para pruebas, no guarda y se retirará en la versión final.
- El guardado usa una base SQLite 3 local al proceso anfitrión/servidor (tabla `accounts` y perfiles `acc_<cuenta>`); no hay base de datos externa compartida ni servicio de sistema para el servidor dedicado.
- Las misiones y tiendas NPC son mínimas (1 misión no repetible y 1 tienda); la progresión es solo de experiencia y niveles.
- El comercio seguro es 1 a 1, solo en red y a ≤ 3,5 m: ofrece objetos de la mochila (no equipados) y Aureus; no hay registro persistente de intercambios ni comercio con NPC fuera de la tienda.
- El servidor dedicado es un modo sin ventana del anfitrión (`--server`), sin consola de administración ni servicio del sistema; la sala no persiste el estado del mundo ni las criaturas.
- La validación de movimiento del anfitrión limita velocidad y puntos no pisables, pero no comprueba la trayectoria completa ni las estadísticas declaradas por el cliente; no hay amigos ni reconexión.
- Las criaturas no disponen de navegación avanzada.
- Las animaciones de ataque y daño de las criaturas son provisionales.
- El equipo de los jugadores remotos no se representa completamente.

El objetivo es ampliar el proyecto sin romper los sistemas existentes.

---

# 3. HISTORIA Y UNIVERSO

## 3.1. El origen de Aetherion

Hace miles de años, siete fuerzas ancestrales mantenían el equilibrio del mundo.

Estas fuerzas eran conocidas como los Primordiales.

Cada una representaba un aspecto fundamental de la existencia:

- Luz.
- Naturaleza.
- Fuego.
- Agua.
- Tiempo.
- Viento.
- Sombra.

Pero una entidad llamada Nihkar comenzó a consumir la existencia.

Los Primordiales unieron sus poderes y consiguieron encerrarla mediante siete antiguos Vínculos.

Después de aquella batalla, las civilizaciones desaparecieron, los templos quedaron enterrados y el conocimiento de los Primordiales se convirtió en leyenda.

Con el paso de los siglos, el mundo olvidó la verdad.

## 3.2. El despertar

Muchos años después comienzan a suceder acontecimientos extraños:

- Criaturas que aparecen en lugares desconocidos.
- Ruinas que emiten energía.
- Tormentas mágicas.
- Símbolos antiguos que vuelven a brillar.
- Desapariciones de viajeros.
- Alteraciones del clima y del tiempo.

Zareth, un individuo misterioso, busca romper los siete Vínculos para liberar a Nihkar.

Los jugadores descubrirán poco a poco la historia y podrán participar en acontecimientos que afectarán a las diferentes regiones.

La historia se contará mediante misiones, NPC, mazmorras, objetos, documentos y acontecimientos del mundo.

---

# 4. PERSONAJES IMPORTANTES

## Kaelen — El explorador

Joven explorador que vive cerca de Valdoria.

Es hijo de Aldren, un aventurero desaparecido mientras investigaba unas antiguas ruinas.

Kaelen será un NPC importante de la historia y ayudará a los jugadores durante sus primeras aventuras.

## Ámbar — El zorro compañero

Zorro anaranjado con una luz de área suave a su alrededor que lo hace visible en la oscuridad y que acompaña al jugador desde el inicio de la partida. Es un guía local: da consejos en pantalla y señala con una flecha y la distancia a quién hablar o dónde ir (Torvald, Grendar o el siguiente objetivo). Solo lo ve el jugador que lo tiene; no aparece para los demás jugadores en red. Es muy dinámico y tierno: trota y corre en 8 direcciones, pasea alrededor del jugador, se adelanta corriendo hacia el objetivo y vuelve, salta, mueve la cola y hace trucos (gira persiguiendo su cola, salta, hace una reverencia y se sienta, con corazones flotantes); se asusta de los monstruos: corre a esconderse detrás del jugador con un «!» y tiembla.

## Vaelor — El espíritu ancestral

Espíritu relacionado con los Primordiales.

Conoce parte de la historia de los siete Vínculos y podrá enseñar habilidades, entregar misiones y revelar conocimientos antiguos.

## Zareth — El antagonista

Busca romper los siete Vínculos y liberar a Nihkar.

Cree que el mundo actual está construido sobre una mentira y que la destrucción permitirá crear una nueva realidad.

## Aldren — El desaparecido

Padre de Kaelen.

Desapareció durante una expedición relacionada con las ruinas antiguas.

Su historia será uno de los misterios principales del mundo.

## Personajes secundarios

- **Elyra:** exploradora y conocedora de los bosques.
- **Theron:** antiguo guerrero que protege los caminos.
- **Nyssara:** hechicera relacionada con conocimientos prohibidos.
- **Lyria:** viajera que conoce historias de tierras lejanas.

---

# 5. LOS SIETE PRIMORDIALES

| Nombre | Elemento | Representación |
|---|---|---|
| Solkar | Luz | Esperanza y creación |
| Sylvara | Naturaleza | Vida y crecimiento |
| Ignath | Fuego | Fuerza y destrucción |
| Thalassa | Agua | Memoria y transformación |
| Chronar | Tiempo | Pasado y futuro |
| Aeralis | Viento | Libertad y movimiento |
| Umbros | Sombra | Misterio y equilibrio |

Cada Primordial tendrá un santuario, una historia y un desafío.

Los siete Vínculos estarán relacionados con sus poderes.

---

# 6. LOS SIETE REINOS

## 6.1. Sylvaran — Reino de la Naturaleza

Región inicial del juego.

Características:

- Bosques.
- Aldeas medievales.
- Campos.
- Ríos.
- Ruinas.
- Montañas.

Localidades:

- Valdoria.
- Llanuras de Verdan.
- Bosque de los Susurros.
- Ruinas de Aldren.

## 6.2. Drakhen — Reino del Fuego

- Volcanes.
- Minas.
- Fortalezas.
- Forjas.
- Criaturas resistentes al fuego.

## 6.3. Frostgard — Reino del Hielo

- Montañas nevadas.
- Glaciares.
- Cuevas heladas.
- Aldeas aisladas.
- Templos congelados.

## 6.4. Azkar — Reino del Desierto

- Dunas.
- Oasis.
- Tumbas.
- Ciudades comerciales.
- Caravanas.
- Ruinas enterradas.

## 6.5. Celestia — Reino del Viento

- Islas flotantes.
- Puentes suspendidos.
- Templos.
- Corrientes mágicas.
- Criaturas voladoras.

## 6.6. Nocthar — Reino de la Sombra

- Cementerios.
- Castillos abandonados.
- Bosques oscuros.
- Ruinas malditas.
- Criaturas espectrales.

## 6.7. Arkhé — Santuario del Origen

Región más antigua y misteriosa.

Aquí se encontrarán los secretos del origen del mundo y de Nihkar.

---

# 7. VALDORIA — CIUDAD INICIAL

Valdoria será el primer lugar que conocerán los jugadores.

Se conservará el mapa existente y sus construcciones.

## Edificios

- Puerta sur.
- Plaza con fuente.
- Tienda general.
- Posada.
- Herrería.
- Taberna.
- Mercado.
- Panadería.
- Escalera norte.
- Terraza.
- Campanario.
- Dos viviendas.

## Llanuras de Verdan

La zona exterior conservará:

- Molino.
- Torre de vigilancia.
- Campos de cultivo.
- Espantapájaros.
- Pinos.
- Rocas.
- Estanque.
- Caminos rurales.

## Campanario

El campanario podrá anunciar:

- Eventos.
- Ataques de criaturas.
- Festividades.
- Cambios meteorológicos.
- Misiones especiales.
- Acontecimientos relacionados con la historia.

---

# 8. CRIATURAS Y MONSTRUOS

Las criaturas actuales deben conservar su comportamiento y estadísticas mientras se integran en la nueva identidad narrativa.

Se establece la siguiente nomenclatura para el universo:

| Nombre actual del recurso | Nombre narrativo nuevo |
|---|---|
| Orco Skarr | Grendar |
| Trol Grukk | Brokhar |
| Rey Trol Korrath | Rey Trol Korrath |
| Lobo salvaje | Lobo salvaje |
| Goblin saqueador | Goblin saqueador |

Los nombres técnicos internos pueden conservarse temporalmente para no romper referencias y recursos.

Los nombres visibles se podrán actualizar mediante los datos de configuración.

## 8.1. Grendar — El orco del molino

Habita cerca del molino.

Tendrá personalidad, motivaciones y una historia propia.

Podrá participar en misiones y acontecimientos de la región.

## 8.2. Brokhar — El trol de la torre

Habita cerca de la torre de vigilancia.

Protege una antigua entrada a unas ruinas.

Será uno de los primeros desafíos importantes de la zona inicial.

## 8.3. Catálogo de criaturas

El proyecto dispone de cinco tipos principales:

- Lobo salvaje.
- Goblin saqueador.
- Grendar, anteriormente Orco Skarr.
- Brokhar, anteriormente Trol Grukk.
- Rey Trol Korrath.

Cada criatura dispone de estadísticas, rango, velocidad, agresividad, alcance, enfriamiento, tiempos de reaparición y configuración de botín.

---

# 9. SISTEMA DE PERSONAJE

## 9.1. Creación y personalización

El jugador podrá personalizar:

- Conjunto.
- Ropa.
- Peinado.
- Color de pelo.
- Máscara.
- Montura.
- Equipamiento.

La apariencia debe conservar el estilo pixel-art y las ocho direcciones.

## 9.2. Clases futuras

Se proponen seis clases:

- Guerrero.
- Guardián.
- Explorador.
- Mago.
- Druida.
- Invocador.

Las clases deberán incorporarse mediante un sistema de progresión independiente de la apariencia cosmética actual.

## 9.3. Profesiones futuras

- Herrero.
- Herborista.
- Pescador.
- Cocinero.
- Minero.
- Sastre.

Las profesiones permitirán obtener materiales, fabricar objetos y participar en la economía.

---

# 10. COMBATE

El combate básico ya está implementado.

## Estadísticas actuales

- Vida base: 100 PV.
- Ataque base: 10.
- Defensa base: 0.
- Enfriamiento base: 0,55 segundos.
- Alcance base: 2,2 metros.
- Gracia al recibir daño: 0,45 segundos.
- Regeneración: 3 PV por segundo después de 4 segundos sin recibir daño.

El equipamiento puede modificar las estadísticas.

## Mejoras futuras

- Ataques direccionales.
- Animaciones propias de ataque.
- Animaciones de impacto.
- Críticos.
- Esquivas.
- Bloqueos.
- Habilidades.
- Magia elemental.
- Ataques especiales.
- Jefes con varias fases.
- Ataques de área.

No se deben introducir cambios que alteren el equilibrio sin revisar las estadísticas existentes.

---

# 11. SISTEMA DE MUERTE DEL JUGADOR

El sistema ya dispone de estados:

`ALIVE → DYING → DEAD → RESPAWNING → ALIVE`

## Secuencia actual

1. El jugador llega a cero de vida.
2. Comienza el estado DYING.
3. Se reproduce la animación de muerte.
4. El personaje permanece en el suelo.
5. Se inicia el proceso de reaparición.
6. Se reproduce una transición de fundido.
7. El jugador aparece en Puerta Sur.
8. Recupera la vida.
9. Obtiene protección temporal.

## Configuración actual

| Parámetro | Valor |
|---|---:|
| Animación de muerte | 0,75 s |
| Tiempo en el suelo | 2,5 s |
| Transición de respawn | 0,7 s |
| Protección tras reaparecer | 6 s |
| Vida al reaparecer | configurable con `player_respawn_hp_ratio` (100 % por defecto) |

## Mejoras requeridas

- Mejorar visualmente la caída del personaje.
- Revisar la continuidad de la animación.
- Mejorar el fundido de reaparición.
- Añadir efectos visuales y sonoros.
- Mejorar las etiquetas de estado.
- Revisar la transición para jugadores remotos.

No se debe eliminar el sistema actual para crear otro desde cero.

---

# 12. SISTEMA DE MUERTE DE MONSTRUOS

Las criaturas disponen de los estados:

- IDLE.
- WALK.
- ATTACK.
- HURT.
- DYING.
- DEAD.

## Secuencia actual

1. La vida llega a cero.
2. Se cancela la agresión.
3. Se reproduce la animación de muerte.
4. El monstruo permanece como cadáver.
5. Se crea su bolsa de botín.
6. El cadáver desaparece después del tiempo configurado.
7. El monstruo reaparece según su temporizador.

La duración actual de la animación de muerte de monstruos es de 0,55 segundos.

## Mejoras requeridas

- Mejorar la transición entre ataque, daño y muerte.
- Crear animaciones propias de ataque.
- Crear animaciones propias de daño.
- Mejorar la caída y permanencia del cadáver.
- Añadir efectos de muerte.
- Añadir sonidos.
- Diferenciar visualmente monstruos normales y jefes.
- Preparar animaciones especiales para criaturas grandes.

Las hojas actuales utilizan cuatro fotogramas de muerte y ocho direcciones. Las animaciones de ataque y daño todavía utilizan soluciones provisionales.

---

# 13. INVENTARIO Y EQUIPAMIENTO

El proyecto dispone de un inventario único de 35 espacios.

Los objetos equipados permanecen dentro del inventario y ocupan espacio.

## Ranuras de equipamiento

1. Cabeza.
2. Amuleto.
3. Armadura.
4. Mano derecha.
5. Mano izquierda.
6. Anillo 1.
7. Anillo 2.
8. Botas.

## Objetos

Categorías:

- Armas.
- Escudos.
- Cascos.
- Armaduras.
- Amuletos.
- Anillos.
- Botas.
- Materiales.
- Tesoros.

Los materiales pueden acumularse hasta 99 unidades y la reliquia hasta 10.

## Mejoras futuras

- Más objetos.
- Rarezas.
- Calidad del equipamiento.
- Descripciones ampliadas.
- Conjuntos de armadura.
- Bonificaciones por conjunto.
- Fabricación.
- Almacenamiento en bancos.
- Más capacidad de inventario.

No se debe crear un segundo inventario para el loot. Todas las transferencias deben utilizar el inventario existente.

---

# 14. SISTEMA DE LOOT TEMPORAL

El proyecto ya dispone de un sistema de botín manual.

No debe volver a implementarse desde cero.

## 14.1. Generación

Cuando una criatura termina su animación de muerte, se genera una bolsa en la posición del cadáver.

La bolsa contiene los objetos obtenidos de la tabla de botín de la criatura.

Puede contener:

- Armas.
- Armaduras.
- Materiales.
- Tesoros.
- Aureus.

## 14.2. Tiempo de permanencia

Configuración actual:

| Parámetro | Valor |
|---|---:|
| Tiempo de vida | 120 segundos |
| Aviso de caducidad | 20 segundos restantes |
| Prioridad del botín | 30 segundos |
| Alcance normal | 3,2 metros |

Cuando el botín caduca, desaparece del mundo.

## 14.3. Propiedad del botín

Durante el periodo de prioridad, el botín pertenece al jugador que derrotó a la criatura y puede compartirse con los participantes del combate.

Después del periodo de prioridad, queda disponible según las reglas configuradas.

## 14.4. Ventana de botín

La ventana actual dispone de:

- Retrato del monstruo.
- Nombre de la criatura.
- Temporizador.
- Estado de propiedad.
- Rejilla de objetos.
- Cantidades.
- Mochila del jugador.
- Monedero.
- Información de los objetos.
- Botón TOMAR TODO.
- Botón CERRAR.

La rejilla actual muestra 15 slots visibles.

## 14.5. Recogida individual

El jugador puede:

- Hacer clic sobre un objeto.
- Arrastrarlo a la mochila.
- Consultar sus características.
- Recoger la pila correspondiente.

Si el inventario está lleno, el objeto permanece en la bolsa.

## 14.6. TOMAR TODO

El botón debe recoger todos los objetos que puedan entrar en el inventario.

Las monedas se transfieren directamente al monedero.

Los objetos que no puedan entrar permanecen en la bolsa.

## 14.7. Mejoras requeridas

- Mejorar la presentación visual de la ventana.
- Añadir paginación o desplazamiento si hay más de 15 entradas.
- Mejorar la animación al recoger objetos.
- Añadir sonidos.
- Mostrar mejor los objetos bloqueados.
- Mejorar la cuenta atrás de caducidad.
- Mejorar la respuesta visual de TOMAR TODO.
- Mostrar claramente los objetos restantes por falta de espacio.
- Mejorar la identificación de botín de jefes.
- Evitar que las ventanas se cierren inesperadamente durante una recogida en red.

**No volver a introducir Auto Loot. La recogida debe continuar siendo manual.**

---

# 15. ECONOMÍA: AUREUS

La moneda oficial de AETHERION será el **Aureus**.

Este nombre ya está integrado en el proyecto y debe conservarse.

## 15.1. Monedero

El monedero está separado del inventario.

Registra:

- Saldo actual.
- Total ganado.
- Total gastado.

El Aureus no ocupa espacios normales de inventario.

## 15.2. Obtención

Los jugadores podrán conseguir Aureus mediante:

- Botín de monstruos.
- Misiones.
- Venta de objetos.
- Eventos.
- Actividades económicas.
- Recompensas especiales.

## 15.3. Botín actual de criaturas

| Criatura | Aureus |
|---|---:|
| Lobo salvaje | 1–5 |
| Goblin saqueador | 3–10 |
| Grendar | 8–20 |
| Brokhar | 15–40 |
| Rey Trol Korrath | 60–100 |

Estos valores son los rangos documentados en las tablas actuales de criaturas.

## 15.4. Compras y ventas

El sistema de cálculo de compra y venta ya está preparado.

La venta utiliza actualmente el 40 % del precio de compra.

Las tiendas NPC ya están integradas en la Fase 3 (Herrería de Torvald).

## 15.5. Mejoras futuras

- Tiendas de NPC.
- Comercio entre jugadores.
- Confirmación de intercambios.
- Registro de transacciones.
- Bancos.
- Almacenamiento.
- Recompensas de misiones.
- Economía entre regiones.

Todas las transacciones deben ser validadas por el servidor.

---

# 16. SISTEMA DE CRIATURAS E INTELIGENCIA ARTIFICIAL

Las criaturas actuales tienen patrullas, agresividad, persecución y ataque básico.

## Comportamiento

1. Patrullan entre puntos configurados.
2. Detectan jugadores dentro de su rango de agresividad.
3. Persiguen al objetivo.
4. Atacan cuando están dentro del alcance.
5. Reciben daño.
6. Pueden morir.
7. Generan botín.
8. Reaparecen.

## Mejoras futuras

- Navegación con colisiones.
- Evitar obstáculos.
- Ataques especiales.
- Habilidades de criaturas.
- Comportamientos diferentes por especie.
- Sistema de élites.
- Jefes con varias fases.
- Ataques de área.
- Reacciones al clima.
- Reacciones al ciclo día/noche.

---

# 17. MULTIJUGADOR

El proyecto utiliza ENet de Godot.

## Configuración actual

- Puerto: 7777.
- Anfitrión autoritativo.
- Clientes mediante IP.
- Máximo documentado: 7 clientes.
- Sincronización de jugadores.
- Sincronización de criaturas.
- Sincronización de botín.
- Sincronización del clima y tiempo.
- Monederos controlados por el anfitrión.
- Estados de muerte y reaparición sincronizados.
- Chat global y de grupo (máximo 140 caracteres, historial de 40 entradas, 350 ms entre mensajes por cliente).
- Grupos de hasta 4 jugadores con invitaciones que caducan en 15 s.
- Validación de movimiento: velocidad máxima 12,5 m/s con margen de 0,75 m y crédito de retraso de 0,35 s, suelo pisable, `town.blocked`, corrección con `s2c_pos_correct` y teletransportes solo por `c2s_warp` (R/N) o reaparición.

## Arquitectura

El anfitrión controla:

- Vitales de los jugadores.
- Daño.
- Muerte.
- Reaparición.
- Criaturas.
- Botín.
- Reservas de objetos.
- Monederos.
- Clima.
- Tiempo.
- Chat y grupos.
- Posición aceptada de cada cliente (velocidad, suelo pisable y teletransportes).

Los clientes reciben las actualizaciones y envían solicitudes.

## Mejoras prioritarias

- Validar estadísticas.
- Reforzar validación de recogida de objetos.
- Mejorar autenticación y cuentas.
- Implementar persistencia de clientes en el anfitrión/servidor.
- Preparar servidor dedicado.
- Mejorar reconexión.
- Evitar duplicación de objetos y moneda.
- Comercio seguro entre jugadores.

La arquitectura actual es una base multijugador autoritativa que ya valida movimiento, chat y grupos, pero todavía no constituye una infraestructura de MMORPG público de producción.

---

# 18. CICLO DÍA Y NOCHE

El mundo dispone de un ciclo temporal.

Según la configuración técnica actual:

- Hora inicial: 08:00.
- Día completo: 3600 segundos reales a velocidad normal.
- Día: 06:00–18:00.
- Noche: resto del ciclo.
- Velocidades: normal, rápida y muy rápida.

La noche incorpora efectos visuales como luciérnagas y ventanas iluminadas.

## Usos futuros

- Criaturas nocturnas.
- NPC con horarios.
- Eventos nocturnos.
- Objetos que aparecen a determinadas horas.
- Misiones especiales.
- Cambios en la actividad de las ciudades.

---

# 19. CLIMA

El sistema actual dispone de:

- Soleado.
- Nublado.
- Neblina.
- Lluvia.
- Tormenta.
- Nieve.

El clima puede cambiar automáticamente o controlarse manualmente.

Los efectos incluyen:

- Suelo mojado.
- Charcos.
- Ondas en el agua.
- Rayos.
- Nieve acumulada.
- Niebla ambiental.
- Cambios de iluminación.

## Mejoras futuras

- Clima regional.
- Tormentas especiales.
- Eventos climáticos.
- Criaturas que aparecen con determinadas condiciones.
- Misiones relacionadas con lluvia o nieve.
- Cambios en la actividad de los NPC.

---

# 20. INTERFAZ

El proyecto dispone de:

- HUD de estado.
- Barra de vida.
- Estadísticas.
- Monedero Aureus.
- Panel ambiental.
- Información de red.
- Notificaciones.
- Ventana de personaje.
- Ventana de botín.

## Dirección visual

La interfaz debe mantener una estética medieval fantástica.

Características:

- Marcos ornamentales.
- Iconos claros.
- Textos legibles.
- Colores diferenciados.
- Animaciones suaves.
- Ventanas compactas.
- Información organizada.

Las ventanas deben evitar bloquear innecesariamente la pantalla.

---

# 21. ESTILO VISUAL Y RECURSOS

## HD-2D

- Escenarios 3D.
- Personajes pixel-art.
- Sprites de 32 × 32 píxeles por celda.
- Ocho direcciones.
- Iluminación dinámica.
- Sombras.
- Niebla.
- Profundidad de campo.
- Efectos atmosféricos.

## Hojas de animación

La documentación actual registra hojas de 14 columnas por 8 filas:

- Columnas 0–1: reposo.
- Columnas 2–5: caminar.
- Columnas 6–9: correr.
- Columnas 10–13: muerte.

Se deben conservar las proporciones y convenciones de los recursos actuales.

## Recursos existentes

- Héroe y capas de apariencia.
- Monturas.
- Armas.
- Equipamiento.
- Lobo.
- Goblin.
- Orco.
- Trol.
- Efectos de impacto.
- Bolsa de botín.
- Iconos de objetos.
- Marcos de interfaz.

---

# 22. ARQUITECTURA TÉCNICA EXISTENTE

No reorganizar el proyecto sin revisar las dependencias.

Archivos principales documentados:

| Archivo | Responsabilidad |
|---|---|
| `game/preview.gd` | Escena principal, jugador, cámara, combate, muerte, botín y red |
| `game/combat.gd` | Estadísticas, inventario, equipamiento, Aureus y estados |
| `game/life.gd` | Criaturas, IA, muerte, respawn, bolsas de botín, tiempo y clima |
| `game/town.gd` | Pueblo, campos, aldeanos, animales y elementos ambientales |
| `game/hud.gd` | HUD y notificaciones |
| `game/char_window.gd` | Ventana de personaje |
| `game/loot_window.gd` | Ventana de botín |
| `game/game_data.gd` | Lectura y caché de datos |
| `game/data.json` | Configuración de criaturas, economía, botín y tiempos |
| `game/hd2d_light.gd` | Iluminación y profundidad de campo |

## Archivos que deben protegerse

**No modificar ni regenerar `game/world.json` sin una necesidad técnica justificada.**

La documentación del proyecto advierte que regenerar el mapa puede sobrescribir cambios de `preview.gd`.

Antes de modificar cualquier archivo:

1. Revisar sus dependencias.
2. Identificar las funciones utilizadas.
3. Mantener las señales existentes.
4. Mantener las RPC compatibles.
5. Hacer una copia de seguridad.
6. Probar los sistemas afectados.

---

# 23. PRUEBAS Y VALIDACIÓN

La documentación registra:

- 224/224 comprobaciones de sistemas individuales y 106/106 de la interfaz de Fase B (incluye NPC, misiones y tienda de la Fase 3, experiencia y niveles de la Fase 4, guardado persistente en SQLite, chat y grupos, cuentas de cliente, comercio en un jugador y modo dedicado de la Fase 5; sección 12 actualizada en Fase A).
- Pruebas de anfitrión y cliente (108 y 158 comprobaciones, con misiones, tienda, progresión, validación de movimiento, chat, grupos, cuentas de cliente y comercio seguros validados por el anfitrión).
- Prueba del servidor dedicado (`tools/test_server.gd`, 2 procesos: servidor 13/13 y cliente 10/10 con cuenta).
- Persistencia en base SQLite en dos procesos (`tools/test_save.gd`, 20/20: escritura al cerrar y carga en un proceso nuevo); archivo validado con Python `sqlite3` (`PRAGMA integrity_check` = `ok`, tablas y filas legibles por SQL).
- Verificación en vivo con ventana real de la Fase 3 (`tools/live_npc_check.gd`, 40/40), de la Fase 4 (`tools/live_levelup_check.gd`, 16/16), de guardado en dos procesos (`tools/live_save_check.gd`, 16/16) y con cliente de red con ventana (`tools/live_net_check.gd`, 37/37, incluidos chat, grupo y comercio seguro con su ventana).
- Verificación con 2 clientes de ventana real simultáneos (`tools/live_two_clients_check.gd`: host 16/16, ClienteA 20/20, ClienteB 21/21; chat, compra, comercio entre clientes y guardado de ambas cuentas).
- Comprobaciones de muerte.
- Reaparición.
- Protección.
- Criaturas.
- Cadáveres.
- Botín.
- Caducidad.
- Propiedad.
- Inventario lleno.
- TOMAR TODO.
- Aureus.
- Ventanas.
- Datos.

También existen capturas de referencia de:

- Muerte.
- Ventana de botín.
- Personaje y mochila.
- Cadáver y botín en el mundo.

Después de cada modificación se deberán repetir las pruebas correspondientes.

No declarar una mejora terminada hasta comprobar que funciona en el juego.

---

# 24. FUNCIONALIDADES FUTURAS

## Misiones

Tipos:

- Principales.
- Secundarias.
- Cooperativas.
- Dinámicas.
- Profesionales.

## Economía

- Tiendas.
- Comercio entre jugadores.
- Bancos.
- Fabricación.
- Recetas.
- Mercados.

## Progresión

- Experiencia.
- Niveles.
- Clases.
- Habilidades.
- Equipamiento.
- Especializaciones.

## Mundo

- Siete regiones.
- Mazmorras.
- Santuarios.
- Jefes.
- Eventos.
- Facciones.
- Reputación.

## Servicios

- Cuentas.
- Guardado persistente.
- Servidor dedicado.
- Chat.
- Grupos.
- Amigos.
- Reconexión.

---

# 25. HOJA DE RUTA

## Fase 1 — Consolidación técnica

- Revisar los sistemas existentes.
- Corregir errores.
- Mantener compatibilidad.
- Revisar animaciones.
- Mejorar las transiciones de muerte.
- Revisar sincronización de jugadores y monstruos.

Estado: aplicada el 22 de diciembre de 2026 (ver `HANDOFF.md`).

## Fase 2 — Experiencia de combate y botín

- Mejorar animaciones de ataque.
- Mejorar animaciones de daño.
- Mejorar cadáveres.
- Mejorar la ventana de botín.
- Añadir efectos y sonidos.
- Mejorar la recogida de objetos.
- Mejorar TOMAR TODO.

Estado: aplicada el 22 de diciembre de 2026 (ver `HANDOFF.md` y la sección 28).

## Fase 3 — Vida en Valdoria

- NPC interactivos.
- Diálogos.
- Misiones.
- Tiendas.
- Recompensas.
- Historias de Grendar y Brokhar.

Estado: aplicada en versión mínima el 22 de diciembre de 2026 (ver `HANDOFF.md` y la sección 28).

## Fase 4 — Progresión y economía

- Experiencia.
- Niveles.
- Clases.
- Profesiones.
- Fabricación.
- Comercio.
- Reputación.

Estado: aplicada en versión mínima el 22 de diciembre de 2026 (experiencia y niveles; clases, profesiones, fabricación, comercio entre jugadores y reputación pendientes; ver `HANDOFF.md` y la sección 28).

## Fase 5 — Multijugador robusto

- Validación de movimiento.
- Persistencia.
- Cuentas.
- Servidor dedicado.
- Chat.
- Grupos.
- Comercio seguro.

Estado: aplicada en versión mínima el 22 de diciembre de 2026 (guardado persistente por perfil en SQLite, chat, grupos, validación de movimiento, cuentas de cliente con guardado en el anfitrión/servidor, comercio seguro y servidor dedicado sin ventana; ver `HANDOFF.md` y la sección 28).

## Fase 6 — Historia y expansión

- Kaelen.
- Vaelor.
- Zareth.
- Los siete Vínculos.
- Primeras mazmorras.
- Primeros jefes.
- Nuevas regiones.

Estado: iniciada el 23 de diciembre de 2026 con Ámbar, el zorro compañero guía (local); Kaelen, Vaelor, Zareth, los Vínculos, las mazmorras, los jefes y las nuevas regiones están pendientes.

---

# 26. REGLAS OBLIGATORIAS PARA EL DESARROLLO

Cualquier desarrollador o IA que trabaje en AETHERION deberá respetar estas reglas:

1. No rehacer el proyecto desde cero.
2. No eliminar funcionalidades que ya funcionan.
3. No duplicar sistemas existentes.
4. No crear un inventario alternativo.
5. No introducir Auto Loot.
6. Mantener Aureus como moneda oficial.
7. Mantener el estilo HD-2D.
8. Mantener los sprites pixel-art.
9. Respetar las ocho direcciones.
10. Mantener la compatibilidad con ENet.
11. No modificar el mapa sin revisar las dependencias.
12. Utilizar la configuración existente cuando sea posible.
13. Mantener la autoridad del anfitrión sobre las mecánicas compartidas.
14. Validar todas las recogidas y transacciones.
15. Probar los cambios antes de darlos por terminados.
16. Documentar los archivos modificados.
17. No inventar funcionalidades que todavía no estén implementadas.
18. No sustituir recursos existentes sin una razón técnica.

---

# 27. OBJETIVO FINAL

AETHERION debe convertirse progresivamente en un MMORPG de fantasía medieval con un mundo compartido, una identidad visual HD-2D propia y sistemas de combate, exploración, economía y progresión conectados entre sí.

Valdoria será el hogar inicial de los jugadores.

Sylvaran será la primera región que podrán explorar.

Los siete Primordiales y sus Vínculos serán el misterio que conectará las aventuras.

Nihkar será la amenaza que pondrá en peligro el mundo.

Los jugadores serán los protagonistas de sus propias historias.

**AETHERION — LOS SIETE VÍNCULOS**

*Un mundo por descubrir. Una historia por escribir. Una aventura compartida.*

---

# 28. ESTADO DE IMPLEMENTACIÓN

Actualizado el 26 de diciembre de 2026. Resume solo lo que existe hoy en el proyecto; el detalle técnico está en `docs/MECANICAS.md`.

## Implementado

### Mundo y presentación
- Mapa Aldea Alba / Campos del Sur en HD-2D con blockout 3D, texturas pixel-art, luces, niebla y profundidad de campo.
- Ciclo de día y noche, siete ajustes de luz y clima (soleado, nublado, neblina, lluvia, tormenta y nieve) con efectos (charcos, nieve acumulada, relámpagos, luciérnagas).
- Héroe pixel-art en 8 direcciones con caminar, correr, ataque, muerte y monturas.
- Aspecto y personalización: conjunto, ropa, peinado, color de pelo, máscara y montura.
- Equipo visible sobre el personaje (armadura, botas, casco, escudo, amuleto, arma) a pie y montado.
- Cámara 3D giratoria, vista general y sacudida al golpear.
- Efectos pixel-art con pixelfx: 19 hojas de sprites (12 efectos y 7 círculos rúnicos de los Primordiales) para clic, ataque, impacto, crítico, botín, humo, muerte, reaparición, braseros e introducción, sin RPC nuevas.
- Camino del clic con A* (rodea edificios, fuentes, props y el estanque, con recálculo si se atasca) y luces de área suave para el jugador y Ámbar, sin foco quemado ni cola brillante.

### Personaje, combate y muerte
- Estadísticas: PV, ataque, defensa, regeneración, enfriamiento y alcance.
- Inventario único de 35 espacios con pilas para materiales, 8 ranuras de equipamiento y 30 objetos.
- Combate contra criaturas con número flotante, efecto de impacto y sacudida de cámara.
- Muerte del jugador por estados `ALIVE → DYING → DEAD → RESPAWNING → ALIVE`, con animación, fundido suave y reaparición en Puerta Sur.
- Protección temporal tras reaparecer y porcentaje de vida al reaparecer configurable (`player_respawn_hp_ratio`).
- Criaturas con `IDLE`, `WALK`, `ATTACK`, `HURT`, `DYING` y `DEAD`; IA de patrulla, agresión, persecución y ataque.
- Hojas de criaturas con animaciones propias de reposo, caminar, correr, muerte, ataque y golpe.
- Cadáveres con desvanecimiento final y nube de polvo al caer; reaparición sin duplicados.
- Jefe Rey Trol Korrath con estadísticas, botín, etiqueta y cadáver propios.

### Botín y economía
- Bolsas de botín temporal con caducidad, aviso, propiedad temporal y botín compartido entre participantes.
- Ventana de botín con retrato, nombre, caducidad, propiedad, valor de venta, 15 huecos de botín, mochila 7×5, monedero, tooltip, TOMAR TODO (con contador de lo que cabe) y Cerrar.
- Recogida con clic, arrastrar y soltar, y TOMAR TODO; el anfitrión valida las recogidas en red.
- Moneda Aureus en monedero separado; recompensas de criaturas; compra y venta en la tienda de NPC.

### Vida en Valdoria (Fase 3, versión mínima)
- 2 NPC fijos en la plaza: Torvald (herrero, junto a la fuente) y Maren (cronista); etiqueta sobre la cabeza (`Nombre · Herrero/Cronista`) y aviso en el HUD al acercarse.
- Diálogo con retrato, nombre, título, texto y opciones clicables; se abre con Enter o clic sobre el NPC (≤ 3 m) y se cierra con Esc/X, Adiós, al alejarse > 4 m, al morir o al abrir otra ventana.
- Misión "La amenaza de Grendar" (tipo `orco`, 1 derrota, 60 Aureus): estados `none/active/done`, progreso al derrotar a Grendar, entrega con Torvald y recompensa; sin duplicados.
- Tienda "Herrería de Torvald": 8 objetos en venta (daga, espada de hierro, lanza, espada de acero, casco de cuero, escudo de madera, armadura de cuero, hierba silvestre) y venta de lo que lleve la mochila (sin lo equipado) al 40 % del precio.
- Historias de Grendar y Brokhar contadas por Maren.
- En red, el anfitrión valida misiones (cercanía, estado, recompensa), compras (cercanía, stock, saldo, reserva y reembolso si no cabe) y ventas (cercanía y precio).

### Progresión (Fase 4, versión mínima)
- Experiencia por derrotar criaturas: lobo 12, goblin 18, Grendar 35, Brokhar 70 y Rey Trol Korrath 180 XP (solo para el golpe final; en red la valida el anfitrión).
- Niveles 1–10; XP para subir: 100 × 1,5^(nivel−1) (100, 150, 225…); en el nivel máximo no se acumula más XP.
- Cada nivel sube +10 PV máximos, +1 ataque y +1 defensa, sumados al equipo.
- Ventana "SUBIDA DE NIVEL" con lo ganado y botón Continuar; se cierra sola a los 5 s o con Enter/Esc/E; HUD con nivel, XP y barra de XP; ventana de personaje con nivel y XP.
- En red: `progress_remote[pid]` en el anfitrión y `s2c_progress(level, xp)` hacia el cliente.

### Guardado persistente (Fase 5, versión mínima)
- `game/save_game.gd` + `game/sqlite_store.gd`: una base SQLite 3 por carpeta de guardado en `user://saves/aetherion.db` (`AETHERION_SAVE_DIR` cambia la carpeta; `AETHERION_NO_SAVE=1` o `SaveGame.disabled` la desactiva; `SaveGame.override_dir` aísla pruebas; `db_path()` sustituye a `path_for`). El perfil sale del nombre (`--name`): minúsculas, `[a-z0-9_-]`, máximo 32 caracteres; vacío → `viajero`.
- Almacenamiento SQLite 3 real escrito en GDScript por `game/sqlite_store.gd` (cabecera, `sqlite_master`, páginas hoja 0x0D e interiores 0x05, registros y varints; 4096 bytes por página; temporal + renombrado), sin JSON. Tablas: `meta(key, value)`, `profiles` (datos y aspecto), `inventory(profile, slot, id, qty)`, `equipped(profile, slot, id)`, `quests(profile, id, status, kills)` y `accounts(account, pass_salt, pass_hash, name, created_at)`. Varios perfiles comparten la base y `write`/`delete` conservan los demás; las bases antiguas de 5 tablas se leen con `SCHEMA_V1` y se completan con `accounts: []`.
- Guarda: nombre, fecha, aspecto, inventario, equipo, monedero (Aureus, ganados, gastados), misiones, nivel, XP y derrotas. No guarda la posición en el mundo.
- Autoguardado cada 10 s y al cerrar (`_exit_tree` / cierre de ventana). Carga al arrancar tras iniciar la red, con aviso "Partida cargada: Nombre · Nivel N · N Aureus" y vida llena.
- Saneado al cargar: solo objetos de `ITEMS` apilados hasta `stack` y máximo 35 espacios; equipo solo en ranuras válidas con el objeto en el inventario y sin repetir; nivel 1–`max_level` y XP del tramo (`set_progress`); monedero ≥ 0; misiones `none/active/done` con derrotas limitadas a `need`; aspecto validado contra las listas `LOOK_*_NAMES`. Base ausente o corrupta, o perfil de otra versión, se ignora.
- Un jugador y anfitrión cargan y guardan su propio perfil; los clientes de red (`--join`) no leen ni escriben la base local: con `--user/--pass` el anfitrión/servidor guarda su perfil en la misma base (`acc_<cuenta>`) y sin cuenta juegan como invitados sin persistencia (modo de pruebas; se retirará en la versión final).
- El panel de ambiente del HUD muestra "• Guardado: <perfil>" (o "no").
- Pruebas: `tools/test_systems.gd` secciones 10, 11 y 12 (223/223), `tools/test_save.gd` 20/20 en 2 procesos y `tools/live_save_check.gd` 16/16 en ventana real; archivo validado con Python `sqlite3` 3.50.4 (`integrity_check` = `ok`, tablas y filas legibles, prueba de estrés multinivel).

### Chat, grupos y validación de movimiento (Fase 5)
- Chat (`game/chat_window.gd`): registro de las últimas 8 líneas con envoltura y colores (global crema, grupo cian), campo de texto con `Y`; `Enter` envía, `Esc` cierra; el personaje no se mueve con el chat abierto. Historial de 40 entradas (`chat_log`), máximo 140 caracteres (`sanitize_chat_text` quita controles) y 350 ms entre mensajes de un cliente. Canal global y canal de grupo con prefijo `/g `.
- Anfitrión autoritativo del chat: `c2s_chat` valida remitente con `peer_vitals`, canal (`all`/`group`), pertenencia al grupo en canal de grupo, longitud y frecuencia; el nombre lo pone el anfitrión (`peer_vitals`), no el cliente; reparte `s2c_chat` a todos (global) o solo a los miembros del grupo. En un jugador el mensaje se registra en local. Si no estás en un grupo, `/g` avisa "No estás en un grupo".
- Grupos (`game/group_window.gd`, `P`): hasta 4 jugadores (`GROUP_MAX = 4`), invitaciones que caducan a los 15 s (`group_invites`), acciones `invite`, `accept`, `decline` y `leave` por `c2s_group`/`s2c_group`; el grupo se crea al aceptar la primera invitación, si se va el líder pasa al siguiente miembro y si queda uno se disuelve. Al desconectarse un jugador se borran sus invitaciones y sale del grupo (`_host_group_forget`). El cliente recibe el espejo `group_view` (`groups`, `peer_group`, `names`, `invite`), avisa una sola vez "Invitación de grupo de X · pulsa P para responder" y usa `my_group_members()`, `group_players()`, `group_pending_invite()` y `group_do()`.
- Ventana de grupo: panel 600×590 con "TU GRUPO (n/4)" (miembros y ★ líder), fila de invitación con Aceptar/Rechazar, lista JUGADORES con Invitar / En tu grupo / Otro grupo, Salir del grupo y Cerrar; botones con clic (`action_rect(id)`, `on_press(pos)`); `P` o `Esc` la cierran; incluida en `any_modal_open()`. El HUD añade "Grupo: N jugadores" y los controles "Y: chat · P: grupo".
- Validación de movimiento en el anfitrión: constantes `NET_MAX_SPEED = 12.5` m/s, `NET_MOVE_MARGIN = 0.75` m, `NET_LAG_CREDIT = 0.35` s y `NET_WARP_GRACE_MS = 600`. `_valid_peer_pos` exige coordenadas finitas, altura razonable, `ground()` pisable y que `town.blocked()` sea falso. `_host_accept_position` acepta un `c2s_state` si el desplazamiento horizontal no supera `12.5 × tiempo + 0.75 m` (con hasta 0.35 s de crédito de retraso) y el punto es válido; si no, conserva la última posición válida, suma `move_rejects` y envía `s2c_pos_correct(prev, true)` (aviso "Posición corregida por el anfitrión"). Los estados no `ALIVE` ignoran la posición. La primera posición inválida de un cliente lo manda al punto de reaparición.
- Teletransportes ordenados: `host_teleport_peer(pid, pos)` (reaparición, `R`/`N` de clientes y pruebas) fija la posición aceptada, actualiza `net_states` y el actor remoto, da 600 ms de gracia (`peer_grace`) para estados en vuelo y envía `s2c_pos_correct(pos, false)` sin aviso. `c2s_warp(index)` valida remitente, estado `ALIVE` e índice de `world.spots`; `R` y `N` en un cliente llaman a `c2s_warp` en vez de moverse en local. En un jugador y anfitrión `warp(index)` sigue siendo local.
- Pruebas: `tools/test_systems.gd` 223/223 total, `tools/test_net.gd` fases I y M (anfitrión 108/108, cliente 158/158) y `tools/live_net_check.gd` 37/37 con capturas 34, 36–40 de chat, invitación, grupo, chat de grupo y comercio revisadas.

### Cuentas de cliente, comercio seguro y servidor dedicado (Fase 5)
- Cuentas (`save_game.gd`): tabla `accounts(account, pass_salt, pass_hash, name, created_at)` en la misma base SQLite; `SCHEMA_V1` (5 tablas) se sigue leyendo y se completa con `accounts: []`. Contraseña con SHA-256 + sal aleatoria; API `account_slug` (3–24, `[a-z0-9_-]`), `account_profile` (`acc_<cuenta>`), `account_hash`, `account_exists`, `account_create`, `account_auth(account, password, auto_create, display_name)` y `account_remove`.
- Login de clientes (`preview.gd`): flags `--user <cuenta>` y `--pass <clave>`; `c2s_login` → el anfitrión/servidor rechaza cuentas ya conectadas, autocrea la cuenta si no existe (perfil inicial nivel 1 con `Combat.START_ITEMS` y equipo por defecto) o lee `acc_<cuenta>` y lo aplica (`_host_account_apply`: nombre, monedero, `progress_remote`, `remote_bags`, `equipped`, `quests_remote`); `s2c_login(ok, error, display_name, data, created)`. El cliente aplica con `SaveGame.apply` + `_apply_save_look` y avisa «Cuenta creada: …» o «Sesión iniciada: … · Nivel N · N Aureus»; el HUD muestra «Cuenta: …». Sin `--user` el cliente entra en modo invitado de pruebas: envía `c2s_auth_login("", "", game_version(), net_name)` (usuario y clave vacíos) y el anfitrión crea una sesión invitado con `_auth_complete_guest(sender, display_name)`; `s2c_auth_result` responde con `{"guest": true, …}` y el cliente marca `account_state = "ok"` sin cuenta ni guardado. Se retirará en la versión final.
- Persistencia de clientes: `_host_account_profile_data` reconstruye el perfil desde el estado autoritativo (incluye aspecto `look_from_code`, equipo y derrotas); `_host_save_account`/`_host_save_accounts` guardan al desconectarse, cada 10 s, al salir y al cerrar la ventana. `saves_enabled()` es falso en modo dedicado y `accounts_enabled()` es verdadero en anfitrión y servidor dedicado con guardado activo.
- Comercio seguro (`trade_window.gd` + `preview.gd`): tecla `I`; autoridad del anfitrión con `trades`, `trade_of`, `trade_invites` (20 s), `trade_seq` y `pending_trade_results`; `TRADE_REACH = 3.5` m, `TRADE_OFFER_TYPES = 6`; acciones `request`, `accept`, `decline`, `offer_item`, `offer_gold`, `confirm`, `cancel` por `c2s_trade` → `s2c_trade`; se ofrecen objetos de la mochila (no equipados) y Aureus; cualquier cambio reinicia las confirmaciones; al confirmar ambos se valida de nuevo (vivos, cerca, oferta válida, hueco con `bag_slots_needed`) y se ejecuta de forma atómica (`_trade_apply_side`); `s2c_trade_result`/`c2s_trade_result` aplican el resultado y devuelven sobrantes si no cupo. `_host_trade_tick` cada 0,5 s caduca invitaciones y cancela por muerte, distancia o desconexión; `abort_local_trade()` al morir; `_host_trade_forget` en `on_peer_left`.
- Ventana INTERCAMBIO (`trade_window.gd`, 720×590): TU OFERTA (quitar objeto, botones -10/-1/+1/+10 de Aureus), OFERTA DE <nombre>, TU MOCHILA paginada de 6 filas, Confirmar, Cancelar intercambio y estado de confirmaciones; se cierra sola cuando el estado pasa a `none`; incluida en `any_modal_open()`.
- Servidor dedicado: `--server`/`--dedicated` activa `dedicated = true`, `net_mode = "host"`, nombre «Servidor» e imprime «AETHERION servidor dedicado en el puerto 7777». No tiene jugador local: no difunde estado de pid 1, no lo lista en grupos/jugadores, `_host_pid_exists(1)` es falso, `chat_name_for(1)`/`_group_name(1)` = «Servidor», `broadcast_own_state()` no hace nada y las criaturas atacan a los clientes conectados (objetivos de `player_targets` desde `peer_vitals`/`net_states`; pid 1 fuera); `host_status_text()` = «servidor dedicado, puerto 7777 (N conectados)». Se ejecuta con `Godot --headless --path game -- --server` y guarda las cuentas de los clientes en su base SQLite.
- Pruebas: `tools/test_systems.gd` 223/223 (sección 12), `tools/test_net.gd` anfitrión 108/108 + cliente 158/158 (fases N y O), `tools/test_server.gd` servidor 13/13 + cliente 10/10, `tools/live_net_check.gd` 37/37 en ventana real con capturas 39–40 revisadas (ventana INTERCAMBIO y oferta con 10 Aureus), y `tools/live_two_clients_check.gd` host 16/16 + ClienteA 20/20 + ClienteB 21/21 con 2 ventanas reales simultáneas y capturas 60–63 revisadas.

### Interfaz y sonido
- HUD con tarjeta de estado, PV, ataque, defensa, Aureus, nivel, XP con barra, estado, protección, ambiente, red (y perfil de guardado) y ayuda de teclas; aviso de interacción con NPC; `H` oculta el HUD.
- Movimiento también con clic izquierdo en el suelo (destino pisable, se cancela con teclado, ventanas, pausa o muerte); el trayecto se traza con A* sobre una rejilla de 0,5 m y rodea edificios, fuentes, props y el estanque, con recálculo si se atasca (ver `docs/MECANICAS.md`, 9 septdecies); las ventanas modales consumen el clic (`accept_event()` en `loot_window.gd`, `char_window.gd`, `npc_window.gd`, `shop_window.gd`, `trade_window.gd` y `group_window.gd`) y `try_click_move` rechaza el clic si `any_modal_open()`; con `levelup_win.visible` el clic solo interactúa con esa ventana y no mueve. Cursor 32×32: flecha dorada con bisel, contorno navy `(8,12,22)` y gema rubí; punto activo `(2,2)` en `_setup_cursor()` (`game/preview.gd`), generado por `tools/make_cursor.py` y con vista previa en `docs/cursor_preview.png`.
- Ventana de personaje (Equipo y Aspecto) con muñeco, 8 ranuras, mochila 7×5, nivel y XP, y detalle del objeto.
- Ventana DIÁLOGO, ventana TIENDA (COMPRAR, VENDER · MOCHILA paginada, Aureus, mochila, detalle al pasar el cursor), ventana SUBIDA DE NIVEL y ventana INTERCAMBIO (`trade_window.gd`: oferta propia con Aureus -10/-1/+1/+10 y objetos, oferta ajena, mochila paginada, Confirmar y Cancelar intercambio; `I` la abre/cierra).
- Notificaciones en cola, mensajes de daño, muerte, reaparición, botín y error.
- 13 efectos de sonido base sintetizados (ataque, impacto, criatura herida/muerta/ataque, jugador herido/muerto, reaparición, recoger, Aureus, abrir botín, TOMAR TODO y error), 45 WAV de pasos por superficie y capas, 24 efectos propios del personaje y el sistema completo de música y ambiente descrito en la sección 28 (Fases A–F); los pasos por superficie y sonidos del personaje se detallan en la sección 28 (Fases A–E).

### Autenticación y cuentas (Fase A, base implementada el 22/12/2026)
- Esquema SQLite v2 con `schema_version`, migraciones 1→2 y tablas `accounts`, `characters`, `security_log` y `legacy_accounts` (`game/game_db.gd`); consultas con filtros enlazados, guardado atómico y copia diaria con rotación de 7 copias en `<carpeta>/backups/`.
- Contraseñas con PBKDF2-HMAC-SHA256 y sal única (`game/auth_store.gd`, `Crypto.hmac_digest`), iteraciones calibradas ~200 ms (54 000 aquí) guardadas por fila; clave de recuperación de 16 caracteres legibles (sin 0/O/1/l) con solo su hash y regeneración al usarla; bloqueo 5 fallos→60 s creciente, límite por IP, mensaje genérico «Cuenta o contraseña incorrectas», cuenta suspendida y `security_log`.
- RPC `c2s_auth_login/register/recover/takeover` + `s2c_auth_result`; 14 RPC de juego protegidos por `_auth_ok` (se ignoran y registran sin sesión), timeout de autenticación 30 s, una sesión por cuenta con «Cerrar la otra sesión» (takeover), comprobación de versión (`0.7.0`) y límite de 7 clientes con rechazo «Servidor lleno (máximo 7 jugadores)». Arranque sin ventana con el mismo código (`--headless -- --server`).
- Parcial: transporte ENet sin DTLS y aviso «Conexión sin cifrar: solo para pruebas» (DTLS no está expuesto por `ENetMultiplayerPeer`; pendiente de decisión); pantallas de la Fase B, personajes de la Fase C, introducción de la Fase D y tutorial de la Fase E ya implementados; `sqlite_store.gd` no es un motor SQL (transacción = escritura atómica del archivo y unicidad/FK en la aplicación).

### Pantallas de arranque, menú y opciones (Fase B, implementadas el 22/12/2026)
- `game/login_ui.gd` + `game/es.json` + `game/texts.gd`: pantallas de arranque omitible (~2 s), Inicio, Servidor (IP, puerto 7777, probar conexión, recientes, alojar partida local), Iniciar sesión, Crear cuenta, Recuperar contraseña, Guarda tu clave (no cerrable sin marcar «La he guardado», Copiar y Guardar en .txt), Opciones, Créditos, ayuda F1/«?» y errores con acción; foco/teclado y tooltips.
- `game/client_options.gd`: opciones locales en `user://client_options.json` (volúmenes con buses SFX/Music, pantalla completa, resolución, calidad HD-2D, escala UI, recordar cuenta solo con el nombre, servidores recientes; nunca contraseñas).
- Fondo real de Valdoria al anochecer con cámara orbitando la fuente, niebla, luciérnagas, zorro Ámbar con un halo de luz de área suave (sin foco puntual) y viñeta; panel en el tercio derecho; fundidos de 0.4–0.7 s; sonidos `click/confirm/back` añadidos con `tools/make_sounds.py`.
- Pruebas: `tools/test_ui.gd` lógica 106/106, red registro 22/22 y red login 14/14; regresiones Fase A 123 + 224 + 108/158 + 13/10 + 8/12. Capturas reales de menú, servidor, login, registro, recuperación, clave y opciones revisadas a ojo.
- Parcial: DTLS pendiente (ENet sin cifrar con aviso); «Ver introducción» reproduce la introducción desde la Fase D; tutorial guiado desde la Fase E.

### Personajes de la cuenta (Fase C, implementada y refinada el 22/12/2026)
- `game/login_ui.gd` + `game/es.json`: pantalla «Personajes» tras iniciar sesión (lista de hasta 3 con nivel y conjunto; Jugar y Borrar con confirmación; Crear personaje; Volver) y «Crear personaje» versión básica: nombre 3–16 único validado en el anfitrión; sexo Mujer/Hombre (cuerpo A/B) combinable con cualquier peinado o barba; 12 tonos de piel, 10 peinados (con capa de pelo atrás en los largos), 12 colores de pelo naturales y 4 de fantasía bloqueados, 8 barbas incluida «sin barba» con interruptor «mismo color que el pelo» y 12 colores, 10 colores de ojos (1 píxel en direcciones frontales); pestañas Conjuntos, Máscaras y Monturas visibles pero bloqueadas con candado y texto «Se consigue jugando»; botones Aleatorio, Girar (8 direcciones) y Confirmar; vista previa con las capas reales.
- `game/character_looks.gd`: aspecto v1 con IDs numéricos (`"version": 1`) y validación estricta en el anfitrión (`locked_item`, `invalid_appearance`). `game/game_db.gd` + `game/auth_store.gd` + `game/save_game.gd`: esquema SQLite v3 con 8 columnas de aspecto en `profiles` y tabla `character_unlocks(character_id, item_type, item_id, source, unlocked_at)`; cada personaje nuevo recibe 66 desbloqueos básicos; `character_grant_unlock` y constantes `BARBER_NPC_ID`/`BARBER_COST_AUREUS` preparan el barbero NPC sin construirlo.
- `game/preview.gd` + `game/char_window.gd` + `tools/make_char.py` + `game/char_tex.gd` + `game/shaders/char_palette.gdshader`: capas nuevas en gris (cuerpos A/B, ojos, 9 peinados, 4 de pelo atrás, 7 barbas y ropajes B) con paleta de 3 tonos aplicada por shader espacial (billboard fijo en Y y orden de capas por `layer_bias`) en el mundo y en CPU en la UI; `look_code` de 14 campos compatible con 6. Los RPC `c2s_char_list/create/delete/select` siguen protegidos por `_auth_ok` y el perfil del personaje usa `char_<id>`.
- En juego (22/12/2026): la pestaña Aspecto de la ventana de personaje se rediseñó en tres tarjetas (Cuerpo, Cabeza y Estilo) con preview grande, sexo fijo con candado (se elige al crear el personaje; en partida no se cambia), paletas de color clicables (piel, pelo, barba y ojos; las 4 muestras de fantasía atenuadas con candado), interruptor «Mismo color que el pelo» y selectores con flechas para peinado, barba, conjunto, ropa, máscara y montura; `pick_look_value()` fija valores concretos y `cycle_look_dir()` avanza; `ensure_new_look()` pasa los looks antiguos al aspecto v1 conservando peinado y color. El escudo del jinete (`shield_ride`) es pequeño y va pegado al costado del jinete: detrás en lateral y junto a su brazo de frente o de espaldas, en los 8 ángulos y con cualquier montura o conjunto.
- Pruebas (tras la Fase D): `tools/test_ui.gd` lógica 165/165, red registro 43/43 y login 19/19; `test_auth` 106/7/6/3/7, `test_systems` 244/244; sin reejecutar: `test_save` 8/13, `test_net` 108/158, `test_server` 13/10. Capturas reales revisadas: Personajes, Crear personaje (giro, candados, aviso «Se consigue jugando», Aleatorio), partida con shader (cámara girada y caminando), ventana Personaje/Aspecto rediseñada (paletas y tooltip, «Mismo color que el pelo») y montura con escudo de lado, de frente y en el mundo.
- Parcial: barbero NPC solo preparado; sin forma en juego de desbloquear objetos ni de cambiar el sexo (un NPC podría venderlo más adelante); tutorial guiado implementado en la Fase E; DTLS pendiente.

### Introducción (Fase D, implementada el 22/12/2026)
- `game/login_ui.gd` (pantalla `"intro"`): 6 diapositivas sobre el fondo real de Valdoria atenuado con bandas de cine y siete rombos de los Vínculos; contador, título, texto centrado, indicador de diapositivas y botones «Saltar introducción», «Anterior» y «Siguiente»/«Comenzar»; teclado Enter/Espacio/→/←/Esc; textos `intro.*` en `game/es.json` (origen y Primordiales, Nihkar y los Vínculos, el despertar, Zareth, Valdoria y comienzo).
- Se abre desde «Ver introducción» en Opciones (vuelve a Opciones) y una sola vez al elegir un personaje con `intro_seen == 0`; al terminar o saltar se marca como vista con `c2s_char_intro_seen` → `AuthStore.character_set_intro_seen` y se entra en la partida. Los flujos de consola y «Alojar partida local» no la muestran.
- Sexo fijo en Aspecto: la tarjeta Cuerpo muestra Mujer/Hombre con candado (el activo en oro) y la nota «Se elige al crear el personaje.»; pulsarlo avisa; `pick_look_value()` y `cycle_look_dir()` rechazan `body`. El sexo solo se elige en «Crear personaje».
- Pruebas: `test_ui` lógica 165/165, red registro 43/43 y login 19/19; `test_auth` host 106/106 (incluye `character_set_intro_seen`); `test_systems` 244/244. Capturas reales revisadas: diapositivas 1, 2 y 6 de la introducción y Aspecto con sexo fijo y aviso.

### Tutorial guiado (Fase E, implementado y rediseñado el 22/12/2026)
- Solo para personajes de cuenta. Al entrar con un personaje nuevo (paso 0) se abre un tour modal animado de 5 diapositivas (`TUTORIAL_TOUR_COUNT=5`, `tutorial_tour_open/next/skip/close`): Explora Valdoria, Tu personaje, Habla y acepta misiones, Combate y botín y Juega en compañía, con demos animadas (teclas iluminándose, ratón, equipo, retrato de Torvald, tajo, botín, grupo y siete rombos). Se navega con clic en «Siguiente»/«Empezar a jugar», Enter, Espacio o →, y se salta con «Saltar tour» o Esc; mientras está abierto bloquea movimiento, cámara y teclas de juego.
- Guía práctica de 6 pasos que avanzan al hacer la acción (`TUTORIAL_STEPS`): Muévete (caminar 2,5 m), Gira la cámara (clic derecho + mover el ratón), Tu equipo (abrir con E), Habla con Torvald (Enter o clic), Acepta la misión («La amenaza de Grendar») y Ataca (Espacio o J). Lo hecho antes de tiempo se apunta y se completa al llegar al paso.
- `game/hud.gd`: tarjeta 356×176 bajo la ficha de estado con contador «Tutorial · n de 6», título, texto, pista de teclas, 6 rombos de progreso y botón «Saltar tutorial»; panel de demostración animada 356×232 debajo con la ayuda visual de cada paso; flecha/chevrons y chip «Torvald, el herrero · N m» apuntando a Torvald proyectado (con anclaje al borde si sale de pantalla o queda detrás de la cámara); tour modal 940×612 con escena de 852×296; textos `tutorial.*` en `game/es.json`.
- Señalamientos y efectos en el mundo (`game/preview.gd`): baliza 3D dorada sobre Torvald en `move`/`talk_torvald`/`quest` (anillos TorusMesh pulsantes, haz cilíndrico, rombo Sprite3D y partículas ascendentes), anillo 3D pulsante a los pies del jugador en `move`/`camera`/`equip`/`attack`, estallido de anillo expansivo y chispas doradas al completar paso, destello en la tarjeta y sonidos `confirm`/`click`/`back`; en `game/npc_window.gd` la opción `quest_offer`/`quest_accept` se resalta con marco dorado, flecha y etiqueta «TUTORIAL».
- Persistencia: `tutorial_state`/`tutorial_step` en `characters`; `c2s_char_select` pasa `not_started` a `in_progress` paso 0; RPC `c2s_char_tutorial(char_id, state, step)` protegido por `_auth_ok`, solo el personaje activo, estados `in_progress`/`done` y sin retroceder; escribe con `AuthStore.character_set_tutorial`, registra `tutorial` en `security_log` e imprime `TUTORIAL`. La lista de personajes incluye el estado y al reingresar no se repite si está hecho; el tour se reabre si se entra en el paso 0.
- Pruebas: `test_ui` lógica 223/223 (incluye disparadores reales, orden libre, salto con clic, tour, señalamientos, estallido y resaltado en diálogo), red registro 52/52 y login 21/21; `test_systems` 244/244 y `test_auth` 106/7/6/3/7. Capturas reales revisadas: tour 1–5, pasos 0–5 con demo animada, baliza/haz/partículas y flecha de Torvald, anillo del jugador, resaltado «TUTORIAL» en el diálogo y estallido de chispas.

### Efectos pixel-art con pixelfx (Fases A–E, implementado el 23/12/2026)
- **Paquete**: hojas de sprites de [pixelfx](https://github.com/patch-gg/pixelfx) (MIT © 2026 Patch y Hugo Duprez; solo desarrollo con Node, sin plugins en Godot; `licenses/pixelfx/LICENSE` y `NOTICE.md`; créditos en Créditos del juego). Repo clonado fuera del juego en `C:/git/pixelfx` (v0.3.1, commit `5294518`); las hojas exportadas viven en `game/assets/fx/pixelfx/`.
- **Catálogo y gestor**: `data.json → fx` con 19 efectos (12 base: onda de clic, doble tajo, destello, crítico, moneda, cofre, recogida, humo, desaparición, rayo de reaparición, brasero y un círculo rúnico de catálogo que el clic ya no usa; y 7 círculos rúnicos de los Primordiales con paleta propia de 8 pasos). `game/fx_sheet.gd` lee las hojas PNG+JSON y `game/fx_manager.gd` (autoload `FxManager`) las reproduce en el mundo (`play_at`/`play_on`) o en pantalla (`play_screen`) con reserva de nodos, mezcla aditiva/normal, billboard sin luz ni sombra, avisos en `missing` y respaldo a las hojas antiguas; sin dependencias ni plugins nuevos en Godot.
- **Integración local (sin RPC nuevas)**: ataque (`double_slash`, `hit_spark`, `crit_hit` si muere) y muerte de criatura (`poof`) desde los eventos de golpe ya sincronizados; `coin_spin` al soltar botín, `chest_open`/`collect_burst` en la ventana de botín, `click_wave` en el clic de movimiento (escala 0,006, duración 0,45 s, una sola vez y sin bucle desde el 24/12/2026; el clic ya no usa `click_rune`), `disintegrate` al morir el jugador, `respawn_beam` (`holy/holy-pillar`) al reaparecer y `brazier` en los braseros fijos. Los 7 círculos rúnicos se dibujan en la introducción (fila bajo los rombos, escala 0,6) y se retiran al salir, abrir la ayuda o entrar en la partida.
- **Pruebas**: `tools/test_fx.gd` 111/111; `tools/test_ui.gd` 310/310; `tools/test_systems.gd` 244/244; `tools/test_net.gd` 108/108 + 158/158; `tools/live_fx_check.gd` (2 procesos reales): host 22/22 + cliente 17/17 en 2 ventanas y en headless (golpe, golpe mortal, humo, moneda, desintegración y rayo en ambos; capturas revisadas).
- **Parcial**: revisado por capturas en ventana real; sin medición de rendimiento en equipos lentos; las 7 hojas rúnicas suman ~8,5 MB y se cargan bajo demanda; el respaldo de hojas antiguas solo cubre impacto y humo; Node solo se usa en desarrollo.

### Multijugador
- ENet en el puerto 7777, hasta 7 clientes, anfitrión autoritativo.
- Sincronización a 10 Hz de jugadores y criaturas; 2 Hz de mundo y botín.
- Validación del anfitrión: ataques, daño, muerte, reaparición, botín con reservas y rollback, monedero, misiones, tienda (incluida la venta remota con espejo de mochila `remote_bags`), experiencia/nivel (`progress_remote`, `s2c_progress`), movimiento (velocidad, suelo pisable, `town.blocked` y correcciones `s2c_pos_correct`), chat (`c2s_chat`/`s2c_chat`), grupos (`c2s_group`/`s2c_group`), cuentas (`c2s_login`/`s2c_login`) y comercio (`c2s_trade`/`s2c_trade`, `s2c_trade_result`/`c2s_trade_result`).
- Chat global y de grupo con `chat_log` de 40 entradas y `c2s_chat`/`s2c_chat`; grupos de hasta 4 con `groups`, `peer_group`, `group_invites` y `s2c_group`; ventanas `chat_window.gd` y `group_window.gd` (`Y` chat, `P` grupo).
- Movimiento validado (`NET_MAX_SPEED`, `NET_MOVE_MARGIN`, `NET_LAG_CREDIT`, `peer_grace`, `move_rejects`, `s2c_pos_correct`, `c2s_warp`, `host_teleport_peer`): el cliente propone su posición y el anfitrión acepta o corrige.
- Cuentas de cliente: `--user/--pass` → `c2s_login` → `s2c_login`; tabla `accounts`, perfil `acc_<cuenta>`, una sesión por cuenta; el anfitrión/servidor guarda el perfil del cliente cada 10 s y al desconectarse; sin `--user` son invitados de prueba (`c2s_auth_login` con usuario y clave vacíos → `_auth_complete_guest`, `s2c_auth_result` con `{"guest": true}`), sin cuenta ni persistencia (se retirará en la versión final).
- Comercio seguro: `trades`, `trade_invites` (20 s), `TRADE_REACH = 3.5` m, `TRADE_OFFER_TYPES = 6`; ofertas de mochila (no equipados) y Aureus; cualquier cambio reinicia las confirmaciones; validación final y ejecución atómica; `abort_local_trade()` al morir y cancelación al alejarse o desconectarse.
- Servidor dedicado (`--server`/`--dedicated`): anfitrión sin ventana ni jugador local (`--headless --path game -- --server`).
- Sincronización de tiempo, clima, criaturas (posición, estado, animación, embestida, destello y desvanecimiento) y jugadores remotos (aspecto, nombre, muerte y reaparición).
- Misiones por cliente (`quests_remote`, `c2s_quest`/`s2c_quest`), compras (`c2s_shop_buy` → `s2c_shop_buy` → `c2s_shop_buy_result` con reembolso) y ventas (`c2s_shop_sell` → `s2c_shop_sell`).
- Progresión por cliente (`progress_remote`, `s2c_progress`): el anfitrión suma la XP de las criaturas que el cliente remata y le envía nivel y XP; el cliente solo aplica lo recibido.
- Guardado local para un jugador y anfitrión; los clientes con `--user` guardan su perfil en el anfitrión/servidor; sin `--user` son invitados de prueba sin persistencia (se retirará en la versión final). El modo dedicado no guarda perfil local.
- El zorro Ámbar (`amber_helper`) es local y no se envía por red: cada jugador ve solo su propio compañero, nunca el de los demás.
- Pruebas automáticas: `tools/test_systems.gd` (223 comprobaciones), `tools/test_net.gd` (anfitrión 108 + cliente 158), `tools/test_server.gd` (servidor 13 + cliente 10) y `tools/test_save.gd` (20, dos procesos).

### Herramientas y proyecto
- Documentación: `README.md`, `docs/MECANICAS.md`, `docs/DISENO_MAESTRO.md`, `HANDOFF.md` y `AGENTS.md`.
- Generadores de arte y sonido en `tools/` (`make_*.py`, `combat_frames.py`, `make_sounds.py`, `make_poof.py`).
- Exportación de hojas pixelfx con Node (`tools/render.mjs` del repo `patch-gg/pixelfx`, solo desarrollo, fuera del juego); créditos y licencias en `licenses/pixelfx/` y en la pantalla de Créditos.
- Build automático en GitHub Actions para Windows y Linux (`.github/workflows/build.yml`, `game/export_presets.cfg`); verificado en GitHub el 22/12/2026 (run #5, commit `1dda0d5`: `AETHERION-windows` y `AETHERION-linux` exportados y subidos como artefactos).

### Sistema de sonido y música (Fases A–F, implementado el 23/12/2026)
- **Buses y opciones**: `Master`, `Music`, `Ambience`, `SFX` y `UI` (hija de `SFX` a 0 dB); `game/client_options.gd` guarda `sfx_volume` 80, `music_volume` 60 y `ambience_volume` 70 con tres sliders en Opciones y sonido de prueba al soltar (`AudioManager.audition_bus`, `last_audition`).
- **Gestor** (`game/audio_manager.gd`, autoload): elige tema base por prioridad (jefe 100 > Bruma 80 > intro 65 > menú/personajes/tutorial 60 > zona/hora 50) con hold de 3 s y fundido de 2 s; añade capas independientes por `layer_group` (percusión de combate 90 sobre zona/Bruma sin cortar la melodía, clima tormenta 74/lluvia 72 solo sobre zona, fases de jefe 110/120/130 según vida ≤ 66 %/33 %); salida de la capa de combate y cambio jefe→zona con fundido de 4 s; ducking de 7 dB por diálogo/ventana; silencios de exploración de 30–90 s (la capa de combate suena si hay combate durante el silencio); hold de 3 s contra oscilaciones; avisos únicos de archivos ausentes; respaldo al marcador si falta el OGG.
- **Contexto local** (`game/preview.gd`, `game/life.gd`): zonas de audio `valdoria`, `verdan`, `pinar` (linde norte, z≥63) y `bruma` (rincón noroeste, x≤−22 y z≥56); hora/clima desde `life.day_phase()`/`life.weather_now` sin duplicar; `dawn` (06:00–08:00); `audio_combat_info()` con `boss_hp_ratio` y `boss_phase`; señal `life.lightning_struck` → trueno con retardo; `_audio_stinger` para victoria (jefe muerto, 5 s) y derrota (jugador muere, 3 s); sin RPC nuevas (audio local).
- **Ambiente**: bus `Ambience`; 12 loops mezclados por zona/hora/clima (voces y campana al amanecer en Valdoria; viento, aves de día y grillos de noche en Campos; hojas, crujidos y búhos de noche en Pinar; gotas y charcos con lluvia/tormenta; silencio y susurros en Bruma) con fundido de 1,5 s; 3 fuentes 3D (`AudioStreamPlayer3D`: fuente, herrería y molino) con atenuación inversa por distancia; trueno lejano por rayo sincronizado con el rayo visual.
- **Motivos y stingers**: 7 motivos de 4 notas (Solkar, Sylvara, Ignath, Thalassa, Chronar, Aeralis y Umbros) definidos en `data.json` y sintetizados en runtime como `AudioStreamWAV` en el bus `Music` (`play_motif`); stingers `victory` y `defeat` en reproductor propio.
- **Datos y archivos** (`game/data.json`, `game/audio/`): 18 temas (12 base + 6 capas), 2 stingers, 3 fuentes, 12 loops, trueno y 7 motivos; cada pieza tiene `file` OGG final y `marker` WAV de respaldo. `game/audio/music/` (20 marcadores WAV de 20–24 s y 5/3 s), `game/audio/ambience/` (16 marcadores de 8–10 s y trueno 4,5 s), `game/audio/motifs/` (7 WAV de 1,68 s), `game/audio/LEEME.md` (lista, duración, ambiente, uso y formato final OGG 44,1 kHz, 2–4 min, bucle sin silencio) y `game/audio/fichas_compositor.md` (5 fichas: tema principal, Valdoria día, Valdoria noche, combate y Bruma). `tools/make_sounds.py` genera los marcadores.
- **Pruebas**: `tools/test_audio.gd` 233/233 (buses, opciones, prioridades, capas, fundidos, hold, ducking, archivos ausentes, silencios, ambiente, fuentes 3D, truenos, motivos, stingers, duraciones de marcadores y contexto de preview); `test_ui` 248/248; `test_systems` 244/244; `test_net` 108/108 + 158/158; verificación real con 2 ventanas WASAPI simultáneas (`tools/live_audio_check.gd`): tormenta de noche 19/19 y día soleado 13/13, cada proceso con su tema, capas y ambientes y picos reales en los buses Music/Ambience.
- **Pendiente**: los OGG finales (2–4 min, 44,1 kHz, bucle sin silencio) y la escucha humana del balance de volúmenes; el sistema funciona con los marcadores WAV.

### Pasos por superficie y sonidos del personaje (Fases A–E, implementado el 23/12/2026)
- **Superficies** (`game/footsteps.gd`, `data.json → footsteps`): 19 zonas con prioridad (mayor gana; empate, la definida después) y caché por celdas de 0,5 m; superficies `hierba` (por defecto), `tierra`, `piedra`, `madera`, `barro` y `agua_poco_profunda`, con 5 muestras y volumen propios; `surface_at_weather()` convierte `tierra` en `barro` con suelo mojado. Visor F3 con relleno, borde, etiqueta por zona y línea del HUD.
- **Pasos locales y remotos** (`game/footstep_audio.gd`): sin RPC nuevas; se generan en cada proceso desde posición y animación sincronizadas, en los fotogramas de apoyo 1 y 3 de cada ciclo. Local: pool 2D de `Sfx` (bus SFX, tono ±5 %, +2 dB al correr). Remoto: 8 `AudioStreamPlayer3D` (bus SFX, atenuación inversa, `unit_size` 4, `max_distance` 15 m) con la voz colocada en el jugador remoto. Sin repetir la última muestra (por banco en local y por emisor en remoto).
- **Oyente 3D** (`game/preview.gd`): `AudioListener3D` activo en el jugador local (+1,5 m, giro `yaw`, actualizado cada fotograma). Corrige que antes el oyente fuese la cámara (a ~26,5 m) y los pasos remotos (15 m) quedaran fuera de alcance.
- **Clima, charcos, montura y equipo (Fase C)**: mojado con `rain + storm × 0,35 ≥ 0,30`; capa mojada `step_mojado_1..4` a −7 dB (salvo en charco); 46 charcos deterministas en `town.gd` activos con `town.puddle ≥ 0,35` (`step_charco_1..4`, −3,5 dB, prioridad máxima); montura con cascos `step_casco_1..4` y 2 golpes por apoyo; tintineo de equipo pesado `step_tintineo_1..3` a −12 dB al correr, local y remoto (marca `heavy` derivada del equipamiento y enviada en los RPC de estado existentes, con espera mínima por emisor).
- **Sonidos del personaje (Fase D)** (`game/sfx_cues.gd`, `data.json → sfx`): catálogo de 26 cues (2 reutilizan recursos base y 24 usan WAV propios sintetizados `<cue>.wav`): ataque (cada una de las 7 armas y el ataque sin arma con su WAV), impacto (mágico del bastón, contundente del mazo y físico propio del resto), equipar, guardar, monedas al pagar/recibir, abrir/cerrar ventanas, campanada al amanecer (06:00, una vez al día, ≤ 60 m, volumen por distancia), gruñidos por criatura al entrar en aggro (local y remoto) y gruñido periódico de Ámbar en el menú (7–12 s). `Sfx.play`/`play_ui` aceptan `pitch_scale` y registran contadores.
- **Tarima del embarcadero**: pisable sobre los tablones (`town.DOCK_RECT`, `town.DOCK_Y` 0,275, `town.on_dock`); el resto del estanque sigue bloqueado y no se generan charcos sobre ella; el HUD y los pasos suenan a madera (`tarima_embarcadero`).
- **Archivos**: 45 WAV de pasos y capas + 24 efectos propios en `game/assets/sfx/` con su `.import` (`tools/make_sounds.py`); `game/footsteps.gd`, `game/footstep_audio.gd` y `game/sfx_cues.gd` (con `.uid`).
- **Pruebas**: `tools/test_footsteps.gd` 327/327; `test_systems` 244/244; `test_net` 108/108 + 158/158; `tools/live_footsteps_check.gd` (2 procesos reales): en 2 ventanas WASAPI anfitrión 189/189 + cliente 166/166 (oye los pasos correctos caminando y corriendo por plaza/piedra, campo/hierba, campo con equipo pesado, terraza/madera, tarima del embarcadero/madera, charco ancho en la plaza con lluvia y campo mojado, a 2,4–5,3 m, con pico real del bus SFX −14,1 dB) y en headless 188/188 + 166/166.
- **Parcial**: sin escucha humana del balance; el impacto mágico solo está configurado para el bastón arcano (único arma mágica).

### Cierre: modo invitado, clics y cursor (23/12/2026)
- **Modo invitado (solo pruebas)**: un cliente `--join` sin `--user` envía `c2s_auth_login("", "", game_version(), net_name)`; el anfitrión/servidor crea la sesión con `_auth_complete_guest(sender, display_name)` y responde `s2c_auth_result` con `{"guest": true, …}`. El cliente marca `account_state = "ok"` y recibe mundo, criaturas y jugadores; no hay cuenta, personaje ni guardado. Sin RPC nuevas; se retirará en la versión final.
- **Clics en ventanas modales**: `_gui_input` de `loot_window.gd`, `char_window.gd`, `npc_window.gd`, `shop_window.gd`, `trade_window.gd` y `group_window.gd` llama a `accept_event()` para que el clic no llegue al mundo; `try_click_move` rechaza el clic si `any_modal_open()` y, con la ventana de subida de nivel visible, el clic solo interactúa con ella. Corrige que el personaje caminara al pulsar dentro de la ventana de botín.
- **Cursor nuevo**: `game/assets/ui/cursor_arrow.png` (32×32) es una flecha dorada con bisel, contorno navy `(8,12,22)` y gema rubí; punto activo `(2,2)`; `tools/make_cursor.py` lo genera y `docs/cursor_preview.png` muestra la vista previa. Sustituye al cursor pixel-art anterior.
- **Pruebas**: `tools/test_ui.gd` 248/248; `tools/test_systems.gd` 244/244; `tools/test_footsteps.gd` 327/327; `tools/test_net.gd` anfitrión 108/108 + cliente 158/158; sonda headless de invitado (host `INVITADO Invitado`) y sonda de botín (`try_click_move_with_loot=false`, clic en el panel sin mover al personaje); captura real de cliente invitado «Beto» (HUD «Red: conectado a 127.0.0.1 como Beto», dos jugadores en la puerta sur y ventanas cerradas). Copias: `backups/guest_loot_20261223/` y `backups/cursor_20261223/`.

### Camino del clic y luces de área (implementado el 23/12/2026)
- **Camino del clic**: `try_click_move` fija el destino y `_click_build_path` traza una ruta con A* (`_nav_astar`) sobre una rejilla de obstáculos de 0,25 m y celdas pisables de 0,5 m (`_nav_ensure_grid`, `_nav_cell_height`, con sólidos, props, suelos, escaleras, estanque y muelle); el camino se allana con línea de visión (`_nav_segment_clear`) y `_click_move_step` avanza por sus puntos con `walk()`. Antes el personaje caminaba en línea recta y se quedaba bloqueado contra la fuente, edificios o el estanque; ahora los rodea y recalcula el camino hasta 3 veces si se atasca 0,25 s. Sin RPC nuevas ni cambios en `game/world.json`.
- **Luces de área**: `_make_ground_aura` crea un halo radial aditivo tumbado en el suelo y `_light_area_night()` modula la luz según el día/noche. El jugador local lleva `player_light` (`OmniLight3D` cálido de 3,6 m, energía 0,85, sin sombras, desplazado 0,55 m hacia la cámara) y `player_aura` (`AuraJugador`, 5,6 m) para verse en un área; Ámbar lleva `amber_helper_light` (2,9 m, energía 0,75, desplazado 0,5 m hacia la cámara) y `amber_helper_aura` (`AuraAmbar`, 4,6 m) pegados al suelo aunque salte, sin cola brillante ni foco quemado; el zorro del menú lleva `amber_aura` (`AuraMenu`, 5,4 m) y `LuzAreaMenu` (`OmniLight3D` cálido tenue de 3,2 m en `(0,35; 1,35; 0,85)` respecto al zorro, energía 0,34, sin sombras). Antes la luz naranja pegada al zorro y la cola brillante parecían fuego.
- **Pruebas**: `tools/test_ui.gd` **318/318** (8 nuevas de camino y luces), `tools/test_systems.gd` **244/244**, `tools/test_fx.gd` **111/111**; capturas reales revisadas en `backups/clic_luces_20261223/ventana/`.

### Ámbar, compañero guía local (23/12/2026)
- **Compañero local**: `preview.gd` crea bajo demanda `amber_helper` (`AmbarCompanero`, hijo directo de la escena local, nunca de `remotes_root` ni de `remote_actors`), con hoja propia de zorro `assets/ambar_sheet.png` (`tools/make_ambar.py`: naranja con pecho, hocico, mejillas y punta de cola blancos, orejas y patas oscuras), luz de área cálida y halo suave en el suelo (sin foco puntual pegado al zorro ni cola brillante; el zorro del menú `amber_fox` usa la misma hoja con halo y una luz de área tenue elevada `LuzAreaMenu`, sin foco pegado al pelaje). Se mueve con una máquina de estados (`follow`/`scout`/`wander`/`rest`): trota o corre a 1,05 m delante de la cámara con animaciones en 8 direcciones (`idle_N`/`walk_N`/`run_N`), pasea alrededor del jugador cada ~3,4 s si está quieto (sin cruzar sobre él), sale corriendo hasta 3,4 m hacia el objetivo cada ~5,5 s y vuelve, salta al cambiar de consejo o cada ~4,5 s; el halo permanece en el suelo aunque salte y la luz se ajusta al día/noche; hace trucos tiernos con el jugador quieto (`spin`/`jump`/`bow`/`sit`, con corazones flotantes) y se asusta si un monstruo vivo está a ≤ 6 m o si el jugador recibe un golpe (sale un «!», corre a esconderse tras el jugador en el lado opuesto, tiembla con `hurt_N` y suena `grunido_ambar`); si se aleja > 9 m o al aparecer vuelve a su lado; usa `ground()` para pisar bien el suelo; se oculta en el menú y en el servidor dedicado (`--server`). Sin RPC ni estado de red: cada jugador ve solo su propio zorro.
- **Consejos y objetivo**: `amber_tip_info()` elige consejo por prioridad (derribado → esperar reaparición; misión sin aceptar → hablar con Torvald; misión lista → volver con Torvald; poca vida ≤ 25 % → aviso; misión activa → cazar a Grendar en los Campos del Sur; resto → consejos generales de botín, ataque, tienda y Campos del Sur que rotan cada 12 s). `amber_pointer_data()` proyecta el objetivo con `cam.unproject_position()` y devuelve etiqueta y distancia (`torvald` u `orco_1`). El HUD (`hud.gd`) dibuja la tarjeta «ÁMBAR · COMPAÑERO» con insignia de zorro y el texto, la flecha con anillo/chevrons o anclaje al borde y el chip de distancia; la tarjeta se oculta durante el tour/tutorial y la pausa, y la flecha también con ventanas modales abiertas.
- **Textos y archivos**: 12 claves `amber.*` en `game/es.json`; piezas nuevas en `game/preview.gd` (`Texts`, `AMBER_TIP_SECONDS`, `AMBER_FOLLOW_DIST`, `AMBER_GENERAL_TIPS`, `amber_helper_active`, `amber_helper_card_on`, `_ensure_amber_helper`, `amber_tip_info`, `amber_pointer_data`, `amber_objective_point`, `_amber_row_for_dir`, `_amber_apply_anim`, `_amber_start_wander`, `_amber_start_scout`, `_amber_play`, `_amber_heart_texture`, `_amber_mark_texture`, `_amber_trick_time`, `_amber_scare_threat`, `_amber_helper_tick`; constantes `AMBER_TRICK_EVERY`, `AMBER_TRICK_SPIN`, `AMBER_TRICK_JUMP`, `AMBER_TRICK_BOW`, `AMBER_TRICK_SIT`, `AMBER_TRICKS`, `AMBER_SCARE_DIST`, `AMBER_SCARE_TIME`, `AMBER_SCARE_COOLDOWN`, `AMBER_TROT_SPEED`, `AMBER_RUN_SPEED`, `AMBER_WANDER_SPEED`, `AMBER_SCOUT_EVERY`, `AMBER_SCOUT_TIME`, `AMBER_SCOUT_DIST`, `AMBER_WANDER_EVERY`, `AMBER_HOP_TIME`, `AMBER_HOP_EVERY`) y `game/hud.gd` (`AMBER_CARD`, `amber_card_visible`, `amber_tip`, `amber_pointer`, `draw_amber_badge`, `draw_amber_helper`, `draw_amber_pointer`). Sin cambios en `game/world.json`, sin RPC nuevas.
- **Pruebas**: `tools/test_ui.gd` **301/301** (53 comprobaciones de Ámbar; 15 nuevas de sustos y trucos: susto por golpe y por monstruo cerca, esconderse tras el jugador, calma tras el susto, truco automático, giro en el sitio, salto, reverencia, sentarse, corazón visible, fin del truco y cancelación al moverse). Capturas reales en ventana (`backups/ambar_trucos_20261223/truco_reverencia.png`, `truco_salto.png`, `truco_giro.png`, `truco_sentado.png`, `susto.png`, recortes `crop_*` y `zoom_*`, revisadas): corazón sobre Ámbar, reverencia, salto, giro, sentado y susto con «!» junto al lobo; además `backups/ambar_dinamico_20261223/`, `backups/ambar_shot/` y `backups/ambar_zorro_20261223/`. Copias previas en `backups/ambar_20261223/`, `backups/ambar_zorro_20261223/`, `backups/ambar_dinamico_20261223/` y `backups/ambar_trucos_20261223/`.

### Vecinos de Valdoria: datos de NPC y casas (Fase A, 24/12/2026)
- **Ciudad nueva solo en datos** (`game/neighbors.json`, versión 1; sin geometría ni cambios en `world.json`, `data.json`, `town.gd` o `preview.gd`): Valdoria x −32..32, z 78..124, entrada [0, 78], río z 101..105, puente x −2.4..2.4 (z 100.2..105.8), calles Calle Mayor, Calle del Norte y Calle del Sur, 4 barrios (Puerta, Oficios, Puente, Huertos), 12 lugares, 1 puesto (`puesto_mei`) y franjas 06–12 mañana, 12–20 tarde y 20–06 noche.
- **12 casas** (3 por barrio), cada una con edificio único, barrio, huella (`center`/`size`), puerta, ventana, farolillo (`base`, `quest_available`, `sealed_until_stage`) y residentes: 6 de misión —`elyra` (Elyra, exploradora), `theron` (Theron, antiguo guerrero), `nyssara` (Nyssara, hechicera), `lyria` (Lyria, viajera), `hao` (familia Hao, campesinos), `mei_tejedora` (Mei, tejedora)— y 6 de conversación —`mei_abuela` (abuela Mei), `lin` (familia Lin), `wen` (maestro Wen), `bao` (jardinero Bao), `chen` (guardia Chen), `pareja_puente` (pareja del puente, dos NPC: `puente_a` y `puente_b`)—.
- **13 NPC** con id, nombre, título, casa, barrio, clase (`quest`/`conversation`; `service` admitida), aspecto con las 5 hojas de aldeano existentes (`sheet`: blue/red/purple/cream/gray) y horario por franja (`place`/`inside`): de día repartidos por calles, plazas, huertos y el puesto; de noche todos dentro de su casa. Nombres provisionales para Lin y la pareja del puente.
- **Lógica de datos** (`game/neighbors.gd`): `schedule_for`, `residents_of`, `present_at`, `window_lit`, `lantern_state`/`lantern_for_npc` (rojo misión, blanco conversación, apagado sin nadie fuera, sellado hasta tramo de historia) y `state_at(hour, opts)`, estado determinista que el anfitrión calculará con la hora sincronizada; `validate` avisa sin romper ante NPC, casa, lugar o puesto ausente. Sin RPC nuevas.
- **Pruebas**: `tools/test_npc.gd` 63/63 PASS; `test_systems.gd` ni `test_net.gd` reejecutadas (sin cambios de juego ni red). Copia previa en `backups/vecinos_faseA_20261224/`.

### Vecinos de Valdoria: ciudad, horarios, puertas y zona segura (Fase B, 24/12/2026)
- **Ciudad en escena** (`game/town.gd`, en memoria sin tocar `world.json` ni `walk-data.json`): 4 suelos (Camino a Valdoria, Valdoria norte, Valdoria sur y Puente de Valdoria), río con `pond.gdshader`, puente de madera, murallas y torres, puerta norte con rótulo «Valdoria», 12 casas con puerta practicable, ventana emisiva, farolillo con luz y sello, chimenea y rótulo, puesto de Mei, decoración, flores y 13 vecinos con las hojas de aldeano existentes. Bloqueadores de río fuera del puente, barandillas, murallas, huellas de casas y mostrador; plazas, lugares y accesos a puertas libres. API `set_valdoria_state`, `update_valdoria_lights`, `valdoria_lantern_state`, `valdoria_door_pos`, `has_interactive_npc`, `interactive_npc_ids`, `interactive_npc`.
- **Horario autoritativo** (`game/preview.gd`, `game/neighbors.gd`): `_valdoria_host_tick` (cada 0,2 s) calcula `state_at(life.hour)` en un jugador o anfitrión y aplica al cambiar la firma (`state_signature`); el anfitrión envía `s2c_valdoria(state)` a los clientes al cambiar y en `_host_begin_session`; el cliente solo aplica lo recibido (con `pending_valdoria_state` si está en menú) y no recalcula por su cuenta. Estado limpiado al salir/menú/desconexión.
- **Farolillos y casas**: 4 estados —rojo `#ff5a45` misión, blanco `#ffe6a8` conversación, apagado `#232a36`, sellado `#9a7cff` con sello en cruz—; puerta entreabierta si `present` (salvo sellada/apagada), vecino visible solo si no está `inside`, ventana emisiva según `window_lit`; `update_valdoria_lights` adapta luces/ventanas a la noche y el clima; estados inválidos saneados.
- **Clic, puertas y HUD**: vecinos activos de Valdoria en `nearest_npc`/`interact_npc`/`try_click_npc` con `NpcWindow` de saludo provisional y «Adiós» (diálogos completos en Fase C); `knock_door`/`interact_door` con Enter o clic y mensajes por estado de puerta; HUD con `near_hint` de NPC/puerta y línea «Zona segura: Valdoria»; 10 claves `valdoria.*` en `game/es.json`.
- **Zona segura y minimapa**: `Neighbors.in_city`/`in_safe_zone` bloquea ataque local y `c2s_attack`, daño del anfitrión a objetivos en la ciudad y saca a los jugadores de `life.player_targets`; iconos de minimapa como datos/API (`MINIMAP_ICONS`, `MINIMAP_COLORS`, `minimap_icons`, `minimap_icons_at`, `minimap_bounds_rect`); la Fase D añade el minimapa dibujado en el HUD (`hud.gd`, ver subsección de Fase D).
- **Pruebas**: `tools/test_npc.gd` **145/145**; `test_systems.gd` **244/244**; `test_net.gd` host **108/108** + cliente **158/158**; prueba temporal de 2 procesos Fase B host **8/8** + cliente **13/13** (`s2c_valdoria` en mañana/tarde/noche, cliente que no recalcula, HUD de zona segura, rechazo de `c2s_attack` sin enfriamiento, `life.player_targets` fuera/dentro). Capturas reales revisadas en `backups/vecinos_faseB_20261224/shots/` (día, tarde, noche, ventana de vecino, farolillo sellado forzado). Copia y logs en `backups/vecinos_faseB_20261224/`.

### Vecinos de Valdoria: diálogos, misiones y farolillos dinámicos (Fase C, 24/12/2026)
- **Datos** (`game/neighbors.json`, `game/neighbors.gd`): `greet` propio en los 13 vecinos; 2 `topics` con `id`/`label`/`text` en los 7 de conversación (`mei_abuela`, `lin`, `wen`, `bao`, `chen`, `puente_a`, `puente_b`); `quests` con 6 misiones de casa: `rastros_pinar` (Elyra, 2 lobos, 35 Aureus), `vieja_guardia` (Theron, 2 goblins, 45), `susurro_bruma` (Nyssara, 1 orco, 60), `cartas_extraviadas` (Lyria, 3 lobos, 50), `cosecha_segura` (Hao, 3 goblins, 55) y `vellon_lago` (Mei tejedora, 1 trol, 80), con `offer`/`active`/`ready`/`claimed`. API `quests`, `quest`, `quest_id_for_npc`, `quest_id_for_house`; `validate` revisa saludos, temas y misiones; `lantern_state` acepta `opts.quest_available_by_house`.
- **Diálogos y misiones** (`game/preview.gd`, `game/quests.gd`, `game/save_game.gd`): `_show_valdoria_dialogue` ofrece saludo propio, misión de la casa (ofrecer, ficha en curso, lista con recompensa y texto final) o temas de conversación, con «Aceptar la misión», «Todavía no», «Volver» y «Adiós» (`valdoria.bye`). `Quests.all_defs()`/`def_of(id)` combinan `data.json` y `neighbors.json`; `SaveGame._sanitize_quests` acepta ambas.
- **Farolillo y red**: `_valdoria_state_for(qstate)` marca con `quest_available_by_house` qué casas conservan el rojo (misión en `none`); al aceptar o entregar, el farolillo de la casa pasa a blanco y el anfitrión envía a cada cliente su estado con `s2c_valdoria`; `c2s_quest` valida cercanía con `Neighbors.schedule_for`, actualiza `quests_remote[sender]`, responde `s2c_quest` y reenvía el estado de Valdoria del cliente; sin RPC nuevas ni claves nuevas en `es.json`.
- **Pruebas**: `test_npc.gd` **183/183**; `test_systems.gd` **244/244**; `test_net.gd` host **108/108** + cliente **158/158**; prueba temporal de 2 procesos Fase C host **11/11** + cliente **18/18** (aceptar, progreso 2/2, entrega +35 Aureus, farolillo rojo→blanco, rechazo por lejanía). Capturas reales revisadas en `backups/vecinos_faseC_20261224/shots/` (saludo, oferta, aceptada, lista, entregada, casa con farolillo blanco, saludo y temas de Mei). Copia y logs en `backups/vecinos_faseC_20261224/`.

### Vecinos de Valdoria: minimapa en el HUD y diario de misiones (Fase D, 24/12/2026)
- **Minimapa** (`game/hud.gd`, `game/preview.gd`): panel 276×244 abajo a la derecha con mapa interior 248×178 (proporción 64×46), calles, río, puente y huellas de las 12 casas; iconos de `Neighbors.minimap_icons(valdoria_state)` (rombo = casa de misión, círculo = casa de conversación, color según farolillo rojo/blanco/apagado, punto = NPC fuera, rombo dorado = puerta), flecha del jugador según `facing`, título, leyenda y «K: ocultar». `K`/`toggle_minimap()` lo muestran u ocultan (`minimap_on`); solo visible cerca de Valdoria y sin tour, pausa ni modal; usa `valdoria_state` ya sincronizado, sin RPC nuevas.
- **Diario de misiones** (`game/quest_log_window.gd`, nuevo; `game/preview.gd`): ventana modal 780×640 con «EN CURSO (n)», «LISTAS PARA ENTREGAR (n)» y «Completadas: n»; filas con título, dador, casa, recompensa, progreso x/y o LISTA y texto (activo/listo/entregado); estado vacío y botón Cerrar. `Tab`/`toggle_quest_log()` lo abren/cierran; `Tab`/`Esc`/Cerrar lo cierran; cierra otras ventanas y se cierra al abrir otra; `quest_log_entries()` combina `Quests.all_defs()` con el estado local del jugador. Claves `minimap.*` y `questlog.*` en `game/es.json`.
- **Pruebas**: `test_npc.gd` **211/211**, `test_systems.gd` **244/244**, `test_net.gd` host **108/108** + cliente **158/158**, prueba de 2 procesos Fase D host **11/11** + cliente **23/23** (minimapa y diario del cliente sincronizados por red). Capturas revisadas en `backups/vecinos_faseD_20261224/shots/`. Copia y logs en `backups/vecinos_faseD_20261224/`.

### Vecinos de Valdoria: interiores de las casas (Fase E, 24/12/2026)
- **Vista 3D** (`game/house_interior.gd`, nuevo): `SubViewportContainer` 1280×720 con `SubViewport` de mundo propio (`own_world_3d = true`, sin entrada local, render solo activo al abrir) y cámara fija; `open(hid, home_ids, exit_text)` construye una habitación 3D por casa (12 variantes con acento y detalles propios: mapas, armas, alquimia, cartas, cestas, telar, mecedora, mesa familiar, libros, plantas, armadura y mesa de dos) con suelo y paredes, vigas, ventana cálida, placa, chimenea con luz parpadeante, estantería, cama, mesa con taburetes, aparador, planta, lámpara y alfombra de salida «Salir»; `close()` la oculta. Jugador y residentes son `AnimatedSprite3D` (`hero_sheet.png`, `villager_<sheet>.png`); los residentes solo aparecen si su NPC está `inside` en `valdoria_state` (respaldo `Neighbors.schedule_for`). Movimiento local WASD/flechas + Shift, colisiones por rectángulos en planta, clic en residente/salida (`click_action`, `interior_click`), `set_player_pos`, `near_exit`, `nearest_resident`, `home_resident_ids`, `resident_screen_pos`, `exit_screen_pos`.
- **Entrada y salida** (`game/preview.gd`): `interact_door` entra por la puerta si no está sellada (sellada → `knock_door` con aviso de sello); `enter_house`/`exit_house`/`_interior_reset` cierran ventanas, abren/cierran la vista y avisan; `interact_npc`/`interior_interact` hablan con el residente usando los diálogos, temas y misiones existentes; `do_attack` bloqueado; `warp`, `warp_point`, cierre de menús, `s2c_pos_correct` y teletransportes cierran el interior. El `point` de Valdoria no cambia. HUD: `env_title` «Interior · <casa>», línea «En casa: …»/«No hay nadie en casa.», minimapa y Ámbar ocultos, ayuda de una línea, `near_hint` de hablar/salir. Claves `valdoria.interior.*` y textos de puerta con «entrar» en `game/es.json`.
- **Red**: sin RPC nuevas; cada cliente entra en local y su `point` sigue en la puerta; `_near_npc_pos` acepta al NPC `inside` si el cliente está a ≤ `TALK_REACH + 1.0` de la puerta de su casa, de modo que el anfitrión valida aceptar/entregar su misión desde el interior; el estado de residentes viene de `s2c_valdoria`.
- **Pruebas**: `test_npc.gd` **248/248** (sección 14 reescrita y sección 19 nueva con 37 comprobaciones), `test_systems.gd` **244/244**, `test_net.gd` host **108/108** + cliente **158/158** (puerto 7801), prueba de 2 procesos Fase E host **11/11** + cliente **29/29** (puerto 7803) y 7 capturas reales revisadas en `backups/vecinos_faseE_20261224/shots/`. Copia previa y logs en `backups/vecinos_faseE_20261224/`.

### Vecinos de Valdoria: arquitectura tradicional china (rediseño visual, 24/12/2026)
- **Alcance**: solo `game/town.gd` (constantes `VALDORIA_*`, `_build_valdoria_ground`, `_build_valdoria_walls_and_gate`, `_build_valdoria_river_and_bridge`, `_build_valdoria_house`, `_build_valdoria_stall`, `_build_valdoria_decor` y ayudas `_cn_*`); sin tocar `world.json`, `data.json` ni `neighbors.json`; misma API, claves de `valdoria_houses`, huellas, puertas, ventanas, bloqueadores, horarios y NPC.
- **Casas**: muros blancos encalados, zócalo de piedra, tejado curvo de teja gris azulada con caballete y esquinas alzadas, hastiales escalonados con remate de teja (马头墙), columnas rojas lacadas, ménsulas doradas, puerta de madera con clavos y aldabón dorados, ventana de celosía con papel cálido, farolillo redondo chino de 4 estados con sello morado y placa de madera con el nombre; sin chimenea europea.
- **Puerta norte, puente, puesto y calle**: murallas grises con remate de teja, torre-puerta de columnas rojas con tejado curvo, placa «Valdoria», farolillos rojos y luz cálida en el paso; puente de piedra con balaustrada y farolillos; puesto de Mei con tejadillo curvo, postes rojos y placa «Tejidos de Mei»; calle y plazas de piedra con ristras de farolillos rojos, macetas de porcelana, linternas de piedra y flores.
- **Pruebas**: `test_npc.gd` **248/248** (una pasada previa falló en una comprobación interior existente y la repetición pasó), `test_systems.gd` **244/244**; `test_net.gd` no reejecutada; 10 capturas reales revisadas en `backups/valdoria_china_20261224/shots/`. Copia previa en `backups/valdoria_china_20261224/`.

### Valdoria: casas de varios pisos, palacio e interiores chinos (24/12/2026)
- **Casas diversas**: `VALDORIA_HOUSE_STYLES` reparte 4 casas de 1 piso, 5 de 2, 2 de 3 y 1 de 4 (Lin); las de 2 o más usan aleros en anillo (`_cn_eave_skirt`), celosías altas (`_cn_tier_window`) con el papel emisivo de la casa, galerías con barandilla, farolillos en las esquinas y tejado curvo superior; los hastiales 马头墙 se calculan sobre el tejado superior.
- **Palacio de Valdoria**: `_build_valdoria_palace` en el bloque noroeste (terraza con balaustrada y escalinata, salón de doble puerta roja con clavos dorados, placa «Palacio de Valdoria», primer alero, cuerpo alto con galería, tejado curvo y dos alas); luz cálida de ventanas modulada por `valdoria_palace_glow`; bloquea su huella (`VALDORIA_PALACE_RECT`); con interior de lujo jugable (ver la subsección siguiente).
- **Interiores chinos**: `game/house_interior.gd` cambia el cuarto y el mobiliario a estilo chino (baldosas grises, columnas rojas, celosías y papel cálido, 博古架, fogón de ladrillo con olla, cama con dosel, taburetes de tambor, farolillos rojos, rollos colgantes) manteniendo API, colisiones, salida y residentes.
- **Minimapa**: `game/hud.gd` añade la huella del palacio.
- **Pruebas**: `test_npc.gd` **250/250** (2 nuevas y arreglo de la espera inestable del aviso interior), `test_systems.gd` **244/244**, `test_net.gd` no reejecutada; capturas revisadas en `backups/valdoria_china2_20261224/shots/`. Copia previa y scripts en `backups/valdoria_china2_20261224/`.

### Valdoria: interior de lujo del Palacio de Valdoria (24/12/2026)
- **Entrada**: puerta doble del palacio en la Calle del Norte (`VALDORIA_PALACE_DOOR_POS`, `VALDORIA_PALACE_CLICK_POS`, id `palacio`); prioridad de la puerta del palacio dentro de su alcance; se entra con Enter o clic y se sale con Enter/clic en la alfombra, Esc o `exit_house()`; avisos y HUD propios (`valdoria.palace.*`).
- **Salón del trono** (`game/house_interior.gd`, `_build_palace_room`): diorama 3D con suelo de mármol, paredes rojas y doradas con celosías, 8 columnas imperiales con dragón dorado, placa «Salón del Trono», pantalla tríptica con dragón, sol y grullas, estrado de dos alturas, trono dorado con dos abanicos ceremoniales, incensarios con brasas y luz parpadeante, alfombra imperial con medallón, consolas con tesoros y porcelanas, farolillos rojos y luces cálidas; bloqueadores en estrado, columnas exentas, incensarios, consolas y jarrones; sin residentes.
- **Pruebas**: `test_npc.gd` **262/262** (12 nuevas), `test_systems.gd` **244/244**, `test_net.gd` no reejecutada; capturas revisadas en `backups/palacio_interior_20261224/shots/` (5). Copia y scripts en `backups/palacio_interior_20261224/`.

### Valdoria: palaciegos y objetos examinables del Palacio (24/12/2026)
- **Palaciegos** (`game/house_interior.gd`, `preview.gd`): 4 personajes locales en el salón del trono (`PALACE_NPCS`, fuera de `neighbors.json`): Emperador Long junto al trono, Mayordomo Ren junto a la consola de tesoros y dos guardias imperiales en la entrada; se habla con Enter o clic con el diálogo de siempre (saludo, temas, «Volver» y «Adiós») y etiquetas de nombre siempre visibles (`no_depth_test`).
- **Objetos examinables**: trono, pantalla del dragón, dos incensarios, alfombra imperial y dos consolas de tesoros (7 focos con 5 textos `valdoria.palace.obj.*`); cerca de cada uno el HUD avisa «Enter o clic: examinar <objeto>» y Enter o clic muestra su descripción en un aviso.
- **Pruebas**: `test_npc.gd` **276/276** (14 nuevas), `test_systems.gd` **244/244**, `test_net.gd` no reejecutada; 10 capturas revisadas en `backups/palacio_vida_20261224/shots/`. Copia previa y sonda en `backups/palacio_vida_20261224/`.

### Valdoria grande: ciudad 160×115 m, casas de 200+ m², parques, bosque y entorno (24/12/2026)
- **Ciudad**: Valdoria pasa a 160×115 m (x[-80,80], z[78,193]) con río z[135.5,145.5], puente x[-6,6] z[133.5,147.5], tres calles (Mayor, Norte y Sur), dos plazas (`plaza_puerta` y `plaza_puente`), palacio escalado ×2.5 en el noroeste con puerta en (-54.25, 0, 104.6) y puesto de Mei ×1.4 en (10.5, 95.5); lugares, casas y horarios recolocados en `game/neighbors.json`; el minimapa y los validadores leen plazas y palacio de los datos.
- **Casas de 200+ m²**: 16×13 (208 m²) en 6 casas, 18×13 (234 m²) en Hao, Lin y Wen y 13×16 en las tres de fachada lateral; puertas centradas, ventanas grandes, placa y farolillo mayores, sin cambiar claves, interiores ni bloqueadores.
- **Estatuas, parques y bosque**: parque este con monumento a la fundadora, dos leones en su entrada, bancos, jardineras, linternas y árboles; leones en la plaza de la puerta; estatua del puente; franjas de pinos junto a las murallas; bosque suroeste con avenida, camino transversal, plazoletas en huerto de Bao y parcela de Hao, estatua del guardián, bancos, 54 árboles, flores y rocas.
- **Entorno exterior**: llanura de 900×700 m, ocho campos de cultivo, río prolongado a ambos lados, ocho colinas, ocho montañas nevadas y 150 pinos alrededor para que nunca se vea vacío fuera de la ciudad.
- **Entrada caminando**: caminar hacia la puerta de una casa con WASD/flechas o clic entra en su interior; pasar de lado no entra y al salir no se reentra solo.
- **Pruebas**: `test_npc.gd` **280/280**, `test_systems.gd` **244/244**, `test_net.gd` host **108/108** + cliente **158/158**; prueba real en ventana de entrar caminando con W; 26 capturas revisadas en `backups/valdoria_grande_20261224/shots/`.

### Valdoria con 200 casas: ampliación a 320×360 m y 188 casas vecinales (24/12/2026)
- **Ciudad y datos**: Valdoria pasa a x[-160,160], z[78,438] (320×360 m); río z[135.5,145.5] en todo el ancho, puente x[-6,6] z[133.5,147.5] y puerta norte (z=78) sin cambios; murallas nuevas en x=±160 y z=438. 200 casas: las 12 con vecino (6 de misión y 6 de conversación) en el casco antiguo y 188 casas vecinales `vecina_001`..`vecina_188` de 208 m² (16×13, o 13×16 en las alas), sin residentes, `building: "casa_vecinal"` y `kind: "vecina"`. 168 al sur en 6 calles este-oeste (z=210, 248, 286, 324, 362 y 400) con 2 filas de 14 casas por calle a ambos lados de la Avenida del Sur, y 20 en las alas norte (12 al oeste y 8 al este) con 4 callejones; 14 calles y 9 distritos (`barrio_mercado` 56, `barrio_artesanos` 56, `barrio_tejedores` 56, `barrio_oeste` 12, `barrio_este` 8 y los 4 del casco antiguo).
- **Construcción y minimapa**: `town.gd` usa `_build_valdoria_generic_house` para las 188 (puerta practicable, ventana emisiva y farolillo decorativo, sin luz ni rótulo; `generic: true`), saltadas por `_apply_valdoria_house_state` y `update_valdoria_lights`; se abren con Enter, clic o caminando y usan el interior común («Casa vecinal N», sin residentes). `neighbors.gd` valida el tipo `vecina` y omite las vecinales en `minimap_icons`; `hud.gd` ajusta el mapa a la proporción 320×360 y lo centra en el panel. Decoración nueva: 6 ristras en la Avenida del Sur, 24 linternas de piedra y pinos en los márgenes; alrededores reescritos relativos a `Neighbors.city_rect()` (llanura +920×+720, 8 campos, río exterior ±250, 8 colinas, 8 montañas, 150 pinos).
- **Pruebas**: `test_npc.gd` **284/284**, `test_systems.gd` **244/244**, `test_net.gd` host **108/108** + cliente **158/158**; prueba real en ventana de entrar caminando en `vecina_001`; 15 capturas revisadas en `backups/valdoria_200_casas_20261224/shots/`.

### Un vecino en cada una de las 200 casas: 188 vecinos de barrio (25/12/2026)
- **Datos**: 188 NPC `vecino_001`..`vecino_188` (clase `conversation`, nombre propio único, título «Residente del Barrio ...», saludo y 2 temas «Su casa» y «El barrio» con plantillas por vivienda y barrio) y `residents: ["vecino_NNN"]` en cada `vecina_NNN`; 201 NPC y las 200 casas con residente. Horario: mañana y tarde fuera junto a su casa (`place: vecina_NNN`, `inside: false`, `offset` de 1,35 m hacia la calle y ±4,55 m a un lado de la puerta, cambiando de lado por la tarde), noche dentro.
- **Código y pruebas**: `neighbors.gd` exige residentes en todas las casas, admite casas como lugar exterior, valida `offset` y lo suma en `schedule_for`, y omite a los vecinos de barrio (y a las casas vecinales) en `minimap_icons`; `town.gd` aplica estado a las `vecina` (farolillo por material, ventana y puerta; sin OmniLight ni sello) y coloca a los 188 vecinos; `preview.gd` avisa «está en la calle» al llamar a una casa cuyo vecino está fuera; de noche el vecino aparece dentro en el interior común. `test_npc.gd` **306/306**, `test_systems.gd` **244/244**, `test_net.gd` host **108/108** + cliente **158/158**; 6 capturas revisadas en `backups/valdoria_200_casas_npc_20261225/shots/`.

### Valdoria rehecha (Fases A–F, 25–26/12/2026)
- **Qué es**: sustituye la Valdoria antigua por una ciudad nueva de 300×300 m al norte del casco preservado (Puerta Sur, Plaza de Alba, fuente, terraza y campanario de `world.json`), generada de forma determinista con semilla fija **20261225** por `tools/city_gen.sh` / `tools/city_gen.gd`. `game/world.json` y `game/data.json` no se tocan.
- **Estructura**: 100 bloques de 32×32 m; 250 casas (5 tipos × 10 variantes, 50 lotes por tipo); 8 barrios (Puerta Sur 30, Barrio Viejo 20, Ribera 30, Mercado 40, Oficios 40, Campanas 50, Colina alta 20, Murallas 20) con paleta, árboles, flores y suelo propios. Terreno en 10 terrazas (0–18 m), 47 muros de contención, 39 escaleras/rampas, canal de 8 m con 5 puentes, 26 tramos de muralla y 5 portales. **299 suelos**, **432 sólidos**, **327 árboles**, **869 macetas**, **25 casas visitables** (11 servicios + 14 vecinos), **21 carteles**, **21 apariciones** (10 base + 11 nuevas), **739 volúmenes de transparencia**, **92 superficies** y **14 luces nuevas**. Escena `game/city/city.tscn` (1.393 nodos, 100 mallas fusionadas, 233 MultiMesh, 100 ocluidores, 632.824 tris de bloques); datos y reglas en `game/city_e.gd`; integración en `town.gd`, `preview.gd`, `hud.gd` y `life.gd`.
- **Datos y archivos**: `game/city_config.json` (`source_sha256` `95bff752…`), `game/city_meta.json` (`manifest_sha256` `c9156b96…`, SHA del archivo `a6726f36…`, versión `faseE-1`), `game/city/meshes/*.res` (116 mallas); `game/city/` ocupa 46 MB.
- **Regenerar**: `bash tools/city_gen.sh` (Windows: `tools/city_gen.cmd`); comprobar con `bash tools/test_city_gen.sh`; la generación es determinista (mismo manifiesto y mismo SHA-256).
- **Presupuestos y medición (1280×720; HUD nuevo, 26/12/2026)**: FPS medio 193,8–359,2; 1 % bajo 84,0–201,5; p95 4,39–8,01 ms; dc a pie media 106,5 y pico 127; Plaza de Alba (vista alta a ~14 m) 1.543,1–1.593,6 de media y 1.722–1.776 de pico ≤ 1.800 aéreo; primitivas máx. 362.258; 4.369 nodos (Valdoria 1.709); 16 luces Omni/Spot activas/visibles (≤ 24 totales y ≤ 16 visibles; capa nueva ≤ 14, casco ≤ 6); vídeo 386,7 MB; estática 216,8 MB; carga 2.925 ms; `budget_ok: true`. **HUD 18,0 dc en Mercado día (≤ 80; antes ~109)**. Fase F integrada (histórico: FPS 156,3–265,5, dc a pie 198,3/220, carga 2.756 ms). Tabla completa en `docs/VALDORIA_RENDIMIENTO.md`; plan §7.
- **Clic lejano y HUD (26/12/2026)**: la navegación del clic usa arrays planos y cachés en `preview.gd` (mismas condiciones de ruta; equivalencia 0 diferencias en 6.000 puntos y 5.000 celdas): clic real en frío 1.373 → **303 ms** (Puerta Sur→Colina), 413 → 96 ms (→Mercado), 532 → 128 ms (Campanas→Colina); clics 61/61, puertas 25/25, huecos 27/27 entrar y salir. El HUD usa una capa estática cacheada (`game/hud_static.gd` en `SubViewport` `UPDATE_ONCE`, sustituye a `minimap_static.gd`) con tarjeta de estado, panel de ambiente, tarjeta de Ámbar y minimapa nuevo; `hud.gd` pinta la textura y solo lo animado: **109 → 18,0 dc** en Mercado día (total 206 → 115), Plaza 130,2 → 39,5, Colina 109 → 18,0, Campanas noche 112 → 18,0. Pruebas: `test_fase_e` 73/73, `test_city` 28/28, `test_campanas` 88/88, `test_systems` 244/244, `test_npc` 84/84, `test_ui` 318/318 y `test_footsteps` 327/327. Medición completa con el HUD nuevo (26/12/2026, `measure_fase_f.sh`, 10 vistas): dc a pie media 106,5 / pico 127, Plaza de Alba 1.543,1–1.593,6 de media (pico 1.722–1.776), FPS 193,8–359,2, `budget_ok: true`; prueba real en ventana con ratón y teclado de Windows (eventos del sistema, sin sondas): clic lejano en vista lejana (B) desde Puerta Sur al Mercado resuelto entre 54 y 136 ms y llegada a Ribera; K/Tab/E/Esc/W/R/B y pausa (Esc + clic en Reanudar) en el flujo normal; capturas en `backups/valdoria_clic_hud_20261226/real_input/shots/`.
- **Casas visitables, cámara, lluvia y RAM (26/12/2026)**: las 25 casas visitables abren interior común de 9×6,5 m con placa y un NPC local por casa (11 tenderos de servicio y 14 vecinos, con saludo y temas «Su casa»/«El barrio») desde `house_interior.open(..., npc_defs)` + `local_npc_def` y `_visitable_local_defs`/`_visitable_npc_def`/`_show_visitable_dialogue`; aviso «Enter o clic: entrar en <casa>». Cámara: `_camera_pull_in`/`_cam_aabb_entry` acercan la cámara antes del primer sólido (sonda 728 posiciones × 8 giros: 0 dentro de sólidos, 2 deseadas; ahorro máx. 25,95 m). Medición de 14 vistas (4 de lluvia): `budget_ok: true`, FPS 190,4–422,7, p1 82,8–200,7, p95 ≤ 8,85 ms, dc a pie media 110,1/pico 128, altas 1.515,4–1.593,8/pico 1.701–1.776, primitivas máx. 367.668, **RAM pico 1.166,8 MB** (≤ 2.500), carga 2.567 ms; lluvia FPS 197,5–386,2; `game/city/` 47,06 MB (46,58 MB de 116 `.res`, 0,47 MB `city.tscn`). Auditoría Fase 0 de Asset Factory en `docs/ASSET_FACTORY_AUDITORIA_FASE_0.md` (ComfyUI no responde en 127.0.0.1:8188; `websocket-client` ausente; Fase 1 pendiente de aprobación).
- **Pruebas**: `bash tools/test_city.sh` **28/28** (2 procesos con igual SHA-256 y 870 posiciones, apariciones, A* a terraza y cima, colisiones, calles, puentes, portales y visitables); `test_fase_e.sh` 73/73; `test_fase_d.sh` 111/111; `test_campanas.sh` 88/88; `test_systems.gd` 244/244; `test_net.gd` host 108/108 + cliente 158/158; `test_npc.gd` 84/84. Sondas `tools/measure_fase_f.sh` y `tools/shot_fase_f.sh`; detalle en `docs/VALDORIA_FASE_F.md`.
- **Parcial**: HUD resuelto el 26/12/2026 (18,0 dc en Mercado día ≤ 80); RAM total (1.166,8 MB de pico) y lluvia (FPS 197,5–386,2) medidas el 26/12/2026; la vista de Plaza de Alba se evalúa con el límite de vista aérea (pico 1.776 ≤ 1.800); la cámara se acerca antes de los sólidos (`_camera_pull_in`, sonda 0 dentro); siguen pendientes FPS en Intel UHD (no hay ese equipo), escucha humana, barbero NPC (requiere RPC nueva), DTLS y OGG finales; cambios en el commit de cierre.

### Misión de pendientes (26/12/2026)
- **Puntos hechos**: (1) cámara en interiores visitables con `CAM_CLOSE_HIDE := 5.0` que oculta la raíz visual del jugador cuando la cámara está a menos de 5 m; (2) barbero **Tilda** en Aldea Alba (`barbero`, hoja `purple`), que vende los colores de pelo 12–15 por 50 Aureus y tiñe gratis los desbloqueados: en cuentas por RPC `c2s_barber_unlock`/`s2c_barber_result` + `AuthStore.character_grant_unlock(..., "barber")`, en local con `profile_unlocks` (esquema SQLite v4) y `save_now()`; ventana Aspecto con candados reales (`aspect_is_locked`), nota del coste y HUD con nombre numérico del color; (6) **Intel UHD medido** en este portátil (dispositivo Vulkan #1 con `--gpu-index 1`): calidad Alta 20,8–24,0 FPS (no cumple el presupuesto de 60), y nueva **calidad HD-2D Baja** (`client_options.gd`: sin sombras solares, sin SSAO/glow, sin MSAA y render 3D a media resolución) con **95,5–125,6 FPS**, 1 % bajo 68,7–83,7, p95 ≤ 13,40 ms, carga 3118 ms y RAM pico 1349,8 MB, `budget_ok: true`; (7) **tiendas, misiones e interiores a medida en casas de servicio**: `game/valdoria_services.gd` (nuevo) con 3 tiendas (`tienda_general` Lía, `herreria` Dorn, `botica` Mirna; ids `vis_<casa>`) y 4 misiones (`servicio_tienda` 2 lobos/35, `servicio_herreria` 2 goblins/45, `servicio_botica` 1 orco/60, `servicio_gremio` 1 trol/80) integradas en `quests.gd`, `save_game.gd`, el diario, la ventana de tienda y el diálogo visitable; `house_interior.gd` con decoración propia para las 11 casas de servicio; sin RPC nuevas para el punto 7 (se reutilizan `c2s_shop_*` y `c2s_quest`/`s2c_quest`; validación de anfitrión por helpers, sin prueba de 2 procesos); (8) pruebas y cierre: `test_servicios` 81/81, `test_barbero` 37/19/22, `test_ui` 320/320, `test_fase_e` 76/76, `test_systems` 244/244, `test_save` 8/8+13/13, `test_auth` 106/7/6/3/7; sondas reales con capturas revisadas en `backups/valdoria_mision_20261226/` (`shots_real/`, `shots_barbero/`, `shots_servicios/`, `medicion_intel_uhd/`); commit y push a `main`.
- **Bloqueados**: Asset Factory Fase 1 (ComfyUI no responde en `127.0.0.1:8188`, falta `websocket-client`, sin Blender y pendiente de aprobación explícita; solo existe la auditoría Fase 0), DTLS (ENet no lo expone) y OGG finales/escucha humana. **Parcial**: tiendas y misiones nuevas sin prueba de 2 procesos en red; calidad Media sin medir; interiores locales de 9×6,5 m; la calidad Baja también reduce el render 3D del menú si se elige.

## Parcial o provisional
- Valdoria rehecha (Fases A–F, 26/12/2026): presupuesto de FPS, p95, nodos, triángulos, luces, memoria, RAM y carga cumplido en la medición integrada (repetida el 26/12/2026 con 14 vistas, 4 de lluvia: FPS 190,4–422,7, p95 ≤ 8,85 ms, dc a pie media 110,1 / pico 128, RAM pico 1.166,8 MB, `budget_ok: true`); el objetivo de HUD ≤ 80 llamadas de dibujo se cumplió el 26/12/2026 (18,0 dc en Mercado día, antes ~109); las 25 casas visitables tienen interior común y un NPC local con saludo y 2 temas; la cámara se acerca antes de los sólidos; sigue pendiente FPS en Intel UHD (no hay ese equipo), escucha humana, barbero NPC, DTLS y OGG finales; Plaza de Alba se compara con el presupuesto de vista aérea (≤ 1.800, pico 1.776) por su encuadre a ~14 m. Detalle en `docs/VALDORIA_RENDIMIENTO.md` y `docs/VALDORIA_FASE_F.md`.
- Valdoria con 200 casas (24/12/2026; ampliada el 25/12/2026 con un vecino en cada casa vecinal): las 188 casas vecinales son de una planta, sin rótulo, misiones ni tienda; sus vecinos de barrio usan plantillas de saludo y temas por vivienda y barrio; sus interiores son los comunes de 9×6,5 m y la ciudad nueva es una cuadrícula regular de calles rectas; el FPS no tiene medición fiable y no se probó la carga de red con un segundo jugador en la ciudad ampliada; las ventanas del juego abiertas antes del cambio usan el código anterior y hay que reiniciarlas.
- Valdoria grande (24/12/2026): la ciudad ocupa 160×115 m y las casas superan 200 m² por fuera, pero los interiores siguen siendo locales de 9×6,5 m; las estatuas, el bosque y todo el paisaje exterior son decorativos (sin interacción ni texto al examinar); los 150 pinos lejanos, las franjas de murallas, el parque y el bosque añaden geometría sin medición de rendimiento en equipos lentos; la entrada caminando funciona con las teclas de movimiento o clic (no con teletransportes ni durante pausa, tour, chat o modales). Las ventanas del juego abiertas antes del cambio usan el código anterior y hay que reiniciarlas.
- Vecinos de Valdoria (Fases A–E + rediseño chino): ciudad construida en la escena con arquitectura tradicional china (casas encaladas de 1 a 4 pisos con tejado curvo gris azulado, palacio de dos aleros con salón del trono jugable, puerta-torre norte, puente de piedra, puesto con tejadillo curvo, farolillos rojos y linternas de piedra), puertas, farolillos de 4 estados, ventanas, vecinos por horario, clic/Enter, zona segura, saludos propios, 6 misiones de casa y 7 vecinos de conversación con 2 temas cada uno, minimapa en el HUD, diario de misiones e interiores de las 12 casas y salón del trono del palacio con arquitectura china (columnas rojas, celosías, fogón de ladrillo, cama con dosel, 博古架, trono dorado y farolillos) con residentes visibles según `valdoria_state`, diálogo/misiones dentro y salida por puerta/Enter/Esc/clic, y en el salón del trono del palacio 4 palaciegos con diálogo y temas y 7 objetos examinables (solo aviso, sin recoger). Los interiores son locales (cada jugador ve el suyo, sin otros jugadores dentro), con colisiones solo en planta, sin objetos recogibles ni guardado de posición interior; `sealed` solo forzado (datos con `sealed_until_stage` 0). El diario no fija ni filtra misiones; el minimapa no muestra criaturas ni otros jugadores. Nombres provisionales para la familia Lin y la pareja del puente. Fases A–E cerradas.
- Efectos pixel-art (pixelfx): arte de terceros (MIT © 2026 Patch y Hugo Duprez) integrado como hojas; revisado con capturas, sin medición de rendimiento en equipos lentos; el respaldo a las hojas antiguas solo cubre impacto y humo.
- El camino del clic y las luces de área se revisaron con capturas en ventana real; no se midió el rendimiento de la rejilla de navegación en equipos lentos y en red el cliente sigue moviéndose con `walk()` y la validación del anfitrión.
- Pasos y efectos del personaje (Fases A–E): verificado con contadores, propiedades y pico real del bus SFX en WASAPI, sin escucha humana del balance.
- Modo invitado (`--join` sin `--user`): solo para pruebas, sin cuenta ni guardado; se retirará en la versión final. El cursor nuevo y el arreglo de clics se probaron con `test_ui`, sondas y una captura real de cliente invitado; el cursor no se revisó a ojo dentro de una ventana viva con ratón físico.
- Ámbar es un guía local básico: sigue al jugador, da consejos y señala Torvald o Grendar; no combate, no interactúa con objetos y no se sincroniza por red (cada jugador ve solo el suyo). Sus consejos y objetivos cubren la misión actual «La amenaza de Grendar».
- Animaciones de ataque y golpe de criaturas: derivadas de la pose de reposo por desplazamiento y escala, sin fotogramas dibujados a mano ni arma en movimiento.
- Música y ambiente implementados con **marcadores WAV** (20–24 s de música, 8–10 s de ambiente, 5/3 s de stingers, 7 motivos de 1,68 s); faltan los OGG finales de 2–4 min a 44,1 kHz con bucle sin silencio y la escucha humana del balance (el sistema cae al marcador mientras falte el OGG).
- Fase 3 en versión mínima: 2 NPC fijos sin horarios, 1 misión no repetible y 1 tienda; desde la Fase 5 las misiones y el inventario sí se guardan en local para un jugador y el anfitrión.
- Fase 4 en versión mínima: solo experiencia y niveles; sin clases, profesiones, fabricación ni reputación (el comercio entre jugadores es una versión mínima de la Fase 5). El nivel y la XP se guardan desde la Fase 5.
- Fase 5 en versión mínima: guardado persistente en SQLite (un jugador y anfitrión; clientes con cuenta en el anfitrión/servidor), chat global y de grupo, grupos de hasta 4 jugadores, validación de movimiento en el anfitrión, comercio seguro 1 a 1 (objetos de mochila no equipados y Aureus) y servidor dedicado sin ventana (`--server`). Las cuentas y el login quedaron ampliados en la Fase A (PBKDF2, bloqueo, recuperación, RPC protegidas; siguen sin DTLS —ENet en claro con aviso—), las pantallas de acceso y menú están desde la Fase B y los invitados de prueba siguen sin persistencia (modo temporal que se retirará en la versión final). No guarda la posición en el mundo, el estado del mundo/criaturas ni los intercambios en curso si cae el servidor; el perfil local depende del nombre (`--name`).
- En red, el anfitrión lleva un espejo de la mochila vendible de cada cliente (`remote_bags`) que suma botín y compras confirmados y resta ventas; no conoce los objetos equipados, así que un cliente modificado podría vender una vez un objeto equipado que hubiera obtenido sin perderlo. En la compra, el hueco se resuelve con confirmación del cliente y reembolso. El comercio seguro valida cada oferta contra ese espejo y el monedero del anfitrión.
- El equipo de los jugadores remotos no se dibuja (solo su aspecto).
- IA de criaturas sin navegación ni colisiones.
- Anticheat limitado: el anfitrión valida velocidad (12,5 m/s con margen), suelo pisable, `town.blocked` en el punto de llegada y teletransportes solo por `c2s_warp`, pero no comprueba la trayectoria intermedia; el cliente sigue declarando sus estadísticas con topes.
- Verificado en ventana real el 22 de diciembre de 2026 con teclado y ratón inyectados: Fase 2 (`tools/live_check.gd`, 39/39: animaciones, polvo, cadáver, ventana de botín y los 13 sonidos), Fase 3 (`tools/live_npc_check.gd`, 40/40: diálogo, misión, tienda, historias, 10 sonidos y capturas revisadas), Fase 4 (`tools/live_levelup_check.gd`, 16/16: HUD con nivel y barra de XP, ventana de personaje con nivel, ventana de subida de nivel, cierre con clic y Esc, tope de nivel máximo; capturas revisadas), Fase 5 (`tools/live_save_check.gd`, 16/16 en dos procesos: guardado al cerrar y carga con nivel 2, 18 XP, 150 Aureus, inventario, daga equipada, misión activa y aspecto; capturas revisadas) y cliente de red con ventana real (`tools/live_net_check.gd`, 37/37: teletransporte al punto 1, caminata legal hasta Torvald, anfitrión visible, diálogo, misión, compra y venta validados, chat global y de grupo, y comercio seguro con ventana: oferta de daga del anfitrión, 10 Aureus ofrecidos con clic en +10, confirmación y cierre; capturas 39–40 revisadas). El servidor dedicado se verificó en arranque real (`--headless -- --server`) y con la prueba de 2 procesos `tools/test_server.gd` (13/13 y 10/10). También se verificó con 2 clientes de ventana real a la vez (`tools/live_two_clients_check.gd`: host 16/16, ClienteA 20/20, ClienteB 21/21). Tras la Fase A (22/12/2026) se verificó en headless con `tools/test_auth.gd` (123 comprobaciones en 4 procesos: autenticación, bloqueo, recuperación, sesión duplicada/takeover, RPC sin autenticar, versión distinta y persistencia), `test_systems.gd` 224/224, `test_net.gd` 108/108 + 158/158, `test_server.gd` 13/13 + 10/10 y `test_save.gd` 8/8 + 12/12. Tras la Fase B (22/12/2026) se verificaron `tools/test_ui.gd` (lógica 106/106, red registro 22/22 y login 14/14) y las regresiones de Fase A, con capturas reales revisadas de menú, servidor, login, registro, recuperación, clave y opciones. Tras la Fase B de Vecinos de Valdoria (24/12/2026) se verificaron `tools/test_npc.gd` 145/145, `test_systems.gd` 244/244, `test_net.gd` 108/108 + 158/158 y una prueba temporal de 2 procesos (host 8/8 + cliente 13/13) con capturas reales revisadas de día, tarde, noche, ventana de vecino y farolillo sellado. Faltan escucha humana, ratón físico real y dos PCs distintas; las pruebas de red usan dos o tres procesos locales.
- El build de Windows/Linux se genera con normalidad en GitHub Actions, pero no se ha descargado ni ejecutado el artefacto resultante.

## No implementado
- Base de datos compartida de servidor, TLS, amigos, canales privados, registro de intercambios, reconexión, servicio de sistema para el servidor dedicado y gestión de la cuenta dentro de la partida (cambio de contraseña o baja).
- Más NPC, tiendas y misiones en juego (secundarias, cooperativas, dinámicas), misiones persistentes y horarios de NPC: los 13 vecinos de Valdoria ya tienen casa, horario, puerta, farolillo y presencia en la escena desde la Fase B, saludos, misiones y temas de conversación desde la Fase C, minimapa en el HUD y diario de misiones desde la Fase D, e interiores de sus casas desde la Fase E (locales, sin otros jugadores dentro).
- Clases, profesiones, fabricación, reputación y facciones.
- Historia de Kaelen, Vaelor y Zareth; los siete Vínculos; mazmorras, santuarios, jefes de región y las demás regiones.

---

# 29. FÁBRICA DE ASSETS (ASSET FACTORY) — PROPUESTA

Estado: **propuesta recibida el 23/12/2026; auditoría Fase 0 entregada el 26/12/2026 (`docs/ASSET_FACTORY_AUDITORIA_FASE_0.md`), pendiente de aprobación explícita. Nada implementado todavía.** El documento completo está en `docs/ASSET_FACTORY_MASTER.md`; las reglas permanentes para agentes, en `AGENTS.md`.

## Objetivo

Fábrica de assets independiente del gameplay que genera, procesa, valida, documenta y prepara recursos coherentes con la dirección artística HD-2D de AETHERION (personajes, criaturas, entornos, objetos, VFX, UI y variantes) sin poner en riesgo los sistemas actuales. La prioridad es un pipeline pequeño que consiga **un asset completo, consistente, validado e importable en Godot**; después se amplía por familias.

## Principios

1. Preservar el juego existente: no reescribir sistemas, escenas ni archivos funcionales.
2. Inspeccionar antes de actuar; separar arte de gameplay.
3. No sobrescribir originales; `art/source/` es inmutable.
4. Aprobación humana obligatoria: ningún asset pasa a producción automáticamente.
5. Reproducibilidad: guardar prompts, seeds, modelos, workflows y parámetros.
6. Validación automatizada (dimensiones, transparencia, frames, pivotes, nombres, manifiesto, duplicados, preview).
7. Escalado gradual (primero un personaje y un workflow ligero).
8. No inventar configuraciones: ni IDs de nodos, ni nombres de modelos, ni endpoints de ComfyUI sin comprobar.
9. Control de costes: sin modelos enormes ni servicios de pago antes de validar el benchmark.

## Arquitectura

- **Freebuff CLI** (agente interactivo): analiza el repositorio, diseña la arquitectura, escribe código y documentación, prepara workflows y revisa resultados; no es el motor de generación ni una cola automática.
- **Skills del proyecto** en `.agents/skills/`: `art-director`, `generate-character`, `generate-environment`, `generate-items`, `generate-vfx` y `asset-qa` (instrucciones especializadas, no trabajadores autónomos).
- **Python Asset Factory** en `tools/asset_factory/`: cliente de la API de ComfyUI (HTTP `/prompt`, WebSocket `/ws`, historial y cola), gestor de workflows, procesamiento de imagen, spritesheets, validador, manifiestos, importador y pruebas.
- **ComfyUI local** como motor de generación (API real y workflows exportados y probados), **Pillow** para procesos deterministas y **Blender** opcional para geometría, escenarios, props, cámaras y renders HD-2D.
- **Godot 4.8** sigue siendo el motor del juego: la fábrica solo prepara recursos para importar; no cambia escenas ni scripts de gameplay.

## Estructura adaptada al repositorio real

El proyecto Godot ya existente es `game/` (no se crea un directorio `godot/` ni se mueve nada). La estructura propuesta, una vez aprobada la Fase 1, es:

- `art/art_bible/` y `art/references/`: reglas y referencias visuales aprobadas.
- `art/source/<familia>/` (`characters`, `creatures`, `environments`, `items`, `vfx`, `ui`): resultados originales, nunca se sobrescriben.
- `art/processed/`: recursos limpiados, recortados o ensamblados; regenerables.
- `art/approved/`: solo assets aprobados por una persona.
- `art/manifests/`: manifiestos JSON de cada asset, sincronizados.
- `tools/asset_factory/`: `main.py`, `config/`, `comfy_client.py`, `workflow_manager.py`, `processor.py`, `spritesheet.py`, `validator.py`, `manifest.py`, `importer.py`, `workflows/` y `tests/`.
- `.agents/skills/<nombre>/SKILL.md`: las seis skills del proyecto.
- En la raíz, cuando se aprueben como entregables: `ART_DIRECTION.md`, `FACTORY_ARCHITECTURE.md`, `ASSET_PIPELINE.md`, `MODEL_COMPATIBILITY.md` y `ASSET_SCHEMA.json`.
- Entorno Python local `.venv` (Python 3.11+ con Pillow, Requests y WebSocket Client); pesos de modelos, cachés y temporales grandes fuera de Git (`.gitignore`).
- Configuración local de la fábrica en `tools/asset_factory/config/` (host y puerto de ComfyUI, rutas y tiempos), sin secretos.

## Fases

- **Fase 0 — Auditoría** (sin tocar gameplay): estructura, Godot, convenciones de sprites y animación, sistemas protegidos, `.gitignore`, Python y ComfyUI. Entregable: informe y propuesta adaptada; **requiere aprobación** antes de seguir.
- **Fase 1 — Esqueleto**: estructura mínima, entorno virtual, Pillow/Requests/WebSocket Client, configuración local, comprobación de conexión con ComfyUI, envío de un workflow real de prueba y guardado del resultado en `art/source/`; pruebas básicas.
- **Fase 2 — Procesamiento y QA**: procesar sin tocar el original, preview, validación de formato/dimensiones/alfa, manifiesto e informe QA en `pending_review`.
- **Fase 3 — Personaje de prueba (Forest Guardian)**: concepto y silueta aprobados, cuatro direcciones (N, S, E, O), idle y walk, pivotes, spritesheets, manifiesto, QA y revisión humana; importación en una escena de prueba aislada de Godot. Attack, hit y death esperan a que idle y walk funcionen.
- **Fase 4 — Ampliación**: NPC, criaturas, enemigos, items, props, tilesets, VFX, UI y entornos, una familia por vez con el mismo QA.
- **Fase 5 — Automatización avanzada**: cola de trabajos, versionado de workflows, comparación de variantes, tablero local, lotes limitados, informes de coste/tiempo y revisión visual, siempre con aprobación humana.

## Aceptación de la primera versión

Comprueba ComfyUI activo; envía un workflow exportado y probado; recupera el resultado; guarda el original sin sobrescribirlo; procesa una imagen; crea un manifiesto válido; valida dimensiones y transparencia; produce preview; construye un spritesheet de prueba; emite un informe QA; mantiene `pending_review`; no modifica gameplay ni escenas existentes; y el primer personaje se ve bien en una escena aislada de Godot.

## Convenciones actuales de arte que debe respetar

- Celdas pixel-art de 32 px: aspecto y equipo a pie en hojas de 14 columnas × 8 filas (448×256); montado con celdas de 48 px (672×384).
- Héroes y criaturas con 8 filas de dirección (S, SE, E, NE, N, NW, W, SW): `hero_sheet.png` tiene 10 columnas (320×256); las criaturas tienen 20 columnas (640×256): reposo 0–1, caminar 2–5, correr 6–9, muerte 10–13, ataque 14–17 y golpe 18–19.
- Pivote en los pies, filtro NEAREST e importación con `tools/Godot_v4.8-stable_win64_console.exe --headless --import --path game`.
