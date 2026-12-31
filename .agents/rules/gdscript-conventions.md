---
trigger: always_on
description: Convenciones de GDScript 4.6, contrato JSON v3 y ruta local de Godot headless para la migración de Head Football 26.
---

# Convenciones GDScript y Migración — Head Football 26

## 1. Convenciones de nombres y estilo (GDScript 4.6)

- **Archivos `.gd`:** `snake_case.gd` (p. ej. `tournament_state.gd`, `game_manager.gd`). Evita problemas de sensibilidad a mayúsculas/minúsculas en Web/Emscripten.
- **Indentación:** tabs (estándar oficial de Godot 4).
- **Clases globales (`class_name`):** `PascalCase` (p. ej. `TournamentState`, `FaseTorneo`, `TeamData`).
- **Autoloads (`scripts/Managers/`):** **sin `class_name`** y sin `static var Instance` (el Autoload ya es el singleton global directo en GDScript).
- **Variables, propiedades, métodos y señales:** `snake_case` (p. ej. `goles_equipo_1`, `anotar_gol()`, `gol_anotado`).
- **Parámetros que sombrean propiedades:** prefijo `p_` (p. ej. `func guardar_resultado(p_goles_jugador: int, p_goles_rival: int)`).
- **Miembros privados:** prefijo `_snake_case` (p. ej. `_leer_version_sin_deserializar_todo()`).
- **Constantes y valores de `enum`:** `CONSTANT_CASE` (p. ej. `RUTA_GUARDADO`, `VERSION_ACTUAL`, `TipoFormato.ROUND_ROBIN`).
- **Tipado estático estricto:** usar tipos explícitos y arrays tipados (`Array[T]`), y anotar `: Variant` al leer de `Dictionary` o JSON.

## 2. Contrato de persistencia JSON v3 (`user://torneo_guardado.json`)

- **Claves JSON:** mantener **`PascalCase` exacto** dentro de `to_dict()` y `from_dict()` para compatibilidad total con guardados v3 generados por C#.
- **Propiedades calculadas:** **nunca** serializarlas en `to_dict()` (p. ej. `FaseActual`, `DiferenciaGoles`, `Puntos`, `Jugado`, `GolesGlobalLocal`, `GolesGlobalVisitante`). En `from_dict()` ignorarlas si vienen en un JSON v3 antiguo.
- **Conversión numérica y protección `null`:** `JSON.parse()` devuelve números como `float` en GDScript; convertir enteros explícitamente con `int(...)` validando tipo (`is int or is float`), y proteger strings/bools contra valores `null`.

## 3. Verificación headless con Godot 4.6

- **Ejecutable consola:** `"C:\Users\Angel Salazar\Desktop\Godot_v4.6.3-stable_mono_win64\Godot_v4.6.3-stable_mono_win64_console.exe"`
- **Aislamiento durante la coexistencia `.cs` + `.gd`:** ejecutar las pruebas headless (`--import` y `--script`) en un proyecto temporal/scratch aislado para:
  - No modificar `.godot/` ni `project.godot` del repositorio antes del switch.
  - No sobrescribir el `user://torneo_guardado.json` real del usuario.
  - Evitar el conflicto temporal entre `[GlobalClass] TeamData` en `TeamData.cs` y `class_name TeamData` en `team_data.gd`.
