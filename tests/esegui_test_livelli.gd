extends ProvaBase
## I livelli di difficolta': gli aiuti di «facile» e «normale», e «difficile» che resta il copione com'e' scritto.

const SCHERMI: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(876, 1280), Vector2i(720, 1560)]     # 9:16, iPhone piccolo in Safari, telefono lungo
const FILE_PROVA := "user://prova_livelli_%d.cfg"
const VERBALE: Array = [{"tipo": "risposta", "id": "quaglia_cinema", "valore": true, "esito": "ok", "conflitti": [], "valida": true, "chi": "quaglia"}]

var copione: Copione
var gioco: Gioco


func elenco() -> Array[String]:
	return [
		"t_tre_livelli", "t_difficile_e_il_copione", "t_perdona_la_contraddizione", "t_perdona_il_segreto", "t_perdona_il_giornale", "t_perdona_il_tempo_scaduto", "t_risposta_buona_non_consuma",
		"t_ogni_capitolo_ricomincia", "t_giudice_ripete_la_frase", "t_rovere_perdona_l_accusa", "t_tempo", "t_salvataggi", "t_ripensaci_sta_nel_foglio", "t_scelta", "t_scelta_nello_schermo",
		"t_scelta_non_cancella", "t_ripasso", "t_rileggi", "t_finali_nascosti",
	]


func prepara() -> void:
	copione = Copione.carica()


func aspetta(secondi: float) -> void:
	await create_timer(secondi, true).timeout


func partita(livello: String, n := 1, altro: Dictionary = {}) -> Dictionary:
	var fatti := n - 1
	return Storia.nuova(5, livello).merged({"capitolo": n, "ramo": "cortesia" if n > 1 else "", "segni": range(fatti).map(func(_i: int) -> int: return 0),
		"esiti": range(fatti).map(func(_i: int) -> String: return "bene")}, true).merged(altro, true)


## Risponde bene, a sorte quando vanno bene tutte e due, finche' non arriva una domanda con una risposta che costa `esito`: la da' e restituisce la reazione.
func sbaglia(s: SedutaCapitolo, esito: String, seme := 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	while true:
		var mossa := s.prossima()
		if mossa.tipo == "fine":
			break
		if mossa.tipo == "avviso":
			continue
		for si: bool in [true, false]:
			if Capitolo.rispondi(copione.archivio, s.stato, s.domanda, si).verbale.back().esito == esito:
				return s.rispondi(si)
		var si := rng.randf() < 0.5
		s.rispondi(si if Capitolo.sicura(copione.archivio, s.stato, s.domanda, si) else not si)
	return {}


## Cerca un seme in cui quell'errore si possa fare.
func seduta_con(livello: String, esito: String, p := partita(livello)) -> Array:
	for seme in 60:
		var s := SedutaCapitolo.new(copione, p.merged({"seme": seme}, true))
		var reazione := sbaglia(s, esito, seme)
		if s.stato.verbale.size() > 0 and (not reazione.is_empty()):
			return [s, reazione]
	return []


func t_tre_livelli() -> bool:
	uguale(Livello.TUTTI.keys(), ["facile", "normale", "difficile"], "dal piu' facile")
	for id: String in Livello.TUTTI:
		pretendi(not Livello.TUTTI[id].nome.is_empty() and not Livello.TUTTI[id].spiega.is_empty(), "%s si spiega" % id)
	var perdonati := Livello.TUTTI.values().map(func(l: Dictionary) -> int: return l.perdonati)
	pretendi(perdonati[0] > perdonati[1] and perdonati[1] > perdonati[2], "sempre meno aiuti: %s" % [perdonati])
	uguale(Seduta.ANCORA.size(), perdonati[0], "c'e' una frase per ogni errore che resta")
	return true


func t_difficile_e_il_copione() -> bool:
	uguale(Storia.nuova(1).livello, "difficile", "senza dire altro valgono le regole del copione")
	var esito := seduta_con("difficile", "contraddizione")
	uguale([esito[0].stato.segni, esito[0].da_ripetere, esito[1].titolo], [1, false, "CONTRADDIZIONE"], "il primo errore costa subito")
	return true


func t_perdona_la_contraddizione() -> bool:
	var esito := seduta_con("normale", "contraddizione")
	var s: SedutaCapitolo = esito[0]
	var fatte := s.fatte()
	uguale([s.stato.segni, s.da_ripetere, esito[1].titolo, s.stato.verbale.back().esito], [0, true, "RIPENSACI", "ok"], "non entra a verbale")
	pretendi(esito[1].testo.contains("Prima: ") and esito[1].testo.contains("Adesso: "), "dice che cosa non torna: %s" % esito[1].testo)
	var id := s.domanda
	var ancora := s.prossima()
	uguale([ancora.tipo, ancora.testo, s.domanda, s.da_ripetere, s.fatte()], ["domanda", copione.archivio.testo(id), id, false, fatte], "torna la stessa domanda")
	var male := not Capitolo.sicura(copione.archivio, s.stato, id, true)
	s.rispondi(male)
	uguale([s.stato.segni, s.stato.verbale.back().id], [1, id], "la seconda volta vale")
	return true


func t_perdona_il_segreto() -> bool:
	var esito := seduta_con("normale", "scoperto")
	var s: SedutaCapitolo = esito[0]
	uguale([s.stato.usciti, s.stato.esito, s.da_ripetere], [[], "in_corso", true], "il segreto e' ancora salvo")
	uguale(esito[1].titolo, "RIPENSACI, O ESCE IL SEGRETO", "e si capisce perche'")
	return true


func t_perdona_il_giornale() -> bool:
	var esito := seduta_con("facile", "giornale", partita("facile", 2, {"verbale": VERBALE}))
	var s: SedutaCapitolo = esito[0]
	uguale([s.perdonati, s.da_ripetere, s.stato.verbale.any(func(v: Dictionary) -> bool: return v.esito == "giornale")], [2, true, false], "anche contro la Gazzetta")
	pretendi(esito[1].testo.contains("giornale"), "cita il giornale: %s" % esito[1].testo)
	return true


func t_perdona_il_tempo_scaduto() -> bool:
	var s := SedutaCapitolo.new(copione, partita("normale"))
	var prima := s.prossima()
	uguale([s.silenzio().titolo, s.stato.segni, s.stato.verbale, s.da_ripetere], ["TEMPO SCADUTO", 0, [], true], "la prima volta non costa")
	uguale(s.prossima(), prima, "e la domanda torna")
	uguale([s.silenzio().titolo, s.stato.segni], ["SILENZIO", 1], "la seconda si'")
	s = SedutaCapitolo.new(copione, partita("difficile"))
	s.prossima()
	uguale([s.silenzio().titolo, s.stato.segni], ["SILENZIO", 1], "a difficile costa subito")
	return true


func t_risposta_buona_non_consuma() -> bool:
	var s := SedutaCapitolo.new(copione, partita("normale"))
	for i in 5:
		s.prossima()
		s.rispondi(Capitolo.sicura(copione.archivio, s.stato, s.domanda, true))
	uguale([s.perdonati, s.fatte()], [1, 5], "chi risponde bene non spende niente")
	return true


func t_ogni_capitolo_ricomincia() -> bool:
	for n: int in [1, 2, 3, 4, 5]:
		var p := partita("facile", n)
		var s: Seduta = SedutaConfronto.new(copione, p) if n == 4 else (SedutaGiudice.new(copione, p) if n == 5 else SedutaCapitolo.new(copione, p))
		uguale(s.perdonati, Livello.TUTTI.facile.perdonati, "capitolo %d" % n)
	return true


func t_giudice_ripete_la_frase() -> bool:
	var prima := SedutaCapitolo.new(copione, partita("normale"))
	while prima.prossima().tipo != "fine":
		if prima.stato.esito == "in_corso":
			prima.rispondi(Capitolo.sicura(copione.archivio, prima.stato, prima.domanda, true))
	var s := SedutaGiudice.new(copione, partita("normale", 5, {"verbale": prima.stato.verbale}))
	var reazione := sbaglia(s, "contraddizione")
	var id := s.domanda
	uguale([reazione.titolo, s.stato.segni], ["RIPENSACI", 0], "anche davanti al giudice")
	uguale([s.prossima().testo, s.domanda], [copione.archivio.testo(id), id], "rilegge la stessa frase")
	return true


func t_rovere_perdona_l_accusa() -> bool:
	var frasi: Array = copione.testi.stanze.rovere.frasi
	var s := SedutaConfronto.new(copione, partita("normale", 4))
	while frasi[s.fatte()].mente:
		s.rispondi(false)
	var fatte := s.fatte()
	var prima := s.prossima()
	uguale([s.rispondi(false).titolo, s.stato.segni, s.fatte(), s.da_ripetere], ["RIPENSACI", 0, fatte, true], "l'accusa sbagliata non vale")
	uguale(s.prossima(), prima, "la frase torna")
	s.rispondi(false)
	uguale([s.stato.segni, s.fatte()], [1, fatte + 1], "la seconda si'")
	return true


func t_tempo() -> bool:
	var secondi := func(livello: String) -> Array:
		var s := SedutaCapitolo.new(copione, partita(livello))
		return [s.aspetto.secondi, s.aspetto.basso]
	uguale(secondi.call("difficile"), [8.0, true], "difficile: il tempo del copione")
	uguale(secondi.call("normale"), [12.0, true], "normale: meta' tempo in piu'")
	uguale(secondi.call("facile"), [0.0, true], "facile: senza conto alla rovescia, ma la stanza suona uguale")
	uguale(SedutaCapitolo.new(copione, partita("normale", 3)).aspetto.secondi, 0.0, "chi non ha fretta continua a non averne")
	return true


func t_salvataggi() -> bool:
	var file := FILE_PROVA % randi()
	var p := Storia.nuova(3, "facile")
	MemoriaStoria.scrivi(p, [6], file)
	uguale(MemoriaStoria.leggi(copione.archivio, file), {"partita": p, "finali": [6]}, "il livello si salva")
	var vecchia := p.duplicate()
	vecchia.erase("livello")
	MemoriaStoria.scrivi(vecchia, [6], file)
	uguale(MemoriaStoria.leggi(copione.archivio, file).partita.livello, "difficile", "una storia di prima dei livelli continua com'era")
	MemoriaStoria.scrivi(p.merged({"livello": "impossibile"}, true), [6], file)
	uguale(MemoriaStoria.leggi(copione.archivio, file), {"partita": {}, "finali": [6]}, "un livello che non esiste non blocca il gioco")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return true


## Le frasi che si possono citare insieme, dalle piu' lunghe: devono stare nel foglio piu' piccolo (telefono 9:16).
func t_ripensaci_sta_nel_foglio() -> bool:
	var foglio := CartaDomanda.new()
	root.add_child(foglio)
	foglio.misura = Vector2(648, 396)
	var testi := []
	for fatto: String in copione.archivio.fatti:
		testi.append_array(_conflitti(fatto))
	testi.sort_custom(func(a: Array, b: Array) -> bool: return a[1].length() > b[1].length())
	pretendi(testi.size() > 1000, "troppo pochi casi: %d" % testi.size())
	for t: Array in testi.slice(0, 150):
		foglio.mostra(t[0], t[1], "Rispondi di nuovo: %s." % Seduta.ANCORA[2])
		pretendi(foglio.ci_sta(), "%s: %s" % [t[0], t[1].replace("\n", " / ")])
	foglio.queue_free()
	passati += 1
	return true


## Tutti i gruppi piu' corti possibili di frasi su un fatto che, con una risposta in piu', si contraddicono o fanno uscire il segreto.
func _conflitti(fatto: String) -> Array:
	var a := copione.archivio
	var valori: Array = a.fatti[fatto].valori.keys()
	var tutte := (1 << valori.size()) - 1
	var segreto := 0
	for s: Dictionary in a.segreti:
		if s.fatto == fatto:
			segreto = 1 << valori.find(s.valore)
	var frasi := []
	for id: String in a.domande:
		if a.domande[id].condizione.keys() == [fatto]:
			var si: int = a.domande[id].condizione[fatto].reduce(func(m: int, v: String) -> int: return m | (1 << valori.find(v)), 0)
			var detta: String = a.domande[id].get("premessa", {}).get(fatto, "")     # si rilegge solo una cosa detta: negarla e' gia' una contraddizione
			for valore: bool in ([true, false] if detta.is_empty() else [true]):
				frasi.append({"id": id, "valore": valore, "tipo": "risposta", "chi": a.domande[id].stanza, "maschera": si if valore else tutte & ~si})
	var esito := []
	for ultima: Dictionary in frasi:
		var prima := frasi.filter(func(f: Dictionary) -> bool: return Storia.STANZE.find(f.chi) <= Storia.STANZE.find(ultima.chi) and f.id != ultima.id and f.chi != "giudice")
		_cerca(prima, 0, [], ultima.maschera, ultima, segreto, esito)
	return esito


func _cerca(prima: Array, da: int, scelte: Array, resta: int, ultima: Dictionary, segreto: int, esito: Array) -> void:
	if resta & ~segreto == 0:
		if not scelte.is_empty() and not _di_troppo(scelte, ultima, segreto):
			var verbale := scelte + [ultima]
			var citate := Testi.citazioni_storia(copione, verbale, range(scelte.size()), ultima.chi)
			var adesso := Testi.citazione(copione.archivio, ultima)
			esito.append([Seduta.RIPENSACI, "Prima: %s\nAdesso: %s" % [citate, adesso]] if resta == 0 else [SedutaCapitolo.ESCE, "%s\n%s" % [citate, adesso]])
		return
	for i in range(da, prima.size()):
		var f: Dictionary = prima[i]
		if resta & f.maschera != resta and not scelte.any(func(x: Dictionary) -> bool: return x.id == f.id or [x.chi, f.chi] in [["valsecchi", "malaspina"], ["malaspina", "valsecchi"]]):
			_cerca(prima, i + 1, scelte + [f], resta & f.maschera, ultima, segreto, esito)


## Vero se anche con una frase in meno il guaio ci sarebbe lo stesso: il gioco non la citerebbe.
func _di_troppo(scelte: Array, ultima: Dictionary, segreto: int) -> bool:
	return scelte.any(func(tolta: Dictionary) -> bool:
		var resta: int = ultima.maschera
		for f: Dictionary in scelte:
			if f != tolta:
				resta &= f.maschera
		return resta & ~segreto == 0)


# --- le schermate ---

func apri_gioco(p: Dictionary = {}) -> PercorsoStoria:
	root.size = SCHERMI[0]
	if gioco:
		gioco.queue_free()
	gioco = load("res://scene/gioco.tscn").instantiate()
	gioco.salva_progressi = false
	gioco.pausa_automatica = false
	root.add_child(gioco)
	gioco.progressi = Memoria.INIZIO
	gioco._suoni.muto = true
	gioco.storia.partita = p
	gioco.storia.finali = []
	gioco.apri_titolo()
	return gioco.storia


func pulsanti() -> Array:
	return gioco.schermata.find_children("*", "Button", true, false)


func scritte(dove: Node) -> Array:
	return dove.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func t_scelta() -> bool:
	for id: String in Livello.TUTTI:
		var storia := apri_gioco()
		gioco.schermata.storia_nuova.emit()
		uguale(gioco.schermata is SchermataLivelli, true, "prima si sceglie il livello")
		uguale(pulsanti().map(func(b: Button) -> String: return b.text), ["Facile", "Normale", "Difficile", "Indietro"], "tre livelli")
		for b: Button in pulsanti():
			if b.text == Livello.TUTTI[id].nome:
				b.pressed.emit()
		uguale([storia.partita.livello, storia.partita.capitolo, gioco.schermata is SchermataRacconto], [id, 1, true], "si comincia da %s" % id)
	return true


func t_scelta_nello_schermo() -> bool:
	apri_gioco()
	gioco.schermata.storia_nuova.emit()
	for misura in SCHERMI:
		root.size = misura
		await aspetta(0.1)
		var schermo := gioco.get_viewport_rect()
		var fine := 0.0
		for c: Control in gioco.schermata.find_children("*", "Label", true, false) + pulsanti():
			pretendi(schermo.encloses(c.get_global_rect()), "%s: fuori «%s» %s" % [misura, c.text, c.get_global_rect()])
		for c: Control in gioco.schermata.righe:
			pretendi(c.get_global_rect().position.y >= fine, "%s: righe una sull'altra" % misura)
			fine = c.get_global_rect().end.y
	root.size = SCHERMI[0]
	passati += 1
	return true


func t_scelta_non_cancella() -> bool:
	var storia := apri_gioco(partita("difficile", 3))
	gioco.schermata.storia_nuova.emit()
	pulsanti().back().pressed.emit()
	uguale([gioco.schermata is SchermataTitolo, storia.partita.capitolo], [true, 3], "tornando indietro la storia di prima c'e' ancora")
	return true


## Le pagine prima dell'interrogatorio: a facile e normale l'ultima rilegge quello che hai detto.
func t_ripasso() -> bool:
	for caso: Array in [["facile", 2, true], ["normale", 2, true], ["difficile", 2, false], ["normale", 4, false], ["normale", 5, true]]:
		var storia := apri_gioco(partita(caso[0], caso[1], {"verbale": VERBALE}))
		storia._capitolo()
		uguale("A verbale, finora" in scritte(gioco.schermata), caso[2], "%s, capitolo %d" % [caso[0], caso[1]])
	apri_gioco(partita("normale", 2, {"verbale": VERBALE})).riprendi()
	uguale(scritte(gioco.schermata).count("A verbale, finora"), 1, "riprendendo non si rilegge due volte")
	uguale("CAPITOLO 2" in scritte(gioco.schermata), true, "si riparte dal capitolo")
	apri_gioco(partita("normale", 1))._capitolo()
	uguale("A verbale, finora" in scritte(gioco.schermata), false, "all'inizio non c'e' niente da rileggere")
	return true


func t_rileggi() -> bool:
	for caso: Array in [["facile", "Rileggi", true], ["normale", "Pausa", false], ["difficile", "Pausa", false]]:
		apri_gioco(partita(caso[0], 2, {"verbale": VERBALE}))._interroga()
		await aspetta(0.6)
		var s: SchermataInterrogatorio = gioco.schermata
		uguale(s._pausa.text, caso[1], "%s: il pulsante" % caso[0])
		for volta in 2:
			s.pausa()
			await aspetta(0.05)
			uguale(scritte(s._velo).filter(func(t: String) -> bool: return t.contains("Al cinema Aurora")).size(), 1 if caso[2] else 0, "%s: le frasi dette, volta %d" % [caso[0], volta + 1])
			for b: Button in s._velo.find_children("*", "Button", true, false):
				pretendi(gioco.get_viewport_rect().encloses(b.get_global_rect()), "«%s» fuori schermo" % b.text)
			s.riprendi()
	return true


func t_finali_nascosti() -> bool:
	var storia := apri_gioco()
	storia.finali = [6]
	var righe: Array = storia.pagina_finali().blocchi.filter(func(b: Dictionary) -> bool: return b.tipo == "riga").map(func(b: Dictionary) -> String: return b.testo)
	uguale(righe, ["Finale non ancora scoperto…", "Finale non ancora scoperto…", "Finale non ancora scoperto…", "Finale non ancora scoperto…",
		"Finale non ancora scoperto…", "6. Un'altra sera"], "gli altri non dicono niente, neanche se si esce liberi")
	return true
