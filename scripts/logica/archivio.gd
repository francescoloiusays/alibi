class_name Archivio
extends RefCounted
## Dati del gioco, controllati al caricamento, piu' le "serate possibili" (mondi) gia' calcolate.
## tabelle[id][m] vale 1 se nella serata m l'affermazione id (domanda o prova) e' vera.

const FILE_FATTI := "res://data/fatti.json"
const FILE_DOMANDE := "res://data/domande.json"

var fatti: Dictionary = {}
var segreti: Array = []
var prove: Dictionary = {}
var domande: Dictionary = {}
var mondi: Array[Dictionary] = []
var tabelle: Dictionary = {}
var errori := PackedStringArray()


static func carica() -> Archivio:
	var dati_fatti: Variant = _leggi_json(FILE_FATTI)
	var dati_domande: Variant = _leggi_json(FILE_DOMANDE)
	if not dati_fatti is Dictionary or not dati_domande is Array:
		var rotto := Archivio.new()
		rotto.errori.append("File dei dati mancanti o illeggibili")
		return rotto
	return costruisci(dati_fatti, dati_domande)


static func costruisci(dati_fatti: Dictionary, elenco_domande: Array) -> Archivio:
	var a := Archivio.new()
	a.fatti = dati_fatti.get("fatti", {})
	a.segreti = dati_fatti.get("segreti", [])
	a.mondi = _enumera(a.fatti, dati_fatti.get("regole", []))
	for d: Dictionary in elenco_domande:
		a._aggiungi_domanda(d)
	for p: Dictionary in dati_fatti.get("prove", []):
		a._aggiungi_prova(p)
	for s: Dictionary in a.segreti:
		if not a._valore_esiste(s.get("fatto", ""), s.get("valore", "")):
			a.errori.append("Segreto con fatto o valore sconosciuto: %s" % s)
	return a


static func soddisfa(mondo: Dictionary, condizione: Dictionary) -> bool:
	for fatto: String in condizione:
		if not mondo[fatto] in condizione[fatto]:
			return false
	return true


func testo(id: String) -> String:
	return domande[id].testo if domande.has(id) else prove[id].testo


func tutti_i_mondi() -> PackedInt32Array:
	return PackedInt32Array(range(mondi.size()))


static func _leggi_json(percorso: String) -> Variant:
	var testo_file := FileAccess.get_file_as_string(percorso)
	if testo_file.is_empty():
		push_error("Impossibile leggere %s (%s)" % [percorso, error_string(FileAccess.get_open_error())])
		return null
	return JSON.parse_string(testo_file)


static func _enumera(elenco_fatti: Dictionary, regole: Array) -> Array[Dictionary]:
	var parziali: Array[Dictionary] = [{}]
	for fatto: String in elenco_fatti:
		var estesi: Array[Dictionary] = []
		for m in parziali:
			for valore: String in elenco_fatti[fatto].valori:
				estesi.append(m.merged({fatto: valore}))
		parziali = estesi
	return parziali.filter(func(m: Dictionary) -> bool:
		return regole.all(func(r: Dictionary) -> bool: return not soddisfa(m, r.se) or soddisfa(m, r.allora)))


func _aggiungi_domanda(d: Dictionary) -> void:
	var id: String = d.get("id", "")
	if id.is_empty() or domande.has(id) or String(d.get("testo", "")).is_empty():
		errori.append("Domanda senza id, senza testo o doppia: %s" % d)
		return
	var condizione: Dictionary = d.get("condizione", {})
	for fatto: String in condizione:
		for valore: String in condizione[fatto]:
			if not _valore_esiste(fatto, valore):
				errori.append("Domanda %s: %s=%s non esiste" % [id, fatto, valore])
				return
	var a_trabocchetto: bool = condizione.is_empty() and d.has("smentita")   # il «sì» lo smentisce il giornale
	var tabella := _tabella(condizione)
	if a_trabocchetto:
		tabella.fill(0)
	elif tabella.count(1) == 0 or tabella.count(0) == 0:
		errori.append("Domanda %s: la risposta sarebbe sempre la stessa" % id)
		return
	domande[id] = d
	tabelle[id] = tabella


func _aggiungi_prova(p: Dictionary) -> void:
	var id: String = p.get("id", "")
	var condizione: Dictionary = p.get("condizione", {p.get("fatto", ""): [p.get("valore", "")]})
	var esiste := condizione.keys().all(func(f: String) -> bool:
		return condizione[f].all(func(v: String) -> bool: return _valore_esiste(f, v)))
	if id.is_empty() or tabelle.has(id) or not esiste:
		errori.append("Prova non valida: %s" % p)
		return
	prove[id] = p
	tabelle[id] = _tabella(condizione)


func _valore_esiste(fatto: String, valore: String) -> bool:
	return fatti.has(fatto) and fatti[fatto].valori.has(valore)


func _tabella(condizione: Dictionary) -> PackedByteArray:
	var t := PackedByteArray()
	t.resize(mondi.size())
	for i in mondi.size():
		t[i] = 1 if soddisfa(mondi[i], condizione) else 0
	return t
