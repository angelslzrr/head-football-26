class_name TeamData
extends Resource
## Recurso personalizado de Godot (Resource) que define la entidad de un equipo.
## Centraliza toda la data estática y los assets visuales (sprites, banderas).

@export var team_name: String = ""
@export var region: String = ""
@export var flag_texture: Texture2D

## Código estándar de 3 letras de la FIFA para asegurar compatibilidad en marcadores.
@export var fifa_code: String = ""

## Define la fuerza del equipo (0.5 a 5.0). Utilizado por el motor de simulación y la IA.
@export var star_rating: float = 1.0

# --- Assets para el Gameplay 2D ---
@export var cabeza_texture: Texture2D
@export var camiseta_texture: Texture2D
@export var chimpun_texture: Texture2D
