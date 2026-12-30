class_name Invarianti
extends RefCounted
## Quello che deve valere in ogni partita, ricontrollato da capo senza fidarsi del motore. Usato dal Monte Carlo.
## Ogni funzione restituisce l'elenco dei guasti: vuoto se va tutto bene.

const RESTI: Array[String] = ["[…]", "%s", "%d", "{", "}", "<null>", "[i]", "[/i]", "[b]", "[/b]"]
const COSTO := {"ok": 0, "scoperto": 0, "giornale": 1, "silenzio": 1, "contraddizione": 1, "smentita": 1}


## I fogli delle domande non leggono i marcatori: un «[i]» rimasto si vedrebbe scritto. Le pagine si': li toglie chi chiama.
static func testo(scritto: String, dove: String) -> Array[String]:
	var guasti: Array[String] = []
	if scritto.strip_edges().is_empty():
		guasti.append("%s: testo vuoto" % dove)
	for resto in RESTI:
		if scritto.contains(resto):
			guasti.append("%s: e' rimasto «%s» in «%s»" % [dove, resto, scritto])
	return guasti


## Vale prima della risposta: la domanda e' nuova e c'e' un modo di uscirne pulito.
static func domanda(archivio: Archivio, stato: Dictionary, id: String, sicura: Callable) -> Array[String]:
	var guasti := testo(archivio.testo(id), id)
	if stato.verbale.any(func(v: Dictionary) -> bool: return v.id == id):
		guasti.append("%s: gia' chiesta in questa partita" % id)
	if not sicura.call(id, true) and not sicura.call(id, false) and not _trappola_voluta(archivio, stato, id):
		guasti.append("%s: nessuna risposta sicura" % id)
	var premessa: Dictionary = archivio.domande[id].get("premessa", {})
	for f: String in premessa:
		if not Capitolo.detto(archivio, stato.verbale, f, premessa[f]):
			guasti.append("%s: parte da una cosa mai detta" % id)
	return guasti


## L'unica senza uscita e' quella che il giocatore si costruisce dicendo che c'era una donna (vedi i test della storia).
static func _trappola_voluta(archivio: Archivio, stato: Dictionary, id: String) -> bool:
	return id.ends_with("_contessa") and Capitolo.valori(archivio, stato.mondi, "compagnia") == ["nina", "contessa"]


## Vale dopo ogni voce nuova a verbale.
static func voce(archivio: Archivio, prima: Dictionary, dopo: Dictionary) -> Array[String]:
	var guasti: Array[String] = []
	if dopo.verbale.size() != prima.verbale.size() + 1:
		return ["a verbale sono entrate %d voci invece di una" % (dopo.verbale.size() - prima.verbale.size())]
	var ultima: Dictionary = dopo.verbale.back()
	if dopo.segni - prima.segni != COSTO[ultima.esito]:
		guasti.append("%s: esito %s, segni da %d a %d" % [ultima.id, ultima.esito, prima.segni, dopo.segni])
	if dopo.mondi.is_empty() or dopo.mondi != _serate(archivio, dopo.verbale.filter(func(v: Dictionary) -> bool: return v.valida)):
		guasti.append("%s: le serate possibili non tornano col verbale" % ultima.id)
	if (dopo.segni >= Interrogatorio.SEGNI_MASSIMI) != (dopo.esito == "crollato") and dopo.esito != "scoperto":
		guasti.append("%s: %d segni ed esito %s" % [ultima.id, dopo.segni, dopo.esito])
	return guasti + _spiegazione(archivio, prima, ultima)


## Le frasi citate devono bastare da sole a spiegare il guaio, e servire tutte.
static func _spiegazione(archivio: Archivio, prima: Dictionary, ultima: Dictionary) -> Array[String]:
	if not ultima.esito in Storia.ESITI_CON_CONFLITTI:
		return [] if ultima.conflitti.is_empty() else ["%s: cita frasi senza motivo" % ultima.id]
	if ultima.conflitti.is_empty() and ultima.esito != "scoperto":
		return ["%s: %s senza spiegazione" % [ultima.id, ultima.esito]]
	var citate: Array = ultima.conflitti.map(func(i: int) -> Dictionary: return prima.verbale[i])
	if citate.any(func(v: Dictionary) -> bool: return not v.valida):
		return ["%s: cita una frase gia' caduta" % ultima.id]
	var prove: Array = prima.verbale.filter(func(v: Dictionary) -> bool: return v.tipo == "prova")
	var serve := func(frasi: Array) -> bool: return _spiegato(archivio, prima.caso, ultima, frasi + prove)
	if not serve.call(citate):
		return ["%s: le frasi citate non spiegano (%s)" % [ultima.id, ultima.esito]]
	if ultima.esito == "contraddizione":
		for v: Dictionary in citate:
			var altre := citate.filter(func(x: Dictionary) -> bool: return x != v)
			if _spiegato(archivio, prima.caso, ultima, altre):
				return ["%s: cita una frase di troppo (%s)" % [ultima.id, v.id]]
	return []


static func _spiegato(archivio: Archivio, caso: Dictionary, ultima: Dictionary, frasi: Array) -> bool:
	var restano := _serate(archivio, frasi + [ultima])
	return restano.is_empty() if ultima.esito != "scoperto" else not Interrogatorio.ha_mondo_pulito(caso, restano)


static func _serate(archivio: Archivio, frasi: Array) -> PackedInt32Array:
	var esito := PackedInt32Array(range(archivio.mondi.size()))
	for v: Dictionary in frasi:
		var tabella: PackedByteArray = archivio.tabelle[v.id]
		var atteso := 1 if v.valore else 0
		var restano := PackedInt32Array()
		for m in esito:
			if tabella[m] == atteso:
				restano.append(m)
		esito = restano
	return esito
