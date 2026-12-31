class_name TipoFormato
extends RefCounted
## Define el formato competitivo de una fase del torneo.
## Es el "selector" que le dice al resto del sistema qué generador usar.
## Los valores enteros coinciden con el enum C# para mantener compatibilidad JSON v3.

enum {
	ROUND_ROBIN = 0,
	GRUPOS = 1,
	ELIMINACION = 2,
}
