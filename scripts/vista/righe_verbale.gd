class_name RigheVerbale
extends RefCounted
## Il verbale di un capitolo in righe da leggere: {testo, rossa}. In rosso le frasi che ti hanno tradito.

const LEGAMI := {"contraddizione": "contraddice", "smentita": "smentisce", "scoperto": "insieme a"}


## Le voci da `da` in poi. Le frasi dei capitoli prima si citano per intero, con il nome di chi le ha sentite.
static func capitolo(copione: Copione, verbale: Array, da: int) -> Array:
	var colpevoli := {}
	for v: Dictionary in verbale:
		for i: int in v.conflitti:
			colpevoli[i] = true
	return range(da, verbale.size()).map(func(i: int) -> Dictionary:
		var v: Dictionary = verbale[i]
		return {"testo": Testi.citazione(copione.archivio, v) + _perche(copione, verbale, v),
			"rossa": v.esito != "ok" or colpevoli.has(i)})


static func _perche(copione: Copione, verbale: Array, v: Dictionary) -> String:
	if v.esito == "giornale":
		return "\n→ sul giornale: «%s»" % copione.archivio.domande[v.id].smentita
	if v.conflitti.is_empty():
		return ""
	return "\n→ %s %s" % [LEGAMI[v.esito], Testi.citazioni_storia(copione, verbale, v.conflitti, v.chi).replace("\n", " e ")]


## Quello che vale ancora, detto o provato: per chi riprende la storia dopo una pausa.
static func finora(copione: Copione, verbale: Array) -> Array:
	return verbale.filter(func(v: Dictionary) -> bool: return v.valida).map(func(v: Dictionary) -> Dictionary:
		var chi: String = copione.stanze[v.chi].nome
		return {"testo": "%s: %s" % [chi, Testi.citazione(copione.archivio, v)], "rossa": false})


static func confronto(frasi: Array, risposte: Array) -> Array:
	return range(risposte.size()).map(func(i: int) -> Dictionary:
		var f: Dictionary = frasi[i]
		var sbagliata: bool = risposte[i] == f.mente
		var testo := "«%s» %s" % [f.testo, "È vero." if risposte[i] else "Mente."]
		if (sbagliata or f.mente) and not f.perche.is_empty():
			testo += "\n→ %s%s." % ["Mentiva. " if sbagliata and f.mente else "", f.perche]
		return {"testo": testo, "rossa": sbagliata})
