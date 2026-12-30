class_name Memoria
extends RefCounted
## Progressi salvati sul telefono: livello, casi di fila, record.

const FILE := "user://alibi.cfg"
const INIZIO := {"livello": 0, "serie": 0, "record": 0, "muto": false}


static func leggi(percorso := FILE) -> Dictionary:
	var cfg := ConfigFile.new()
	var errore := cfg.load(percorso)
	if errore != OK:
		if errore != ERR_FILE_NOT_FOUND:
			push_warning("Progressi illeggibili (%s): riparto da zero" % error_string(errore))
		return INIZIO.duplicate()
	var dati := {}
	for chiave: String in INIZIO:
		var valore: Variant = cfg.get_value("progressi", chiave, INIZIO[chiave])
		dati[chiave] = valore if typeof(valore) == typeof(INIZIO[chiave]) else INIZIO[chiave]
	return dati


static func scrivi(dati: Dictionary, percorso := FILE) -> void:
	var cfg := ConfigFile.new()
	for chiave: String in INIZIO:
		cfg.set_value("progressi", chiave, dati[chiave])
	var errore := cfg.save(percorso)
	if errore != OK:
		push_error("Progressi non salvati: %s" % error_string(errore))


## Chi vince sale di livello; chi perde scende di uno e azzera la serie.
static func dopo_caso(dati: Dictionary, vinto: bool) -> Dictionary:
	var serie: int = dati.serie + 1 if vinto else 0
	return dati.merged({
		"serie": serie, "record": maxi(dati.record, serie),
		"livello": clampi(dati.livello + (1 if vinto else -1), 0, GeneraCaso.LIVELLI.size() - 1),
	}, true)
