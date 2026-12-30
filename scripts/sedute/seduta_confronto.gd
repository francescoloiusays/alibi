class_name SedutaConfronto
extends Seduta
## Capitolo 4: le domande non sono per te. Rovere racconta, tu dici «È vero» o «Mente».

var _testi: Dictionary


func _init(copione: Copione, partita: Dictionary) -> void:
	perdonati = Livello.di(partita).perdonati
	_testi = copione.testi.stanze.rovere
	stato = Confronto.inizia()
	aspetto = ASPETTO.merged({
		"volto": "rovere", "titolo": String(copione.stanze.rovere.nome).to_upper(), "si": "È vero", "no": "Mente",
		"pausa": "Rovere tossisce, per educazione.",
	}, true)


func prossima() -> Dictionary:
	da_ripetere = false
	return {"tipo": "fine"} if finita() else _chiedi("«%s»" % _testi.frasi[stato.risposte.size()].testo)


func rispondi(si: bool) -> Dictionary:
	var frase: Dictionary = _testi.frasi[stato.risposte.size()]
	if perdonati > 0 and not si and not frase.mente:
		return _perdona("«%s»\nNon hai niente per dire che mente." % frase.testo)
	stato = Confronto.rispondi(_testi.frasi, stato, si)
	if si:
		return {}
	if frase.mente:
		return avviso("", frase.scoperta, "", "prova", "prova")
	return avviso("ACCUSA SENZA PROVE", frase.get("accusa", _testi.senza_prove), "", "guaio", "segno")


func fatte() -> int:
	return stato.risposte.size()


func totale() -> int:
	return _testi.frasi.size()
