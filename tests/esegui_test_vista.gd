extends SceneTree
## Test delle schermate e dei progressi. Uso: tests/tutti.sh

const FILE_PROVA := "user://prova_test.cfg"

var passati := 0
var falliti := 0
var gioco: Gioco


func _initialize() -> void:
	await process_frame
	var prove: Array[String] = [
		"t_progressi", "t_progressi_rovinati", "t_partita_intera", "t_swipe_corto_non_risponde",
		"t_swipe_risponde", "t_tempo_scaduto", "t_pausa_ferma_il_tempo", "t_pausa_in_transizione",
		"t_pulsante_sempre_visibile", "t_swipe_iniziato_prima", "t_sconfitta_registrata_subito", "t_riprova_appena_si_puo",
	]
	for nome in prove:
		if await call(nome) != true:
			falliti += 1
			push_error("FALLITO %s: non terminato" % nome)
	print("Vista: %d passati, %d falliti" % [passati, falliti])
	quit(1 if falliti > 0 else 0)


func uguale(avuto: Variant, atteso: Variant, nome: String) -> void:
	if avuto == atteso:
		passati += 1
	else:
		falliti += 1
		push_error("FALLITO %s: atteso %s, avuto %s" % [nome, atteso, avuto])


func aspetta(secondi: float) -> void:
	await create_timer(secondi, true).timeout


## Il dito che si appoggia appena il pulsante si accende non deve perdere il tocco.
func t_riprova_appena_si_puo() -> bool:
	var s := await apri_interrogatorio(5)
	for i in 3:
		s.seduta.silenzio()
	gioco._mostra_verbale(s.seduta.stato)
	var riprova: Button = gioco.schermata.find_children("*", "Button", true, false)[1]
	uguale([riprova.text, riprova.disabled], ["Riprova questo", true], "all'inizio non risponde")
	while riprova.disabled:
		await process_frame
	await _dito(riprova, true)
	await aspetta(0.12)
	await _dito(riprova, false)
	uguale(gioco.schermata is SchermataFascicolo, true, "il tocco vale")
	return true


func _dito(b: Button, giu: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = giu
	evento.position = b.get_global_rect().get_center()
	root.push_input(evento, true)
	await process_frame


func apri_interrogatorio(seme: int) -> SchermataInterrogatorio:
	if gioco:
		gioco.queue_free()
	gioco = load("res://scene/gioco.tscn").instantiate()
	gioco.salva_progressi = false
	gioco.pausa_automatica = false
	root.add_child(gioco)
	gioco.progressi = Memoria.INIZIO
	gioco._suoni.muto = true
	gioco.apri_caso(seme)
	gioco.schermata.pronto.emit()
	await aspetta(0.6)
	return gioco.schermata


func striscia(s: Control, dx: float) -> void:
	for passo: Array in [[true, 0.0], [null, dx / 2.0], [null, dx], [false, dx]]:
		var evento: InputEventMouse = InputEventMouseMotion.new() if passo[0] == null else InputEventMouseButton.new()
		evento.position = Vector2(360, 800) + Vector2(passo[1], 0)
		if evento is InputEventMouseButton:
			evento.button_index = MOUSE_BUTTON_LEFT
			evento.pressed = passo[0]
		s._gui_input(evento)


func t_progressi() -> bool:
	var p := Memoria.INIZIO
	for i in 3:
		p = Memoria.dopo_caso(p, true)
	uguale([p.serie, p.record, p.livello], [3, 3, 3], "tre vittorie")
	p = Memoria.dopo_caso(p, false)
	uguale([p.serie, p.record, p.livello], [0, 3, 2], "una sconfitta scende di un livello")
	Memoria.scrivi(p, FILE_PROVA)
	uguale(Memoria.leggi(FILE_PROVA), p, "salva e rilegge")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	uguale(Memoria.leggi(FILE_PROVA), Memoria.INIZIO, "senza file si parte da zero")
	return true


func t_progressi_rovinati() -> bool:
	var f := FileAccess.open(FILE_PROVA, FileAccess.WRITE)
	f.store_string("[progressi]\nlivello=\"boh\"\nserie=2\n")
	f.close()
	var p := Memoria.leggi(FILE_PROVA)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	uguale([p.livello, p.serie], [0, 2], "i valori rovinati tornano a zero")
	return true


func t_partita_intera() -> bool:
	var s := await apri_interrogatorio(5)
	var rng := RandomNumberGenerator.new()
	var giri := 0
	while gioco.schermata is SchermataInterrogatorio and giri < 200:
		giri += 1
		if s.fase == SchermataInterrogatorio.Fase.DOMANDA:
			s.rispondi(Giocatori.con_memoria(99).call(gioco.archivio, s.stato, s.domanda, rng))
		s.continua()
		await aspetta(0.1)
	uguale(gioco.schermata is SchermataVerbale, true, "si arriva al verbale")
	uguale([gioco.progressi.serie, gioco.progressi.livello], [1, 1], "vittoria registrata")
	var bottone: Button = gioco.schermata.find_children("*", "Button", true, false)[0]
	uguale(bottone.disabled, true, "il doppio tocco non salta il verbale")
	await aspetta(0.8)
	uguale(bottone.disabled, false, "poi il pulsante si attiva")
	gioco.schermata.altro_caso.emit()
	uguale(gioco.schermata is SchermataFascicolo, true, "si riparte dal fascicolo")
	return true


func t_swipe_corto_non_risponde() -> bool:
	var s := await apri_interrogatorio(6)
	striscia(s, 60)
	uguale([s.fase, s.stato.verbale.size()], [SchermataInterrogatorio.Fase.DOMANDA, 0], "swipe corto ignorato")
	return true


func t_swipe_risponde() -> bool:
	for dx: float in [200.0, -200.0]:
		var s := await apri_interrogatorio(6)
		striscia(s, dx)
		uguale(s.stato.verbale.size(), 1, "una risposta")
		uguale(s.stato.verbale[0].valore, dx > 0.0, "destra si', sinistra no")
		striscia(s, dx)
		uguale(s.stato.verbale.size(), 1, "il doppio swipe non risponde due volte")
	return true


func t_tempo_scaduto() -> bool:
	var s := await apri_interrogatorio(6)
	s._restano = 0.05
	await aspetta(1.6)
	uguale(s.stato.segni, 1, "silenzio = un segno")
	uguale(s.fase, SchermataInterrogatorio.Fase.AVVISO, "avviso mostrato")
	s.continua()
	await aspetta(0.1)
	uguale(s.fase, SchermataInterrogatorio.Fase.DOMANDA, "si va avanti")
	return true


func t_pausa_ferma_il_tempo() -> bool:
	var s := await apri_interrogatorio(6)
	await aspetta(1.5)
	s.pausa()
	var prima := s._restano
	await aspetta(0.4)
	uguale(s._restano, prima, "tempo fermo")
	uguale(s._velo.visible, true, "domanda coperta")
	s.riprendi()
	await aspetta(0.3)
	uguale(s._restano < prima, true, "tempo ripartito")
	return true


func t_pausa_in_transizione() -> bool:
	var s := await apri_interrogatorio(6)
	s.rispondi(Interrogatorio.risposta_sicura(gioco.archivio, s.stato, s.domanda, true))
	s.pausa()
	await aspetta(0.5)
	uguale(s.fase, SchermataInterrogatorio.Fase.TRANSIZIONE, "la domanda dopo aspetta")
	s.riprendi()
	await aspetta(0.5)
	uguale(s.fase, SchermataInterrogatorio.Fase.DOMANDA, "poi arriva")
	return true


func t_pulsante_sempre_visibile() -> bool:
	await apri_interrogatorio(1)
	var altezza := gioco.get_viewport_rect().size.y
	uguale(altezza, 1280.0, "schermo corto, 9:16")
	for seme in 6:
		gioco.progressi = Memoria.INIZIO.merged({"livello": 5}, true)
		gioco.apri_caso(seme)
		await aspetta(0.1)
		var b: Button = gioco.schermata.find_children("*", "Button", true, false)[0]
		uguale(b.get_global_rect().end.y <= altezza, true, "pulsante dentro lo schermo, seme %d" % seme)
	return true


func t_swipe_iniziato_prima() -> bool:
	var s := await apri_interrogatorio(6)
	var dito := InputEventMouseButton.new()
	dito.button_index = MOUSE_BUTTON_LEFT
	dito.pressed = true
	dito.position = Vector2(300, 800)
	s.rispondi(Interrogatorio.risposta_sicura(gioco.archivio, s.stato, s.domanda, true))
	s._gui_input(dito)
	await aspetta(0.5)
	var alzato: InputEventMouseButton = dito.duplicate()
	alzato.pressed = false
	alzato.position = Vector2(520, 800)
	s._gui_input(alzato)
	uguale(s.stato.verbale.size(), 1, "uno swipe iniziato prima non risponde alla domanda nuova")
	return true


func t_sconfitta_registrata_subito() -> bool:
	var s := await apri_interrogatorio(6)
	gioco.progressi = Memoria.INIZIO.merged({"serie": 2, "record": 2, "livello": 2}, true)
	for i in 3:
		s._scaduto()
	uguale([gioco.progressi.serie, gioco.progressi.livello], [0, 1], "chiudere l'app sull'avviso non cancella la sconfitta")
	return true
