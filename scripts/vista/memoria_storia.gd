class_name MemoriaStoria
extends RefCounted
## La storia salvata sul telefono: la partita in corso ({} se non c'e') e i numeri dei finali scoperti.

const FILE := "user://storia.cfg"
const PROVVISORIO := ".nuovo"


static func leggi(archivio: Archivio, percorso := FILE) -> Dictionary:
	var vuota := {"partita": {}, "finali": []}
	var cfg := ConfigFile.new()
	var errore := cfg.load(percorso)
	if errore != OK:
		if errore != ERR_FILE_NOT_FOUND:
			push_warning("Storia illeggibile (%s): riparto da zero" % error_string(errore))
		return vuota
	var finali: Variant = cfg.get_value("storia", "finali", [])
	var partita: Variant = Storia.completa(cfg.get_value("storia", "partita", {}))
	return {
		"partita": partita if Storia.valida(archivio, partita) else {},
		"finali": finali.filter(func(n: Variant) -> bool: return n is int and n in Storia.Finale.values() and n > 0) if finali is Array else [],
	}


## Scrive a parte e poi scambia i file: se il telefono si spegne a meta', resta il salvataggio di prima.
static func scrivi(partita: Dictionary, finali: Array, percorso := FILE) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("storia", "partita", partita)
	cfg.set_value("storia", "finali", finali)
	var errore := cfg.save(percorso + PROVVISORIO)
	if errore == OK:
		errore = DirAccess.rename_absolute(percorso + PROVVISORIO, percorso)
	if errore != OK:
		push_error("Storia non salvata: %s" % error_string(errore))


static func con_finale(finali: Array, numero: int) -> Array:
	if numero in finali:
		return finali
	var tutti := finali + [numero]
	tutti.sort()
	return tutti
