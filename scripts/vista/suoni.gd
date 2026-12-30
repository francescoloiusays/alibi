class_name Suoni
extends Node
## Effetti e contrabbasso. Il basso accelera con i segni presi dal giocatore.

const EFFETTI := {
	"tasto": preload("res://assets/suoni/tasto.wav"), "tic": preload("res://assets/suoni/tic.wav"),
	"carta": preload("res://assets/suoni/carta.wav"), "segno": preload("res://assets/suoni/segno.wav"),
	"prova": preload("res://assets/suoni/prova.wav"), "salvo": preload("res://assets/suoni/salvo.wav"),
	"scoperto": preload("res://assets/suoni/scoperto.wav"),
}
const VOLUMI := {"tasto": -22.0, "tic": -20.0, "carta": -14.0, "segno": -3.0, "prova": -6.0, "salvo": -9.0, "scoperto": -5.0}
const BASSO: AudioStream = preload("res://assets/suoni/basso.wav")
const GIRO: Array[int] = [0, 3, 5, 6, 7, 6, 5, 3]
const INTERVALLI: Array[float] = [0.95, 0.66, 0.44, 0.44]
const VOCI := 8

var muto := false
var _voci: Array[AudioStreamPlayer] = []
var _turno := 0
var _basso_attivo := false
var _segni := 0
var _attesa := 0.0
var _nota := 0


func _ready() -> void:
	for i in VOCI:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voci.append(p)


func _process(delta: float) -> void:
	if not _basso_attivo:
		return
	_attesa -= delta
	if _attesa <= 0.0:
		_attesa += INTERVALLI[clampi(_segni, 0, INTERVALLI.size() - 1)]
		_emetti(BASSO, -9.0, pow(2.0, GIRO[_nota % GIRO.size()] / 12.0))
		_nota += 1


func suona(nome: String) -> void:
	_emetti(EFFETTI[nome], VOLUMI[nome], randf_range(0.94, 1.06) if nome in ["tasto", "carta"] else 1.0)


func basso(attivo: bool, segni := 0) -> void:
	if attivo and not _basso_attivo:
		_attesa = 0.0
		_nota = 0
	_basso_attivo = attivo
	_segni = segni


func _emetti(suono: AudioStream, volume: float, altezza: float) -> void:
	if muto:
		return
	var p := _voci[_turno]
	_turno = (_turno + 1) % VOCI
	p.stream = suono
	p.volume_db = volume
	p.pitch_scale = altezza
	p.play()
