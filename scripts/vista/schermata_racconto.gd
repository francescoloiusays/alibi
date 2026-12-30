class_name SchermataRacconto
extends Control
## Pagine da leggere, con un solo pulsante in basso. Un testo troppo lungo per lo schermo passa alla pagina dopo.
##
## pagina = {blocchi: [...]}: vedi Blocchi per i tipi

signal finito

const BLOCCHI_PER_CEDERNE_UNO := 4
const ATTESA := 0.35        # un doppio tocco non deve saltare una pagina

var _colonna: VBoxContainer
var _scorri: ScrollContainer
var _avanti: Button
var _indietro: Button
var _pagine: Array = []
var _ultimo := ""
var _gruppi: Array = []     # di che nodi e' fatta ogni pagina sullo schermo
var _numero := 0
var _eta := 0.0


func prepara(pagine: Array, pulsante_finale := "Avanti") -> void:
	_pagine = pagine
	_ultimo = pulsante_finale
	var schermo := Stile.colonna(self, 22)
	_scorri = ScrollContainer.new()
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scorri.size_flags_vertical = SIZE_EXPAND_FILL
	schermo.add_child(_scorri)
	_colonna = VBoxContainer.new()
	_colonna.add_theme_constant_override("separation", 24)
	_colonna.alignment = BoxContainer.ALIGNMENT_CENTER
	_colonna.size_flags_horizontal = SIZE_EXPAND_FILL
	_colonna.size_flags_vertical = SIZE_EXPAND_FILL
	_scorri.add_child(_colonna)
	schermo.add_child(_pulsanti())
	for p: Dictionary in _pagine:
		for c in Blocchi.crea(p.blocchi):
			c.mouse_filter = MOUSE_FILTER_IGNORE if not c is FoglioVerbale else MOUSE_FILTER_PASS
			_colonna.add_child(c)
			c.set_meta("pagina", _pagine.find(p))
	_scorri.resized.connect(_impagina.call_deferred)
	_impagina()


func _pulsanti() -> Control:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 20)
	_indietro = Stile.pulsante("←", false)
	_indietro.custom_minimum_size = Vector2(112, 112)
	_indietro.pressed.connect(vai.bind(-1))
	_avanti = Stile.pulsante("Avanti")
	_avanti.size_flags_horizontal = SIZE_EXPAND_FILL
	_avanti.pressed.connect(vai.bind(1))
	riga.add_child(_indietro)
	riga.add_child(_avanti)
	return riga


func _process(delta: float) -> void:
	_eta += delta


## Misura i blocchi e li distribuisce in pagine che stanno nello schermo.
func _impagina() -> void:
	_colonna.modulate.a = 0.0
	for c: Control in _colonna.get_children():
		c.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var spazio := _scorri.size.y
	var distanza: int = _colonna.get_theme_constant("separation")
	var letto: Control = null if _gruppi.is_empty() else _gruppi[_numero][0]
	_gruppi = []
	var alto := 0.0
	var pagina := -1
	for c: Control in _colonna.get_children():
		var suo := c.get_combined_minimum_size().y
		if c.get_meta("pagina") != pagina or alto + suo > spazio:
			_gruppi.append([])
			alto = 0.0
			pagina = c.get_meta("pagina")
		_gruppi.back().append(c)
		alto += suo + distanza
	_gruppi = _senza_righe_sole(_gruppi)
	_numero = maxi(_gruppi.find_custom(func(g: Array) -> bool: return letto in g), 0)     # dove stavi leggendo
	_mostra()


## Un blocco rimasto solo in fondo si porta dietro quello prima, se li' ne restano abbastanza.
static func _senza_righe_sole(gruppi: Array) -> Array:
	var esito := gruppi.duplicate()
	for i in range(1, esito.size()):
		var prima: Array = esito[i - 1]
		var sola: bool = esito[i].size() == 1 and esito[i][0].get_meta("pagina") == prima[0].get_meta("pagina")
		if sola and prima.size() >= BLOCCHI_PER_CEDERNE_UNO and not esito[i][0] is FoglioVerbale:
			esito[i] = [prima.back()] + esito[i]
			esito[i - 1] = prima.slice(0, -1)
	return esito


func _mostra() -> void:
	for i in _gruppi.size():
		for c: Control in _gruppi[i]:
			c.visible = i == _numero
	_scorri.scroll_vertical = 0
	_indietro.visible = _numero > 0
	_avanti.text = _ultimo if _numero == _gruppi.size() - 1 else "Avanti"
	_colonna.modulate.a = 0.0
	create_tween().tween_property(_colonna, "modulate:a", 1.0, 0.25)
	_eta = 0.0
	_prendi_fuoco.call_deferred()


## Prendere il fuoco mentre un dito e' gia' su un pulsante annullerebbe il tocco.
func _prendi_fuoco() -> void:
	if not _avanti.is_pressed() and not _indietro.is_pressed():
		_avanti.grab_focus()


func vai(passo: int) -> void:
	if _eta < ATTESA or _gruppi.is_empty():
		return
	if _numero + passo >= _gruppi.size():
		finito.emit()
		return
	_numero = maxi(_numero + passo, 0)
	_mostra()


func pagine_a_schermo() -> int:
	return _gruppi.size()
