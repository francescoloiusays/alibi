class_name Quadro
extends ColorRect
## Una scena resa in Blender, viva: nebbia, pioggia, lampi. Copre il suo rettangolo oppure sta dove le si dice.

const SHADER: Shader = preload("res://assets/noir/scena.gdshader")
const FORMATI := {
	"interrogatorio": Vector2(1000, 900), "commissariato": Vector2(1000, 900), "soffitta": Vector2(1000, 900), "lampada": Vector2(1000, 900),
	"cella": Vector2(1000, 900), "confronto": Vector2(1000, 900), "tribunale": Vector2(1000, 900),
	"strada": Vector2(1000, 1780), "esodo": Vector2(1000, 1000), "corridoio": Vector2(1000, 1000), "uscita": Vector2(1000, 1000), "tavolo": Vector2(1000, 1000),
}

var ancora := 0.5            # se l'immagine avanza in altezza: 0 tiene l'alto, 1 il basso
var fisso := false           # la posizione la decide chi lo usa, con inquadra()
var _nome := ""
var _materiale := ShaderMaterial.new()


func _init(nome: String) -> void:
	_nome = nome if FORMATI.has(nome) else "interrogatorio"
	if _nome != nome:
		push_error("Scena sconosciuta: %s" % nome)
	mouse_filter = MOUSE_FILTER_IGNORE
	_materiale.shader = SHADER
	material = _materiale
	resized.connect(_adatta)


func _ready() -> void:
	regola("quadro", load(file(_nome)))
	_adatta()


static func file(nome: String) -> String:
	return "%sscena_%s.png" % [Ritratti.CARTELLA, nome]


func regola(cosa: String, valore: Variant) -> void:
	_materiale.set_shader_parameter(cosa, valore)


func formato() -> Vector2:
	return FORMATI[_nome]


## Dove sta l'immagine (in punti) perche' copra tutto il rettangolo.
static func copri(misura: Vector2, immagine: Vector2, tieni: float) -> Rect2:
	var scala := maxf(misura.x / immagine.x, misura.y / immagine.y)
	var grande := immagine * scala
	return Rect2(Vector2((misura.x - grande.x) / 2.0, (misura.y - grande.y) * tieni), grande)


func _adatta() -> void:
	if not fisso:
		inquadra(copri(size, formato(), ancora))


func inquadra(dove: Rect2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	regola("misura", size)
	regola("finestra", Vector4(dove.position.x / size.x, dove.position.y / size.y, dove.size.x / size.x, dove.size.y / size.y))
