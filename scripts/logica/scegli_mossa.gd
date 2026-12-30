class_name ScegliMossa
extends RefCounted
## Il "regista" dell'ispettore: decide se mostrare una prova e quale domanda fare.
##   libera: si puo' rispondere come si vuole, ma da quel momento bisogna ricordarselo
##   trappola: una sola risposta e' coerente con quanto detto prima
##   pericolosa: una delle due risposte fa uscire il segreto

const TURNI_DI_APERTURA := 2
const FRASI_MASSIME := 2        # oltre, la contraddizione sembrerebbe un cavillo
const PESI_APERTURA := {"libera": 1.0, "pericolosa": 0.0, "trappola": 0.0}
const PESI := {"libera": 0.25, "pericolosa": 0.1, "trappola": 0.65}
const QUOTA_INVENZIONI := 0.75  # quante domande libere spingono a inventare
const PUNTI_MASSIMI := 3
const CAMPIONE := 4


static func prossima(archivio: Archivio, stato: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var prova := _prova_da_mostrare(archivio, stato)
	if not prova.is_empty():
		return {"tipo": "prova", "id": prova}
	var gruppi := _classifica(archivio, stato)
	var apertura := Interrogatorio.domande_fatte(stato) < TURNI_DI_APERTURA
	for genere in _ordine(PESI_APERTURA if apertura else PESI, rng):
		var id := _pesca_trappola(archivio, stato, gruppi.trappola, rng) if genere == "trappola" \
			else _pesca(archivio, stato, gruppi[genere], rng)
		if not id.is_empty():
			return {"tipo": "domanda", "id": id, "genere": genere}
	return {"tipo": "domanda", "id": _di_riserva(archivio, stato, rng), "genere": "riserva"}


static func _prova_da_mostrare(archivio: Archivio, stato: Dictionary) -> String:
	var mostrate: Array = stato.verbale.filter(func(v: Dictionary) -> bool: return v.tipo == "prova")
	var fatte := Interrogatorio.domande_fatte(stato)
	if mostrate.size() >= stato.caso.turni_prove.size() or fatte < stato.caso.turni_prove[mostrate.size()]:
		return ""
	var usate := _id_usati(stato)
	for id: String in stato.caso.prove:
		if usate.has(id):
			continue
		var dopo := Interrogatorio.presenta_prova(archivio, stato, id)
		if Interrogatorio.ha_mondo_pulito(stato.caso, dopo.mondi):
			return id
	return ""


static func _classifica(archivio: Archivio, stato: Dictionary) -> Dictionary:
	var gruppi := {"libera": [], "pericolosa": [], "trappola": []}
	var usate := _id_usati(stato)
	for id: String in archivio.domande:
		if usate.has(id):
			continue
		var si := Nucleo.filtra(archivio, stato.mondi, id, true)
		var genere := "libera"
		if si.is_empty() or si.size() == stato.mondi.size():
			genere = "trappola"
		elif archivio.domande[id].get("ricapitola", false):
			continue
		elif not Interrogatorio.ha_mondo_pulito(stato.caso, si) \
				or not Interrogatorio.risposta_sicura(archivio, stato, id, false):
			genere = "pericolosa"
		gruppi[genere].append(id)
	return gruppi


static func _pesca(archivio: Archivio, stato: Dictionary, ids: Array, rng: RandomNumberGenerator) -> String:
	var recenti := _fatti_recenti(archivio, stato)
	var vari := ids.filter(func(id: String) -> bool:
		return not archivio.domande[id].condizione.keys().any(func(f: String) -> bool: return f in recenti))
	var fonte: Array = ids if vari.is_empty() else vari
	var invenzioni := fonte.filter(func(id: String) -> bool: return _parla_di_invenzioni(archivio, stato, id))
	if not invenzioni.is_empty() and rng.randf() < QUOTA_INVENZIONI:
		fonte = invenzioni
	return _piu_impegnativa(archivio, stato, GeneraCaso.mescola(fonte, rng).slice(0, CAMPIONE))


## Tra poche domande a caso, quella in cui la risposta abituale del giocatore lo impegna di piu'
## (cioe' lascia meno serate possibili).
static func _piu_impegnativa(archivio: Archivio, stato: Dictionary, ids: Array) -> String:
	var abitudine := _quota_di_no(stato) < 0.5
	var scelta := ""
	var minimo: int = stato.mondi.size() + 1
	for id: String in ids:
		var restano := Nucleo.filtra(archivio, stato.mondi, id, abitudine).size()
		if restano < minimo:
			minimo = restano
			scelta = id
	return scelta


## Preferisce le trappole sulle cose inventate e quelle che chiedono la risposta meno usata
## finora: cosi' ne' ricordare solo il fascicolo ne' dire sempre "no" bastano a vincere.
static func _pesca_trappola(archivio: Archivio, stato: Dictionary, ids: Array, rng: RandomNumberGenerator) -> String:
	var vuole_si := rng.randf() < _quota_di_no(stato)
	var migliore := ""
	var punti_migliori := -1
	for id: String in GeneraCaso.mescola(ids, rng):
		var giusta := _giusta(archivio, stato, id)
		var motivo := Interrogatorio.spiega_contraddizione(archivio, stato, id, not giusta)
		if not _trappola_onesta(archivio, stato, id, motivo):
			continue
		var punti := (2 if _tocca_invenzioni(archivio, stato, motivo) else 0) + (1 if giusta == vuole_si else 0)
		if punti > punti_migliori:
			migliore = id
			punti_migliori = punti
		if punti == PUNTI_MASSIMI:
			break
	return migliore


static func _quota_di_no(stato: Dictionary) -> float:
	var risposte: Array = stato.verbale.filter(func(v: Dictionary) -> bool: return v.tipo == "risposta")
	var no := risposte.filter(func(v: Dictionary) -> bool: return not v.valore).size()
	return (no + 1.0) / (risposte.size() + 2.0)


## Un fatto e' inventato se il fascicolo non lo dice o se e' il segreto da coprire.
static func _inventato(stato: Dictionary, fatto: String) -> bool:
	return not stato.caso.verita.has(fatto) \
		or stato.caso.segreti.any(func(s: Dictionary) -> bool: return s.fatto == fatto)


static func _parla_di_invenzioni(archivio: Archivio, stato: Dictionary, id: String) -> bool:
	return archivio.domande[id].condizione.keys().any(func(f: String) -> bool: return _inventato(stato, f))


static func _tocca_invenzioni(archivio: Archivio, stato: Dictionary, motivo: Array) -> bool:
	return motivo.any(func(i: int) -> bool:
		var v: Dictionary = stato.verbale[i]
		return v.tipo == "risposta" and _parla_di_invenzioni(archivio, stato, v.id))


static func _giusta(archivio: Archivio, stato: Dictionary, id: String) -> bool:
	return archivio.tabelle[id][stato.mondi[0]] == 1


static func _trappola_onesta(archivio: Archivio, stato: Dictionary, id: String, motivo: Array) -> bool:
	if motivo.is_empty() or motivo.size() > FRASI_MASSIME:
		return false
	if motivo.max() >= _ultima_risposta(stato):   # mai sulla frase appena detta
		return false
	if archivio.domande[id].get("ricapitola", false):
		return motivo.size() == 1 and stato.verbale[motivo[0]].tipo == "risposta"
	return true


static func _di_riserva(archivio: Archivio, stato: Dictionary, rng: RandomNumberGenerator) -> String:
	var usate := _id_usati(stato)
	var libere := archivio.domande.keys().filter(func(id: String) -> bool:
		if usate.has(id) or archivio.domande[id].get("ricapitola", false):
			return false
		return Interrogatorio.spiega_contraddizione(
			archivio, stato, id, not _giusta(archivio, stato, id)).size() <= FRASI_MASSIME)
	if libere.is_empty():
		libere = archivio.domande.keys().filter(func(id: String) -> bool: return not usate.has(id))
	return libere[rng.randi_range(0, libere.size() - 1)]


static func _ultima_risposta(stato: Dictionary) -> int:
	for i in range(stato.verbale.size() - 1, -1, -1):
		if stato.verbale[i].tipo != "prova":
			return i
	return -1


static func _fatti_recenti(archivio: Archivio, stato: Dictionary) -> Array:
	var ultima := _ultima_risposta(stato)
	return [] if ultima < 0 else archivio.domande[stato.verbale[ultima].id].condizione.keys()


static func _id_usati(stato: Dictionary) -> Dictionary:
	var usati := {}
	for v: Dictionary in stato.verbale:
		usati[v.id] = true
	return usati


static func _ordine(pesi: Dictionary, rng: RandomNumberGenerator) -> Array:
	var resto := pesi.duplicate()
	var ordine := []
	while not resto.is_empty():
		var totale: float = resto.values().reduce(func(a: float, b: float) -> float: return a + b)
		var tiro := rng.randf() * totale
		var scelto: String = resto.keys().back()
		for genere: String in resto:
			tiro -= resto[genere]
			if tiro < 0.0:
				scelto = genere
				break
		ordine.append(scelto)
		resto.erase(scelto)
	return ordine
