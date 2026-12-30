class_name SedutaGiudice
extends SedutaCapitolo
## Capitolo 5: sei frasi dai verbali, poi il cancelliere esce e restano tre domande. Chi nega ne ha al massimo due (la porta).

var risposte: Array = []        # alle domande senza cancelliere
var _scaletta: Array = []
var _letto_intermezzo := false


func _init(copione: Copione, partita: Dictionary) -> void:
	super(copione, partita)
	_scaletta = Giudice.scaletta(_rng)
	aspetto = aspetto.merged({"pausa": "Il cancelliere ne approfitta per un caffè."}, true)


func finita() -> bool:
	return stato.esito == "crollato" or risposte.size() == _da_fare()


func prossima() -> Dictionary:
	if finita():
		return {"tipo": "fine"}
	if da_ripetere:
		return _ripeti()
	if stato.esito == "in_corso":
		var turno: Dictionary = _scaletta[super.fatte()]
		domanda = Giudice.frase(_archivio, stato, turno.fatto, turno.vera, _rng)
		return _chiedi(_archivio.testo(domanda))
	if not _letto_intermezzo:
		_letto_intermezzo = true
		return avviso("", "\n".join(_testi().intermezzo.map(func(b: Dictionary) -> String: return b.testo)))
	return _chiedi(_domanda_libera().testo)


func rispondi(si: bool) -> Dictionary:
	if stato.esito == "in_corso":
		return super(si)
	var ultima := _domanda_libera()
	risposte = risposte + [si]
	return avviso("", ultima.si if si else ultima.no)


func fatte() -> int:
	return super() if not _letto_intermezzo else risposte.size()


func totale() -> int:
	return super() if not _letto_intermezzo else _da_fare()


## Quante domande senza cancelliere, viste le risposte date finora.
func _da_fare() -> int:
	if risposte.is_empty() or risposte[0]:
		return _testi().domande.size()
	return 2 if Storia.chiede_della_porta(stato.usciti, risposte) else 1


func _domanda_libera() -> Dictionary:
	return _testi().porta if Storia.chiede_della_porta(stato.usciti, risposte) else _testi().domande[risposte.size()]


func _testi() -> Dictionary:
	return _copione.testi.stanze.giudice
