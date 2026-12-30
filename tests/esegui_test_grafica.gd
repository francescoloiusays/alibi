extends ProvaBase
## Test dell'aspetto noir: volti e stanze al loro posto, colori ammessi, testo leggibile, reazioni di chi interroga.

const CONTRASTO_MINIMO := 4.5     # WCAG AA per il testo normale


func elenco() -> Array[String]:
	return ["t_foglio_contiene_tutto", "t_volti_completi", "t_ogni_stanza_ha_il_suo_volto", "t_volto_sconosciuto", "t_scene_presenti", "t_solo_bianco_nero_rosso",
		"t_testo_leggibile", "t_rabbia", "t_colpo_spegne_la_luce", "t_volto_inquadrato", "t_quadro_copre", "t_carta_rossa", "t_quadri_nella_storia"]


## Il testo piu' lungo del gioco deve stare nel foglio piu' piccolo (telefono 9:16), e uno corto restare grande.
func t_foglio_contiene_tutto() -> bool:
	var prima := "a Malaspina, «È rientrata gente tardi, nel suo palazzo. Dopo mezzanotte. Era lei?» Sì."
	var adesso := "«Aldo, il fioraio, parla di lei con tanto affetto. La sera l'ha passata con lui?» No."
	var nota := "Quaglia torna su di due righe. «Aspetti. Qui avevo scritto un'altra cosa. Io scrivo poco, ma scrivo quello che sento.»"
	var foglio := CartaDomanda.new()
	root.add_child(foglio)
	for misura: Vector2 in [Vector2(648, 396), Vector2(760, 396), Vector2(648, 496)]:
		foglio.misura = misura
		for testi: Array in [
			["Era solo?", ""], ["Prima: «Aveva le mani vuote?» Sì.\nAdesso: «L'ombrello è rimasto a casa?» No.", ""],
			["Prima: %s\nAdesso: %s" % [prima, adesso], nota], ["Prima: %s\n%s\nAdesso: %s" % [prima, prima, adesso], ""],
		]:
			foglio.mostra("CONTRADDIZIONE", testi[0], testi[1])
			var subito := foglio._testo.get_minimum_size().y
			foglio._testo.visible_characters = -1
			uguale(foglio._testo.get_minimum_size().y, subito, "scrivendo, gli a capo non cambiano")
			await process_frame
			await process_frame
			var alto := foglio.get_combined_minimum_size().y
			uguale(alto <= misura.y and foglio.size.y <= misura.y + 0.5, true, "%d lettere nel foglio %s (alto %d)" % [testi[0].length(), misura, alto])
	foglio.misura = Vector2(760, 496)
	foglio.mostra("CONTRADDIZIONE", "Prima: %s\nAdesso: %s" % [prima, adesso], nota)
	await process_frame
	foglio.misura = Vector2(648, 396)     # la finestra si stringe mentre si legge
	await process_frame
	await process_frame
	uguale(foglio.size.y <= 396.5, true, "stringendo la finestra il foglio si stringe (alto %d)" % foglio.size.y)
	foglio.mostra("DOMANDA", "Era solo?")
	uguale(foglio._testo.get_theme_font_size("font_size"), CartaDomanda.CORPI[0], "le domande corte restano grandi")
	foglio.free()
	return true


func t_volti_completi() -> bool:
	var scritti: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Ritratti.FILE_OCCHI))
	for nome: String in Ritratti.TUTTI:
		var r := Ritratti.di(nome)
		uguale(r.nome, nome, "%s sa chi e'" % nome)
		for stato: String in Ritratti.STATI:
			for strato: String in Ritratti.STRATI:
				pretendi(ResourceLoader.exists(Ritratti.file_volto(nome, stato, strato)), "immagine %s %s %s" % [nome, stato, strato])
		pretendi(ResourceLoader.exists(Quadro.file(r.scena)), "stanza di %s" % nome)
		var suoi: Dictionary = scritti.get(nome + "_calmo", {})      # senza, Ritratti userebbe una posizione qualunque
		pretendi(suoi.has_all(["occhio_s", "occhio_d"]), "occhi di %s non misurati" % nome)
		var occhi := Ritratti.occhi(nome)
		uguale(occhi.size(), 2, "%s ha due occhi" % nome)
		for o: Vector2 in occhi:
			pretendi(Rect2(0.2, 0.2, 0.6, 0.5).has_point(o), "occhi di %s fuori posto: %s" % [nome, o])
	return true


func t_ogni_stanza_ha_il_suo_volto() -> bool:
	var stanze: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stanze.json")).stanze
	for stanza: String in stanze:
		pretendi(Ritratti.TUTTI.has(stanza), "manca il volto di %s" % stanza)
	uguale(stanze.size(), 6, "sei stanze")
	return true


func t_volto_sconosciuto() -> bool:
	uguale(Ritratti.di("nessuno").nome, "ispettore", "chi non c'e' diventa l'ispettore")
	return true


func t_scene_presenti() -> bool:
	for nome: String in Quadro.FORMATI:
		pretendi(ResourceLoader.exists(Quadro.file(nome)), "scena %s" % nome)
		var t: Texture2D = load(Quadro.file(nome))
		var atteso: Vector2 = Quadro.FORMATI[nome]
		pretendi(absf(t.get_size().aspect() - atteso.aspect()) < 0.01, "proporzioni di %s" % nome)
	return true


func t_solo_bianco_nero_rosso() -> bool:
	for c: Color in Stile.TAVOLOZZA:
		var rosso := c.h < 0.04 or c.h > 0.96
		pretendi(c.s < 0.06 or rosso, "colore fuori tavolozza: %s" % c.to_html())
	return true


func _luminanza(c: Color) -> float:
	return c.srgb_to_linear().get_luminance()


func _contrasto(a: Color, b: Color) -> float:
	var chiaro := maxf(_luminanza(a), _luminanza(b))
	return (chiaro + 0.05) / (minf(_luminanza(a), _luminanza(b)) + 0.05)


func t_testo_leggibile() -> bool:
	for coppia: Array in [[Stile.CARTA, Stile.FONDO], [Stile.GRIGIO, Stile.FONDO], [Stile.ROSSO_CHIARO, Stile.FONDO], [Stile.INCHIOSTRO, Stile.CARTA],
			[Stile.ROSSO, Stile.CARTA], [Stile.GRIGIO_CARTA, Stile.CARTA], [Stile.CARTA, Stile.ROSSO], [Stile.CARTA, Stile.SANGUE], [Stile.ROSSO_CHIARO, Stile.SANGUE]]:
		var c := _contrasto(coppia[0], coppia[1])
		pretendi(c >= CONTRASTO_MINIMO, "contrasto %.1f tra %s e %s" % [c, coppia[0].to_html(), coppia[1].to_html()])
	uguale(true, true, "contrasti misurati")
	return true


func _ispettore(misura := Vector2(720, 640)) -> Ispettore:
	var v := Ispettore.new()
	v.ritratto = Ritratti.di("quaglia")
	v.size = misura
	root.add_child(v)
	return v


func t_rabbia() -> bool:
	var v := _ispettore()
	await create_timer(0.1).timeout
	uguale(v.ira(), 0.0, "all'inizio e' calmo")
	v.umore(1.0)
	await create_timer(0.9).timeout
	uguale(v.ira(), 1.0, "poi si arrabbia")
	v.umore(0.12)
	await create_timer(0.9).timeout
	uguale(v.ira(), 0.0, "e si calma")
	v.queue_free()
	return true


func t_colpo_spegne_la_luce() -> bool:
	var v := _ispettore()
	v.colpo()
	pretendi(v.luce < 0.3, "la luce cala")
	await create_timer(0.8).timeout
	uguale(v.luce, 1.0, "la luce torna")
	v.queue_free()
	return true


func t_volto_inquadrato() -> bool:
	for misura: Vector2 in [Vector2(720, 640), Vector2(720, 800), Vector2(960, 640), Vector2(624, 330)]:
		var v := _ispettore(misura)
		await process_frame
		var r := v.riquadro_volto()
		pretendi(r.size.x <= misura.x + 0.5 and r.size.y <= misura.y + 0.5, "il volto sta nel riquadro %s" % misura)
		uguale(roundi(r.get_center().x), roundi(misura.x / 2), "al centro in %s" % misura)
		uguale(roundi(r.end.y), roundi(misura.y), "appoggiato in basso in %s" % misura)
		v.queue_free()
	return true


func t_quadro_copre() -> bool:
	for misura: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(960, 1280), Vector2(624, 400)]:
		for nome: String in Quadro.FORMATI:
			var r := Quadro.copri(misura, Quadro.FORMATI[nome], 0.5)
			pretendi(r.position.x <= 0.001 and r.position.y <= 0.001 and r.end.x >= misura.x - 0.001 and r.end.y >= misura.y - 0.001,
				"%s lascia un buco in %s" % [nome, misura])
	uguale(true, true, "nessun buco")
	return true


func t_carta_rossa() -> bool:
	var c := CartaDomanda.new()
	root.add_child(c)
	c.misura = Vector2(640, 400)
	c.mostra("Titolo", "Testo", "nota", true)
	uguale(c.fondo(), Stile.ROSSO, "la contraddizione e' rossa")
	uguale(c._testo.get_theme_color("font_color"), Stile.CARTA, "scritta in bianco")
	c.mostra("Titolo", "Testo")
	uguale(c.fondo(), Stile.CARTA, "la domanda e' bianca")
	uguale(c._testo.get_theme_color("font_color"), Stile.INCHIOSTRO, "scritta in nero")
	c.queue_free()
	return true


func t_quadri_nella_storia() -> bool:
	for nome: String in [PercorsoStoria.QUADRO_PROLOGO, PercorsoStoria.QUADRO_LIBERO, PercorsoStoria.QUADRO_ARRESTO, PercorsoStoria.QUADRO_FINALI]:
		pretendi(Quadro.FORMATI.has(nome), "scena sconosciuta %s" % nome)
	var b := Blocchi.crea([{"tipo": "quadro", "testo": PercorsoStoria.QUADRO_PROLOGO}])
	uguale(b.size(), 1, "un blocco")
	uguale(b[0] is Quadro, true, "e' un quadro")
	b[0].free()
	return true
