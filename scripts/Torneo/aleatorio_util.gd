class_name AleatorioUtil
extends RefCounted
## Utilidad de barajado aleatorio (Fisher-Yates) para sorteos y calendarios.


static func mezclar(lista: Array) -> void:
	for i: int in range(lista.size() - 1, 0, -1):
		var j: int = randi_range(0, i)
		var temp: Variant = lista[i]
		lista[i] = lista[j]
		lista[j] = temp
