class_name Capitolo
extends RefCounted
## Un interrogatorio della storia: le regole di Interrogatorio, piu' la memoria dei capitoli prima. Funzioni pure.
##
## stato = quello di Interrogatorio, con in piu':
##   da: indice del verbale da cui comincia il capitolo
##   usciti: id dei segreti usciti finora    appena: id di quelli usciti con l'ultima mossa
##   riaperti: fatti su cui una prova ha fatto cadere le dichiarazioni

const FATTI_DELLA_PROVA: Array[String] = ["luogo", "mezzo", "rientro"]


static func apri(copione: Copione, partita: Dictionary) -> Dictionary:
	var nome := Storia.stanza(partita)
	var stanza: Dictionary = copione.stanze[nome]
	var nascosti := copione.archivio.segreti.filter(func(s: Dictionary) -> bool:
		return s.capitolo <= partita.capitolo and not s.id in partita.usciti)
	var caso := {
		"stanza": nome, "domande": int(stanza.domande), "secondi": stanza.secondi, "nuovi": stanza.nuovi,
		"segreto": stanza.segreto, "cardini": stanza.cardini, "prova": stanza.get("prova", ""),
		"segreti": nascosti, "verita": {},
	}
	var mondi := Interrogatorio.rigioca(copione.archivio, copione.archivio.tutti_i_mondi(), partita.verbale)
	return _con_puliti(copione.archivio, {
		"caso": caso, "mondi": mondi, "verbale": partita.verbale, "da": partita.verbale.size(),
		"segni": Storia.segni_di_partenza(partita), "esito": "in_corso",
		"usciti": partita.usciti, "appena": [], "riaperti": [],
	})


static func rispondi(archivio: Archivio, stato: Dictionary, id: String, valore: bool) -> Dictionary:
	return _sistema(archivio, stato, Interrogatorio.rispondi(archivio, stato, id, valore))


static func silenzio(archivio: Archivio, stato: Dictionary, id: String) -> Dictionary:
	return _sistema(archivio, stato, Interrogatorio.silenzio(archivio, stato, id))


## La prova delle undici persone: cade tutto quello che avevi detto sui fatti che smentisce, e solo quello.
static func prova(archivio: Archivio, stato: Dictionary, id: String) -> Dictionary:
	if stato.esito != "in_corso":
		return stato
	var base := Nucleo.filtra(archivio, archivio.tutti_i_mondi(), id, true)
	var smentite := Interrogatorio.spiega(archivio, stato.verbale, base).filter(
		func(i: int) -> bool: return stato.verbale[i].tipo == "risposta")
	var caduti := _fatti_smentiti(archivio, stato.mondi, base)
	var verbale := _annulla(archivio, stato.verbale, caduti)
	for s: Dictionary in _certi(archivio, stato.caso.segreti, Interrogatorio.rigioca(archivio, base, verbale)):
		caduti.append(s.fatto)      # chi si era chiuso in casa puo' scegliere un altro alibi
	verbale = _annulla(archivio, stato.verbale, caduti)
	var senza := stato.merged({"verbale": verbale, "riaperti": stato.riaperti + caduti}, true)
	var mondi := Interrogatorio.rigioca(archivio, base, verbale)
	return _sistema(archivio, stato, Interrogatorio.aggiungi_prova(senza, id, mondi, smentite))


## Vero se rispondere cosi' non costa ne' un segno ne' un segreto.
static func sicura(archivio: Archivio, stato: Dictionary, id: String, valore: bool) -> bool:
	var dopo := rispondi(archivio, stato, id, valore)
	return dopo.segni == stato.segni and dopo.appena.is_empty()


## I valori di un fatto ancora possibili, dopo tutto quello che hai detto.
static func valori(archivio: Archivio, mondi: PackedInt32Array, fatto: String) -> Array:
	var visti := {}
	for m in mondi:
		visti[archivio.mondi[m][fatto]] = true
	return archivio.fatti[fatto].valori.keys().filter(func(v: String) -> bool: return visti.has(v))


## Vero se l'hai detto proprio tu, con un «sì» che vale ancora.
static func detto(archivio: Archivio, verbale: Array, fatto: String, valore: String) -> bool:
	return verbale.any(func(v: Dictionary) -> bool:
		return v.valida and v.tipo == "risposta" and v.valore and archivio.domande[v.id].condizione == {fatto: [valore]})


## Firma la voce, e se e' uscito un segreto decide se la stanza si chiude (segreto del capitolo) o si va avanti.
static func _sistema(archivio: Archivio, prima: Dictionary, dopo: Dictionary) -> Dictionary:
	if dopo.verbale.size() == prima.verbale.size():
		return dopo
	var firmata: Dictionary = dopo.verbale.back().merged({"chi": prima.caso.stanza})
	var stato := dopo.merged({"verbale": dopo.verbale.slice(0, -1) + [firmata], "appena": []}, true)
	if stato.esito != "scoperto":
		return stato
	var appena := _certi(archivio, stato.caso.segreti, stato.mondi).map(func(s: Dictionary) -> String: return s.id)
	var coperti: Array = stato.caso.segreti.filter(func(s: Dictionary) -> bool: return not s.id in appena)
	stato = _con_puliti(archivio, stato.merged({
		"appena": appena, "usciti": stato.usciti + appena, "caso": stato.caso.merged({"segreti": coperti}, true)}, true))
	if stato.caso.segreto in appena:
		return stato
	return stato.merged({"esito": Interrogatorio.esito_naturale(stato)}, true)


static func _con_puliti(archivio: Archivio, stato: Dictionary) -> Dictionary:
	var senza_puliti: Dictionary = stato.caso.duplicate()
	senza_puliti.erase("puliti")
	return stato.merged({"caso": GeneraCaso.componi(archivio, senza_puliti)}, true)


## I segreti veri in tutte le serate rimaste.
static func _certi(archivio: Archivio, segreti: Array, mondi: PackedInt32Array) -> Array:
	return segreti.filter(func(s: Dictionary) -> bool: return valori(archivio, mondi, s.fatto) == [s.valore])


static func _fatti_smentiti(archivio: Archivio, mondi: PackedInt32Array, base: PackedInt32Array) -> Array:
	var esito := FATTI_DELLA_PROVA.filter(func(f: String) -> bool:
		var permessi := valori(archivio, base, f)
		return not valori(archivio, mondi, f).any(func(v: String) -> bool: return v in permessi))
	return esito if not esito.is_empty() else FATTI_DELLA_PROVA.duplicate()


static func _annulla(archivio: Archivio, verbale: Array, caduti: Array) -> Array:
	return verbale.map(func(v: Dictionary) -> Dictionary:
		if v.tipo != "risposta" or not v.valida:
			return v
		var tocca: bool = archivio.domande[v.id].condizione.keys().any(func(f: String) -> bool: return f in caduti)
		return v.merged({"valida": false}, true) if tocca else v)
