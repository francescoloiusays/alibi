extends ProvaBase
## Test che disegnano davvero e leggono i pixel: apre una finestra, quindi non sta in tutti.sh.
## Uso: godot --path . --resolution 360x360 --script res://tests/esegui_test_disegno.gd

const LATO := 360
const PASSO := 5
const VELO := 0.3


func elenco() -> Array[String]:
	return ["t_quadro_disegna", "t_volto_disegna", "t_dissolvenza_quadro", "t_dissolvenza_volto", "t_luce_spenta", "t_occhi_seguono"]


func prepara() -> void:
	root.size = Vector2i(LATO, LATO)
	RenderingServer.set_default_clear_color(Color.BLACK)


## Luce media di quello che e' sullo schermo, da 0 a 1.
func _luce_media() -> float:
	var foto := _foto()
	var somma := 0.0
	var punti := 0
	for y in range(0, foto.get_height(), PASSO):
		for x in range(0, foto.get_width(), PASSO):
			somma += foto.get_pixel(x, y).get_luminance()
			punti += 1
	return somma / punti


func _foto() -> Image:
	RenderingServer.force_draw()
	return root.get_texture().get_image()


## A trasparenza 0 Godot non disegna proprio: si prova a VELO e ci si aspetta quella parte di luce.
func _prova_dissolvenza(c: Control, nome: String) -> void:
	await _posa(c)
	c.set_process(false)
	var piena := _luce_media()
	c.modulate.a = VELO
	var velata := _luce_media()
	uguale(absf(velata / piena - VELO) < 0.08, true, "%s sfuma: %.3f su %.3f" % [nome, velata, piena])
	c.free()


func _posa(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	await process_frame
	await process_frame


func _ispettore() -> Ispettore:
	var v := Ispettore.new()
	v.ritratto = Ritratti.di("giudice")
	return v


func t_quadro_disegna() -> bool:
	for nome: String in Quadro.FORMATI:
		var q := Quadro.new(nome)
		await _posa(q)
		pretendi(_luce_media() > 0.01, "%s e' nero" % nome)
		q.free()
	uguale(true, true, "scene disegnate")
	return true


func t_volto_disegna() -> bool:
	for nome: String in Ritratti.TUTTI:
		var v := Ispettore.new()
		v.ritratto = Ritratti.di(nome)
		await _posa(v)
		v._stanza.visible = false
		pretendi(_luce_media() > 0.01, "il volto di %s e' nero" % nome)
		v.free()
	uguale(true, true, "volti disegnati")
	return true


func t_dissolvenza_quadro() -> bool:
	await _prova_dissolvenza(Quadro.new("uscita"), "una scena")
	return true


func t_dissolvenza_volto() -> bool:
	await _prova_dissolvenza(_ispettore(), "un volto")
	return true


## Quando la lampada salta il volto sparisce quasi del tutto.
func t_luce_spenta() -> bool:
	var v := _ispettore()
	await _posa(v)
	v.set_process(false)
	var accesa := _luce_media()
	v.luce = 0.05
	v._illumina()
	pretendi(_luce_media() < accesa * 0.75, "a luce spenta resta troppo chiaro")
	uguale(accesa > 0.0, true, "luce misurata")
	v.free()
	return true


func t_occhi_seguono() -> bool:
	var v := Ispettore.new()
	v.ritratto = Ritratti.di("valsecchi")
	await _posa(v)
	v.set_process(false)
	var foto: Array[PackedByteArray] = []
	for verso: float in [-1.0, 1.0]:
		v.sguardo = verso
		v._illumina()
		foto.append(_foto().get_data())
	uguale(foto[0] == foto[1], false, "le pupille si spostano")
	v.free()
	return true
