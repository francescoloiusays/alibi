class_name Stile
extends RefCounted
## Colori, caratteri e piccoli costruttori di controlli, uguali in tutte le schermate.

# Bianco, nero e un solo colore: il rosso si usa quando qualcosa va male o va nascosto.
const FONDO := Color("050505")
const VETRO := Color(0.02, 0.02, 0.02, 0.62)      # dietro ai pulsanti sopra le scene
const MEZZO := Color("8c8c89")
const GRIGIO := Color("a9a9a5")
const CARTA := Color("f3f3ef")
const GRIGIO_CARTA := Color("5a5a57")
const INCHIOSTRO := Color("080808")
const ROSSO := Color("c30d19")
const ROSSO_CHIARO := Color("ff4d48")
const SANGUE := Color("2a0407")
const TAVOLOZZA: Array[Color] = [FONDO, MEZZO, GRIGIO, CARTA, GRIGIO_CARTA, INCHIOSTRO, ROSSO, ROSSO_CHIARO, SANGUE]

const SERIF: Font = preload("res://assets/font/Alegreya.ttf")
const CORSIVO: Font = preload("res://assets/font/Alegreya-Italic.ttf")
static var NERETTO: Font = _neretto()
const MACCHINA: Font = preload("res://assets/font/FiraMono-Regular.ttf")


static func _neretto() -> Font:
	var f := FontVariation.new()
	f.base_font = SERIF
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 750}
	return f


static func etichetta(testo: String, dimensione: int, colore := CARTA, font: Font = SERIF) -> Label:
	var l := Label.new()
	l.text = testo
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	return l


static func centrata(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func riquadro(colore: Color, margine := 28, bordo := Color.TRANSPARENT, spesso := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colore
	s.set_content_margin_all(margine)
	if bordo.a > 0.0:
		s.set_border_width_all(spesso)
		s.border_color = bordo
	return s


static func pulsante(testo: String, principale := true) -> Button:
	var b := Button.new()
	b.text = testo
	b.custom_minimum_size = Vector2(0, 112 if principale else 88)
	b.add_theme_font_override("font", NERETTO if principale else SERIF)
	b.add_theme_font_size_override("font_size", 40 if principale else 32)
	var fondo := CARTA if principale else VETRO
	var scritta := INCHIOSTRO if principale else CARTA
	for nome: String in ["font_color", "font_hover_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(nome, scritta)
	for nome: String in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(nome, CARTA)
	b.add_theme_stylebox_override("normal", riquadro(fondo, 16, CARTA if principale else MEZZO))
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.add_theme_stylebox_override("hover", riquadro(Color.WHITE if principale else Color(VETRO, 0.85), 16, Color.WHITE))
	b.add_theme_stylebox_override("pressed", riquadro(ROSSO, 16, ROSSO))
	var anello := riquadro(Color.TRANSPARENT, 16, CARTA)      # staccato dal pulsante, o sul bianco non si vede
	anello.set_expand_margin_all(7)
	b.add_theme_stylebox_override("focus", anello)
	return b


## Colonna a tutto schermo con margini laterali.
static func colonna(genitore: Control, distanza := 24) -> VBoxContainer:
	var margini := MarginContainer.new()
	margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato: String in ["left", "right"]:
		margini.add_theme_constant_override("margin_" + lato, 48)
	for lato: String in ["top", "bottom"]:
		margini.add_theme_constant_override("margin_" + lato, 40)
	genitore.add_child(margini)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", distanza)
	margini.add_child(v)
	return v


static func molla(contenitore: BoxContainer) -> void:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenitore.add_child(s)
