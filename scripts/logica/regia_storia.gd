class_name RegiaStoria
extends RefCounted
## Decide la prossima mossa nei capitoli 1-3: prima apre gli argomenti nuovi, poi torna sulle cose gia' dette.

const PRIMA_PROVA := 4            # dopo quante domande possono arrivare le undici persone
const PRIMO_TRABOCCHETTO := 4     # e il film o il pappagallo
const TURNI_PER_I_CARDINI := 3    # le domande che non possono mancare, tenute per la fine
const TURNI_DI_APERTURA := 2


static func prossima(archivio: Archivio, stato: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var turno := Interrogatorio.domande_fatte(stato)
	if turno >= PRIMA_PROVA and _prova_smentisce(archivio, stato):
		return {"tipo": "prova", "id": stato.caso.prova}
	var ids := _disponibili(archivio, stato)
	var aperti := _fatti_aperti(archivio, stato)
	var restano: int = stato.caso.domande - turno
	var id := ""
	if turno >= PRIMO_TRABOCCHETTO:
		id = _primo(ids, func(x: String) -> bool: return archivio.domande[x].condizione.is_empty())
	if id.is_empty() and (turno < TURNI_DI_APERTURA or turno % 2 == 0 or restano <= 2 * aperti.size()):
		id = _apertura(archivio, stato, ids, aperti, rng)
	if id.is_empty() and restano <= TURNI_PER_I_CARDINI:
		id = _primo(stato.caso.cardini, func(x: String) -> bool: return x in ids)
	if id.is_empty():
		id = _trappola(archivio, stato, ids, rng)
	if id.is_empty():
		id = _apertura(archivio, stato, ids, aperti, rng)
	return {"tipo": "domanda", "id": id if not id.is_empty() else _riserva(archivio, stato, ids, rng)}


static func _prova_smentisce(archivio: Archivio, stato: Dictionary) -> bool:
	var id: String = stato.caso.prova
	if id.is_empty() or stato.verbale.any(func(v: Dictionary) -> bool: return v.id == id):
		return false
	return Nucleo.filtra(archivio, stato.mondi, id, true).is_empty()


static func _disponibili(archivio: Archivio, stato: Dictionary) -> Array:
	var usate := {}
	for v: Dictionary in stato.verbale:
		usate[v.id] = true
	return archivio.domande.keys().filter(func(id: String) -> bool:
		var d: Dictionary = archivio.domande[id]
		return d.stanza == stato.caso.stanza and not usate.has(id) and _premessa_vera(archivio, stato, d.get("premessa", {})))


## «A Quaglia ha detto cinema»: si puo' chiedere solo se l'hai detto davvero.
static func _premessa_vera(archivio: Archivio, stato: Dictionary, premessa: Dictionary) -> bool:
	return premessa.keys().all(func(f: String) -> bool: return Capitolo.detto(archivio, stato.verbale, f, premessa[f]))


static func _fatti_aperti(archivio: Archivio, stato: Dictionary) -> Array:
	return (stato.caso.nuovi + stato.riaperti).filter(
		func(f: String) -> bool: return Capitolo.valori(archivio, stato.mondi, f).size() > 1)


static func _apertura(archivio: Archivio, stato: Dictionary, ids: Array, aperti: Array, rng: RandomNumberGenerator) -> String:
	var recenti := ScegliMossa._fatti_recenti(archivio, stato)
	var in_ordine := aperti.filter(func(f: String) -> bool: return not f in recenti) \
		+ aperti.filter(func(f: String) -> bool: return f in recenti)
	for fatto: String in in_ordine:
		var adatte := ids.filter(func(id: String) -> bool: return _apre(archivio, stato, id, fatto))
		if not adatte.is_empty():
			return ScegliMossa._piu_impegnativa(archivio, stato, GeneraCaso.mescola(adatte, rng).slice(0, ScegliMossa.CAMPIONE))
	return ""


static func _apre(archivio: Archivio, stato: Dictionary, id: String, fatto: String) -> bool:
	var d: Dictionary = archivio.domande[id]
	if not d.condizione.has(fatto) or id in stato.caso.cardini or (d.get("ricapitola", false) and not fatto in stato.riaperti):
		return false
	var si := Nucleo.filtra(archivio, stato.mondi, id, true).size()
	return si > 0 and si < stato.mondi.size()


static func _trappola(archivio: Archivio, stato: Dictionary, ids: Array, rng: RandomNumberGenerator) -> String:
	var obbligate := ids.filter(func(id: String) -> bool:
		if archivio.domande[id].condizione.is_empty():
			return false
		var si := Nucleo.filtra(archivio, stato.mondi, id, true).size()
		return si == 0 or si == stato.mondi.size())
	return ScegliMossa._pesca_trappola(archivio, stato, obbligate, rng)


## Quando non resta niente di meglio: una domanda qualsiasi, purche' non sia una rilettura di cose mai dette.
static func _riserva(archivio: Archivio, stato: Dictionary, ids: Array, rng: RandomNumberGenerator) -> String:
	var normali := ids.filter(func(id: String) -> bool:
		return not archivio.domande[id].get("ricapitola", false) and not archivio.domande[id].condizione.is_empty())
	var fonte: Array = normali if not normali.is_empty() else ids
	return fonte[rng.randi_range(0, fonte.size() - 1)]


static func _primo(ids: Array, adatto: Callable) -> String:
	for id: String in ids:
		if adatto.call(id):
			return id
	return ""
