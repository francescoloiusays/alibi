class_name Nucleo
extends RefCounted
## Trova la spiegazione piu' corta: quali dichiarazioni, insieme, escludono tutti i mondi dati.
## Una dichiarazione e' {id, valore}: "l'affermazione id e' vera/falsa".


static func filtra(archivio: Archivio, mondi: PackedInt32Array, id: String, valore: bool) -> PackedInt32Array:
	var tabella: PackedByteArray = archivio.tabelle[id]
	var cercato := 1 if valore else 0
	var esito := PackedInt32Array()
	for m in mondi:
		if tabella[m] == cercato:
			esito.append(m)
	return esito


## Restituisce gli indici (nell'elenco dato) del gruppo minimo. Vuoto se i mondi non si svuotano.
static func minimo(archivio: Archivio, mondi: PackedInt32Array, dichiarazioni: Array) -> Array[int]:
	var resti: Array[PackedInt32Array] = []
	for i in dichiarazioni.size():
		var resto := filtra(archivio, mondi, dichiarazioni[i].id, dichiarazioni[i].valore)
		if resto.is_empty():
			return [i]
		resti.append(resto)
	for i in dichiarazioni.size():
		for j in range(i + 1, dichiarazioni.size()):
			if filtra(archivio, resti[i], dichiarazioni[j].id, dichiarazioni[j].valore).is_empty():
				return [i, j]
	return _sfoltisci(archivio, mondi, dichiarazioni)


## Oltre le due frasi: toglie una dichiarazione alla volta finche' ognuna rimasta e' necessaria.
static func _sfoltisci(archivio: Archivio, mondi: PackedInt32Array, dichiarazioni: Array) -> Array[int]:
	var tenuti: Array[int] = []
	tenuti.assign(range(dichiarazioni.size()))
	if not _vuoto(archivio, mondi, dichiarazioni, tenuti):
		return []
	for i in dichiarazioni.size():
		var senza: Array[int] = tenuti.filter(func(k: int) -> bool: return k != i)
		if _vuoto(archivio, mondi, dichiarazioni, senza):
			tenuti = senza
	return tenuti


static func _vuoto(archivio: Archivio, mondi: PackedInt32Array, dichiarazioni: Array, indici: Array[int]) -> bool:
	var resto := mondi
	for i in indici:
		resto = filtra(archivio, resto, dichiarazioni[i].id, dichiarazioni[i].valore)
	return resto.is_empty()
