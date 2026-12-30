class_name Ispettore
extends Control
## Chi interroga, nella sua stanza: batte le ciglia, segue la carta, si infuria; la lampada gli sposta le ombre in faccia.

const BASE := Vector2(720, 660)          # il riquadro del volto; la stanza gli sta attorno
const SHADER: Shader = preload("res://assets/noir/volto.gdshader")
const SOGLIA_IRA := 0.6
const RESPIRO := 2.5
const ADDOSSO := 0.09     # di quanto si avvicina quando si infuria

var ritratto: Dictionary = Ritratti.di("ispettore")
var sospetto := 0.0      # 0 calmo, 1 furioso
var sguardo := 0.0       # -1 sinistra, 1 destra: segue la carta
var luce := 1.0
var _tempo := randf() * 10.0
var _oscillazione := 0.0
var _ciglia := 0.0
var _prossimo_battito := 2.0
var _ira := 0.0
var _stanza: Quadro
var _volto := ColorRect.new()
var _materiale := ShaderMaterial.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_stanza = Quadro.new(ritratto.scena)
	_stanza.fisso = true
	_stanza.regola("accento", ritratto.accento)
	_stanza.regola("forza", ritratto.forza)
	_stanza.regola("sfuma", Vector3(0.16, 0.22, 0.10))
	add_child(_stanza)
	_materiale.shader = SHADER
	for stato: String in Ritratti.STATI:
		for strato: String in Ritratti.STRATI:
			_materiale.set_shader_parameter("%s_%s" % [stato, strato], load(Ritratti.file_volto(ritratto.nome, stato, strato)))
	var occhi := Ritratti.occhi(ritratto.nome)
	_materiale.set_shader_parameter("occhi", Vector4(occhi[0].x, occhi[0].y, occhi[1].x, occhi[1].y))
	_materiale.set_shader_parameter("accento", ritratto.accento)
	_materiale.set_shader_parameter("iride", ritratto.iride)
	_volto.material = _materiale
	_volto.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_volto)
	resized.connect(_disponi)
	_disponi()


## Il volto intero, al centro e appoggiato in basso.
func riquadro_volto() -> Rect2:
	var scala := minf(size.x / BASE.x, size.y / BASE.y)
	return Rect2(Vector2((size.x - BASE.x * scala) / 2.0, size.y - BASE.y * scala), BASE * scala)


func _disponi() -> void:
	var r := riquadro_volto()
	_volto.position = r.position
	_volto.size = r.size
	_volto.pivot_offset = Vector2(r.size.x / 2.0, r.size.y * 0.72)
	_stanza.size = size
	var grande := _stanza.formato() * (r.size.x / BASE.x)
	_stanza.inquadra(Rect2(Vector2((size.x - grande.x) / 2.0, size.y - grande.y), grande))


func _process(delta: float) -> void:
	_tempo += delta
	_oscillazione = move_toward(_oscillazione, 0.0, delta * 0.6)
	_prossimo_battito -= delta
	if _prossimo_battito <= 0.0:
		_prossimo_battito = randf_range(1.8, 4.5)
		_ciglia = 1.0
	_ciglia = move_toward(_ciglia, 0.0, delta * 7.0)
	_ira = move_toward(_ira, 1.0 if sospetto > SOGLIA_IRA else 0.0, delta * 5.0)
	_volto.position.y = riquadro_volto().position.y + sin(_tempo * 1.4) * RESPIRO + RESPIRO
	_volto.scale = Vector2.ONE * (1.0 + ADDOSSO * smoothstep(0.0, 1.0, _ira))
	_illumina()


func _illumina() -> void:
	var quieta: float = ritratto.verso + sin(_tempo * 0.7) * ritratto.oscilla
	var lampada := clampf(lerpf(quieta, sin(_tempo * 7.0), _oscillazione), -1.0, 1.0)
	_stanza.regola("lampada", lampada)
	_stanza.regola("luce", luce)
	_materiale.set_shader_parameter("lampada", lampada)
	_materiale.set_shader_parameter("luce", luce)
	_materiale.set_shader_parameter("ciglia", smoothstep(0.3, 0.7, _ciglia))
	_materiale.set_shader_parameter("sguardo", sguardo)
	_materiale.set_shader_parameter("ira", _ira)


func ira() -> float:
	return _ira


func umore(nuovo: float) -> void:
	create_tween().tween_property(self, "sospetto", clampf(nuovo, 0.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE)


## La lampada salta: per un attimo restano solo gli occhi.
func colpo() -> void:
	_oscillazione = 1.0
	luce = 0.05
	create_tween().tween_property(self, "luce", 1.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
