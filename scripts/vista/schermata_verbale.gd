class_name SchermataVerbale
extends Control
## Risultato e verbale completo, con in rosso le frasi che ti hanno tradito.

const ATTESA := 0.6     # un doppio tocco sull'avviso non deve saltare il verbale

signal altro_caso
signal stesso_caso

const TITOLI := {"salvo": "Puoi andare.", "crollato": "Hai confessato.", "scoperto": "Ti sei tradito da te."}


func prepara(archivio: Archivio, stato: Dictionary, progressi: Dictionary) -> void:
	var v := Stile.colonna(self, 18)
	var vinto: bool = stato.esito == "salvo"
	v.add_child(Stile.etichetta(_titolo(stato.esito), 64, Stile.CARTA if vinto else Stile.ROSSO_CHIARO, Stile.NERETTO))
	v.add_child(Stile.etichetta(_riassunto(archivio, stato, progressi), 32, Stile.CARTA, Stile.CORSIVO))
	v.add_child(_verbale(archivio, stato))
	var altro := Stile.pulsante("Prossimo caso" if vinto else "Altro caso")
	altro.pressed.connect(altro_caso.emit)
	v.add_child(altro)
	if not vinto:
		var stesso := Stile.pulsante("Riprova questo", false)
		stesso.pressed.connect(stesso_caso.emit)
		v.add_child(stesso)
	_attiva(false)
	create_tween().tween_callback(func() -> void:
		_attiva(true)
		altro.grab_focus()).set_delay(ATTESA)      # insieme: preso dopo, il fuoco annullerebbe un tocco gia' cominciato


func _attiva(attivi: bool) -> void:
	for b: Button in find_children("*", "Button", true, false):
		b.disabled = not attivi


func _titolo(esito: String) -> String:
	return TITOLI[esito]


func _riassunto(archivio: Archivio, stato: Dictionary, progressi: Dictionary) -> String:
	match stato.esito:
		"salvo":
			var pulito := "Nessuna contraddizione." if stato.segni == 0 else "Segni presi: %d." % stato.segni
			return "%s Casi di fila: %d. Record: %d." % [pulito, progressi.serie, progressi.record]
		"scoperto":
			var nomi: Array = stato.caso.segreti.map(
				func(s: Dictionary) -> String: return Testi.valore(archivio, s.fatto, s.valore))
			return "Dalle tue risposte non restava altra spiegazione: %s." % " o ".join(nomi)
	return "Tre segni sono troppi. In rosso, le frasi che ti hanno incastrato."


func _verbale(archivio: Archivio, stato: Dictionary) -> Control:
	var foglio := PanelContainer.new()
	foglio.size_flags_vertical = SIZE_EXPAND_FILL
	foglio.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 26))
	var scorri := ScrollContainer.new()
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	foglio.add_child(scorri)
	var righe := VBoxContainer.new()
	righe.size_flags_horizontal = SIZE_EXPAND_FILL
	righe.add_theme_constant_override("separation", 18)
	scorri.add_child(righe)
	var colpevoli := {}
	for voce: Dictionary in stato.verbale:
		for i: int in voce.conflitti:
			colpevoli[i] = true
	for i in stato.verbale.size():
		righe.add_child(_riga(archivio, stato.verbale[i], i, colpevoli.has(i)))
	return foglio


func _riga(archivio: Archivio, voce: Dictionary, indice: int, colpevole: bool) -> Control:
	var rossa: bool = colpevole or voce.esito != "ok"
	var testo := "%d. %s" % [indice + 1, Testi.citazione(archivio, voce)]
	if not voce.conflitti.is_empty():
		var numeri := " e ".join(voce.conflitti.map(func(i: int) -> String: return str(i + 1)))
		var verbi := {"contraddizione": "contraddice", "smentita": "smentisce", "scoperto": "insieme a"}
		testo += "\n    → %s %s" % [verbi[voce.esito], numeri]
	return Stile.etichetta(testo, 28, Stile.ROSSO if rossa else Stile.INCHIOSTRO)
