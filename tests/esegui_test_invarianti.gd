extends ProvaBase
## Il controllore del Monte Carlo deve accorgersi dei guasti: qui gli si danno stati rovinati apposta.

var archivio: Archivio


func elenco() -> Array[String]:
	return ["t_stati_sani", "t_voce_persa_o_doppia", "t_segni_sbagliati", "t_spiegazione_sbagliata", "t_serate_sbagliate", "t_testi_rovinati", "t_domanda_ripetuta"]


func prepara() -> void:
	archivio = Archivio.carica()


## Tre risposte, l'ultima in contraddizione con la prima: [stato prima dell'ultima, stato dopo].
func contraddizione() -> Array[Dictionary]:
	var porto: Array = archivio.segreti.filter(func(s: Dictionary) -> bool: return s.fatto == "luogo" and s.valore == "porto")
	var stato := Interrogatorio.inizia(archivio, GeneraCaso.componi(archivio, {
		"verita": {"luogo": "porto", "mezzo": "tram", "compagnia": "aldo"},
		"segreti": porto, "prove": [], "turni_prove": [], "domande": 10, "secondi": 5.0, "livello": 0,
	}))
	stato = Interrogatorio.rispondi(archivio, stato, "cinema", true)
	stato = Interrogatorio.rispondi(archivio, stato, "zuppa", true)
	return [stato, Interrogatorio.rispondi(archivio, stato, "osteria", true)]


## Copia di uno stato con dei campi cambiati, e volendo con l'ultima voce del verbale ritoccata.
func rovinato(stato: Dictionary, campi: Dictionary, ultima: Dictionary = {}) -> Dictionary:
	var copia: Dictionary = stato.duplicate(true).merged(campi, true)
	var verbale: Array = copia.verbale
	return copia.merged({"verbale": verbale.slice(0, -1) + [verbale.back().merged(ultima, true)]}, true)


func trova(prima: Dictionary, dopo: Dictionary, atteso: String, nome: String) -> void:
	var guasti := Invarianti.voce(archivio, prima, dopo)
	uguale(guasti.any(func(g: String) -> bool: return g.contains(atteso)), true, "%s (trovati: %s)" % [nome, guasti])


func t_stati_sani() -> bool:
	var s := contraddizione()
	uguale(Invarianti.voce(archivio, s[0], s[1]), [] as Array[String], "una contraddizione vera non e' un guasto")
	uguale(Invarianti.voce(archivio, s[1], Interrogatorio.silenzio(archivio, s[1], "tram")), [] as Array[String], "nemmeno un silenzio")
	return true


func t_voce_persa_o_doppia() -> bool:
	var s := contraddizione()
	trova(s[0], s[0], "entrate 0 voci", "la risposta non e' finita a verbale")
	trova(s[0], s[1].merged({"verbale": s[1].verbale + [s[1].verbale.back()]}, true), "entrate 2 voci", "la risposta e' entrata due volte")
	return true


func t_segni_sbagliati() -> bool:
	var s := contraddizione()
	trova(s[0], rovinato(s[1], {"segni": 0}), "segni da 0 a 0", "contraddizione gratis")
	trova(s[0], rovinato(s[1], {"segni": 2}), "segni da 0 a 2", "contraddizione pagata doppia")
	trova(s[0].merged({"segni": 2}, true), rovinato(s[1], {"segni": 3}), "3 segni ed esito", "tre segni e la partita continua")
	return true


func t_spiegazione_sbagliata() -> bool:
	var s := contraddizione()
	trova(s[0], rovinato(s[1], {}, {"conflitti": []}), "senza spiegazione", "non dice perche'")
	trova(s[0], rovinato(s[1], {}, {"conflitti": [1]}), "non spiegano", "cita la frase sbagliata")
	trova(s[0], rovinato(s[1], {}, {"conflitti": [0, 1]}), "di troppo", "cita anche una frase innocente")
	return true


func t_serate_sbagliate() -> bool:
	var s := contraddizione()
	trova(s[0], rovinato(s[1], {"mondi": s[1].mondi.slice(1)}), "serate possibili", "ne manca una")
	trova(s[0], rovinato(s[1], {"mondi": PackedInt32Array()}), "serate possibili", "non ne resta nessuna")
	return true


func t_testi_rovinati() -> bool:
	for testo: String in ["", "Era al [i]cinema[/i]?", "Era %s?", "Era […]?"]:
		uguale(Invarianti.testo(testo, "prova").is_empty(), false, "«%s» e' rovinato" % testo)
	uguale(Invarianti.testo("Era al cinema?", "prova"), [] as Array[String], "un testo sano passa")
	return true


func t_domanda_ripetuta() -> bool:
	var sicura := func(_id: String, _si: bool) -> bool: return true
	var mai := func(_id: String, _si: bool) -> bool: return false
	var stato := contraddizione()[0]
	uguale(Invarianti.domanda(archivio, stato, "tram", sicura), [] as Array[String], "domanda nuova con una via d'uscita")
	uguale(Invarianti.domanda(archivio, stato, "cinema", sicura), ["cinema: gia' chiesta in questa partita"] as Array[String], "domanda ripetuta")
	uguale(Invarianti.domanda(archivio, stato, "tram", mai), ["tram: nessuna risposta sicura"] as Array[String], "senza via d'uscita")
	return true
