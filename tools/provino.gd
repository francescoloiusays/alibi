extends Node
## Gioca da solo e registra: serve a guardare il gioco senza catturare lo schermo.
## Uso: godot --path . --write-movie file.avi res://tools/provino.tscn -- <bravo|smemorato|muto> <seme> <livello>

var _gioco: Gioco
var _stile := "bravo"
var _seme := 5
var _attesa := 0.0
var _verbali := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var argomenti := OS.get_cmdline_user_args()
	_stile = argomenti[0] if argomenti.size() > 0 else _stile
	_seme = int(argomenti[1]) if argomenti.size() > 1 else _seme
	_rng.seed = _seme
	_gioco = load("res://scene/gioco.tscn").instantiate()
	add_child(_gioco)
	_gioco.pausa_automatica = false
	_gioco.salva_progressi = false
	_gioco.progressi = Memoria.INIZIO.merged({"livello": int(argomenti[2]) if argomenti.size() > 2 else 0}, true)


func _process(delta: float) -> void:
	_attesa += delta
	var s := _gioco.schermata
	if s is SchermataTitolo and _attesa > 1.5:
		_attesa = 0.0
		_gioco.apri_caso(_seme)
	elif s is SchermataFascicolo and _attesa > 2.5:
		_attesa = 0.0
		s.pronto.emit()
	elif s is SchermataInterrogatorio:
		_interroga(s)
	elif s is SchermataVerbale and _attesa > 3.0:
		get_tree().quit()


func _interroga(s: SchermataInterrogatorio) -> void:
	if s.fase == SchermataInterrogatorio.Fase.AVVISO and _attesa > 2.2:
		_attesa = 0.0
		s.continua()
	elif s.fase == SchermataInterrogatorio.Fase.DOMANDA and _stile != "muto" and _attesa > 1.6:
		_attesa = 0.0
		var giocatore := Giocatori.con_memoria(99) if _stile == "bravo" else Giocatori.a_caso()
		s.rispondi(giocatore.call(_gioco.archivio, s.stato, s.domanda, _rng))
