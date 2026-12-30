class_name SchermataTitolo
extends Control

signal comincia                 # un caso sciolto
signal storia_nuova
signal storia_continua
signal finali
signal muto_cambiato(muto: bool)

const VENEZIANA: Shader = preload("res://assets/noir/veneziana.gdshader")
const CORPO_TITOLO := 210
const ALTA_SCRITTA := 178
const RICOMINCIA := "Da capo"
const CONFERMA := "Sicuro?"


func prepara(progressi: Dictionary, storia: PercorsoStoria) -> void:
	var strada := Quadro.new("strada")
	strada.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strada.regola("pioggia", 1.0)
	strada.regola("sfuma", Vector3(0.22, 0.40, 0.0))
	strada.regola("vetri", 0.0)
	add_child(strada)
	var v := Stile.colonna(self, 16)
	v.add_child(_scritta())
	v.add_child(Stile.centrata(Stile.etichetta("Ricordati le bugie che hai detto.", 36, Stile.CARTA, Stile.CORSIVO)))
	Stile.molla(v)
	var riga := ""
	if progressi.record > 0:
		riga = "Casi superati di fila: %d   Record: %d" % [progressi.serie, progressi.record]
	v.add_child(Stile.centrata(Stile.etichetta(riga, 26, Stile.GRIGIO)))
	var racconto := Stile.pulsante(_scritta_storia(storia))
	racconto.pressed.connect(storia_continua.emit if storia.in_corso() else storia_nuova.emit)
	v.add_child(racconto)
	var sciolti := Stile.pulsante("Casi sciolti", false)
	sciolti.pressed.connect(comincia.emit)
	v.add_child(sciolti)
	v.add_child(_piccoli(progressi, storia))
	racconto.grab_focus.call_deferred()


## Il carattere ha molto vuoto sopra e sotto: la scritta sta in un posto piu' basso di lei.
func _scritta() -> Control:
	var posto := Control.new()
	posto.mouse_filter = MOUSE_FILTER_IGNORE
	posto.custom_minimum_size.y = ALTA_SCRITTA
	var l := Stile.centrata(Stile.etichetta("ALIBI", CORPO_TITOLO, Stile.CARTA, Stile.NERETTO))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var taglio := ShaderMaterial.new()
	taglio.shader = VENEZIANA
	taglio.set_shader_parameter("alta", l.get_combined_minimum_size().y)
	l.material = taglio
	posto.add_child(l)
	l.set_anchors_and_offsets_preset(PRESET_CENTER)
	l.grow_horizontal = GROW_DIRECTION_BOTH
	l.grow_vertical = GROW_DIRECTION_BOTH
	return posto


func _scritta_storia(storia: PercorsoStoria) -> String:
	if not storia.in_corso():
		return storia.copione.testi.titolo
	return "Continua: il finale" if storia.partita.fase == "finale" else "Continua: capitolo %d" % storia.partita.capitolo


func _piccoli(progressi: Dictionary, storia: PercorsoStoria) -> Control:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	if storia.in_corso():
		riga.add_child(_ricomincia())
	var scoperti := Stile.pulsante("Finali %d/%d" % [storia.finali.size(), storia.copione.testi.finali.size()], false)
	scoperti.pressed.connect(finali.emit)
	riga.add_child(scoperti)
	var audio := Stile.pulsante(_scritta_audio(progressi.muto), false)
	audio.toggle_mode = true
	audio.button_pressed = progressi.muto
	audio.toggled.connect(func(muto: bool) -> void:
		audio.text = _scritta_audio(muto)
		muto_cambiato.emit(muto))
	riga.add_child(audio)
	for b: Button in riga.get_children():
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		b.add_theme_font_size_override("font_size", 28)
	return riga


## Cancella la storia in corso: si chiede conferma con un secondo tocco.
func _ricomincia() -> Button:
	var b := Stile.pulsante(RICOMINCIA, false)
	b.pressed.connect(func() -> void:
		if b.text == CONFERMA:
			storia_nuova.emit()
		b.text = CONFERMA)
	return b


func _scritta_audio(muto: bool) -> String:
	return "Suono: no" if muto else "Suono: sì"
