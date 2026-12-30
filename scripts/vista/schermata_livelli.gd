class_name SchermataLivelli
extends Control
## Prima di cominciare la storia: quanto vuoi farti aiutare.

signal scelto(livello: String)
signal indietro

const VICINI := 10           # ogni spiegazione sta attaccata al suo pulsante
const LONTANI := 34

var righe: Array[Control] = []      # pulsanti e spiegazioni, dall'alto in basso


func prepara() -> void:
	var v := Stile.colonna(self, LONTANI)
	Stile.molla(v)
	v.add_child(_gruppo([Stile.etichetta("DIFFICOLTÀ", 26, Stile.GRIGIO, Stile.MACCHINA),
		Stile.etichetta("Quanto ti ricordi?", 56, Stile.CARTA, Stile.NERETTO),
		Stile.etichetta("Cambiano gli aiuti, non la storia. La scelta vale fino al finale.", 32, Stile.GRIGIO, Stile.CORSIVO)]))
	for id: String in Livello.TUTTI:
		v.add_child(_livello(id))
	Stile.molla(v)
	var via := Stile.pulsante("Indietro", false)
	via.pressed.connect(indietro.emit)
	v.add_child(via)


func _livello(id: String) -> Control:
	var b := Stile.pulsante(Livello.TUTTI[id].nome, id == Livello.CONSIGLIATO)
	b.pressed.connect(scelto.emit.bind(id))
	var spiega := Stile.etichetta(Livello.TUTTI[id].spiega, 30)
	righe.append_array([b, spiega])
	if id == Livello.CONSIGLIATO:
		b.grab_focus.call_deferred()
	return _gruppo([b, spiega])


func _gruppo(vicini: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", VICINI)
	for c: Control in vicini:
		v.add_child(c)
	return v
