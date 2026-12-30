class_name FoglioVerbale
extends PanelContainer
## Un foglio che scorre, con le righe numerate del verbale.


func _init(righe: Array) -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 26))
	var scorri := ScrollContainer.new()
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scorri)
	var colonna := VBoxContainer.new()
	colonna.size_flags_horizontal = SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 18)
	scorri.add_child(colonna)
	for i in righe.size():
		colonna.add_child(Stile.etichetta(
			"%d. %s" % [i + 1, righe[i].testo], 28, Stile.ROSSO if righe[i].rossa else Stile.INCHIOSTRO))
