# CONTEXTO DEL PROYECTO "ABYSS PEAK" (traspaso entre chats)

> Fuente de verdad = el repositorio de GitHub. Este documento resume TODO lo decidido y hecho hasta ahora.
> Estado a 25-oct-2026. Idioma de trabajo: espanol.

## 1. Personas, proyecto y enlaces

- Usuario: Diego Alberto Rodriguez Vazquez (matricula 230505), IDGS 10-C, Universidad Tecnologica de Aguascalientes.
- Materia: Creacion de videojuegos. Profesor: Roberto Correa Bravo. El PDF del GDD ("Parcial 1 - Actividad 1", 11-sep-2026) esta en el proyecto.
- Nombre en el GDD: "Abyssal Echoes" (plataformas 2D de accion/soulslike). Nombre del proyecto Godot y carpeta: "Abyss Peak" / `abyss-peak`.
- Ruta local: `C:\Users\Diego\Documents\MyGamesProjects\abyss-peak`
- Repositorio GitHub: [text](https://github.com/GamerTheKiller037/abyss-peak.git)
- Referencia visual: videos de TikTok del autor @ansejeo ("ASCII MMORPG"): ASCII a color, caracteres de DISTINTO TAMANO segun profundidad/relevancia (lejanos pequenos y cercanos grandes), pasto/agua con reflejos, HUD nitido encima, siluetas muy legibles.
- Concepto: parasito de sombra que asciende desde la fosa abisal poseyendo cascarones de crustaceos para llegar a la superficie. Estetica Hollow Knight + ASCII.

## 2. Reglas de trabajo que el usuario exige (instrucciones del proyecto)

1. GDScript 4.x con tipado estatico estricto (`var x: float`, `func f(d: float) -> void`).
2. Arquitectura modular por nodos; configurar colisiones/capas/senales POR CODIGO en `_ready()` cuando se pueda; no romper el autoload `InGameData` ni los `@export` existentes.
3. Explicar cada cambio de forma directa y practica. El usuario pide MUCHO detalle paso a paso en lo que debe hacer manualmente en el editor (no dar nada por sabido; se declara "medio menso" en Godot).
4. Enemigos: grupo `"enemigos"`, metodo `recibir_dano(cantidad: int) -> void`, uso de `InGameData`.
5. Direccion de arte: post-proceso ASCII (shader 2D sobre ColorRect en CanvasLayer), colores y PointLight2D conservados; capas de profundidad estilo Hollow Knight; enemigos marinos humanizados, erguidos tipo guerrero.
6. Progresion: Nivel 0 Tutorial (Refugio en Ruinas, estilo Dark Souls 1), Nivel 1 El Abismo (exploracion oscura), Nivel 2 Bosque de Algas (plataformeo tecnico, 2do cascaron), Nivel 3 La Superficie (combate, 3er cascaron, jefe final).

## 3. Tecnica

- Godot 4.7.2 stable, renderer GL Compatibility (D3D12 en Windows). Viewport 426x240, ventana 1280x720, stretch `canvas_items`, scale_mode `integer`, filtro de textura por defecto `Nearest`.
- Capas fisicas: 1 Suelo, 2 Pared, 3 Interactuable, 4 Enemigos (damage), 5 Ataque Jugador, 6 Jugador. Valores de bit: 1,2,4,8,16,32.
  - Jugador: layer 32, mask 3. HitboxDamage mask 8. HitboxPared mask 2. AreaAtaque layer 16, mask 8.
  - Enemigos: layer 8, mask 1. Pickups y consumibles: mask 32. Proyectil oscuro del jugador: mask 11 (1+2+8).
  - TileSet generado por codigo: bloques solidos en capa 1 y 2 (escalables), cristal solo capa 1 (no se escala), plataformas one-way solo capa 1.
- Input Map real: derecha=D, izquierda=A, saltar=Espacio, arriba=W, abajo=S, dash=clic derecho, atacar=clic izquierdo, interactuar=E, cast (magia)=Shift.
- Fisica del salto (gravedad 980): parasito -220 (~1.5 bloques), cascarones -300 (~2.9 bloques), doble salto ~5.7. Bloque = 16 px.

## 4. Sistema de formas (cascarones) - HECHO y funcionando

`scripts/forma_stats.gd` (class FormaStats) define: Parasito (vida 70, sin mana, sin ataque), Cascaron 1 (100 vida, 50 esencia, espada+magia, luz), Cascaron 2 (130, 75, doble salto + pared, sin luz), Cascaron 3 (160, 100, todo, luz). Dano espada 10/14/18, magia 25/32/40.

- `scripts/in_game_data.gd` (autoload): vida, vida_max, estamina (regen 20/s tras 0.8 s), esencia (solo sube con consumibles), forma_actual, dash_cooldown/can_dash, senales `updateUI`, `personaje_hurt`, `forma_cambiada`, `reiniciar_partida()`.
- `escenas/personajes/personaje_worm/personaje_worm.gd` (class PersonajeWorm): E recoge/suelta cascaron (intercambio, el cascaron conserva su mana), espada 4 direcciones (W/S prioridad vertical), magia con Shift (25 esencia + 20 estamina), dash 25 estamina, pared 6 estamina/s, coyote, timers (sin await en el bucle fisico). Variables que usan otros scripts: `_muerto`, `_can_damage_jugador`, const `DANO_ENEMIGO=10`, `cascaron_cercano`, `forma`, `stats`, `velocity`.
- `scripts/cascaron_pickup.gd`, `consumible.gd` (vida/esencia), `proyectil_oscuro.gd`, `ui_controler.gd` (HUD: 3 barras Range, colores, cooldown del dash; el cooldown del dash vive aqui, por eso toda escena de HUD necesita un TextureProgressBar de dash).
- `scripts/unlock_habilidades.gd` y `escenas/habilidades/*` son OBSOLETOS (las habilidades las decide la forma).
- `escenas/enemigos/nivel1/enemy_basic.*` es el enemigo antiguo; reemplazado por el sistema nuevo.

## 5. Render ASCII - HECHO

- `shaders/ascii_post.gdshader`: lee `hint_screen_texture`, celdas de 6 px de pantalla, glifos 5x5 codificados en enteros (. : \* o & 8 @ #) elegidos por luminancia, color de la zona conservado, parpadeo, uniforms (cell_size, ascii_strength, brightness, color_lift, background_mix, contrast, dark_cutoff, shimmer, tint).
- `scripts/ascii_post.gd` + `escenas/efectos/ascii_post.tscn` (CanvasLayer 1, F9 activa/desactiva). HUD en CanvasLayer 2 y mensajes en CanvasLayer 3 quedan nitidos encima.
- `escenas/efectos/burbujas_ambiente.tscn` (CPUParticles2D).
- Lecciones de exposicion: las texturas deben ser claras y la oscuridad la pone el `CanvasModulate`; luces con `FACTOR_LUZ=1.6` y escala x0.6.

## 6. Niveles y enemigos (pasos 2 y 3) - HECHO, probado en sandbox y por el usuario ("se ve bien")

Todo se genera por codigo. Coordenadas en CELDAS de 16 px; "pie" = borde inferior de la celda.

- `scripts/niveles/generador_tiles.gd`: TileSet + fisica + 18 tiles dibujados pixel a pixel con paleta; `textura_luz()`.
- `mapa_nivel.gd`: cuadricula + API (`rellenar`, `vaciar`, `plataforma`, `escalera_zigzag`, `puente`, `pared_falsa`, `columna_fondo`, `spawn_jugador`, `cascaron`, `consumible`, `enemigo`, `jefe`, `antorcha`, `luz`, `portal`, `pista`, `corriente`, `arena`).
- `nivel_base.gd` (class NivelBase): construye capas (fondo lejano con Parallax2D z-20, fondo z-5, terreno z0 con colision, frente z11), decoracion automatica por estilo, entidades, camara con limites, CanvasModulate, ASCII, HUD, mensajes/pistas, respawn por muerte, caida fuera del mapa, F1-F4 saltan de nivel (solo debug).
- `portal_nivel.gd` (sellado hasta morir el jefe), `corriente_agua.gd`, `arena_oleadas.gd` (barreras + oleadas + recompensa).
- `nivel_00_tutorial.gd` (80x56), `nivel_01_abismo.gd` (88x72), `nivel_02_algas.gd` (96x80), `nivel_03_superficie.gd` (88x72) y sus `.tscn` en `escenas/niveles/`. `escenas/ui/hud_ascii.tscn`.
- Garantias verificadas: rutas alcanzables con el cascaron correspondiente (BFS + bot fisico: chimenea de pared del nivel 2 se sube en ~3 s).
- Enemigos (`scripts/enemigos/`): `titere_marino.gd` (siluetas Polygon2D + animacion por codigo; formas: cangrejo, pez, tiburon, tortuga, calamar, medusa, gusano), `catalogo_enemigos.gd` (20 enemigos: 3 basicos + 2 minijefes por zona; se edita aqui el balance), `enemigo_marino.gd` (IA: patrulla, embestida, flotante, tirador, saltador), `mini_jefe.gd` (patrones: embestir/saltar/rafaga/radial, fase 2 al 50%), `proyectil_enemigo.gd`.
- Dano a jugador via `EnemigoMarino.danar_jugador()` (usa el cooldown/muerte del propio personaje; extra sobre 10 se resta aparte). Contacto fisico = 10 por el HitboxDamage del personaje.

## 7. Problemas conocidos / pendientes tecnicos

- En `personaje.tscn` el CollisionShape2D hijo de `AreaAtaque` debe estar en posicion (0,0) (estaba en (-2,13)); verificar.
- No existe sistema de guardado ni menu principal; "Cargar partida" requiere disenar SaveGame.
- Al morir: se recarga el nivel y `reiniciar_partida()` vuelve a parasito.
- Herramientas MCP del usuario: Godot MCP (`get_project_info`, `list_projects` funcionan; `create_scene` FALLA por bug de JSON/comillas en Windows); filesystem MCP: lectura OK, crear archivos NUEVOS OK, editar archivos EXISTENTES rechazado ("was replaced while it was being opened"), y a veces deja de estar disponible a mitad de turno. Plan B: entregar zip/archivos y que el usuario copie.
- Entorno de validacion que SI funciona en el sandbox de Claude: descargar Godot 4.7.2 (`github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`), proyecto replica con stubs, `--headless` para pruebas de logica y `xvfb-run ... --rendering-driver opengl3 --resolution 1280x720` para capturas con el shader real. Conviene repetirlo antes de entregar cambios.

## 8. PETICIONES NUEVAS DEL USUARIO (por hacer, en este orden sugerido)

1. Enemigos mas aterradores, estilo Lovecraft (hoy se ven caricaturescos): siluetas asimetricas, extremidades largas y desproporcionadas, mas ojos, tentaculos, texturas rotas, paletas oscuras con ojos luminosos, movimientos lentos/inquietantes (espasmos, arrastre), tamanos que impongan. Mantener postura "guerrera" y catalogo/IA actuales.
2. Siluetas y caminos legibles: el jugador se pierde en que puede pisar. Bordes/brillo en la cara superior de suelos y plataformas, contorno de entidades, contraste fondo vs terreno.
3. ASCII con caracteres de DIFERENTE TAMANO: fondo lejano = glifos pequenos, cercano = grandes; cosas relevantes (jugador, enemigos, pickups, plataformas) con glifos distintos. (Idea: render por capas/SubViewports con distinto cell_size o mascara de importancia, y composicion.)
4. ASCII "HD" sin look pixelado ni sensacion de pocos FPS: probar physics interpolation (Project Settings > Physics > Common > Physics Interpolation), no activar snap 2D a pixel, scale_mode `fractional`, rejilla del shader anclada al mundo o sub-celda para que los glifos no "naden" al moverse, tamanos de celda menores. Posible falso 3D (parallax, niebla de profundidad, escala de glifos por profundidad).
5. Mas vida en el entorno: animaciones y efectos (particulas ambientales, polvo/plancton, gotas, balanceo de algas, rayos de luz animados, cardumenes de fondo, niebla, causticas, camara con sway, screen shake/hit-stop).
6. El jugador toma la apariencia del cascaron al equiparlo (hoy el gusano no cambia). Sin spritesheets: usar el sistema de titeres procedurales o `frames_por_forma`.
7. Menu principal: Nuevo juego, Cargar partida, Opciones (audio, video, ASCII on/off y tamano de celda, pantalla completa), Salir. Requiere SaveGame (nivel, forma, vida, esencia, cascarones, progreso).
8. Proyectil oscuro pulido con particulas y efectos reales (nucleo brillante, estela, carga al lanzar, impacto, luz, shake), no solo shader.

## 9. Decisiones tomadas (no reabrir sin motivo)

- Las habilidades las determina la FORMA, no pickups de desbloqueo. Parasito no ataca ni usa magia; todos los cascarones atacan y lanzan magia.
- Cada cascaron conserva su propio mana al soltarse; uno nuevo viene con mana lleno. Vida compartida y recortada al maximo de la forma.
- El cristal no es escalable; las plataformas finas son one-way.
- Los enemigos son siluetas procedurales (el usuario no tiene arte); reemplazables por spritesheets despues.
- El HUD y los textos NO pasan por el ASCII.
- Calidad: nada se entrega sin probar en Godot headless/xvfb; las rutas de nivel se verifican con BFS y bots.

## 10. Preferencias de comunicacion

- Espanol. Directo, con pasos numerados y nombres exactos de menus/nodos de Godot. Avisar con claridad que se hizo y que se probo, y que NO se pudo probar. Confirmar archivos creados/modificados por paso.
