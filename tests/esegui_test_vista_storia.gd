extends ProvaBase
## La storia giocata dalle schermate vere: percorso, salvataggio, segni nascosti, impaginazione.

const SCHERMO := Vector2i(720, 1280)
const FILE_PROVA := "user://prova_storia_%d.cfg"

var gioco: Gioco


func elenco() -> Array[String]:
	return [
		"t_memoria", "t_memoria_rovinata", "t_storia_intera_nega", "t_storia_intera_confessa", "t_storia_intera_tradisce", "t_salvataggio_di_prima", "t_ripresa_a_meta",
		"t_segni_nascosti", "t_senza_tempo", "t_titolo", "t_ricomincia_chiede_conferma", "t_finali_segnati",
		"t_pagine_nello_schermo", "t_neretto", "t_testata", "t_invito_visibile", "t_doppio_tocco", "t_dito_sul_pulsante", "t_ridimensiona", "t_salvataggio_sicuro", "t_tasto_indietro", "t_verbale_spiega",
	]


func aspetta(secondi: float) -> void:
	await create_timer(secondi, true).timeout


func apri_gioco(cambi: Dictionary = {}) -> PercorsoStoria:
	root.size = SCHERMO
	if gioco:
		gioco.queue_free()
	gioco = load("res://scene/gioco.tscn").instantiate()
	gioco.salva_progressi = false
	gioco.pausa_automatica = false
	root.add_child(gioco)
	gioco.progressi = Memoria.INIZIO
	gioco._suoni.muto = true
	gioco.storia.partita = {} if cambi.is_empty() else Storia.nuova(5).merged(cambi, true)
	gioco.storia.finali = []
	gioco.apri_titolo()
	return gioco.storia


## Un capitolo gia' giocato bene, come lo lascerebbe la memoria.
func al_capitolo(n: int, altro: Dictionary = {}) -> Dictionary:
	var fatti := n - 1
	return {"capitolo": n, "ramo": "cortesia" if n > 1 else "", "segni": range(fatti).map(func(_i: int) -> int: return 0),
		"esiti": range(fatti).map(func(_i: int) -> String: return "bene")}.merged(altro, true)


func leggi_fino(tipo: Variant, giri := 60) -> void:
	for i in giri:
		if is_instance_of(gioco.schermata, tipo) or not gioco.schermata is SchermataRacconto:
			return
		gioco.schermata._eta = 1.0
		gioco.schermata.vai(1)
		await aspetta(0.05)


## Gioca con memoria perfetta fino al titolo. `finale` = risposte alle tre domande del giudice.
func gioca_tutto(finale: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for giro in 900:
		var s := gioco.schermata
		if s is SchermataTitolo:
			return
		if s is SchermataRacconto:
			await leggi_fino(SchermataTitolo, 1)
		elif s is SchermataInterrogatorio:
			if s.fase == SchermataInterrogatorio.Fase.DOMANDA:
				s.rispondi(_risposta(s.seduta, finale, rng))
			s._eta_avviso = 1.0
			s.continua()
			await aspetta(0.03)


func _risposta(seduta: Seduta, finale: Array, rng: RandomNumberGenerator) -> bool:
	if seduta is SedutaConfronto:
		return not gioco.storia.copione.testi.stanze.rovere.frasi[seduta.stato.risposte.size()].mente
	if seduta.stato.esito != "in_corso":
		return finale[seduta.risposte.size()]
	return GiocatoriStoria.con_memoria(99).call(gioco.storia.copione.archivio, seduta.stato, seduta.domanda, rng)


func t_memoria() -> bool:
	var archivio := Copione.carica().archivio
	var file := FILE_PROVA % randi()
	uguale(MemoriaStoria.leggi(archivio, file), {"partita": {}, "finali": []}, "senza file non c'e' storia")
	var p := Storia.nuova(3).merged({"capitolo": 4, "ramo": "lampada", "segni": [1, 0, 2], "esiti": ["male", "bene", "male"]}, true)
	MemoriaStoria.scrivi(p, [2, 5], file)
	uguale(MemoriaStoria.leggi(archivio, file), {"partita": p, "finali": [2, 5]}, "salva e rilegge")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	uguale(MemoriaStoria.con_finale([2, 5], 1), [1, 2, 5], "un finale nuovo")
	uguale(MemoriaStoria.con_finale([2, 5], 5), [2, 5], "uno gia' visto")
	return true


func t_memoria_rovinata() -> bool:
	var archivio := Copione.carica().archivio
	var file := FILE_PROVA % randi()
	MemoriaStoria.scrivi({"capitolo": 77}, [2, 99, "x"], file)
	uguale(MemoriaStoria.leggi(archivio, file), {"partita": {}, "finali": [2]}, "la partita rotta sparisce, i finali restano")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return true


func t_storia_intera_nega() -> bool:
	var storia := apri_gioco()
	storia.comincia(11)
	await gioca_tutto([false, false])
	uguale(gioco.schermata is SchermataTitolo, true, "si torna al titolo")
	uguale([storia.finali, storia.in_corso()], [[Storia.Finale.CHIODO], false], "chi ricorda tutto, nega e tace: il chiodo")
	return true


func t_storia_intera_tradisce() -> bool:
	var storia := apri_gioco()
	storia.comincia(11)
	await gioca_tutto([false, true])
	uguale(storia.finali, [Storia.Finale.DUE_TAZZE], "chi nega e fa il nome di Nina: due tazze")
	return true


## Chi ha gia' una storia a meta' sul telefono non deve perderla: nei salvataggi di prima «nome_fatto» non c'era.
func t_salvataggio_di_prima() -> bool:
	var archivio := Copione.carica().archivio
	var file := FILE_PROVA % randi()
	var p := Storia.nuova(3).merged({"capitolo": 4, "ramo": "lampada", "segni": [1, 0, 2], "esiti": ["male", "bene", "male"]}, true)
	var vecchia := p.duplicate()
	vecchia.erase("nome_fatto")
	MemoriaStoria.scrivi(vecchia, [2], file)
	uguale(MemoriaStoria.leggi(archivio, file), {"partita": vecchia.merged({"nome_fatto": false}), "finali": [2]}, "la partita vecchia si riprende")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return true


func t_storia_intera_confessa() -> bool:
	var storia := apri_gioco()
	storia.comincia(12)
	await gioca_tutto([true, false, true])
	uguale(storia.finali, [Storia.Finale.SGUARDO], "chi smaschera Rovere e dice tutto: lo sguardo")
	return true


func t_ripresa_a_meta() -> bool:
	var storia := apri_gioco()
	storia.comincia(13)
	await leggi_fino(SchermataInterrogatorio)
	await aspetta(0.6)
	uguale(gioco.schermata is SchermataInterrogatorio, true, "si arriva da Quaglia")
	var s: SchermataInterrogatorio = gioco.schermata
	for i in 3:
		s._scaduto()
	uguale([storia.partita.fase, storia.partita.esiti], ["esito", ["male"]], "l'esito e' salvato prima ancora di leggere l'avviso")
	storia.riprendi()
	await leggi_fino(SchermataInterrogatorio)
	uguale(storia.partita.capitolo, 2, "si riprende e si va avanti")
	uguale(gioco.schermata.seduta.stato.caso.stanza, "malaspina", "dal commissario")
	storia.riprendi()
	uguale(gioco.schermata is SchermataRacconto, true, "riaprendo si rilegge il verbale")
	return true


func apri_interrogatorio(cambi: Dictionary) -> SchermataInterrogatorio:
	var storia := apri_gioco(cambi)
	storia._interroga()
	await aspetta(0.6)
	return gioco.schermata


func sbaglia(s: SchermataInterrogatorio) -> void:
	for si: bool in [true, false]:
		var dopo := Capitolo.rispondi(gioco.storia.copione.archivio, s.stato, s.domanda, si)
		if dopo.segni > s.stato.segni:
			s.rispondi(si)
			return
	s.rispondi(Capitolo.sicura(gioco.storia.copione.archivio, s.stato, s.domanda, true))


func fino_al_segno(s: SchermataInterrogatorio) -> void:
	for i in 40:
		if s.fase == SchermataInterrogatorio.Fase.DOMANDA:
			sbaglia(s)
		if s.stato.segni > 0:
			break
		s._eta_avviso = 1.0
		s.continua()
		await aspetta(0.1)
	await aspetta(0.4)


func t_segni_nascosti() -> bool:
	var s := await apri_interrogatorio(al_capitolo(2))
	await fino_al_segno(s)
	uguale([s.stato.segni, s._segni.visible], [1, false], "la Valsecchi segna ma non lo dice")
	uguale(s.fase == SchermataInterrogatorio.Fase.AVVISO and s._carta._titolo.text == "CONTRADDIZIONE", false, "nessun avviso")
	s = await apri_interrogatorio(al_capitolo(3))
	await fino_al_segno(s)
	uguale(s._carta._testo.text, gioco.storia.copione.testi.stanze.canarino.reazione, "il Canarino smette di fischiettare")
	s = await apri_interrogatorio(al_capitolo(2, {"ramo": "lampada", "segni": [2], "esiti": ["male"]}))
	await fino_al_segno(s)
	uguale([s._segni.visible, s._segni.text], [true, "×··"], "Malaspina invece te lo fa pesare")
	return true


func t_senza_tempo() -> bool:
	for n: int in [3, 4, 5]:
		var s := await apri_interrogatorio(al_capitolo(n))
		await aspetta(0.3)
		uguale([s._barra.visible, s.fase], [false, SchermataInterrogatorio.Fase.DOMANDA], "capitolo %d senza conto alla rovescia" % n)
	uguale(gioco.schermata.seduta.totale(), 6, "il giudice ha sei frasi")
	return true


func testi_dei_pulsanti() -> Array:
	return gioco.schermata.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func t_titolo() -> bool:
	apri_gioco()
	uguale(testi_dei_pulsanti(), ["La notte di San Martino", "Casi sciolti", "Finali 0/6", "Suono: sì"], "prima volta")
	apri_gioco(al_capitolo(3))
	uguale(testi_dei_pulsanti(), ["Continua: capitolo 3", "Casi sciolti", "Da capo", "Finali 0/6", "Suono: sì"], "a meta' storia")
	gioco.schermata.comincia.emit()
	uguale(gioco.schermata is SchermataFascicolo, true, "i casi sciolti ci sono ancora")
	return true


func t_ricomincia_chiede_conferma() -> bool:
	var storia := apri_gioco(al_capitolo(3))
	var b: Button = gioco.schermata.find_children("*", "Button", true, false)[2]
	b.pressed.emit()
	uguale([b.text, storia.partita.capitolo], ["Sicuro?", 3], "il primo tocco chiede")
	b.pressed.emit()
	uguale([gioco.schermata is SchermataLivelli, storia.partita.capitolo], [true, 3], "il secondo fa scegliere il livello")
	gioco.schermata.scelto.emit("normale")
	uguale([storia.partita.capitolo, storia.partita.livello], [1, "normale"], "e da li' si ricomincia")
	return true


func t_finali_segnati() -> bool:
	var storia := apri_gioco()
	storia.finali = [1, 6]
	var righe: Array = storia.pagina_finali().blocchi.filter(func(b: Dictionary) -> bool: return b.tipo == "riga").map(func(b: Dictionary) -> String: return b.testo)
	uguale(righe.size(), 6, "sei finali in elenco")
	uguale([righe[0], righe[1], righe[5]], ["1. Lo sguardo", "Finale non ancora scoperto…", "6. Un'altra sera"], "noti e ignoti")
	return true


## Tutte le pagine di tutte le stanze e di tutti i finali, sullo schermo piu' corto (9:16).
func t_pagine_nello_schermo() -> bool:
	var storia := apri_gioco()
	var altezza := gioco.get_viewport_rect().size.y
	uguale(gioco.get_viewport_rect().size, Vector2(SCHERMO), "schermo 9:16")
	var casi := range(1, 6).map(func(n: int) -> Dictionary: return al_capitolo(n))
	casi += range(2, 5).map(func(n: int) -> Dictionary: return al_capitolo(n, {"ramo": "lampada", "usciti": ["museo"]}))
	for f in range(1, 7):
		casi.append(al_capitolo(5, {"fase": "finale", "finale": f, "segni": [0, 0, 0, 0, 0], "usciti": ["nina"]}))
	for caso: Dictionary in casi:
		storia.partita = Storia.nuova(5).merged(caso, true)
		storia.riprendi()
		await aspetta(0.1)
		var s: SchermataRacconto = gioco.schermata
		for i in s.pagine_a_schermo():
			await process_frame
			var fondo := s._scorri.size.y
			pretendi(s._colonna.get_combined_minimum_size().y <= fondo + 1.0, "pagina %d troppo alta: %s" % [i, caso])
			pretendi(s._avanti.get_global_rect().end.y <= altezza, "pulsante fuori: %s" % caso)
			if i < s.pagine_a_schermo() - 1:
				s._eta = 1.0
				s.vai(1)
	passati += 1
	return true


## Dopo un avviso si deve capire che basta un tocco.
func t_invito_visibile() -> bool:
	var s := await apri_interrogatorio(al_capitolo(1))
	s._scaduto()
	await aspetta(0.2)
	var dove := s._invito.get_global_rect()
	uguale([s._invito.is_visible_in_tree(), Rect2(Vector2.ZERO, s.size).encloses(dove)], [true, true], "invito dentro lo schermo: %s" % dove)
	return true


func t_neretto() -> bool:
	var largo := func(f: Font) -> float: return f.get_string_size("museo", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	uguale(largo.call(Stile.NERETTO) > largo.call(Stile.SERIF), true, "il grassetto e' davvero piu' largo")
	return true


func t_testata() -> bool:
	var storia := apri_gioco()
	for caso: Array in [[1, "La Gazzetta di Torrescura"], [2, "La Gazzetta, edizione del pomeriggio"], [3, ""], [5, "La Gazzetta"]]:
		storia.partita = Storia.nuova(5).merged(al_capitolo(caso[0]), true)
		storia._capitolo()
		var scritte := gioco.schermata.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		uguale(caso[1].is_empty() or caso[1] in scritte, true, "testata del capitolo %d" % caso[0])
		uguale("Mezza pagina di giornale" in scritte, false, "il titolo di servizio non si vede")
	return true


func t_doppio_tocco() -> bool:
	var s := await apri_capitolo(2)
	pretendi(s.pagine_a_schermo() >= 3, "servono almeno tre pagine")
	s._eta = 1.0
	s.vai(1)
	s.vai(1)
	uguale(s._numero, 1, "il secondo tocco subito dopo non salta una pagina")
	s._eta = 1.0
	s.vai(1)
	uguale(s._numero, 2, "uno dato con calma si'")
	return true


## Se la pagina si riscrive mentre un dito e' gia' su «←», il tocco non va perso.
func t_dito_sul_pulsante() -> bool:
	var s := await apri_capitolo(2)
	s._eta = 1.0
	s.vai(1)
	await aspetta(0.1)
	var premuto := [false]
	s._indietro.pressed.connect(func() -> void: premuto[0] = true)
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = s._indietro.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e, true)
		if giu:
			s._mostra()
		await aspetta(0.05)
	uguale(premuto[0], true, "il tocco arriva")
	uguale(gioco.get_viewport().gui_get_focus_owner() != null, true, "e per chi gioca da tastiera un pulsante attivo c'e' sempre")
	return true


func apri_capitolo(n: int) -> SchermataRacconto:
	apri_gioco(al_capitolo(n))._capitolo()
	await aspetta(0.3)
	return gioco.schermata


## Girando il telefono le pagine cambiano, ma resti sul testo che stavi leggendo.
func t_ridimensiona() -> bool:
	var s := await apri_capitolo(1)
	for i in 2:
		s._eta = 1.0
		s.vai(1)
	var letto: Control = s._gruppi[s._numero][0]
	var prima := s.pagine_a_schermo()
	root.size = Vector2i(720, 2400)
	await aspetta(0.3)
	pretendi(s.pagine_a_schermo() < prima, "su uno schermo alto servono meno pagine")
	uguale([letto.visible, letto in s._gruppi[s._numero]], [true, true], "si vede ancora lo stesso testo")
	root.size = SCHERMO
	await aspetta(0.3)
	uguale(letto.visible, true, "anche tornando indietro")
	return true


## Se il telefono si spegne mentre scrive, resta il salvataggio di prima.
func t_salvataggio_sicuro() -> bool:
	var archivio := Copione.carica().archivio
	var file := FILE_PROVA % randi()
	MemoriaStoria.scrivi(Storia.nuova(3), [2], file)
	var mozzo := FileAccess.open(file + MemoriaStoria.PROVVISORIO, FileAccess.WRITE)
	mozzo.store_string("[storia]\npartita={\"vers")
	mozzo.close()
	uguale(MemoriaStoria.leggi(archivio, file).finali, [2], "un file a meta' non rovina quello buono")
	MemoriaStoria.scrivi(Storia.nuova(3), [2, 3], file)
	uguale(MemoriaStoria.leggi(archivio, file).finali, [2, 3], "e il salvataggio dopo passa")
	uguale(FileAccess.file_exists(file + MemoriaStoria.PROVVISORIO), false, "senza lasciare avanzi")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return true


func t_tasto_indietro() -> bool:
	var storia := apri_gioco(al_capitolo(2))
	storia.riprendi()
	gioco._indietro()
	uguale(gioco.schermata is SchermataTitolo, true, "si torna al titolo")
	uguale(storia.partita.capitolo, 2, "senza perdere la storia")
	return true


func t_verbale_spiega() -> bool:
	var copione := Copione.carica()
	var s := Capitolo.apri(copione, Storia.nuova(1))
	s = Capitolo.rispondi(copione.archivio, s, "quaglia_cinema", true)
	var p := Storia.avanti(Storia.chiudi(copione.archivio, Storia.nuova(1), s))
	s = Capitolo.rispondi(copione.archivio, Capitolo.apri(copione, p), "valsecchi_alibi_osteria", true)
	var righe := RigheVerbale.capitolo(copione, s.verbale, s.da)
	uguale(righe.size(), 1, "solo il capitolo appena finito")
	uguale(righe[0].testo.contains("contraddice a Quaglia, «Al cinema Aurora c'era anche lei?» Sì."), true, "cita la bugia di prima: %s" % righe[0].testo)
	uguale(righe[0].rossa, true, "in rosso")
	var frasi: Array = copione.testi.stanze.rovere.frasi
	righe = RigheVerbale.confronto(frasi, [true, true, true, true, false])
	uguale([righe[0].rossa, righe[3].rossa, righe[4].rossa], [false, true, true], "Rovere: bugia passata e accusa sbagliata")
	uguale(righe[3].testo.contains("Mentiva. Alle otto era in casa"), true, "e spiega perche'")
	return true
