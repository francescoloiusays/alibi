extends Node
## Salva in PNG le schermate della storia, disegnate dal gioco stesso (non e' una cattura dello schermo).
## Uso: godot --path . res://tools/provino_storia.tscn -- <cartella> <volti|letture|interrogatori|porta|finali|livelli>

var _gioco: Gioco
var _cartella := ""
var _numero := 0


func _ready() -> void:
	var argomenti := OS.get_cmdline_user_args()
	if argomenti.size() < 2:
		push_error("Uso: -- <cartella> <volti|letture|interrogatori|porta|finali|livelli>")
		get_tree().quit(1)
		return
	_cartella = argomenti[0]
	_gioco = load("res://scene/gioco.tscn").instantiate()
	_gioco.salva_progressi = false
	_gioco.pausa_automatica = false
	add_child(_gioco)
	_gioco._suoni.muto = true
	await call(argomenti[1])
	get_tree().quit()


func _partita(n: int, altro: Dictionary = {}) -> void:
	_gioco.storia.partita = Storia.nuova(5).merged({"capitolo": n, "ramo": "cortesia" if n > 1 else "",
		"segni": range(n - 1).map(func(_i: int) -> int: return 0), "esiti": range(n - 1).map(func(_i: int) -> String: return "bene")}, true).merged(altro, true)


func _scatta(nome: String, attesa := 0.5) -> void:
	await get_tree().create_timer(attesa).timeout
	RenderingServer.force_draw()
	var immagine := get_viewport().get_texture().get_image()
	var errore := immagine.save_png("%s/%02d_%s.png" % [_cartella, _numero, nome])
	if errore != OK:
		push_error("PNG non salvato: %s" % error_string(errore))
	_numero += 1


func _sfoglia(nome: String) -> void:
	await get_tree().create_timer(0.3).timeout
	var s: SchermataRacconto = _gioco.schermata
	for i in s.pagine_a_schermo():
		await _scatta("%s_%d" % [nome, i + 1], 0.4)
		if i < s.pagine_a_schermo() - 1:
			s._eta = 1.0
			s.vai(1)


func volti() -> void:
	_gioco.apri_titolo()
	await _scatta("titolo")
	var griglia := GridContainer.new()
	griglia.columns = 2
	var fondo := ColorRect.new()
	fondo.color = Stile.FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	add_child(griglia)
	for nome: String in ["quaglia", "valsecchi", "malaspina", "canarino", "rovere", "giudice"]:
		var v := Ispettore.new()
		v.ritratto = Ritratti.di(nome)
		v.sospetto = 0.12
		v.custom_minimum_size = Vector2(356, 420)
		v.clip_contents = true
		griglia.add_child(v)
	await _scatta("volti")
	for v: Ispettore in griglia.get_children():
		v.sospetto = 1.0
	await _scatta("volti_scaldati", 0.5)


func letture() -> void:
	_gioco.storia.comincia(5)
	await _sfoglia("prologo")
	for n in range(1, 6):
		_partita(n)
		_gioco.storia.riprendi()
		await _sfoglia("cap%d" % n)
	_partita(2, {"ramo": "lampada"})
	_gioco.storia.riprendi()
	await _sfoglia("cap2b")


func interrogatori() -> void:
	for n in range(1, 6):
		_partita(n)
		_gioco.storia._interroga()
		await _scatta("domanda_cap%d" % n, 2.6)
	_partita(1)
	_gioco.storia._interroga()
	await get_tree().create_timer(0.6).timeout
	var s: SchermataInterrogatorio = _gioco.schermata
	while s.stato.segni == 0:
		if s.fase == SchermataInterrogatorio.Fase.DOMANDA:
			var si := not Capitolo.sicura(_gioco.storia.copione.archivio, s.stato, s.domanda, true)
			s.rispondi(si if s.stato.verbale.size() > 1 else not si)
		await get_tree().create_timer(0.1).timeout
	await _scatta("contraddizione", 3.0)
	while _gioco.schermata is SchermataInterrogatorio:
		if s.fase == SchermataInterrogatorio.Fase.DOMANDA:
			s.rispondi(not Capitolo.sicura(_gioco.storia.copione.archivio, s.stato, s.domanda, true))
		s._eta_avviso = 1.0
		s.continua()
		await get_tree().create_timer(0.1).timeout
	await _sfoglia("esito_cap1")
	_partita(4)
	_gioco.storia._interroga()
	s = _gioco.schermata
	for vero: bool in [true, true, true, false]:
		await get_tree().create_timer(0.7).timeout
		s.rispondi(vero)
	await _scatta("rovere_scoperto", 2.4)


## La domanda della porta: chi nega senza che sia uscito niente, e poi fa il nome di Nina.
func porta() -> void:
	_partita(5)
	_gioco.storia._interroga()
	var s: SchermataInterrogatorio = _gioco.schermata
	s.seduta.stato = s.seduta.stato.merged({"esito": "salvo"}, true)     # le sei frasi sono gia' passate
	s._prossima()
	for si: bool in [false, true]:
		while s.fase != SchermataInterrogatorio.Fase.DOMANDA:
			s._eta_avviso = 1.0
			s.continua()
			await get_tree().create_timer(0.1).timeout
		await _scatta("porta_%s" % ("furto" if not si else "nome"), 3.5)
		s.rispondi(si)
		await _scatta("porta_%s_risposta" % ("furto" if not si else "nome"), 2.0)
	while _gioco.schermata is SchermataInterrogatorio:
		s._eta_avviso = 1.0
		s.continua()
		await get_tree().create_timer(0.1).timeout
	await _sfoglia("porta_finale")


## La scelta del livello, un errore perdonato, il verbale da rileggere, i finali ancora coperti.
func livelli() -> void:
	_gioco.storia.scegli_livello()
	await _scatta("scelta", 0.8)
	_partita(1, {"livello": "facile"})
	_gioco.storia._interroga()
	await get_tree().create_timer(0.6).timeout
	var s: SchermataInterrogatorio = _gioco.schermata
	while not s.seduta.da_ripetere:
		if s.fase == SchermataInterrogatorio.Fase.DOMANDA:
			var si := not Capitolo.sicura(_gioco.storia.copione.archivio, s.stato, s.domanda, true)
			s.rispondi(si if s.stato.verbale.size() > 1 else not si)
		await get_tree().create_timer(0.1).timeout
	await _scatta("ripensaci", 2.6)
	s._eta_avviso = 1.0
	s.continua()
	await get_tree().create_timer(2.0).timeout
	s.pausa()
	await _scatta("rileggi", 0.4)
	s.riprendi()
	_partita(2, {"livello": "normale", "verbale": s.stato.verbale})
	_gioco.storia._capitolo()
	await _sfoglia("ripasso")
	_gioco.storia.finali = [6]
	_gioco.storia.mostra_finali()
	await _scatta("finali", 0.8)


func finali() -> void:
	for f in range(1, 7):
		_gioco.storia.finali = MemoriaStoria.con_finale(_gioco.storia.finali, f)
		_partita(5, {"fase": "finale", "finale": f, "segni": [0, 0, 0, 0, 0], "usciti": ["nina"] if f == 3 else []})
		_gioco.storia.riprendi()
		await _sfoglia("finale%d" % f)
