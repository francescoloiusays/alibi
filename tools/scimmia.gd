extends SceneTree
## Una scimmia davanti al gioco vero: tocchi, swipe, tasti, pause, cambi di formato e chiusure a caso.
## Uso: python3 tools/scimmia.py, che le da' una cartella dei salvataggi tutta sua. Qui si rifiuta di toccare quelli veri.
## Scrive una riga GUASTO per ogni problema e alla fine FATTO {json}.

const CARTELLA := "alibi_scimmia"
const FORMATI: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280), Vector2i(720, 1440), Vector2i(1280, 800)]
const MOSSE_SENZA_NOVITA := 700     # oltre, il gioco e' bloccato
const RIPOSO_AUDIO_MS := 500
const PESI := {"pulsante": 46, "swipe": 24, "tocco": 10, "aspetta": 8, "tasto": 5, "indietro": 1, "sfondo": 1, "formato": 1, "chiudi": 1}

var gioco: Gioco
var rng := RandomNumberGenerator.new()
var seme := 0
var guasti := 0
var conti := {}
var _firma := ""
var _ferma_da := 0
var _nodi: Array[int] = []
var _premuto: Button


func _initialize() -> void:
	var argomenti := OS.get_cmdline_user_args()
	if argomenti.size() != 2 or not OS.get_user_data_dir().contains(CARTELLA):
		push_error("Usa python3 tools/scimmia.py: senza una cartella a parte scriverei sui salvataggi veri")
		quit(1)
		return
	seme = int(argomenti[0])
	rng.seed = seme
	seed(seme)          # anche i casi e la storia si rifanno uguali
	await process_frame
	await _apri()
	for i in int(argomenti[1]):
		await _mossa()
		_controlla()
	paused = false
	gioco.queue_free()
	await _fotogrammi(5)
	OS.delay_msec(RIPOSO_AUDIO_MS)      # l'audio va a tempo vero e qui il gioco corre: lascia finire i suoni in coda
	await _fotogrammi(5)
	print("FATTO ", JSON.stringify({"conti": conti, "guasti": guasti, "nodi": _nodi,
		"orfani": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}))
	quit(0)


func _segnala(guasto: String) -> void:
	guasti += 1
	print("GUASTO scimmia %d, mossa %d: %s" % [seme, conti.values().reduce(func(a: int, b: int) -> int: return a + b, 0), guasto])


func _conta(nome: String) -> void:
	conti[nome] = conti.get(nome, 0) + 1


func _apri() -> void:
	root.size = FORMATI[0]
	gioco = load("res://scene/gioco.tscn").instantiate()
	root.add_child(gioco)
	await _fotogrammi(3)


func _fotogrammi(quanti: int) -> void:
	for i in quanti:
		await process_frame


func _mossa() -> void:
	var tiro := rng.randi_range(1, PESI.values().reduce(func(a: int, b: int) -> int: return a + b))
	var scelta := ""
	for nome: String in PESI:
		tiro -= PESI[nome]
		if tiro <= 0:
			scelta = nome
			break
	_conta("mossa/" + scelta)
	match scelta:
		"pulsante": await _tocca_pulsante()
		"swipe": await _swipe()
		"tocco": await _tocca(_punto())
		"aspetta": await _fotogrammi(rng.randi_range(5, 150))
		"tasto": await _tasto()
		"indietro": await _indietro()
		"sfondo": gioco.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		"formato": root.size = FORMATI[rng.randi_range(0, FORMATI.size() - 1)]
		"chiudi": await _chiudi_e_riapri()
	await _fotogrammi(rng.randi_range(1, 18))


func _punto() -> Vector2:
	var schermo := root.get_visible_rect().size
	return Vector2(rng.randf() * schermo.x, rng.randf() * schermo.y)


func _dito(dove: Vector2, giu: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = giu
	e.position = dove
	e.global_position = dove
	root.push_input(e, true)


func _muovi(da: Vector2, a: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = a
	e.global_position = a
	e.relative = a - da
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)


func _tocca(dove: Vector2) -> void:
	_dito(dove, true)
	await process_frame
	_dito(dove, false)


func _swipe() -> void:
	var da := _punto()
	var verso := Vector2(rng.randf_range(-420, 420), rng.randf_range(-60, 60))
	_dito(da, true)
	for i in 5:
		await process_frame
		_muovi(da + verso * i / 5.0, da + verso * (i + 1) / 5.0)
	_dito(da + verso, false)


func _pulsanti() -> Array:
	var velo: Variant = gioco.schermata.get("_velo") if paused else gioco.schermata
	return [] if velo == null else velo.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled)


## Un pulsante che si vede deve stare nello schermo e rispondere al tocco: niente lo deve coprire.
func _tocca_pulsante() -> void:
	var pulsanti := _pulsanti()
	if pulsanti.is_empty():
		await _tocca(root.get_visible_rect().size / 2.0)     # negli avvisi si tocca il foglio
		return
	var b: Button = pulsanti[rng.randi_range(0, pulsanti.size() - 1)]
	var centro := b.get_global_rect().get_center()
	if not root.get_visible_rect().encloses(b.get_global_rect().grow(-2.0)):
		_segnala("«%s» esce dallo schermo a %s" % [b.text, root.size])
		return
	_premuto = null
	var ricorda := func() -> void: _premuto = b
	b.pressed.connect(ricorda)     # non button_down: Godot ogni tanto non lo manda, e il tocco vale lo stesso
	await _tocca(centro)
	if not is_instance_valid(b):
		return
	if _premuto != b and b.is_visible_in_tree():     # se nel frattempo e' scaduto il tempo, il pulsante non c'e' piu'
		var sopra := root.gui_get_hovered_control()
		_segnala("«%s» non risponde al tocco (%s, %s): sopra c'e' %s" % [b.text, _dove(), root.size,
			"niente" if sopra == null else "%s %s" % [sopra.get_class(), sopra.get_global_rect()]])
	b.pressed.disconnect(ricorda)


func _tasto() -> void:
	var tasti: Array[Key] = [KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_ESCAPE, KEY_TAB, KEY_SPACE]
	var e := InputEventKey.new()
	e.keycode = tasti[rng.randi_range(0, tasti.size() - 1)]
	e.physical_keycode = e.keycode
	for giu: bool in [true, false]:
		var copia: InputEventKey = e.duplicate()
		copia.pressed = giu
		root.push_input(copia, true)
		await process_frame


## Dal titolo il tasto indietro chiude il gioco: giusto, ma finirebbe la prova.
func _indietro() -> void:
	if not gioco.schermata is SchermataTitolo:
		gioco.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame


## Come quando il telefono chiude il gioco all'improvviso: riaprendo, la storia e' dov'era.
func _chiudi_e_riapri() -> void:
	var prima := [gioco.storia.partita, gioco.storia.finali, gioco.progressi]
	paused = false
	gioco.queue_free()
	await _fotogrammi(2)
	await _apri()
	var dopo := [gioco.storia.partita, gioco.storia.finali, gioco.progressi]
	for i in prima.size():
		if prima[i] != dopo[i]:
			_segnala("riaprendo cambia %s: %s invece di %s" % [["la storia", "i finali", "il livello"][i], dopo[i], prima[i]])


func _dove() -> String:
	return gioco.schermata.get_script().get_global_name()


func _controlla() -> void:
	if not is_instance_valid(gioco.schermata) or not gioco.schermata.is_inside_tree():
		_segnala("non c'e' nessuna schermata")
		return
	var s := gioco.schermata
	var nuova := "%d" % s.get_instance_id()
	if s is SchermataInterrogatorio:
		nuova += "/%d/%d/%s" % [s.seduta.fatte(), s.fase, paused]
		_controlla_foglio(s)
	elif s is SchermataRacconto:
		nuova += "/%d" % s._numero
	_ferma_da = 0 if nuova != _firma else _ferma_da + 1
	if nuova != _firma:
		_conta("schermata/" + _dove())
	_firma = nuova
	if _ferma_da == MOSSE_SENZA_NOVITA:
		_segnala("bloccato in %s" % _dove())
	if s is SchermataTitolo and _ferma_da == 3:
		_nodi.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	if paused and not s is SchermataInterrogatorio:
		_segnala("in pausa fuori dall'interrogatorio (%s)" % _dove())


## Il testo piu' lungo deve stare nel foglio, e il foglio non deve coprire i pulsanti.
func _controlla_foglio(s: SchermataInterrogatorio) -> void:
	var foglio := s._carta
	if s.fase in [SchermataInterrogatorio.Fase.DOMANDA, SchermataInterrogatorio.Fase.AVVISO] and maxf(foglio.size.y, foglio.get_combined_minimum_size().y) > foglio.misura.y + 1.0:
		_segnala("testo troppo lungo per il foglio (%d su %d, %s): %s" % [
			maxf(foglio.size.y, foglio.get_combined_minimum_size().y), foglio.misura.y, root.size, foglio._testo.text.replace("\n", " / ")])
