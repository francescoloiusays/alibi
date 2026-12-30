class_name PercorsoStoria
extends Node
## Porta avanti la storia: pagine da leggere, interrogatori, esiti, finali. Salva appena qualcosa e' deciso.

signal schermata_pronta(nuova: Control)   # chi ascolta la mette in scena, subito
signal uscita

const SALUTO := "Comincia"
const QUADRO_PROLOGO := "esodo"
const QUADRO_LIBERO := "uscita"
const QUADRO_ARRESTO := "corridoio"
const QUADRO_FINALI := "tavolo"
const IGNOTO := "Finale non ancora scoperto…"      # niente numero ne' altro: sarebbe un'anticipazione
const SENZA_RITRATTO := "canarino"        # quando si fa giorno la branda di sotto puo' essere vuota

var copione: Copione
var suoni: Suoni
var salva := true            # spento da provini e test
var partita: Dictionary = {}
var finali: Array = []


func carica() -> void:
	copione = Copione.carica()
	if copione.errori.is_empty():
		var letti := MemoriaStoria.leggi(copione.archivio)
		partita = letti.partita
		finali = letti.finali


func in_corso() -> bool:
	return not partita.is_empty()


## Finche' non si tocca un livello, la storia di prima resta dov'e'.
func scegli_livello() -> void:
	var s := SchermataLivelli.new()
	schermata_pronta.emit(s)
	s.scelto.connect(func(livello: String) -> void: comincia(randi() % 1000000, livello))
	s.indietro.connect(uscita.emit)
	s.prepara()


func comincia(seme: int, livello := Livello.COPIONE) -> void:
	_aggiorna(Storia.nuova(seme, livello))
	_leggi([{"blocchi": [_quadro(QUADRO_PROLOGO), _intestazione(copione.testi.titolo)] + copione.testi.prologo}], "Avanti", _capitolo)


## Dopo una pausa: prima quello che vale ancora a verbale, poi il punto in cui eri rimasto.
func riprendi() -> void:
	match partita.fase:
		"esito":
			_esito()
		"finale":
			_finale()
		_:
			if partita.verbale.is_empty() or _si_ripassa():
				_capitolo()
				return
			_leggi([_ripasso()], "Riprendi", _capitolo)


## Prima dell'interrogatorio, se il livello lo prevede. Da Rovere no: li' non si parla di quello che hai detto tu.
func _si_ripassa() -> bool:
	return Livello.di(partita).ripasso and not partita.verbale.is_empty() and partita.capitolo != 4


func _ripasso() -> Dictionary:
	return {"blocchi": [_intestazione("A verbale, finora"), {"tipo": "verbale", "righe": RigheVerbale.finora(copione, partita.verbale)}]}


func _capitolo() -> void:
	var stanza := Storia.stanza(partita)
	var c: Dictionary = copione.testi.capitoli[partita.capitolo - 1]
	var pagine := copione.pagine(stanza, Storia.contesto(copione.archivio, partita)).map(_con_titolo)
	pagine[0].blocchi = [{"tipo": "occhiello", "testo": "CAPITOLO %d" % partita.capitolo}, _intestazione(c.titolo),
		{"tipo": "nota", "testo": c.sottotitolo}] + _con_testata(pagine[0].blocchi)
	pagine[1].blocchi = [{"tipo": "ritratto", "testo": stanza}] + pagine[1].blocchi
	_leggi(pagine + ([_ripasso()] if _si_ripassa() else []), SALUTO, _interroga)


## Il titolo della prima pagina diventa la testata del giornale (in cella e' solo un pezzo strappato, senza testata).
func _con_testata(blocchi: Array) -> Array:
	var testata: String = blocchi[0].testo
	var resto := blocchi.slice(1)
	return [{"tipo": "testata", "testo": testata}] + resto if resto[0].tipo in Blocchi.SUL_GIORNALE else resto


func _con_titolo(pagina: Dictionary) -> Dictionary:
	var testa := [_intestazione(pagina.titolo)]
	if pagina.has("sottotitolo"):
		testa.append({"tipo": "nota", "testo": pagina.sottotitolo})
	return {"blocchi": testa + pagina.blocchi}


func _interroga() -> void:
	var s := SchermataInterrogatorio.new()
	schermata_pronta.emit(s)
	var seduta := _seduta()
	s.deciso.connect(_registra.bind(seduta))
	s.finito.connect(func(_stato: Dictionary) -> void: riprendi())
	s.prepara(seduta, suoni)


func _seduta() -> Seduta:
	match partita.capitolo:
		4: return SedutaConfronto.new(copione, partita)
		Storia.CAPITOLI: return SedutaGiudice.new(copione, partita)
	return SedutaCapitolo.new(copione, partita)


func _registra(stato: Dictionary, seduta: Seduta) -> void:
	if seduta is SedutaGiudice:
		var chiusa := Storia.chiudi_giudice(partita, stato, seduta.risposte)
		finali = MemoriaStoria.con_finale(finali, chiusa.finale)
		_aggiorna(chiusa)
	elif seduta is SedutaConfronto:
		_aggiorna(Storia.chiudi_confronto(partita, stato))
	else:
		_aggiorna(Storia.chiudi(copione.archivio, partita, stato))


func _esito() -> void:
	var stanza := Storia.stanza(partita)
	var esiti: Dictionary = copione.testi.stanze[stanza].esiti
	var contesto := Storia.contesto(copione.archivio, partita)
	var volto := [] if stanza == SENZA_RITRATTO else [{"tipo": "ritratto", "testo": stanza}]
	var pagine := [{"blocchi": volto + copione.scelti(esiti[partita.esiti.back()], contesto)}]
	if esiti.has("sempre"):
		pagine.append({"blocchi": copione.scelti(esiti.sempre, contesto)})
	pagine.append({"blocchi": [_intestazione("Il verbale")] + _conto() + [{"tipo": "verbale", "righe": _righe()}]})
	_leggi(pagine, "Capitolo %d" % (partita.capitolo + 1), func() -> void:
		_aggiorna(Storia.avanti(partita))
		_capitolo())


func _righe() -> Array:
	if partita.capitolo == 4:
		return RigheVerbale.confronto(copione.testi.stanze.rovere.frasi, partita.risposte_rovere)
	var stanza := Storia.stanza(partita)
	var da: int = partita.verbale.find_custom(func(v: Dictionary) -> bool: return v.chi == stanza)
	return RigheVerbale.capitolo(copione, partita.verbale, da)


func _conto() -> Array:
	var segni: int = partita.segni.back()
	var righe := [{"tipo": "riga", "testo": "Nessun segno." if segni == 0 else ("Un segno." if segni == 1 else "Segni: %d." % segni)}]
	if partita.capitolo == 4:
		righe.append({"tipo": "riga", "testo": "Rovere è smascherato." if partita.rovere else "Rovere ne esce intatto."})
	for id: String in partita.usciti:
		righe.append({"tipo": "riga", "testo": copione.segreto(id).avviso, "colore": Stile.ROSSO_CHIARO})
	return righe


func _finale() -> void:
	var f := copione.finale(partita.finale)
	var contesto := Storia.contesto(copione.archivio, partita)
	suoni.suona("salvo" if f.libero else "scoperto")
	var testa := [_quadro(QUADRO_LIBERO if f.libero else QUADRO_ARRESTO), {"tipo": "occhiello", "testo": "IN LIBERTÀ" if f.libero else "IN ARRESTO"}, _intestazione(f.titolo),
		{"tipo": "nota", "testo": copione.riga(partita.finale, contesto)}]
	var testo := copione.scelti(f.blocchi, contesto)
	_leggi([{"blocchi": testa + testo}, pagina_finali()], "Fine", func() -> void:
		_aggiorna({})
		uscita.emit())


func mostra_finali() -> void:
	_leggi([pagina_finali()], "Torna indietro", uscita.emit)


func pagina_finali() -> Dictionary:
	var blocchi := [_quadro(QUADRO_FINALI), _intestazione("I finali"), {"tipo": "nota", "testo": "Scoperti: %d di %d" % [finali.size(), copione.testi.finali.size()]}]
	for f: Dictionary in copione.testi.finali:
		var noto := int(f.numero) in finali
		blocchi.append({"tipo": "riga", "testo": "%d. %s" % [f.numero, f.titolo] if noto else IGNOTO,
			"colore": Stile.CARTA if noto else Stile.GRIGIO})
	return {"blocchi": blocchi}


func _leggi(pagine: Array, pulsante: String, dopo: Callable) -> void:
	var s := SchermataRacconto.new()
	schermata_pronta.emit(s)
	s.finito.connect(dopo, CONNECT_ONE_SHOT)
	s.prepara(pagine, pulsante)


func _intestazione(testo: String) -> Dictionary:
	return {"tipo": "intestazione", "testo": testo}


func _quadro(nome: String) -> Dictionary:
	return {"tipo": "quadro", "testo": nome}


func _aggiorna(nuova: Dictionary) -> void:
	partita = nuova
	if salva:
		MemoriaStoria.scrivi(partita, finali)
