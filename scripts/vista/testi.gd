class_name Testi
extends RefCounted
## Trasforma le voci del verbale in frasi leggibili.


static func risposta(voce: Dictionary) -> String:
	if voce.tipo == "silenzio":
		return "(silenzio)"
	return "Sì." if voce.valore else "No."


static func citazione(archivio: Archivio, voce: Dictionary) -> String:
	if voce.tipo == "prova":
		return "Prova: «%s»" % archivio.testo(voce.id)
	return "«%s» %s" % [archivio.testo(voce.id), risposta(voce)]


static func citazioni(archivio: Archivio, verbale: Array, indici: Array) -> String:
	return "\n".join(indici.map(func(i: int) -> String: return citazione(archivio, verbale[i])))


## Come `citazioni`, ma dice anche a chi l'avevi detto, se non e' chi hai davanti adesso.
static func citazioni_storia(copione: Copione, verbale: Array, indici: Array, davanti: String) -> String:
	return "\n".join(indici.map(func(i: int) -> String:
		var voce: Dictionary = verbale[i]
		var testo := citazione(copione.archivio, voce)
		return testo if voce.chi == davanti or voce.tipo == "prova" else "%s, %s" % [copione.stanze[voce.chi].a_chi, testo]))


static func valore(archivio: Archivio, fatto: String, chiave: String) -> String:
	return archivio.fatti[fatto].valori[chiave]


## Le bugie disponibili per un segreto: tutti gli altri valori dello stesso fatto.
static func alternative(archivio: Archivio, segreto: Dictionary) -> String:
	var valori: Dictionary = archivio.fatti[segreto.fatto].valori
	var altri := valori.keys().filter(func(v: String) -> bool: return v != segreto.valore)
	return ", ".join(altri.map(func(v: String) -> String: return valori[v]))
