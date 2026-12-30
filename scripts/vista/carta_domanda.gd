class_name CartaDomanda
extends PanelContainer
## Il foglio con la domanda, bianco e tagliato a mano. Si trascina di lato per rispondere; il testo si batte a macchina.
## Quando qualcosa va male diventa rosso.

const LETTERE_AL_SECONDO := 55.0
const ROTAZIONE := 0.00045
const MARGINE := 38
const DISTANZA := 14          # tra titolo, testo e nota
const CORPI: Array[int] = [46, 40, 34, 31, 28, 26, 24, 22, 20]     # si usa il piu' grande che ci sta; gli ultimi due solo se si citano quattro frasi lunghe
const CORPO_AVVISI := 34    # le contraddizioni si leggono meglio tutte della stessa misura
const LETTERE_DI_UN_AVVISO := 90
const TAGLIO := 9.0          # di quanto gli angoli sono storti

var riposo := Vector2.ZERO
var misura := Vector2.ZERO:
	set(valore):
		misura = valore
		size = valore
		_adatta()
		set_deferred("size", valore)     # col carattere di prima poteva essersi allungato
var _titolo: Label
var _testo: Label
var _nota: Label
var _si: Label
var _no: Label
var _mostrate := 0.0
var _battuto := 0
var _moto: Tween
var _fondo := Stile.CARTA
var _angoli: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

signal lettera_battuta


func _init(si := "Sì", no := "No") -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var vuoto := StyleBoxEmpty.new()
	vuoto.set_content_margin_all(MARGINE)
	add_theme_stylebox_override("panel", vuoto)
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", DISTANZA)
	colonna.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(colonna)
	_titolo = Stile.etichetta("", 24, Stile.ROSSO, Stile.MACCHINA)
	_testo = Stile.etichetta("", 46, Stile.INCHIOSTRO)
	_testo.size_flags_vertical = SIZE_EXPAND_FILL
	_testo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_testo.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING     # gli a capo si decidono subito: le parole non saltano
	_nota = Stile.etichetta("", 26, Stile.GRIGIO_CARTA, Stile.CORSIVO)
	for l: Label in [_titolo, _testo, _nota]:
		colonna.add_child(l)
	var timbri := Control.new()
	timbri.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(timbri)
	_si = _timbro(timbri, si.to_upper(), PRESET_TOP_LEFT, -0.2)
	_no = _timbro(timbri, no.to_upper(), PRESET_TOP_RIGHT, 0.2)


func _timbro(genitore: Control, testo: String, angolo: LayoutPreset, giro: float) -> Label:
	var l := Stile.etichetta(testo, 72, Stile.ROSSO, Stile.MACCHINA)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.rotation = giro
	l.modulate.a = 0.0
	genitore.add_child(l)
	l.set_anchors_and_offsets_preset(angolo, PRESET_MODE_MINSIZE, 6)
	return l


func mostra(titolo: String, testo: String, nota := "", allarme := false) -> void:
	_tingi(allarme)
	_ritaglia(testo)
	_titolo.text = titolo
	_titolo.visible = not titolo.is_empty()
	_testo.text = testo
	_nota.text = nota
	_nota.visible = not nota.is_empty()
	_adatta()
	_mostrate = 0.0
	_battuto = 0
	_testo.visible_characters = 0
	set_deferred("size", misura)   # un testo lungo l'aveva allargata
	trascina(0.0)
	modulate.a = 0.0
	_ferma_moto()
	position = riposo + Vector2(0, 60)
	_moto = create_tween().set_parallel()
	_moto.tween_property(self, "position", riposo, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_moto.tween_property(self, "modulate:a", 1.0, 0.12)


func fondo() -> Color:
	return _fondo


func _tingi(allarme: bool) -> void:
	_fondo = Stile.ROSSO if allarme else Stile.CARTA
	_titolo.add_theme_color_override("font_color", Stile.CARTA if allarme else Stile.ROSSO)
	_testo.add_theme_color_override("font_color", Stile.CARTA if allarme else Stile.INCHIOSTRO)
	_nota.add_theme_color_override("font_color", Stile.CARTA if allarme else Stile.GRIGIO_CARTA)


## Ogni foglio ha gli angoli storti a modo suo, sempre uguali per lo stesso testo.
func _ritaglia(testo: String) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = hash(testo)
	var nuovi: Array[Vector2] = []
	for i in 4:
		nuovi.append(Vector2(caso.randf_range(0.0, TAGLIO), caso.randf_range(0.0, TAGLIO)))
	_angoli = nuovi
	queue_redraw()


func _draw() -> void:
	var a := _angoli
	draw_colored_polygon(PackedVector2Array([a[0], Vector2(size.x - a[1].x, a[1].y), size - a[2], Vector2(a[3].x, size.y - a[3].y)]), _fondo)


## Sceglie il carattere piu' grande con cui tutto sta nel foglio: un testo lungo non deve allargarlo sopra i pulsanti.
func _adatta() -> void:
	if misura.x <= 0.0 or _testo.text.is_empty():
		return
	for corpo in CORPI:
		if corpo > CORPO_AVVISI and _testo.text.length() >= LETTERE_DI_UN_AVVISO:
			continue
		_testo.add_theme_font_size_override("font_size", corpo)
		if ci_sta():
			return
	push_warning("Testo troppo lungo anche in piccolo: %s" % _testo.text)


## Misura le scritte alla larghezza vera, senza aspettare l'impaginazione.
func ci_sta() -> bool:
	var alto := MARGINE * 2.0
	var visibili := [_titolo, _testo, _nota].filter(func(l: Label) -> bool: return l.visible)
	for l: Label in visibili:
		l.size.x = misura.x - MARGINE * 2.0
		alto += l.get_minimum_size().y
	return alto + DISTANZA * (visibili.size() - 1) <= misura.y


func _process(delta: float) -> void:
	if finito_di_scrivere():
		return
	_mostrate += delta * LETTERE_AL_SECONDO
	_testo.visible_characters = mini(int(_mostrate), _testo.text.length())
	if _testo.visible_characters >= _battuto + 3:
		_battuto = _testo.visible_characters
		lettera_battuta.emit()


func finito_di_scrivere() -> bool:
	return _testo.visible_characters >= _testo.text.length()


## Sposta il foglio di `dx` e fa affiorare il timbro della risposta.
func trascina(dx: float) -> void:
	_ferma_moto()
	modulate.a = 1.0
	pivot_offset = Vector2(size.x / 2.0, size.y * 1.4)
	_inclina(dx)


func torna() -> void:
	_ferma_moto()
	modulate.a = 1.0
	_moto = create_tween()
	_moto.tween_method(_inclina, position.x - riposo.x, 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _inclina(dx: float) -> void:
	position = riposo + Vector2(dx, 0)
	rotation = dx * ROTAZIONE
	_si.modulate.a = clampf(dx / 140.0, 0.0, 1.0)
	_no.modulate.a = clampf(-dx / 140.0, 0.0, 1.0)


func vola(si: bool) -> void:
	_testo.visible_characters = _testo.text.length()
	_ferma_moto()
	_moto = create_tween().set_parallel()
	_moto.tween_method(_inclina, position.x - riposo.x, 900.0 if si else -900.0, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _ferma_moto() -> void:
	if _moto and _moto.is_valid():
		_moto.kill()
