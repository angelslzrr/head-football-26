# Contexto del Proyecto — Head Football 26

Guía compacta de referencia rápida para entender la arquitectura, escenas, flujo de datos y convenciones del proyecto en segundos.

---

## 1. Ficha técnica rápida

| Campo | Valor |
| :--- | :--- |
| **Motor** | Godot `4.6` (`Godot.NET.Sdk/4.6.3`) |
| **Lenguaje / Runtime** | C# · `.NET 8.0` (`net9.0` condicional para Android) |
| **Renderer** | `gl_compatibility` (driver Windows: `d3d12`) |
| **Resolución base** | `1280×720` (pendiente configurar `window/stretch/mode`) |
| **Escena principal** | `res://escenas/UI/MainMenu.tscn` (`uid://dl6ff3vlpw7vv`) |
| **Tema global** | `res://themes/theme_principal.tres` |
| **Inputs (`project.godot`)** | `mover_izquierda` (`←`), `mover_derecha` (`→`), `saltar` (`↑`), `patear` (`Espacio`) |
| **Guardado usuario** | `user://torneo_guardado.json` (esquema `v3`) · `user://configuracion.cfg` (audio) |
| **Export presets** | Sin `export_presets.cfg` · Exportación Web no soportada en Godot 4.6 C# estable |

---

## 2. Estructura de carpetas

```text
head-football/
├── project.godot              # Configuración, autoloads, inputs, tema global
├── HeadFootball.csproj        # Godot.NET.Sdk/4.6.3, net8.0 / net9.0 (Android)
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
└── scripts/                   # 42 archivos C#
    ├── Cancha/                # Cancha, Futbolista, FutbolistaIA, Hud, Pelota
    ├── Data/                  # Modelos POCO + TeamData (Resource) + TipoFormato (enum)
    ├── Managers/              # Autoloads: GameManager, GestorGuardado, PuenteTorneo
    ├── Torneo/                # GestorTorneo, RepositorioEquipos/Formatos, SimulationEngine, etc.
    │   ├── Formatos/          # IGeneradorFormato + RoundRobin, Grupos, Eliminacion
    │   └── ui/                # IRenderizadorFase + Factory + 3 renderizadores + UiTorneoHelper
    └── UI/                    # Controladores de las 5 escenas en escenas/UI/
```

---

## 3. Autoloads (Singletons en `project.godot`)

| Autoload | Script / Escena | Responsabilidad |
| :--- | :--- | :--- |
| `GameManager` | `scripts/Managers/GameManager.cs` | Estado efímero del partido actual (`GolesEquipo1`, `GolesEquipo2`, `JuegoPausado`, `PartidoTerminado`) y señal `GolAnotado(int equipo)`. |
| `GestorGuardado` | `scripts/Managers/GestorGuardado.cs` | Lee/escribe `TournamentState` como JSON en `user://torneo_guardado.json` con validación de versión (`VersionActual = 3`). |
| `PuenteTorneo` | `scripts/Managers/PuenteTorneo.cs` | DTO en memoria que conecta `TournamentHub` ↔ `cancha.tscn` (flag `PartidoDeTorneo`, equipos, localía, eliminación, ida/vuelta y goles previos globales, resultado final). |
| `MusicaGlobal` | `escenas/MusicaGlobal.tscn` | `AudioStreamPlayer` global para menús; `Cancha._Ready()` lo detiene al iniciar partido y los menús lo reanudan. |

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

- **Estado raíz (`TournamentState`):** guarda equipo y región del jugador, `Fases` (`List<FaseTorneo>`), `FaseActualIndice`, flags de avance (`JugadorEliminado`, `JugadorClasificoDirecto`, `RepechajeMostrado`, `MundoSimulado`), `ClasificadosDirectoAlMundial` y `RestoDelMundo` (`List<EliminatoriaRegion>`).
- **Configuración de regiones:**
  - `RepositorioFormatos.cs`: define fases y reglas de cada confederación. `TodasLasRegiones` es la única fuente de verdad usada por `TournamentHubController` al simular el resto del mundo.
  - `RepositorioEquipos.cs`: construye instancias `TeamData` con rutas a `img/`, `FifaCode` y `StarRating` calculado a partir de `RankingFifaProvider` (`res://data/ranking_fifa.txt`).
- **Lógica de competición (`GestorTorneo.cs`):**
  - Delega generación, registro de resultados, completitud y clasificados a `IGeneradorFormato` (`GeneradorRoundRobin`, `GeneradorGrupos`, `GeneradorEliminacion`).
  - Simula partidos IA con `SimulationEngine.SimularPartido()` (distribución de Poisson ponderada por `StarRating` + ventaja de localía).
  - Usa `GeneradorFixture.cs` para calendarios Round-Robin ida y vuelta (o una vuelta con balance de localías en grupos impares).
- **Presentación UI:**
  - `TournamentHubController` y `GlobalHubController` usan `RenderizadorFactory.ObtenerRenderizador(fase.Tipo)` → `IRenderizadorFase` para dibujar tablas, fixtures y llaves dinámicamente.
  - `ZonasClasificacionHelper` determina qué equipos se pintan en verde (clasificación directa) y azul (repechaje).
  - `UiTorneoHelper` centraliza estilos, filas, encabezados y animaciones escalonadas.

---

## 6. Convenciones críticas (evitan bugs)

- **Lados de cancha y mapeo de goles:**
  - **Derecha (`Jugador1` humano):** `X = 946`, `DireccionJugador = -1`, marcador **`GolesEquipo2`**, nodos `NombreEquipo2` / `Bandera2`.
  - **Izquierda (`Rival` IA):** `X = 334`, `DireccionJugador = 1`, marcador **`GolesEquipo1`**, nodos `NombreEquipo1` / `Bandera1`, espejado con `rotation = π` y `scale = (1.8, -1.8)`.
  - Al volver de un partido, `Hud.cs` llama `PuenteTorneo.GuardarResultado(GolesEquipo2, GolesEquipo1)` (orden: goles jugador, goles rival).
- **Claves exactas de región (sensibles a tildes/mayúsculas):**
  - `"Sudamérica"`, `"Oceanía"` (**con tilde** en GDScript; los guardados JSON v3 heredados de C# con `"Oceania"` se normalizan automáticamente al cargar en `TournamentState.from_dict()` y `EliminatoriaRegion.from_dict()`), `"Norte y Centroamérica"`, `"África"`, `"Asia"` (pendiente `"Europa"`).
- **Nomenclatura y dimensiones estándar de assets en `img/`:**
  - Banderas: `img/banderas/<conf>/bandera_<PaisPascalCaseSinTildes>.png` (`100×67 px`).
  - Cabezones: `img/cabezones/<conf>/cabezon_<Apellido>_<FifaCodeCapitalizado>.png` (`241×250 px`).
  - Camisetas: `img/camisetas/<conf>/camiseta_<PaisPascalCaseSinTildes>.png` (`300×273 px`).
  - Chimpunes: `img/chimpunes/chimpun<1-15>.png` (`497×481 px`).
- **Cambios en guardado:** si se modifica la estructura de `TournamentState` de forma incompatible, incrementar `GestorGuardado.VersionActual` (actualmente `3`).
- **Checklist para añadir una confederación (ej. UEFA):**
  1. Agregar PNG en `img/banderas/<conf>/`, `img/cabezones/<conf>/` y `img/camisetas/<conf>/`.
  2. Agregar `ObtenerEquipos<Conf>()` y enlazarlo en `ObtenerEquiposPorRegion()` y `BuscarEquipo()` en `RepositorioEquipos.cs`.
  3. Agregar `ObtenerFormato<Conf>()`, enlazarlo en `ObtenerFormatoPorRegion()` y añadir la clave a `TodasLasRegiones` en `RepositorioFormatos.cs`.
  4. Verificar que todos los nombres coincidan (tras quitar tildes y minúsculas) con `data/ranking_fifa.txt`.
  5. Agregar el mapa silueta en `img/mapas/` y mapearlo en `SelectionMenuController.ActualizarMapaRegion()` y `TournamentHubController.CargarPanelJugador()`.
