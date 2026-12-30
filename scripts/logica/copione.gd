class_name Copione
extends RefCounted
## La storia: testi ricavati da docs/storia.md (tools/copione.py) e numeri delle stanze (data/stanze.json).

const FILE_TESTI := "res://data/storia.json"
const FILE_STANZE := "res://data/stanze.json"
const SEGNAPOSTO := "[…]"

var testi: Dictionary = {}
var stanze: Dictionary = {}
var archivio := Archivio.new()
var errori := PackedStringArray()


static func carica() -> Copione:
	var c := Copione.new()
	var letti: Variant = Archivio._leggi_json(FILE_TESTI)
	var numeri: Variant = Archivio._leggi_json(FILE_STANZE)
	if not letti is Dictionary or not numeri is Dictionary:
		c.errori.append("Copione mancante o illeggibile")
		return c
	c.testi = letti
	c.stanze = numeri.stanze
	var dati: Dictionary = numeri.merged({"prove": c.testi.prove})
	c.archivio = Archivio.costruisci(dati, c.testi.domande + _domande_giudice(numeri, c.testi.stanze.giudice.frasi))
	c.errori = c.archivio.errori.duplicate()
	c._controlla_stanze()
	return c


## Una domanda per ogni valore di ogni fatto: il giudice rilegge le frasi, giuste o sbagliate.
static func _domande_giudice(numeri: Dictionary, frasi: Dictionary) -> Array:
	var esito := []
	for fatto: String in frasi:
		for valore: String in numeri.fatti[fatto].valori:
			var intera: String = numeri.giudice.intere.get(fatto, {}).get(valore, "")
			if intera.is_empty():
				intera = frasi[fatto].replace(SEGNAPOSTO, numeri.giudice.valori[fatto].get(valore, SEGNAPOSTO))
			esito.append({"id": id_giudice(fatto, valore), "stanza": "giudice", "testo": intera, "condizione": {fatto: [valore]}})
	return esito


static func id_giudice(fatto: String, valore: String) -> String:
	return "giudice_%s_%s" % [fatto, valore]


func _controlla_stanze() -> void:
	for nome: String in stanze:
		if not testi.stanze.has(nome):
			errori.append("Stanza senza testi: %s" % nome)
		for id: String in stanze[nome].get("cardini", []):
			if not archivio.domande.has(id):
				errori.append("Stanza %s: la domanda %s non esiste" % [nome, id])
	for id: String in archivio.domande:
		if archivio.domande[id].testo.contains(SEGNAPOSTO):
			errori.append("Domanda %s: manca il testo di un valore" % id)
	for f: Dictionary in testi.finali:
		if f.blocchi.is_empty():
			errori.append("Finale %d senza testo" % f.numero)


## Le pagine da leggere prima dell'interrogatorio. contesto = {attive: [...], nascosti: [...]}, vedi Storia.contesto.
func pagine(stanza: String, contesto: Dictionary) -> Array:
	return testi.stanze[stanza].pagine.map(func(p: Dictionary) -> Dictionary:
		return p.merged({"blocchi": scelti(p.blocchi, contesto)}, true))


## Toglie i blocchi che non valgono in questa partita e completa «E ancora…» con i segreti ancora coperti.
func scelti(blocchi: Array, contesto: Dictionary) -> Array:
	return blocchi.filter(func(b: Dictionary) -> bool: return not b.has("se") or b.se in contesto.attive).map(
		func(b: Dictionary) -> Dictionary:
			return b.merged({"ancora": ancora(contesto.nascosti)}, true) if b.tipo == "nascondi" else b)


func ancora(nascosti: Array) -> String:
	var nomi := nascosti.map(func(id: String) -> String: return segreto(id).nome)
	nomi.reverse()
	return "" if nomi.is_empty() else "E ancora %s." % ", e ancora ".join(nomi)


func segreto(id: String) -> Dictionary:
	return archivio.segreti.filter(func(s: Dictionary) -> bool: return s.id == id)[0]


func finale(numero: int) -> Dictionary:
	return testi.finali.filter(func(f: Dictionary) -> bool: return int(f.numero) == numero)[0]


## Il sottotitolo del finale: qualcuno ne ha un altro, per chi ci e' arrivato in un modo diverso.
func riga(numero: int, contesto: Dictionary) -> String:
	var f := finale(numero)
	var altre: Dictionary = f.get("riga_se", {})
	for chiave: String in altre:
		if chiave in contesto.attive:
			return altre[chiave]
	return f.riga
