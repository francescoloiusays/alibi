class_name SedutaCaso
extends Seduta
## Un caso sciolto, generato a caso: l'ispettore di sempre.

var _archivio: Archivio
var _rng := RandomNumberGenerator.new()


func _init(archivio: Archivio, caso: Dictionary, seme: int) -> void:
	_archivio = archivio
	_rng.seed = seme
	stato = Interrogatorio.inizia(archivio, caso)
	aspetto = ASPETTO.merged({"secondi": caso.secondi}, true)


func prossima() -> Dictionary:
	if finita():
		return {"tipo": "fine"}
	var mossa := ScegliMossa.prossima(_archivio, stato, _rng)
	if mossa.tipo == "prova":
		stato = Interrogatorio.presenta_prova(_archivio, stato, mossa.id)
		return _avviso_prova(stato.verbale.back())
	domanda = mossa.id
	return _chiedi(_archivio.testo(domanda))


func rispondi(si: bool) -> Dictionary:
	stato = Interrogatorio.rispondi(_archivio, stato, domanda, si)
	var voce: Dictionary = stato.verbale.back()
	if voce.esito == "ok":
		return {}
	var prima := Testi.citazioni(_archivio, stato.verbale, voce.conflitti)
	var adesso := Testi.citazione(_archivio, voce)
	if voce.esito == "scoperto":
		return avviso("SEGRETO SCOPERTO", adesso if prima.is_empty() else "%s\n%s" % [prima, adesso],
			"Ora l'ispettore sa tutto.", "guaio", "scoperto")
	return avviso("CONTRADDIZIONE", "Prima: %s\nAdesso: %s" % [prima, adesso], "Resta valida la prima versione.", "guaio", "segno")


func silenzio() -> Dictionary:
	stato = Interrogatorio.silenzio(_archivio, stato, domanda)
	return avviso("SILENZIO", "Non risponde? Lo scrivo nel verbale.", "", "guaio", "segno")


func _avviso_prova(voce: Dictionary) -> Dictionary:
	var testo := _archivio.testo(voce.id)
	if voce.esito != "smentita":
		return avviso("PROVA", testo, "Tienine conto nelle prossime risposte.", "prova", "prova")
	return avviso("PROVA", "%s\nMa lei: %s" % [testo, Testi.citazioni(_archivio, stato.verbale, voce.conflitti)],
		"La bugia è caduta: d'ora in poi vale la prova." if voce.conflitti.size() == 1
		else "Insieme non reggono: l'ultima cade e vale la prova.", "guaio", "segno")
