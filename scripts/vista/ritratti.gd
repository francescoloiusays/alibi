class_name Ritratti
extends RefCounted
## Chi interroga: quali immagini usare, in che stanza sta, da dove prende la luce. Le immagini le fa arte/ con Blender.

const CARTELLA := "res://assets/noir/"
const FILE_OCCHI := "res://data/occhi.json"
const STATI: Array[String] = ["calmo", "furioso"]
const STRATI: Array[String] = ["a", "b"]
const OCCHI_DI_RISERVA: Array[Vector2] = [Vector2(0.58, 0.42), Vector2(0.46, 0.42)]

## verso: da che parte viene la luce a riposo; oscilla: di quanto si muove; pioggia: sui vetri; iride: 0 se ha le lenti bianche
const BASE := {"scena": "interrogatorio", "accento": Color("d8101c"), "verso": -0.35, "oscilla": 0.30, "forza": 0.74, "iride": 1.0}

const TUTTI := {
	"ispettore": {},
	"quaglia": {"scena": "commissariato", "verso": 0.45, "accento": Color("e02a14")},
	"valsecchi": {"scena": "soffitta", "verso": -0.80, "oscilla": 0.12, "forza": 0.68},
	"malaspina": {"scena": "lampada", "verso": 0.70, "oscilla": 0.30, "forza": 0.90},
	"canarino": {"scena": "cella", "accento": Color("e6b40c"), "verso": -0.15, "oscilla": 0.15, "forza": 0.85},
	"rovere": {"scena": "confronto", "verso": 0.75, "oscilla": 0.15},
	"giudice": {"scena": "tribunale", "verso": 0.0, "oscilla": 0.12, "iride": 0.0, "forza": 0.70},
}

static var _occhi: Dictionary = {}


static func di(nome: String) -> Dictionary:
	var chi := nome if TUTTI.has(nome) else "ispettore"
	return BASE.merged(TUTTI[chi], true).merged({"nome": chi})


static func file_volto(nome: String, stato: String, strato: String) -> String:
	return "%svolto_%s_%s_%s.png" % [CARTELLA, nome, stato, strato]


## I due occhi nell'immagine, da 0 a 1.
static func occhi(nome: String) -> Array[Vector2]:
	if _occhi.is_empty():
		var letti: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE_OCCHI))
		if not letti is Dictionary:
			push_error("Non riesco a leggere %s" % FILE_OCCHI)
			return OCCHI_DI_RISERVA
		_occhi = letti
	var suoi: Dictionary = _occhi.get(nome + "_calmo", {})
	if not suoi.has_all(["occhio_s", "occhio_d"]):
		push_error("Mancano gli occhi di %s" % nome)
		return OCCHI_DI_RISERVA
	var esito: Array[Vector2] = []
	for lato: String in ["occhio_s", "occhio_d"]:
		var xy: Array = suoi[lato]
		esito.append(Vector2(float(xy[0]), float(xy[1])))
	return esito
