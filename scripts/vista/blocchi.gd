class_name Blocchi
extends RefCounted
## Trasforma i blocchi del copione in controlli: giornale, narrazione, punti, segreti da nascondere, note.

const CORPO := 35
const ALTEZZA_RITRATTO := 360
const ALTEZZA_QUADRO := 400
const SUL_GIORNALE: Array[String] = ["testata", "titolo", "giornale"]


## I blocchi di giornale vicini finiscono sullo stesso foglio.
static func crea(blocchi: Array) -> Array[Control]:
	var esito: Array[Control] = []
	var foglio: VBoxContainer = null
	for b: Dictionary in blocchi:
		if b.tipo in SUL_GIORNALE:
			if foglio == null:
				foglio = VBoxContainer.new()
				foglio.add_theme_constant_override("separation", 16)
				esito.append(_carta(foglio))
			foglio.add_child(_giornale(b))
			continue
		foglio = null
		esito.append(_blocco(b))
	return esito


static func _blocco(b: Dictionary) -> Control:
	match b.tipo:
		"ritratto":
			var volto := Ispettore.new()
			volto.ritratto = Ritratti.di(b.testo)
			volto.custom_minimum_size.y = ALTEZZA_RITRATTO
			return volto
		"quadro":
			return _quadro(b.testo)
		"occhiello":
			return Stile.etichetta(b.testo, 26, Stile.GRIGIO, Stile.MACCHINA)
		"intestazione":
			return Stile.etichetta(b.testo, 56, Stile.CARTA, Stile.NERETTO)
		"nota":
			return Stile.etichetta(b.testo, 32, Stile.GRIGIO, Stile.CORSIVO)
		"riga":
			return Stile.etichetta(b.testo, 34, b.get("colore", Stile.CARTA))
		"nascondi":
			return _nascondi(b)
		"punto":
			return _punto(b.testo)
		"verbale":
			return FoglioVerbale.new(b.righe)
	return ricco(b.testo, CORPO, Stile.CARTA)


static func _quadro(nome: String) -> Quadro:
	var q := Quadro.new(nome)
	q.ancora = 0.85 if nome == "tavolo" else 0.62
	q.custom_minimum_size.y = ALTEZZA_QUADRO
	q.regola("sfuma", Vector3(0.12, 0.18, 0.06))
	q.regola("pioggia", 1.0 if nome == "esodo" else 0.0)
	q.regola("vetri", 0.0)        # nelle scene grandi non ci sono finestre; quando si esce ha smesso di piovere
	return q


static func _carta(dentro: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 32))
	p.add_child(dentro)
	return p


static func _giornale(b: Dictionary) -> Control:
	if b.tipo == "testata":
		return Stile.centrata(Stile.etichetta(b.testo, 28, Stile.GRIGIO_CARTA, Stile.CORSIVO))
	if b.tipo == "titolo":
		return Stile.centrata(Stile.etichetta(b.testo, 46, Stile.INCHIOSTRO, Stile.NERETTO))
	return ricco(b.testo, 32, Stile.INCHIOSTRO)


static func _punto(testo: String) -> Control:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 18)
	var segno := Stile.etichetta("—", CORPO, Stile.GRIGIO)
	segno.autowrap_mode = TextServer.AUTOWRAP_OFF
	segno.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	riga.add_child(segno)
	var r := ricco(testo, CORPO, Stile.CARTA)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(r)
	return riga


static func _nascondi(b: Dictionary) -> Control:
	var riquadro := PanelContainer.new()
	riquadro.add_theme_stylebox_override("panel", Stile.riquadro(Stile.SANGUE, 26, Stile.ROSSO_CHIARO))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	riquadro.add_child(v)
	v.add_child(Stile.etichetta("DA NASCONDERE", 24, Stile.ROSSO_CHIARO, Stile.MACCHINA))
	var cosa: String = b.testo[0].to_upper() + b.testo.substr(1) + ". " + b.ancora
	v.add_child(Stile.etichetta(cosa.strip_edges(), 36))
	v.add_child(Stile.etichetta(b.puoi, 30, Stile.CARTA, Stile.CORSIVO))
	return riquadro


## Testo con grassetti e corsivi del copione ([b], [i]).
static func ricco(testo: String, corpo: int, colore: Color) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for nome: String in ["normal", "bold", "italics", "bold_italics"]:
		r.add_theme_font_size_override(nome + "_font_size", corpo)
	r.add_theme_font_override("normal_font", Stile.SERIF)
	r.add_theme_font_override("bold_font", Stile.NERETTO)
	r.add_theme_font_override("italics_font", Stile.CORSIVO)
	r.add_theme_color_override("default_color", colore)
	r.text = testo
	return r
