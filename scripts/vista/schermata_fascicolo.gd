class_name SchermataFascicolo
extends Control
## La verita' e il segreto, prima dell'interrogatorio. Senza limite di tempo.

signal pronto


func prepara(archivio: Archivio, caso: Dictionary, numero: int) -> void:
	var schermo := Stile.colonna(self, 24)
	var scorri := ScrollContainer.new()      # nei casi lunghi il testo scorre, il pulsante resta
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.size_flags_vertical = SIZE_EXPAND_FILL
	schermo.add_child(scorri)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_EXPAND_FILL
	scorri.add_child(v)
	v.add_child(Stile.etichetta("Caso %d" % numero, 28, Stile.GRIGIO, Stile.MACCHINA))
	v.add_child(Stile.etichetta("Ieri sera, davvero:", 48, Stile.CARTA, Stile.NERETTO))
	v.add_child(_verita(archivio, caso))
	for segreto: Dictionary in caso.segreti:
		v.add_child(_segreto(archivio, segreto))
	v.add_child(Stile.etichetta(
		"Sul resto puoi mentire o inventare, ma ricordati ogni risposta. "
		+ "Un solo luogo, una sola compagnia, un solo mezzo, un solo oggetto, un solo piatto. "
		+ "Le prove dell'ispettore sono sempre vere.",
		30, Stile.CARTA, Stile.CORSIVO))
	var b := Stile.pulsante("Fallo entrare")
	b.pressed.connect(pronto.emit)
	schermo.add_child(b)
	b.grab_focus.call_deferred()
	for nodo: Control in v.find_children("*", "Control", true, false):
		nodo.mouse_filter = MOUSE_FILTER_IGNORE   # il dito deve arrivare allo scorrimento


func _verita(archivio: Archivio, caso: Dictionary) -> Control:
	var foglio := PanelContainer.new()
	foglio.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 30))
	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 28)
	griglia.add_theme_constant_override("v_separation", 14)
	foglio.add_child(griglia)
	for fatto: String in caso.verita:
		var nascosto: bool = caso.segreti.any(func(s: Dictionary) -> bool: return s.fatto == fatto)
		var nome := Stile.etichetta(archivio.fatti[fatto].nome, 28, Stile.GRIGIO_CARTA, Stile.CORSIVO)
		nome.custom_minimum_size.x = 130
		var valore := Stile.etichetta(
			Testi.valore(archivio, fatto, caso.verita[fatto]), 38, Stile.ROSSO if nascosto else Stile.INCHIOSTRO)
		valore.size_flags_horizontal = SIZE_EXPAND_FILL
		griglia.add_child(nome)
		griglia.add_child(valore)
	return foglio


func _segreto(archivio: Archivio, segreto: Dictionary) -> Control:
	var riquadro := PanelContainer.new()
	riquadro.add_theme_stylebox_override("panel", Stile.riquadro(Stile.SANGUE, 26, Stile.ROSSO_CHIARO))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	riquadro.add_child(v)
	v.add_child(Stile.etichetta("DA NASCONDERE", 24, Stile.ROSSO_CHIARO, Stile.MACCHINA))
	v.add_child(Stile.etichetta(segreto.testo, 32))
	v.add_child(Stile.etichetta("Puoi dire: %s." % Testi.alternative(archivio, segreto), 28, Stile.CARTA, Stile.CORSIVO))
	return riquadro
