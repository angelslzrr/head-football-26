# Reporte de Estado — Head Football 26

> **Fecha de auditoría:** 2026-12-30  
> **Versión del motor / stack:** Godot **4.6** (`Godot.NET.Sdk/4.6.3`) · **.NET 8.0** (`net8.0`, condicional `net9.0` para Android) · Renderer **GL Compatibility**  
> **Alcance:** Auditoría completa en modo solo lectura de `scripts/`, `escenas/`, `data/`, `img/`, `audios/`, `themes/`, `fonts/`, `docs/`, `project.godot` y `HeadFootball.csproj`.

---

## 1. Resumen de lo implementado y funcionando

El proyecto cuenta con **42 scripts C#**, **8 escenas `.tscn`**, **1 tema global**, **3 fuentes**, **6 audios `.wav`** y **416 imágenes** en `img/`. La base arquitectónica está bien separada, limpia y es altamente escalable.

### Fase 1 — Gameplay y Cancha (`scripts/Cancha/`, `escenas/cancha.tscn`, `escenas/futbolista.tscn`)

- **Jugador (`Futbolista.cs` — `CharacterBody2D`):**
  - Jerarquía modular con cabeza (`CircleShape2D`), torso/camiseta (`RectangleShape2D`) y pie/chimpún articulado (`Area2D` rotatorio hasta `90°`, con `VelocidadSubida = 600` y `VelocidadBajada = 450`).
  - Movimiento horizontal, salto con gravedad personalizada (`Gravedad = 950`, `FuerzaSalto = 450`) y tope anti-rebote vertical extremo.
  - Resolución de colisión personalizada contra el balón (`RigidBody2D`): distingue aterrizaje sobre la pelota (evita rebotes infinitos hacia arriba) de choques laterales/frontales.
  - Mecánica de patada con `SensibilidadVerticalPatada = 1.8`, `ElevacionMinima = 0.2`, combinación con la velocidad del jugador e `ImpulsoMaximoColision = 900`.
- **Balón (`Pelota.cs` — `RigidBody2D`):**
  - `mass = 0.7`, `continuous_cd = 2`, `PhysicsMaterial` (`friction = 0.5`, `bounce = 0.55`).
  - Tope de velocidad máxima (`1400`) aplicado en `_IntegrateForces` para evitar fallos cinemáticos.
  - Sonido de rebote (`AudioStreamPlayer2D`) con variación aleatoria de `PitchScale` (`0.9`–`1.1`) cuando supera `UmbralVelocidad = 200`.
- **Inteligencia Artificial (`FutbolistaIA.cs : Futbolista`):**
  - Reutiliza el cuerpo físico y las colisiones sobrescribiendo los métodos virtuales de input (`ObtenerDireccion`, `ObtenerSaltar`, `ObtenerPatear`).
  - Predicción cinemática parabólica de la trayectoria de la pelota (`PredecirPosicionPelota`).
  - Máquina de estados (`Perseguir`, `Saltar`, `Patear`, `Defender`) con modo **pánico defensivo** (evita autogoles), **zonificación** anti-congelamiento, repliegue conservador si va ganando y compromiso de patada (`DuracionCompromisoPatada = 0.2s`).
  - Dificultad escalada dinámicamente según `StarRating` (`0.5` a `5.0`): tiempo de reacción (`0.35s`–`0.03s`), margen de error de predicción (`70`–`0` px), probabilidad de fallo de salto (`0.35`–`0.02`) y alcance de patada.
- **Ciclo de partido, HUD, pausa y audio (`Cancha.cs`, `Hud.cs`, `GameManager.cs`, `MenuPausaController.cs`):**
  - Temporizador regresivo por defecto en **45 s** (vs 60 s indicados en el PRD).
  - Detección de goles mediante `Area2D` en ambas porterías, pausa momentánea con cinemática (`1.5s`), grito de gol con fade-out y reposición segura del balón mediante `PhysicsServer2D.BodySetState`.
  - **Gol de Oro** funcional en fases de eliminación empatadas (incluyendo cálculo de marcador global acumulado en llaves de ida y vuelta).
  - Inyección dinámica de banderas, códigos FIFA, sprites de cabeza/camiseta/chimpún y dificultad de IA cuando el partido viene del modo torneo (`PuenteTorneo`).
  - Menú de pausa (`process_mode = 3`) activable por `Escape` (`ui_cancel`) o botón en pantalla, con sanción automática de **Walkover 0-3** si el jugador abandona un partido oficial de eliminatoria.
  - Sistema de audio completo: silbato inicial/final, grito de gol, murmullo de estadio, rebote y música global (`MusicaGlobal.tscn`) con control de volumen persistente en `user://configuracion.cfg`.

### Fase 2 — Sistema de Torneos, UI y Persistencia (`scripts/Torneo/`, `scripts/Data/`, `scripts/Managers/`, `scripts/UI/`)

- **Arquitectura modular y desacoplada:**
  - Generadores polimórficos (`IGeneradorFormato`): `GeneradorRoundRobin`, `GeneradorGrupos` (con bombos por ranking FIFA y soporte para ida/vuelta o ronda única, mejores segundos y reparto interno por grupo) y `GeneradorEliminacion` (llaves a partido único o ida y vuelta con global y avance de rondas).
  - Renderizadores polimórficos (`IRenderizadorFase` + `RenderizadorFactory`): `RenderizadorRoundRobin`, `RenderizadorGrupos` y `RenderizadorEliminacion` (árbol visual de llaves), apoyados en `UiTorneoHelper` y `ZonasClasificacionHelper`.
  - Fuente de verdad única para regiones implementadas (`RepositorioFormatos.TodasLasRegiones`) y modelos de datos POCO serializables en `scripts/Data/`.
- **5 de 6 confederaciones implementadas (153 selecciones activas en eliminatorias):**
  - **CONMEBOL (`"Sudamérica"`):** 10 equipos · Round-Robin ida y vuelta (18 jornadas) · 6 directos + 1 repechaje.
  - **OFC (`"Oceania"`):** 11 equipos · 3 fases: Ronda 1 (play-in 4 peores) → Ronda 2 (2 grupos de 4) → Ronda 3 (semifinales y final; campeón directo, subcampeón repechaje).
  - **CONCACAF (`"Norte y Centroamérica"`):** 32 equipos (excluye correctamente a los 3 anfitriones CAN/USA/MEX) · 3 fases: Ronda 1 (play-in ida y vuelta 4 peores) → Ronda 2 (6 grupos de 5) → Ronda 3 (3 grupos de 4 ida y vuelta; 3 líderes directos + 2 mejores segundos a repechaje).
  - **CAF (`"África"`):** 54 equipos (incluye Eritrea) · 2 fases: Ronda 1 (9 grupos de 6 ida y vuelta) → Ronda 2 (play-offs entre los 4 mejores segundos ordenados por Ranking FIFA para 1 plaza de repechaje).
  - **AFC (`"Asia"`):** 46 equipos · Las 5 rondas del formato FIFA 2026: Ronda 1 (play-in ida y vuelta 20 peores) → Ronda 2 (9 grupos de 4 ida y vuelta) → Ronda 3 (3 grupos de 6 ida y vuelta; 2 directos + 2 a R4 por grupo) → Ronda 4 (2 grupos de 3 a una vuelta; 1 directo + 1 a R5 por grupo) → Ronda 5 (repechaje asiático ida y vuelta).
- **Motor de simulación y ranking:**
  - `SimulationEngine.cs` utiliza muestreo de **Poisson** ponderado por `StarRating` + ventaja de localía (`+0.15`), y desempata eliminatorias empatadas por posición en Ranking FIFA.
  - `RankingFifaProvider.cs` lee `res://data/ranking_fifa.txt` (211 selecciones). **El 100% (153/153) de los equipos en `RepositorioEquipos.cs` coinciden con el archivo de ranking sin errores.**
- **Pantallas de UI implementadas:**
  - `MainMenu.tscn`: navegación principal, control de volumen flotante persistente y overlay automático de *"Partida en curso"* (Continuar / Nuevo campeonato).
  - `SelectionMenu.tscn`: filtro por las 6 confederaciones, grilla dinámica de tarjetas con animación hover, mapa silueta de fondo, bandera, estrellas y preview del jugador armado por capas.
  - `TournamentHub.tscn`: panel del jugador, tablas con zonas verde (directo) y azul (repechaje), fixture con tarjeta *"Tu próximo partido"*, dropdown de historial de fases, detección de eliminación / clasificación directa, simulación de jornada o resto del torneo.
  - `GlobalHub.tscn` (*"Resto del Mundo"*): al terminar la eliminatoria del jugador, `TournamentHubController` simula automáticamente todas las demás regiones implementadas y permite explorar sus fases y clasificados directos.
- **Persistencia JSON (`GestorGuardado.cs`):**
  - Guarda y carga `TournamentState` en `user://torneo_guardado.json` con control de versión de esquema (`VersionActual = 3`) y validación contra JSON corrupto o incompleto.

---

## 2. Qué falta según el PRD (priorizado + criterio práctico)

### Crítico (bloquea el bucle completo del producto)

1. **Completar assets de AFC e implementar UEFA (55 países FIFA / 54 en eliminatoria real):**
   - Sin UEFA faltan **16 plazas** del Mundial y el botón *"Europa"* en `SelectionMenu` muestra pantalla vacía.
   - En AFC la lógica de las 5 rondas ya está hecha, pero faltan **40 cabezones** y **46 camisetas** en disco (y enlazar los 6 cabezones ya dibujados).
2. **Registrar a los 3 anfitriones de CONCACAF (Canadá, Estados Unidos y México):**
   - Sus 3 banderas, 3 cabezones y 3 camisetas **ya existen** en `img/*/concacaf/`, pero no están registrados en `RepositorioEquipos.cs` ni añadidos automáticamente a `ClasificadosDirectoAlMundial`.
3. **Implementar la Fase Final del Mundial de 48 selecciones:**
   - Según el PRD: 12 grupos de 4 (clasifican 2 primeros + 8 mejores terceros) → Dieciseisavos (32) → Octavos (16) → Cuartos (8) → Semifinales (4) → Tercer Puesto y Final.
   - Hoy la campaña termina al cerrar la eliminatoria regional y habilitar *"Ver resto del mundo"*.
4. **Cerrar el flujo de "Partido Rápido":**
   - Hoy, si `PartidoDeTorneo == false`, al llegar el reloj a `0:00`, `Hud.cs` establece `PartidoTerminado = true` y **no muestra pantalla de resultado ni vuelve al menú**. Además, `MenuPausaController.cs` bloquea `Escape` cuando `PartidoTerminado == true` (solo se puede salir pulsando el botón gráfico `BtnPausa`), y los equipos siempre son Perú vs Argentina hardcodeados en `cancha.tscn`.

### Importante (mejora coherencia, calidad y UX)

1. **Torneo de Repesca Intercontinental FIFA (6 equipos → 2 plazas):**
   - Permite cerrar matemáticamente los 48 clasificados (43 directos + 3 anfitriones + 2 repesca).
   - *Observación práctica:* se puede implementar primero una versión simple (2 llaves de 3 o cruces por ranking) o simular esas 2 plazas de manera provisoria mientras se construye el Mundial de 48.
2. **Notificación y seguimiento de Repechaje para todas las regiones:**
   - `TournamentHubController.DetectarYMostrarRepechaje()` hoy solo revisa `if (_estado.Region != "Oceania") return;`.
3. **Escalado de ventana y pequeños ajustes de UX:**
   - Falta configurar `window/stretch/mode="canvas_items"` y `aspect="keep"` en `project.godot`.
   - Falta un botón *"Volver"* en `SelectionMenu.tscn` y el nodo `Fondo` no tiene `anchors_preset = 15`.
   - `TournamentHubController.CargarPanelJugador()` solo carga mapas para `"Sudamérica"` y `"Oceania"` (faltan `"Norte y Centroamérica"` y `"África"`, cuyos PNG ya existen, además de crear `mapaAfc.png` y `mapaUefa.png`).
4. **Atributos físicos diferenciados por selección (`SpeedMultiplier`, `JumpForceMultiplier`, `KickPowerMultiplier` del PRD):**
   - *Observación práctica:* hoy solo existe `StarRating` (afecta IA y simulación). **No es obligatorio implementarlo**; en juegos arcade estilo *Head Soccer*, mantener físicas iguales evita que jugar con selecciones débiles se sienta torpe. Si se agrega, conviene que sea una variación muy sutil (±5%–10%) o descartarlo explícitamente.

### Opcional (evaluar según dirección del proyecto)

1. **Configuración de perfil (`UC-01` del PRD) y múltiples slots de guardado:**
   - *Observación práctica:* un sistema de perfiles completo suele ser innecesario para un juego casual/arcade. En cambio, tener 2–3 slots de guardado sí podría ser útil en el futuro.
2. **Soporte de mando (gamepad) y 2 jugadores locales (PvP):**
   - Mencionado brevemente en el PRD; hoy `project.godot` solo mapea flechas + Espacio. Buen añadido de rejugabilidad en escritorio, pero secundario frente a completar el Mundial.
3. **Duración configurable del partido (45 s vs 60 s del PRD):**
   - Hoy está en `45 s`, un ritmo ágil y adecuado para partidos arcade. Ofrecer selector `45s / 60s / 90s` en ajustes es un extra deseable, no prioritario.
4. **Liga de Naciones de la UEFA (4 plazas extra del play-off de 16):**
   - *Observación práctica:* replicar la Nations League entera no compensa el esfuerzo. Para mantener diversión y fidelidad razonable, basta completar el play-off europeo de 16 equipos con los 12 segundos + los 4 mejores terceros (o mejor ranking FIFA).

---

## 3. Inventario de assets en `img/` (y nota de `audios/`)

**Total en `img/`:** **416 archivos** (**21.4 MB** en disco, excluyendo `.import`/`.uid`).

### Cobertura por confederación

| Confederación | Banderas | Cabezones | Camisetas | En `RepositorioEquipos` | Estado |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **CONMEBOL** | 10 | 10 | 10 | 10 | 100% completo |
| **OFC** | 11 | 11 | 11 | 11 | 100% completo |
| **CONCACAF** | 35 | 35 | 35 | 32 (+3 anfitriones en disco) | 100% completo (`CAN`, `USA`, `MEX` listos para el Mundial) |
| **CAF** | 54 | 54 | 54 | 54 | 100% completo |
| **AFC** | 46 | **6** | **0** | 46 (92 rutas faltantes) | Faltan **40 cabezones** y **46 camisetas** |
| **UEFA** | **0** | **0** | **0** | 0 | Faltan **55 países FIFA** (54 si se excluye Rusia) |
| **Total FIFA (211)** | **156 / 211** | **116 / 211** | **110 / 211** | **153 / 211** | Faltan 55 banderas, 95 cabezones y 101 camisetas |

### Detalle de países faltantes

- **CONCACAF en disco pero fuera de `RepositorioEquipos` (anfitriones Mundial 2026):** Canadá (`CAN`), Estados Unidos (`USA`), México (`MEX`).
- **AFC (`46` selecciones):**
  - *6 cabezones ya dibujados en `img/cabezones/afc/` (pendientes de enlazar en `RepositorioEquipos.cs`):* Qatar (`cabezon_Afif_Qat.png`), Uzbekistán (`cabezon_Khusanov_Uzb.png`), Japón (`cabezon_Kubo_Jpn.png`), Corea del Sur (`cabezon_Son_Kor.png`), Australia (`cabezon_Souttar_Aus.png`), Irán (`cabezon_Taremi_Irn.png`).
  - *3 con jugador asignado en `docs/Nombres de los jugadores dibujados en el juego.txt`, sin PNG aún:* Irak (`IRQ` — Aymen Hussein), Arabia Saudita (`KSA` — Salem Al-Dawsari), Jordania (`JOR` — Mousa Al-Tamari).
  - *37 sin jugador asignado ni PNG:* Emiratos Árabes Unidos (`UAE`), Omán (`OMA`), Siria (`SYR`), RP China (`CHN`), Bahréin (`BHR`), Tailandia (`THA`), Palestina (`PLE`), Vietnam (`VIE`), Tayikistán (`TJK`), Kirguistán (`KGZ`), Líbano (`LBN`), Indonesia (`IDN`), Corea del Norte (`PRK`), Kuwait (`KUW`), Filipinas (`PHI`), Malasia (`MAS`), India (`IND`), Turkmenistán (`TKM`), Yemen (`YEM`), Singapur (`SGP`), Hong Kong (`HKG`), Myanmar (`MYA`), Afganistán (`AFG`), Maldivas (`MDV`), China Taipéi (`TPE`), Camboya (`CAM`), Nepal (`NEP`), Bangladesh (`BAN`), Laos (`LAO`), Sri Lanka (`SRI`), Mongolia (`MNG`), Bután (`BHU`), Macao (`MAC`), Brunéi Darusalam (`BRU`), Pakistán (`PAK`), Timor Oriental (`TLS`), Guam (`GUM`).
  - *Camisetas AFC:* faltan las **46**.
- **UEFA (`55` países FIFA sin assets ni código):**
  Albania (`ALB`), Alemania (`GER`), Andorra (`AND`), Armenia (`ARM`), Austria (`AUT`), Azerbaiyán (`AZE`), Bélgica (`BEL`), Bielorrusia (`BLR`), Bosnia y Herzegovina (`BIH`), Bulgaria (`BUL`), Chipre (`CYP`), Croacia (`CRO`), Dinamarca (`DEN`), Escocia (`SCO`), Eslovaquia (`SVK`), Eslovenia (`SVN`), España (`ESP`), Estonia (`EST`), Finlandia (`FIN`), Francia (`FRA`), Gales (`WAL`), Georgia (`GEO`), Gibraltar (`GIB`), Grecia (`GRE`), Hungría (`HUN`), Inglaterra (`ENG`), Irlanda (`IRL`), Irlanda del Norte (`NIR`), Islandia (`ISL`), Islas Feroe (`FRO`), Israel (`ISR`), Italia (`ITA`), Kazajistán (`KAZ`), Kosovo (`KOS`), Letonia (`LVA`), Liechtenstein (`LIE`), Lituania (`LTU`), Luxemburgo (`LUX`), Macedonia del Norte (`MKD`), Malta (`MLT`), Moldavia (`MDA`), Montenegro (`MNE`), Noruega (`NOR`), Países Bajos (`NED`), Polonia (`POL`), Portugal (`POR`), República Checa (`CZE`), Rumania (`ROU`), Rusia (`RUS`), San Marino (`SMR`), Serbia (`SRB`), Suecia (`SWE`), Suiza (`SUI`), Turquía (`TUR`), Ucrania (`UKR`).

### Otros assets en `img/`

- **`img/chimpunes/` (15 archivos, 2.65 MB):** `chimpun1.png`–`chimpun15.png`, todos `497×481 px`.
- **`img/mapas/` (4 archivos, 0.46 MB):** `mapaConmebol.png` (`236×350`), `mapaOfc.png` (`444×500`), `mapaConcacaf.png` (`463×500`), `mapaCaf.png` (`900×1186`). Faltan `mapaAfc.png` y `mapaUefa.png`.
- **`img/porterias/` (2 archivos, 0.20 MB):** `PorteriaIzquierda.png` y `PorteriaDerecha.png`, ambos `223×600 px`.
- **Raíz `img/` (13 archivos, 1.96 MB):** `fondo_cancha.png` y `Fondo_Menus.png` (`1280×720`), `logo_hf26.png` (`300×300`), `trionda_pelota.png` (`200×200`), `fondoMarcadorMundial2026.png` (`500×58`), `botonVolumen*.png` (`70×70`, 3), `botonPausa*.png` (`40×41`, 3), `estrellaCompleta.png` y `estrellaMitad.png` (`20×19`, 2).

### Patrones visuales, tamaños y nomenclatura

| Categoría | Patrón de nombre | Dimensión estándar | Consistencia |
| :--- | :--- | :---: | :--- |
| Banderas | `bandera_<PaisPascalCaseSinTildes>.png` | `100×67 px` | 156/156 (100%) |
| Cabezones | `cabezon_<Apellido>_<FifaCodeCapitalizado>.png` | `241×250 px` | 115/116 (**1 excepción**) |
| Camisetas | `camiseta_<PaisPascalCaseSinTildes>.png` | `300×273 px` | 110/110 (100%) |

- **Excepción detectada:** `img/cabezones/concacaf/cabezon_Charles-Cook_Grn.png` mide **`265×250 px`** (24 px más ancho que el estándar `241×250`).
- **Nota de peso en `audios/`:** los 6 archivos `.wav` sin comprimir suman **13.1 MB** (`audioMurmulloEstadio.wav`: **8.64 MB**, `audioFondoMusical.wav`: **2.78 MB**, `audioSilbatoFinal.wav`: 0.70 MB, `audioGol.wav`: 0.67 MB, `audioSilbatoInicial.wav`: 0.28 MB, `audioRebotePelota.wav`: 0.04 MB). Conviene convertir música y ambiente a **`.ogg`** antes de distribuir.

---

## 4. Riesgos técnicos detectados y viabilidad de exportación Web

### Stack exacto detectado

- **Motor:** Godot `4.6` (`config/features=PackedStringArray("4.6", "C#", "GL Compatibility")`)
- **SDK .NET:** `Godot.NET.Sdk/4.6.3`
- **TargetFramework:** `net8.0` (y `net9.0` condicional cuando `GodotTargetPlatform == 'android'`)
- **Renderer:** `gl_compatibility` (con `d3d12` declarado como driver Windows)
- **Export presets:** **No existe `export_presets.cfg`** todavía en el repositorio.

### Riesgos técnicos en código y escenas

1. **Alto — `RepositorioEquipos.BuscarEquipo()` sin caché:**
   - Cada llamada construye desde cero las 5 listas (153 equipos), vuelve a llamar `GD.Load<Texture2D>` para cientos de texturas, re-aleatoriza los chimpunes y emite **~92 `GD.PrintErr`** por los assets faltantes de AFC (`cabezon_generico.png` y camisetas AFC inexistentes).
2. **Alto — Métodos `async void` sin validar nodos tras `await` (`Cancha.cs` y `Hud.cs`):**
   - Si el jugador pausa y abandona el partido durante el `CreateTimer(1.5f)` tras un gol o el `CreateTimer(4f)` tras el pitazo final, la continuación del método puede ejecutarse sobre nodos ya liberados (`ObjectDisposedException`) o provocar un cambio de escena inesperado.
3. **Medio — Bloqueo al finalizar "Partido Rápido":**
   - `Hud.cs` marca `PartidoTerminado = true` y detiene el reloj sin ofrecer navegación ni resumen cuando `!PartidoDeTorneo`. En paralelo, `MenuPausaController._Process()` ignora `ui_cancel` cuando `PartidoTerminado == true`.
4. **Medio — Viewport sin `stretch/mode` en `project.godot`:**
   - Está fijado en `1280×720` sin `window/stretch/mode="canvas_items"` ni `aspect="keep"`; al redimensionar o usar pantallas con otra relación de aspecto la escena puede recortarse o desalinearse.
5. **Bajo — Inconsistencias menores y deuda técnica:**
   - `SelectionMenu.tscn`: falta botón *Volver* y el nodo `Fondo` no usa `anchors_preset = 15`.
   - `cancha.tscn`: `Bandera2` no tiene `stretch_mode = 5` (a diferencia de `Bandera1`).
   - `TournamentHubController.CargarPanelJugador()`: solo mapea mapas de CONMEBOL y OFC (omite CONCACAF y CAF).
   - Clave de región `"Oceania"` sin tilde (inconsistente frente a `"Sudamérica"` y `"África"`).
   - Duplicación menor de lógica: `TournamentHubController.SimularRestoDelTorneo()` duplica `GestorTorneo.SimularTorneoCompleto()`, y `DibujarEstrellas()` se repite en `SelectionMenuController` y `TournamentHubController`.
   - `TournamentState.FaseActual` es una propiedad calculada sin `[JsonIgnore]`: `System.Text.Json` la serializa redundantemente dentro de `torneo_guardado.json`.
   - Peso total actual en `img/` + `audios/` = **34.5 MB** sin contar UEFA ni binarios del motor.

### Viabilidad actual de exportación a Web (HTML5) para monetización

> **Conclusión directa: Actualmente NO es viable exportar este proyecto a Web de forma oficial ni estable para producción.**

- **Causa principal:** El juego está desarrollado en **Godot 4.6.3 con C# (.NET 8)**. En las versiones estables de Godot 4 (incluida la 4.6), el editor **no soporta de forma oficial la exportación Web/HTML5 para proyectos C#**. Aunque existe un prototipo oficial en progreso (**PR `#106125`**, *"[.NET] Add web export support"*), todavía requiere compilaciones experimentales, toolchain `wasm-tools`, ajustes estrictos de coincidencia de `TargetFramework`/SIMD/threading y presenta limitaciones de globalización — no es apto aún para lanzar un juego comercial o subirlo a portales de monetización.
- **Factores secundarios para Web:** incluso resolviendo el soporte C#, antes de publicar en portales como **Poki** o **CrazyGames** habría que:
  - Comprimir los **13.1 MB** de `.wav` a `.ogg` y optimizar texturas (el paquete total actual ya ronda 34.5 MB solo en assets antes de agregar UEFA y el runtime WASM).
  - Adaptar `GetTree().Quit()` (sin efecto en navegadores), políticas de autoplay de audio en Web y el `stretch/mode` del viewport.
  - Integrar los SDK JS de anuncios mediante `JavaScriptBridge`.

#### Opciones realistas para monetizar

| Opción | Viabilidad | Pros | Contras / Esfuerzo |
| :--- | :---: | :--- | :--- |
| **A. Migrar scripts a GDScript (si el objetivo es Web)** | Alta | Exportación HTML5 oficial y ligera; ideal para Poki, CrazyGames o web propia con ads. Se reutilizan las 8 escenas `.tscn`, tema, fuentes y los 416+ assets. | Reescribir los 42 scripts C# (arquitectura ya resuelta y limpia, esfuerzo moderado). |
| **B. Mantener C# y publicar en Desktop / Android** | Alta | Cero reescritura; `net8.0` (Windows/Linux/macOS) y `net9.0` (Android) ya están configurados en `HeadFootball.csproj`. Monetizable en itch.io, Steam o Google Play (AdMob/IAP). | Renuncia temporalmente a la distribución instantánea en navegador. |
| **C. Esperar soporte oficial `.NET Web Export`** | Baja (corto plazo) | Conserva el código C# actual. | Sin fecha estable garantizada; la descarga inicial WASM+.NET seguirá siendo más pesada que GDScript. |
