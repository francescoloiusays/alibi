class_name SchermataInterrogatorio
extends Control
## Una domanda alla volta: swipe a destra si', a sinistra no. Chi interroga e con che regole lo decide la Seduta.

signal deciso(stato: Dictionary)   # appena l'esito e' certo: qui si salvano i progressi
signal finito(stato: Dictionary)   # quando si puo' cambiare schermata

enum Fase { DOMANDA, TRANSIZIONE, AVVISO, FINE }

const SOGLIA := 120.0
const ATTESA_AVVISO := 0.45      # evita di chiudere un avviso con lo swipe precedente
const ULTIMI_SECONDI := 2.5
const VIBRAZIONE_MS := 90

var fase := Fase.TRANSIZIONE
var seduta: Seduta
var stato: Dictionary:
	get: return seduta.stato
var domanda: String:
	get: return seduta.domanda
var _deciso := false
var _suoni: Suoni
var _restano := 0.0
var _ultimo_tic := 0
var _eta_avviso := 0.0
var _inizio_dito := Vector2.INF
var _ispettore: Ispettore
var _carta: CartaDomanda
var _barra: ColorRect
var _conta: Label
var _segni: Label
var _no: Button
var _si: Button
var _invito: Label
var _pausa: Button
var _velo: ColorRect
var _appunti: VBoxContainer      # solo se si puo' rileggere: si riscrive a ogni pausa


func prepara(nuova_seduta: Seduta, suoni: Suoni) -> void:
	seduta = nuova_seduta
	_suoni = suoni
	_costruisci()
	resized.connect(_disponi)
	_disponi.call_deferred()
	_suoni.basso(seduta.aspetto.basso, 0)
	create_tween().tween_callback(_prossima).set_delay(0.35)


func _costruisci() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_ispettore = Ispettore.new()
	_ispettore.ritratto = Ritratti.di(seduta.aspetto.volto)
	add_child(_ispettore)
	_conta = Stile.etichetta("", 28, Stile.CARTA, Stile.MACCHINA)
	_segni = Stile.etichetta("", 40, Stile.ROSSO_CHIARO, Stile.MACCHINA)
	_segni.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_barra = ColorRect.new()
	_barra.color = Stile.CARTA
	_barra.mouse_filter = MOUSE_FILTER_IGNORE
	_carta = CartaDomanda.new(seduta.aspetto.si, seduta.aspetto.no)
	_carta.lettera_battuta.connect(func() -> void: _suoni.suona("tasto"))
	_no = Stile.pulsante("←  " + seduta.aspetto.no, false)
	_si = Stile.pulsante(seduta.aspetto.si + "  →", false)
	_no.pressed.connect(rispondi.bind(false))
	_si.pressed.connect(rispondi.bind(true))
	_invito = Stile.centrata(Stile.etichetta("Tocca per continuare", 30, Stile.GRIGIO, Stile.CORSIVO))
	_invito.autowrap_mode = TextServer.AUTOWRAP_OFF     # andando a capo si misura alta e finisce fuori schermo
	_invito.visible = false
	_pausa = Stile.pulsante("Rileggi" if seduta.aspetto.appunti else "Pausa", false)
	_pausa.pressed.connect(pausa)
	for nodo: Control in [_conta, _segni, _pausa, _barra, _no, _si, _invito, _carta]:
		add_child(nodo)
	for b: Button in [_no, _si, _pausa]:
		b.focus_mode = FOCUS_NONE
	_velo = _crea_velo()
	add_child(_velo)
	_aggiorna_testata()


func _crea_velo() -> ColorRect:
	var velo := ColorRect.new()
	velo.color = Stile.FONDO
	velo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	velo.visible = false
	velo.process_mode = PROCESS_MODE_ALWAYS   # l'unica cosa viva durante la pausa
	var v := Stile.colonna(velo)
	if seduta.aspetto.appunti:
		v.add_child(Stile.etichetta("A verbale, finora", 56, Stile.CARTA, Stile.NERETTO))
		_appunti = VBoxContainer.new()
		_appunti.size_flags_vertical = SIZE_EXPAND_FILL
		v.add_child(_appunti)
	else:
		Stile.molla(v)
		v.add_child(Stile.centrata(Stile.etichetta("In pausa", 72, Stile.CARTA, Stile.NERETTO)))
		v.add_child(Stile.centrata(Stile.etichetta(seduta.aspetto.pausa, 34, Stile.CARTA, Stile.CORSIVO)))
		Stile.molla(v)
	var b := Stile.pulsante("Riprendi")
	b.pressed.connect(riprendi)
	v.add_child(b)
	return velo


func _disponi() -> void:
	var w := size.x
	var h := size.y
	var largo := minf(w - 72.0, 760.0)
	_ispettore.position = Vector2.ZERO
	_ispettore.size = Vector2(w, h * 0.5)
	_conta.position = Vector2(36, 28)
	_conta.size = Vector2(260, 40)
	_pausa.position = Vector2(36, 80)
	_pausa.size = Vector2(140, 88)
	_segni.position = Vector2(w - 296, 20)
	_segni.size = Vector2(260, 50)
	_carta.riposo = Vector2((w - largo) / 2.0, h * 0.5 + 10.0)
	_carta.misura = Vector2(largo, h * 0.31)
	_carta.position = _carta.riposo
	_barra.position = Vector2(_carta.riposo.x, h * 0.835)
	_barra.size.y = 6
	var riga := h * 0.865
	_no.position = Vector2(_carta.riposo.x, riga)
	_no.size = Vector2(largo / 2.0 - 12, 110)
	_si.position = Vector2(_carta.riposo.x + largo / 2.0 + 12, riga)
	_si.size = _no.size
	_invito.position = Vector2(_carta.riposo.x, riga)
	_invito.size = Vector2(largo, 110)


func _process(delta: float) -> void:
	_ispettore.sguardo = lerpf(_ispettore.sguardo, clampf((_carta.position.x - _carta.riposo.x) / 200.0, -1, 1), delta * 10.0)
	if fase == Fase.AVVISO:
		_eta_avviso += delta
	if fase != Fase.DOMANDA or not _a_tempo():
		return
	if _carta.finito_di_scrivere():
		_restano -= delta
	_mostra_tempo()
	if _restano <= 0.0:
		_scaduto()


func _a_tempo() -> bool:
	return seduta.aspetto.secondi > 0.0


func _mostra_tempo() -> void:
	_barra.size.x = _carta.size.x * clampf(_restano / seduta.aspetto.secondi, 0.0, 1.0)
	var urgente := _restano < ULTIMI_SECONDI
	_barra.color = Stile.ROSSO_CHIARO if urgente else Stile.CARTA
	var tic := ceili(_restano * 2.0)
	if urgente and tic != _ultimo_tic:
		_ultimo_tic = tic
		_suoni.suona("tic")


func _prossima() -> void:
	var mossa := seduta.prossima()
	_controlla_se_deciso()
	if mossa.tipo == "fine":
		fase = Fase.FINE
		_suoni.basso(false)
		finito.emit(stato)
		return
	if mossa.tipo == "avviso":
		_avvisa(mossa)
		return
	_restano = seduta.aspetto.secondi
	_ultimo_tic = 0
	fase = Fase.DOMANDA
	_comandi(true)
	_aggiorna_testata()
	_ispettore.umore(0.12 + (seduta.segni() * 0.25 if seduta.aspetto.segni_visibili else 0.0))
	_suoni.suona("carta")
	_carta.mostra(mossa.titolo, mossa.testo)


func rispondi(si: bool) -> void:
	if fase != Fase.DOMANDA:
		return
	fase = Fase.TRANSIZIONE
	var reazione := seduta.rispondi(si)
	_controlla_se_deciso()
	_suoni.suona("carta")
	_carta.vola(si)
	var dopo: Callable = _prossima if reazione.is_empty() else _avvisa.bind(reazione)
	create_tween().tween_callback(dopo).set_delay(0.26)


func _controlla_se_deciso() -> void:
	if not _deciso and seduta.finita():
		_deciso = true
		deciso.emit(stato)


func _scaduto() -> void:
	var reazione := seduta.silenzio()
	_controlla_se_deciso()
	_avvisa(reazione)


func _avvisa(avviso: Dictionary) -> void:
	var guaio: bool = avviso.tono == "guaio"
	fase = Fase.AVVISO
	_eta_avviso = 0.0
	_comandi(false)
	_aggiorna_testata()
	_carta.mostra(avviso.titolo, avviso.testo, avviso.nota, guaio)
	_suoni.basso(seduta.aspetto.basso and not seduta.finita(), seduta.segni() if seduta.aspetto.segni_visibili else 0)
	if not avviso.suono.is_empty():
		_suoni.suona(avviso.suono)
	if not guaio:
		_ispettore.umore(0.3)
		return
	_ispettore.umore(1.0)
	_ispettore.colpo()
	Input.vibrate_handheld(VIBRAZIONE_MS)


func continua() -> void:
	if fase == Fase.AVVISO and _eta_avviso >= ATTESA_AVVISO:
		fase = Fase.TRANSIZIONE
		_prossima()


## Ferma tutto (tempo, animazioni, basso) e copre la domanda, cosi' la pausa non e' un aiuto.
func pausa() -> void:
	if fase == Fase.FINE or get_tree().paused:
		return
	_inizio_dito = Vector2.INF
	if _appunti:
		_scrivi_appunti()
	_velo.visible = true
	get_tree().paused = true


func _scrivi_appunti() -> void:
	for vecchio in _appunti.get_children():
		_appunti.remove_child(vecchio)
		vecchio.queue_free()
	var righe := seduta.appunti()
	_appunti.add_child(Stile.etichetta("Non hai ancora detto niente.", 34, Stile.GRIGIO, Stile.CORSIVO) if righe.is_empty() else FoglioVerbale.new(righe))


func riprendi() -> void:
	get_tree().paused = false
	_velo.visible = false
	if fase == Fase.DOMANDA:
		_carta.torna()


func _comandi(attivi: bool) -> void:
	_no.visible = attivi
	_si.visible = attivi
	_barra.visible = attivi and _a_tempo()
	_invito.visible = not attivi


func _aggiorna_testata() -> void:
	var totale := seduta.totale()
	_conta.text = "%d di %d" % [clampi(seduta.fatte() + (1 if fase == Fase.DOMANDA else 0), 1, totale), totale]
	_segni.visible = seduta.aspetto.segni_visibili
	_segni.text = "×".repeat(seduta.segni()) + "·".repeat(Interrogatorio.SEGNI_MASSIMI - seduta.segni())


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed and fase == Fase.AVVISO:
			continua()
		elif evento.pressed and fase == Fase.DOMANDA:
			_inizio_dito = evento.position
		else:
			_rilascia(evento.position)
	elif evento is InputEventMouseMotion and fase == Fase.DOMANDA and _inizio_dito != Vector2.INF:
		_carta.trascina(evento.position.x - _inizio_dito.x)


func _rilascia(dove: Vector2) -> void:
	var dx := dove.x - _inizio_dito.x if _inizio_dito != Vector2.INF else 0.0
	_inizio_dito = Vector2.INF
	if fase != Fase.DOMANDA:
		return
	if absf(dx) >= SOGLIA:
		rispondi(dx > 0.0)
	else:
		_carta.torna()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento.is_pressed() or evento.is_echo():
		return
	if evento.is_action("ui_right"):
		rispondi(true)
	elif evento.is_action("ui_left"):
		rispondi(false)
	elif evento.is_action("ui_accept"):
		continua()
	elif evento.is_action("ui_cancel"):
		pausa()
