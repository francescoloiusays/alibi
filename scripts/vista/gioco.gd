class_name Gioco
extends Control
## Regia delle schermate. Casi sciolti: titolo → fascicolo → interrogatorio → verbale. La storia la guida PercorsoStoria.

const PELLICOLA: Shader = preload("res://assets/noir/pellicola.gdshader")

var archivio: Archivio
var progressi: Dictionary = Memoria.INIZIO
var pausa_automatica := true
var salva_progressi := true:     # spento da provini e test
	set(valore):
		salva_progressi = valore
		storia.salva = valore
var storia := PercorsoStoria.new()
var schermata: Control
var _suoni := Suoni.new()
var _caso: Dictionary = {}
var _pellicola := ColorRect.new()
var _seme := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_suoni)
	_metti_pellicola()
	archivio = Archivio.carica()
	storia.carica()
	var errori := archivio.errori + storia.copione.errori
	if not errori.is_empty():
		push_error("Dati non validi:\n" + "\n".join(errori))
		add_child(Stile.etichetta("Il gioco non riesce a leggere i suoi dati. Prova a reinstallarlo.", 36))
		return
	progressi = Memoria.leggi()
	_suoni.muto = progressi.muto
	storia.suoni = _suoni
	storia.schermata_pronta.connect(_cambia)
	storia.uscita.connect(apri_titolo)
	add_child(storia)
	get_viewport().size_changed.connect(_rispetta_bordi)
	_rispetta_bordi()
	apri_titolo()


## La grana sta sopra a tutte le schermate e non prende i tocchi.
func _metti_pellicola() -> void:
	var m := ShaderMaterial.new()
	m.shader = PELLICOLA
	_pellicola.material = m
	_pellicola.mouse_filter = MOUSE_FILTER_IGNORE
	_pellicola.z_index = 100
	_pellicola.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_pellicola)


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_WM_GO_BACK_REQUEST:
		_indietro()
	if cosa in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if pausa_automatica and schermata is SchermataInterrogatorio:
			schermata.pausa()


## Tasto indietro di Android: pausa, poi titolo, poi uscita. Mai una chiusura a meta' caso.
func _indietro() -> void:
	if schermata is SchermataInterrogatorio:
		schermata.pausa()
	elif schermata is SchermataTitolo:
		get_tree().quit()
	else:
		apri_titolo()


func apri_titolo() -> void:
	var s := SchermataTitolo.new()
	_cambia(s)
	s.prepara(progressi, storia)
	s.comincia.connect(nuovo_caso)
	s.storia_nuova.connect(storia.scegli_livello)
	s.storia_continua.connect(storia.riprendi)
	s.finali.connect(storia.mostra_finali)
	s.muto_cambiato.connect(_imposta_muto)


func nuovo_caso() -> void:
	apri_caso(randi())


func apri_caso(seme: int) -> void:
	_seme = seme
	_caso = GeneraCaso.genera(archivio, progressi.livello, seme)
	_apri_fascicolo()


func _apri_fascicolo() -> void:
	var s := SchermataFascicolo.new()
	_cambia(s)
	s.prepara(archivio, _caso, progressi.serie + 1)
	s.pronto.connect(_interroga)


func _interroga() -> void:
	var s := SchermataInterrogatorio.new()
	_cambia(s)
	s.deciso.connect(_registra)
	s.finito.connect(_mostra_verbale)
	s.prepara(SedutaCaso.new(archivio, _caso, _seme), _suoni)


func _registra(stato: Dictionary) -> void:
	progressi = Memoria.dopo_caso(progressi, stato.esito == "salvo")
	_salva()


func _mostra_verbale(stato: Dictionary) -> void:
	if stato.esito == "salvo":
		_suoni.suona("salvo")
	var s := SchermataVerbale.new()
	_cambia(s)
	s.prepara(archivio, stato, progressi)
	s.altro_caso.connect(nuovo_caso)
	s.stesso_caso.connect(_apri_fascicolo)


func _imposta_muto(muto: bool) -> void:
	_suoni.muto = muto
	progressi = progressi.merged({"muto": muto}, true)
	_salva()


func _salva() -> void:
	if salva_progressi:
		Memoria.scrivi(progressi)


func _cambia(nuova: Control) -> void:
	if schermata:
		schermata.queue_free()
	schermata = nuova
	add_child(nuova)
	nuova.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	nuova.modulate.a = 0.0
	nuova.create_tween().tween_property(nuova, "modulate:a", 1.0, 0.18)


## Lascia liberi tacca e bordi arrotondati (solo Android e iOS dichiarano un'area sicura).
func _rispetta_bordi() -> void:
	if not OS.has_feature("mobile"):
		return
	var sicura := Rect2(DisplayServer.get_display_safe_area())
	var finestra := Vector2(DisplayServer.window_get_size())
	var scala := get_viewport_rect().size / finestra
	offset_top = sicura.position.y * scala.y
	offset_bottom = (sicura.end.y - finestra.y) * scala.y
