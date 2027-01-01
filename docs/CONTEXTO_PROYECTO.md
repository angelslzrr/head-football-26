# Contexto del Proyecto — Head Football 26

Guía compacta de referencia rápida para entender la arquitectura, escenas, flujo de datos y convenciones del proyecto en segundos.

---

## 1. Ficha técnica rápida

| Campo | Valor |
| :--- | :--- |
| **Motor** | Godot `4.6` (`gl_compatibility`) |
| **Lenguaje / Runtime** | **GDScript** (100% libre de C#/.NET) |
| **Renderer** | `gl_compatibility` (driver Windows: `d3d12`) |
| **Resolución base** | `1280×720` (`window/stretch/mode="canvas_items"`, `aspect="keep"`) |
| **Escena principal** | `res://escenas/UI/MainMenu.tscn` (`uid://dl6ff3vlpw7vv`) |
| **Tema global** | `res://themes/theme_principal.tres` |
| **Inputs (`project.godot`)** | `mover_izquierda` (`←`), `mover_derecha` (`→`), `saltar` (`↑`), `patear` (`Espacio`) |
| **Guardado usuario** | `user://torneo_guardado.json` (esquema `v3`) · `user://configuracion.cfg` (audio) |
| **Export presets** | Sin `export_presets.cfg` · Exportación Web/HTML5 soportada oficialmente en Godot 4.6 GDScript |

---

## 2. Estructura de carpetas

```text
head-football/
├── project.godot              # Configuración, autoloads, inputs, tema global, stretch mode
├── data/
│   └── ranking_fifa.txt       # 211 selecciones ordenadas (base para bombos y StarRating)
├── docs/                      # PRD, códigos FIFA, lista de jugadores y reportes
├── audios/                    # 6 .wav (música, estadio, silbatos, gol, rebote)
├── fonts/                     # NotoSans-Black, NotoSans-Medium, Roboto-Black
├── themes/                    # theme_principal.tres (verde oscuro + acento dorado)
├── img/
│   ├── banderas/<conf>/       # 100×67 px   (afc, caf, concacaf, conmebol, ofc)
│   ├── cabezones/<conf>/      # 241×250 px  (afc parcial: 6; falta uefa)
│   ├── camisetas/<conf>/      # 300×273 px  (falta afc y uefa)
│   ├── chimpunes/             # 497×481 px  (chimpun1..15.png)
│   ├── mapas/                 # Siluetas de región (conmebol, ofc, concacaf, caf)
│   └── porterias/             # PorteriaIzquierda.png, PorteriaDerecha.png (223×600)
├── escenas/
│   ├── cancha.tscn            # Gameplay 2D principal (incluye HUD y MenuPausa)
│   ├── futbolista.tscn        # Prefab CharacterBody2D (cabeza, camiseta, chimpún)
│   ├── MusicaGlobal.tscn      # Autoload de música para menús
│   └── UI/                    # MainMenu, SelectionMenu, TournamentHub, GlobalHub, MenuPausa
└── scripts/                   # 41 archivos GDScript (snake_case.gd)
    ├── Cancha/                # cancha, futbolista, futbolista_ia, hud, pelota
    ├── Data/                  # Modelos RefCounted (JSON v3) + TeamData (Resource) + TipoFormato
    ├── Managers/              # Autoloads: game_manager, gestor_guardado, puente_torneo
    ├── Torneo/                # gestor_torneo, repositorio_equipos/formatos, simulation_engine, etc.
    │   ├── Formatos/          # GeneradorFormato + round_robin, grupos, eliminacion
    │   └── ui/                # RenderizadorFase + factory + 3 renderizadores + ui_torneo_helper
    └── UI/                    # Controladores de las 5 escenas en escenas/UI/
```

---

## 3. Autoloads (Singletons en `project.godot`)

| Autoload | Script / Escena | Responsabilidad |
| :--- | :--- | :--- |
| `GameManager` | `scripts/Managers/game_manager.gd` | Estado efímero del partido actual (`goles_equipo_1`, `goles_equipo_2`, `juego_pausado`, `partido_terminado`) y señal `gol_anotado(equipo: int)`. |
| `GestorGuardado` | `scripts/Managers/gestor_guardado.gd` | Lee/escribe `TournamentState` como JSON v3 en `user://torneo_guardado.json` con validación de versión (`VERSION_ACTUAL := 3`). |
| `PuenteTorneo` | `scripts/Managers/puente_torneo.gd` | DTO en memoria que conecta `TournamentHub` ↔ `cancha.tscn` (flag `partido_de_torneo`, equipos, localía, eliminación, ida/vuelta y goles previos globales, resultado final). |
| `MusicaGlobal` | `escenas/MusicaGlobal.tscn` | `AudioStreamPlayer` global para menús; `cancha.gd` lo detiene al iniciar partido y los menús lo reanudan. |

---

## 4. Flujo de escenas y datos

```mermaid
flowchart LR
    MM["MainMenu.tscn"] -->|"Partido Rápido"| C["cancha.tscn (+ HUD + MenuPausa)"]
    MM -->|"Mundial 2026 (nuevo)"| SM["SelectionMenu.tscn"]
    SM -->|"Guarda TournamentState"| TH["TournamentHub.tscn"]
    MM -->|"Mundial 2026 (continuar)"| TH
    TH -->|"PuenteTorneo.IniciarPartidoDeTorneo"| C
    C -->|"PuenteTorneo.GuardarResultado (fin o Walkover 0-3)"| TH
    TH -->|"Al finalizar eliminatoria"| GH["GlobalHub.tscn (Resto del Mundo)"]
    GH -->|"Volver"| TH
```

---

## 5. Arquitectura del sistema de torneos

- **Estado raíz (`TournamentState`):** guarda equipo y región del jugador, `fases` (`Array[FaseTorneo]`), `fase_actual_indice`, flags de avance (`jugador_eliminado`, `jugador_clasifico_directo`, `repechaje_mostrado`, `mundo_simulado`), `clasificados_directo_al_mundial` y `resto_del_mundo` (`Array[EliminatoriaRegion]`).
- **Configuración de regiones:**
  - `repositorio_formatos.gd`: define fases y reglas de cada confederación. `TODAS_LAS_REGIONES` es la única fuente de verdad usada por `TournamentHubController` al simular el resto del mundo.
  - `repositorio_equipos.gd`: construye y cachea instancias `TeamData` con rutas a `img/`, `fifa_code` y `star_rating` calculado a partir de `RankingFifaProvider` (`res://data/ranking_fifa.txt`).
- **Lógica de competición (`gestor_torneo.gd`):**
  - Delega generación, registro de resultados, completitud y clasificados a `GeneradorFormato` (`GeneradorRoundRobin`, `GeneradorGrupos`, `GeneradorEliminacion`).
  - Simula partidos IA con `SimulationEngine.simular_partido()` (distribución de Poisson ponderada por `star_rating` + ventaja de localía).
  - Usa `generador_fixture.gd` para calendarios Round-Robin ida y vuelta (o una vuelta con balance de localías en grupos impares).
- **Presentación UI:**
  - `TournamentHubController` y `GlobalHubController` usan `RenderizadorFactory.obtener_renderizador(fase.tipo)` → `RenderizadorFase` para dibujar tablas, fixtures y llaves dinámicamente.
  - `ZonasClasificacionHelper` determina qué equipos se pintan en verde (clasificación directa) y azul (repechaje).
  - `UiTorneoHelper` centraliza estilos, filas, encabezados, estrellas, mapas regionales y animaciones escalonadas.

---

## 6. Convenciones críticas (evitan bugs)

- **Lados de cancha y mapeo de goles:**
  - **Derecha (`Jugador1` humano):** `X = 946`, `direccion_jugador = -1`, marcador **`goles_equipo_2`**, nodos `NombreEquipo2` / `Bandera2`.
  - **Izquierda (`Rival` IA):** `X = 334`, `direccion_jugador = 1`, marcador **`goles_equipo_1`**, nodos `NombreEquipo1` / `Bandera1`, espejado con `rotation = π` y `scale = (1.8, -1.8)`.
  - Al volver de un partido, `hud.gd` llama `PuenteTorneo.guardar_resultado(goles_equipo_2, goles_equipo_1)` (orden: goles jugador, goles rival).
- **Claves exactas de región (sensibles a tildes/mayúsculas):**
  - `"Sudamérica"`, `"Oceanía"` (**con tilde** en GDScript; los guardados JSON v3 heredados de C# con `"Oceania"` se normalizan automáticamente al cargar en `TournamentState.from_dict()` y `EliminatoriaRegion.from_dict()`), `"Norte y Centroamérica"`, `"África"`, `"Asia"` (pendiente `"Europa"`).
- **Nomenclatura y dimensiones estándar de assets en `img/`:**
  - Banderas: `img/banderas/<conf>/bandera_<PaisPascalCaseSinTildes>.png` (`100×67 px`).
  - Cabezones: `img/cabezones/<conf>/cabezon_<Apellido>_<FifaCodeCapitalizado>.png` (`241×250 px`).
  - Camisetas: `img/camisetas/<conf>/camiseta_<PaisPascalCaseSinTildes>.png` (`300×273 px`).
  - Chimpunes: `img/chimpunes/chimpun<1-15>.png` (`497×481 px`).
- **Cambios en guardado:** si se modifica la estructura de `TournamentState` de forma incompatible, incrementar `GestorGuardado.VERSION_ACTUAL` (actualmente `3`).
- **Checklist para añadir una confederación (ej. UEFA):**
  1. Agregar PNG en `img/banderas/<conf>/`, `img/cabezones/<conf>/` y `img/camisetas/<conf>/`.
  2. Agregar `_definiciones_<conf>()` y enlazarlo en `obtener_equipos_por_region()` en `repositorio_equipos.gd`.
  3. Agregar `obtener_formato_<conf>()`, enlazarlo en `obtener_formato_por_region()` y añadir la clave a `TODAS_LAS_REGIONES` en `repositorio_formatos.gd`.
  4. Verificar que todos los nombres coincidan (tras quitar tildes y minúsculas) con `data/ranking_fifa.txt`.
  5. Agregar el mapa silueta `mapa<Conf>.png` en `img/mapas/` (ya mapeado para `Asia` y `Europa` en `UiTorneoHelper.obtener_textura_mapa_region()`).
