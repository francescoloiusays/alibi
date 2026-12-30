extends SceneTree
## Test della logica, lanciati da tests/tutti.sh. Argomento facoltativo: i nomi dei test da eseguire.

const PARTITE := 150

var passati := 0
var falliti := 0
var archivio: Archivio


func _initialize() -> void:
	archivio = Archivio.carica()
	var prove: Array[String] = [
		"t_dati_validi", "t_dati_rotti_segnalati", "t_mondi_rispettano_regole", "t_risposta_restringe",
		"t_contraddizione_da_segno_e_non_vale", "t_contraddizione_tra_fatti_diversi", "t_silenzio",
		"t_tre_segni_crollo", "t_esclusione_scopre_segreto", "t_prova_smentisce", "t_prova_cita_tutte_le_frasi", "t_prova_combacia",
		"t_stato_non_mutato", "t_casi_generati_validi", "t_esiste_sempre_risposta_sicura",
		"t_trappole_spiegabili", "t_stesso_seme_stessa_partita", "t_risposta_dopo_la_fine",
	]
	var scelti := OS.get_cmdline_user_args()
	for nome in prove:
		if not scelti.is_empty() and not nome in scelti:
			continue
		if call(nome) != true:
			falliti += 1
			push_error("FALLITO %s: non terminato" % nome)
	print("Risultato: %d passati, %d falliti" % [passati, falliti])
	quit(1 if falliti > 0 else 0)


func uguale(avuto: Variant, atteso: Variant, nome: String) -> void:
	if avuto == atteso:
		passati += 1
	else:
		falliti += 1
		push_error("FALLITO %s: atteso %s, avuto %s" % [nome, atteso, avuto])


func caso_di_prova(prove: Array = []) -> Dictionary:
	var segreto: Dictionary = {}
	for s: Dictionary in archivio.segreti:
		if s.fatto == "luogo" and s.valore == "porto":
			segreto = s
	return GeneraCaso.componi(archivio, {
		"verita": {"luogo": "porto", "mezzo": "tram", "compagnia": "aldo"},
		"segreti": [segreto], "prove": prove, "turni_prove": [], "domande": 10, "secondi": 5.0, "livello": 0,
	})


func risposte(coppie: Array, prove: Array = []) -> Dictionary:
	var stato := Interrogatorio.inizia(archivio, caso_di_prova(prove))
	for c: Array in coppie:
		stato = Interrogatorio.rispondi(archivio, stato, c[0], c[1])
	return stato


func t_dati_validi() -> bool:
	uguale(archivio.errori, PackedStringArray(), "dati senza errori")
	uguale(archivio.domande.size() >= 40, true, "almeno 40 domande")
	return true


func t_dati_rotti_segnalati() -> bool:
	var fatti := {"fatti": {"luogo": {"nome": "Dove", "valori": {"casa": "a casa", "porto": "al porto"}}},
		"regole": [], "segreti": [], "prove": []}
	var rotte := [
		{"id": "a", "testo": "x", "condizione": {"luogo": ["marte"]}},
		{"id": "b", "testo": "x", "condizione": {"boh": ["casa"]}},
		{"id": "c", "testo": "x", "condizione": {"luogo": ["casa", "porto"]}},
		{"id": "d", "testo": "", "condizione": {"luogo": ["casa"]}},
		{"id": "e", "testo": "x", "condizione": {"luogo": ["casa"]}},
		{"id": "e", "testo": "doppia", "condizione": {"luogo": ["casa"]}},
	]
	uguale(Archivio.costruisci(fatti, rotte).errori.size(), 5, "ogni domanda rotta e' segnalata")
	return true


func t_mondi_rispettano_regole() -> bool:
	for m: Dictionary in archivio.mondi:
		if (m.luogo == "casa") != (m.mezzo == "nessuno") or (m.luogo == "casa") != (m.rientro == "mai"):
			uguale(m, "mondo coerente", "regole")
	uguale(archivio.mondi.size(), 1744, "numero di serate possibili")
	return true


func t_risposta_restringe() -> bool:
	var s := risposte([["cinema", true]])
	uguale(s.segni, 0, "nessun segno")
	uguale(s.mondi.size() < archivio.mondi.size(), true, "mondi ridotti")
	uguale(s.verbale[0].esito, "ok", "voce ok")
	return true


func t_contraddizione_da_segno_e_non_vale() -> bool:
	var s := risposte([["cinema", true], ["zuppa", true], ["osteria", true]])
	uguale(s.segni, 1, "un segno")
	uguale(s.verbale[2].esito, "contraddizione", "esito")
	uguale(s.verbale[2].conflitti, [0], "indica solo la frase colpevole")
	uguale(s.verbale[2].valida, false, "la risposta contraddittoria non vale")
	s = Interrogatorio.rispondi(archivio, s, "cinema_film", true)
	uguale(s.segni, 1, "la prima versione resta valida")
	return true


func t_contraddizione_tra_fatti_diversi() -> bool:
	var s := risposte([["casa", true], ["aldo", true], ["ombrello", true]])
	uguale(s.verbale[2].conflitti, [0], "a casa non avevi l'ombrello")
	s = risposte([["aldo", true], ["cinema", true], ["x_cinema_aldo", false]])
	uguale(s.verbale[2].conflitti, [0, 1], "servono entrambe le frasi")
	return true


func t_silenzio() -> bool:
	var s := Interrogatorio.silenzio(archivio, risposte([]), "cinema")
	uguale(s.segni, 1, "il silenzio e' un segno")
	uguale(s.mondi.size(), archivio.mondi.size(), "ma non dichiara nulla")
	return true


func t_tre_segni_crollo() -> bool:
	var s := risposte([["cinema", true], ["osteria", true], ["osteria_oste", true], ["casa", true]])
	uguale(s.segni, 3, "tre segni")
	uguale(s.esito, "crollato", "crollo")
	return true


func t_esclusione_scopre_segreto() -> bool:
	var s := risposte([["casa", false], ["cinema", false]])
	uguale(s.esito, "in_corso", "ancora salvo")
	s = Interrogatorio.rispondi(archivio, s, "osteria", false)
	uguale(s.esito, "scoperto", "resta solo il porto")
	uguale(s.verbale[2].conflitti, [0, 1], "spiegazione per esclusione")
	uguale(risposte([["porto", true]]).esito, "scoperto", "ammissione diretta")
	return true


func t_prova_smentisce() -> bool:
	var s := risposte([["auto", true], ["cinema", true]], ["p_tram"])
	s = Interrogatorio.presenta_prova(archivio, s, "p_tram")
	uguale(s.segni, 1, "smentita")
	uguale(s.verbale[0].valida, false, "la bugia smentita cade")
	uguale(s.verbale[1].valida, true, "il resto regge")
	uguale(s.verbale[2].conflitti, [0], "la prova indica la bugia")
	s = Interrogatorio.rispondi(archivio, s, "tram", true)
	uguale(s.segni, 1, "ora il tram e' la versione valida")
	return true


func t_prova_cita_tutte_le_frasi() -> bool:
	var s := risposte([["valigia", true], ["x_tram_valigia", false]], ["p_tram"])
	s = Interrogatorio.presenta_prova(archivio, s, "p_tram")
	uguale(s.verbale[2].conflitti, [0, 1], "il no da solo non smentisce: servono entrambe le frasi")
	uguale([s.verbale[0].valida, s.verbale[1].valida], [true, false], "cade solo l'ultima")
	return true


func t_prova_combacia() -> bool:
	var s := Interrogatorio.presenta_prova(archivio, risposte([["tram", true]], ["p_tram"]), "p_tram")
	uguale(s.segni, 0, "nessun segno")
	uguale(s.verbale[1].esito, "ok", "combacia")
	return true


func t_stato_non_mutato() -> bool:
	var prima := risposte([["auto", true]], ["p_tram"])
	var copia := prima.duplicate(true)
	Interrogatorio.rispondi(archivio, prima, "tram", true)
	Interrogatorio.presenta_prova(archivio, prima, "p_tram")
	Interrogatorio.silenzio(archivio, prima, "tram")
	uguale(prima, copia, "lo stato originale resta intatto")
	return true


func t_casi_generati_validi() -> bool:
	var guasti := 0
	for seme in PARTITE:
		var caso := GeneraCaso.genera(archivio, seme % 7, seme)
		for s: Dictionary in caso.segreti:
			if caso.verita.get(s.fatto) != s.valore:
				guasti += 1
			for p: String in caso.prove:
				if archivio.prove[p].fatto == s.fatto:
					guasti += 1
		for p: String in caso.prove:
			if caso.verita.get(archivio.prove[p].fatto) != archivio.prove[p].valore:
				guasti += 1
	uguale(guasti, 0, "fascicoli coerenti e prove mai sul segreto")
	return true


func gioca(seme: int, strategia: Callable) -> Dictionary:
	return Giocatori.partita(archivio, seme % 7, seme, strategia)


func t_esiste_sempre_risposta_sicura() -> bool:
	var senza_uscita: Array[String] = []   # le lambda copiano gli interi, non gli array
	var persi := 0
	for seme in PARTITE:
		gioca(seme, func(a: Archivio, s: Dictionary, id: String, r: RandomNumberGenerator) -> bool:
			var si := Interrogatorio.risposta_sicura(a, s, id, true)
			var no := Interrogatorio.risposta_sicura(a, s, id, false)
			if not si and not no:
				senza_uscita.append(id)
			return r.randf() < 0.5 if si and no else si)
		if gioca(seme, Giocatori.con_memoria(99)).segni > 0:
			persi += 1
	uguale(senza_uscita.size(), 0, "mai senza una risposta sicura")
	uguale(persi, 0, "chi ricorda tutto non prende mai segni")
	return true


func t_trappole_spiegabili() -> bool:
	var ingiuste := 0
	var ripetute := 0
	var immediate := 0
	for seme in PARTITE:
		var s := gioca(seme, Giocatori.a_caso())
		var viste := {}
		var ultima := -1
		for v: Dictionary in s.verbale:
			if v.esito == "contraddizione" and (v.conflitti.is_empty() or v.conflitti.size() > 2):
				ingiuste += 1
			elif v.esito == "contraddizione" and v.conflitti.max() >= ultima:
				immediate += 1
			if v.tipo != "prova":
				ultima = s.verbale.find(v)
			if viste.has(v.id):
				ripetute += 1
			viste[v.id] = true
	uguale(ingiuste, 0, "ogni contraddizione si spiega con una o due frasi")
	uguale(immediate, 0, "mai una trappola sulla frase appena detta")
	uguale(ripetute, 0, "nessuna domanda ripetuta")
	return true


func t_stesso_seme_stessa_partita() -> bool:
	uguale(gioca(42, Giocatori.a_caso()).verbale, gioca(42, Giocatori.a_caso()).verbale, "partite riproducibili")
	return true


func t_risposta_dopo_la_fine() -> bool:
	var s := risposte([["porto", true]])
	uguale(Interrogatorio.rispondi(archivio, s, "cinema", true), s, "a partita finita non cambia nulla")
	return true
