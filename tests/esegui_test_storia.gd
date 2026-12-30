extends ProvaBase
## Test della storia: dati ricavati dal copione, capitoli, bivi, confronto, giudice e finali.

const PARTITE := 120

var copione: Copione
var archivio: Archivio


func elenco() -> Array[String]:
	return [
		"t_copione_valido", "t_dati_aggiornati", "t_battute_tutte_presenti", "t_ancora_come_nel_copione",
		"t_contraddice_un_capitolo_prima", "t_giornale_smentisce", "t_contessa", "t_segreto_nuovo_chiude",
		"t_segreto_vecchio_non_chiude", "t_undici_persone_e_casa", "t_undici_persone_e_mezzo", "t_undici_non_scopre_il_museo",
		"t_bivio", "t_segni_e_partenza_dal_giudice", "t_tabella_dei_finali", "t_porta_quando_si_chiede", "t_porta_dove_porta", "t_porta_riga_del_finale", "t_contesto", "t_confronto_giusto",
		"t_confronto_accusa_tutto", "t_confronto_tace", "t_partita_valida", "t_partita_rovinata", "t_stato_mai_mutato",
		"t_sempre_una_risposta_sicura", "t_domande_della_stanza_giusta", "t_giudice_sempre_onesto",
		"t_sei_finali_giocati", "t_varianti_dei_finali", "t_quaglia_rilegge_il_vero", "t_partite_vere_valide",
	]


func prepara() -> void:
	copione = Copione.carica()
	archivio = copione.archivio


## Un capitolo aperto con risposte gia' date prima, come [stanza, id, valore].
func apri(capitolo: int, prima: Array = [], cambi: Dictionary = {}) -> Dictionary:
	var verbale := prima.map(func(r: Array) -> Dictionary:
		return {"tipo": "risposta", "id": r[0], "valore": r[1], "esito": "ok", "conflitti": [], "valida": true, "chi": "quaglia"})
	var partita := Storia.nuova(1).merged({"capitolo": capitolo, "verbale": verbale, "ramo": "cortesia"}, true)
	return Capitolo.apri(copione, partita.merged(cambi, true))


func rispondi(stato: Dictionary, coppie: Array) -> Dictionary:
	for c: Array in coppie:
		stato = Capitolo.rispondi(archivio, stato, c[0], c[1])
	return stato


func t_copione_valido() -> bool:
	uguale(copione.errori, PackedStringArray(), "nessun errore")
	uguale(copione.testi.finali.size(), 6, "sei finali")
	uguale(copione.testi.capitoli.size(), 5, "cinque capitoli")
	uguale(archivio.domande.size(), 16 + 15 + 15 + 14 + 24, "domande di tutte le stanze")
	return true


func t_dati_aggiornati() -> bool:
	var uscita := []
	var esito := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/copione.py"), "--controlla"], uscita, true)
	uguale(esito, 0, "storia.json corrisponde al copione %s" % [uscita])
	return true


## Ogni frase fra virgolette dei capitoli e dei finali deve essere finita nel gioco, parola per parola.
func t_battute_tutte_presenti() -> bool:
	var testo := FileAccess.get_file_as_string("res://docs/storia.md")
	testo = testo.substr(testo.find("## Prologo"), testo.find("## Come si arriva") - testo.find("## Prologo"))
	var dati := FileAccess.get_file_as_string(Copione.FILE_TESTI).replace("\\\"", "\"")
	var spazi := RegEx.create_from_string("\\s+")
	testo = spazi.sub(testo.replace("\n> ", " "), " ", true)
	var solo_per_chi_scrive := ["Cortesia", "La lampada"]
	var mancanti := []
	for m in RegEx.create_from_string("«([^»]+)»").search_all(testo):
		var frase := m.get_string(1)
		if not frase in solo_per_chi_scrive and not dati.contains(frase):
			mancanti.append(frase)
	uguale(mancanti, [], "tutte le battute del copione")
	return true


func t_ancora_come_nel_copione() -> bool:
	uguale(copione.ancora(["museo"]), "E ancora il museo.", "capitolo 2")
	uguale(copione.ancora(["museo", "nina"]), "E ancora Nina, e ancora il museo.", "capitolo 3")
	uguale(copione.ancora([]), "", "niente da ripetere")
	return true


func t_contraddice_un_capitolo_prima() -> bool:
	var s := apri(2, [["quaglia_cinema", true]])
	uguale([s.da, s.segni], [1, 0], "il capitolo parte da zero segni")
	s = rispondi(s, [["valsecchi_alibi_osteria", true]])
	uguale([s.segni, s.verbale.back().esito, s.verbale.back().conflitti], [1, "contraddizione", [0]], "torna la bugia detta a Quaglia")
	uguale(s.verbale.back().chi, "valsecchi", "il verbale dice a chi")
	uguale(Interrogatorio.domande_fatte(s), 1, "si contano solo le domande del capitolo")
	return true


func t_giornale_smentisce() -> bool:
	var s := rispondi(apri(2, [["quaglia_cinema", true]]), [["valsecchi_film", true]])
	uguale([s.segni, s.verbale.back().esito], [1, "giornale"], "il film non e' finito")
	uguale(Capitolo.valori(archivio, s.mondi, "luogo"), ["cinema"], "l'alibi resta")
	s = rispondi(apri(2, [["quaglia_cinema", true]]), [["valsecchi_film", false]])
	uguale([s.segni, s.verbale.back().esito], [0, "ok"], "chi ha letto il giornale dice no")
	return true


func t_contessa() -> bool:
	var s := rispondi(apri(2), [["valsecchi_donna", true]])
	uguale([s.segni, s.esito], [0, "in_corso"], "una donna: potrebbe essere la contessa")
	uguale(rispondi(s, [["valsecchi_contessa", true]]).segni, 1, "ma la contessa e' morta")
	uguale(rispondi(s, [["valsecchi_contessa", false]]).esito, "scoperto", "e senza contessa resta Nina")
	s = rispondi(apri(2), [["valsecchi_solo", true], ["valsecchi_contessa", true]])
	uguale(s.verbale.back().esito, "contraddizione", "prima viene quello che hai detto tu")
	return true


func t_segreto_nuovo_chiude() -> bool:
	var s := rispondi(apri(1), [["quaglia_museo", true]])
	uguale([s.esito, s.usciti, s.appena], ["scoperto", ["museo"], ["museo"]], "il museo chiude il capitolo 1")
	s = rispondi(apri(1), [["quaglia_casa", false], ["quaglia_locale", false]])
	uguale(s.esito, "scoperto", "anche per esclusione")
	return true


func t_segreto_vecchio_non_chiude() -> bool:
	var s := rispondi(apri(3, [["quaglia_casa", false]]), [["canarino_museo", true]])
	uguale([s.esito, s.usciti, s.segni], ["in_corso", ["museo"], 0], "si va avanti")
	uguale(s.caso.segreti.map(func(x: Dictionary) -> String: return x.id), ["nina", "valigia"], "restano gli altri da coprire")
	s = rispondi(s, [["canarino_niente", true], ["canarino_nina", false]])
	uguale([s.esito, s.appena], ["in_corso", []], "e le risposte dopo valgono")
	uguale(Storia.chiudi(archivio, Storia.nuova(1).merged({"capitolo": 3}, true), s).esiti, ["bene"],
		"copione: bene con al massimo un segno e il segreto di stanotte taciuto")
	return true


func t_undici_persone_e_casa() -> bool:
	var s := apri(2, [["quaglia_casa", true], ["quaglia_cinema", false], ["quaglia_osteria", false]])
	s = Capitolo.prova(archivio, s, "valsecchi_undici")
	uguale([s.segni, s.verbale.back().esito], [1, "smentita"], "un segno")
	uguale([Capitolo.valori(archivio, s.mondi, "mezzo"), Capitolo.valori(archivio, s.mondi, "rientro")], [["tram"], ["tardi"]],
		"da qui valgono tram e dopo mezzanotte")
	uguale(Capitolo.valori(archivio, s.mondi, "luogo"), ["museo", "cinema", "osteria"], "si puo' scegliere un altro alibi")
	uguale([s.esito, s.riaperti.has("luogo")], ["in_corso", true], "e il museo non e' uscito")
	return true


func t_undici_persone_e_mezzo() -> bool:
	var s := apri(2, [["quaglia_cinema", true], ["quaglia_piedi", true]])
	s = Capitolo.prova(archivio, rispondi(s, [["valsecchi_solo", true]]), "valsecchi_undici")
	uguale(Capitolo.valori(archivio, s.mondi, "luogo"), ["cinema"], "il cinema resta")
	uguale(Capitolo.valori(archivio, s.mondi, "compagnia"), ["solo"], "la compagnia pure")
	uguale(s.verbale[1].valida, false, "cade «a piedi»")
	return true


func t_undici_non_scopre_il_museo() -> bool:
	var s := apri(2, [["quaglia_locale", false], ["quaglia_tram", false]])
	s = Capitolo.prova(archivio, s, "valsecchi_undici")
	uguale([s.esito, s.usciti], ["in_corso", []], "chi si era chiuso in casa puo' ancora cambiare storia")
	return true


func t_bivio() -> bool:
	for caso: Array in [[0, [], "bene", "valsecchi"], [1, [], "bene", "valsecchi"], [2, [], "male", "malaspina"], [0, ["museo"], "uscito", "malaspina"]]:
		var s := apri(1).merged({"segni": caso[0], "usciti": caso[1], "esito": "scoperto" if caso[1] else "salvo"}, true)
		var p := Storia.chiudi(archivio, Storia.nuova(1), s)
		uguale([p.esiti, p.fase, p.capitolo], [[caso[2]], "esito", 1], "esito con %s" % [caso])
		p = Storia.avanti(p)
		uguale([p.capitolo, p.fase, Storia.stanza(p)], [2, "capitolo", caso[3]], "chi interroga dopo")
	return true


func t_segni_e_partenza_dal_giudice() -> bool:
	for caso: Array in [[[1, 1, 1, 2], 0], [[1, 2, 2, 1], 1], [[3, 3, 3, 3], 1]]:
		uguale(apri(5, [], {"segni": caso[0]}).segni, caso[1], "segni di partenza con %s" % [caso[0]])
	return true


## La tabella «Come si arriva ai finali», riga per riga.
func t_tabella_dei_finali() -> bool:
	uguale(Storia.finale([], true, true, []), 6, "tre segni")
	for usciti: Array in [["museo"], ["valigia"], ["museo", "nina"], ["nina", "valigia"]]:
		uguale(Storia.finale(usciti, true, false, [false]), 6, "nega con %s gia' fuori" % [usciti])
	uguale(Storia.finale(["nina"], false, false, [false]), 3, "nega, e' uscita solo Nina")
	uguale(Storia.finale([], false, false, [false]), 2, "nega, non e' uscito niente")
	uguale(Storia.finale([], true, false, [true, false, false]), 4, "ammette il furto, non il falso")
	uguale(Storia.finale(["museo"], false, false, [true, true, true]), 5, "dice tutto, Rovere intatto")
	uguale(Storia.finale(["museo", "valigia", "nina"], true, false, [true, true, true]), 1, "dice tutto, Rovere smascherato")
	return true


## Davanti al giudice, finite le frasi dei verbali: [mossa dopo le risposte date, seduta].
func davanti_al_giudice(usciti: Array, risposte: Array) -> Array:
	var p := Storia.nuova(1).merged({"capitolo": 5, "ramo": "cortesia", "segni": [0, 0, 0, 0], "esiti": ["bene", "bene", "bene", "bene"], "usciti": usciti}, true)
	var seduta := SedutaGiudice.new(copione, p)
	seduta.stato = seduta.stato.merged({"esito": "salvo"}, true)
	seduta.prossima()     # il cancelliere esce
	for si: bool in risposte:
		seduta.prossima()
		seduta.rispondi(si)
	return [seduta.prossima(), seduta]


## La domanda della porta tocca solo a chi nega e non si e' fatto scappare niente.
func t_porta_quando_si_chiede() -> bool:
	var porta: Dictionary = copione.testi.stanze.giudice.get("porta", {})
	uguale(porta.get("testo", ""), "Nessuno ha forzato la porta. Se mi dice chi l'ha aperta, stasera va a casa. Me lo dice?", "il testo approvato")
	uguale([porta.get("si", ""), porta.get("no", "")], ["Aspetta il nome. Glielo dici.", "Fa un cenno verso la porta. È aperta."], "le due reazioni")
	var chiesta := davanti_al_giudice([], [false])
	uguale(chiesta[0].get("testo", ""), porta.get("testo", "manca"), "nega e non e' uscito niente")
	uguale([chiesta[1].fatte(), chiesta[1].totale()], [1, 2], "e' la seconda di due")
	for usciti: Array in [["nina"], ["museo"], ["valigia"], ["museo", "nina"]]:
		uguale(davanti_al_giudice(usciti, [false])[0].tipo, "fine", "nega con %s gia' fuori: non si chiede" % [usciti])
	uguale(davanti_al_giudice([], [true])[0].testo, "Qualcuno la aiutava?", "chi ammette ha le domande di prima")
	uguale(davanti_al_giudice([], [true, false, true])[0].tipo, "fine", "che restano tre")
	return true


func t_porta_dove_porta() -> bool:
	for caso: Array in [[true, 3, ["nina"], "Aspetta il nome. Glielo dici."], [false, 2, [], "Fa un cenno verso la porta. È aperta."]]:
		var seduta: SedutaGiudice = davanti_al_giudice([], [false])[1]
		uguale(seduta.rispondi(caso[0]).testo, caso[3], "la reazione")
		uguale(seduta.prossima().tipo, "fine", "poi si va al finale")
		var partita := Storia.nuova(1).merged({"capitolo": 5, "ramo": "cortesia", "segni": [0, 0, 0, 0], "esiti": ["bene", "bene", "bene", "bene"]}, true)
		var chiusa := Storia.chiudi_giudice(partita, seduta.stato, seduta.risposte)
		uguale([chiusa.finale, chiusa.usciti, chiusa.get("nome_fatto")], [caso[1], caso[2], caso[0]], "finale con risposta %s" % caso[0])
		uguale(Storia.valida(archivio, chiusa), true, "la partita si salva")
	return true


## Il sottotitolo di «Due tazze» dice chi ha fatto il nome. Gli altri finali non cambiano.
func t_porta_riga_del_finale() -> bool:
	for caso: Array in [
		[3, false, "Hai negato, ma il nome di Nina era già sul tavolo."], [3, true, "Hai negato, e hai fatto il nome di Nina."],
		[4, true, "Hai confessato il furto, ma non il falso."], [2, false, "Hai negato, e nessuno ha trovato una crepa."],
	]:
		var p := Storia.nuova(1).merged({"finale": caso[0], "nome_fatto": caso[1], "fase": "finale"}, true)
		uguale(copione.riga(caso[0], Storia.contesto(archivio, p)), caso[2], "finale %d, nome fatto adesso: %s" % [caso[0], caso[1]])
	uguale(copione.finale(3).blocchi.any(func(b: Dictionary) -> bool: return b.testo.contains("hai fatto il nome")), false, "il sottotitolo non finisce nel testo")
	return true


func t_contesto() -> bool:
	var p := Storia.nuova(1).merged({"ramo": "cortesia", "segni": [0, 1], "usciti": ["nina"]}, true)
	var c := Storia.contesto(archivio, p)
	for chiave: String in ["cortesia", "un_segno", "con_nina"]:
		uguale(c.attive.has(chiave), true, chiave)
	for chiave: String in ["lampada", "zero_segni", "senza_nina", "aldo"]:
		uguale(c.attive.has(chiave), false, "non " + chiave)
	var aldo := {"tipo": "risposta", "id": "malaspina_aldo", "valore": true, "esito": "ok", "conflitti": [], "valida": true, "chi": "malaspina"}
	p = p.merged({"verbale": [aldo]}, true)
	uguale(Storia.contesto(archivio, p).attive.has("aldo"), true, "Aldo va in questura")
	uguale(copione.pagine("rovere", Storia.contesto(archivio, p))[0].blocchi.size(), 4, "e finisce sul giornale")
	uguale(copione.pagine("rovere", c)[0].blocchi.size(), 3, "altrimenti no")
	return true


func gioca_confronto(risposte: Callable) -> Dictionary:
	var frasi: Array = copione.testi.stanze.rovere.frasi
	var s := Confronto.inizia()
	while s.esito == "in_corso":
		s = Confronto.rispondi(frasi, s, risposte.call(frasi[s.risposte.size()]))
	return s


func t_confronto_giusto() -> bool:
	var s := gioca_confronto(func(f: Dictionary) -> bool: return not f.mente)
	uguale([s.segni, s.scoperte, Confronto.smascherato(s)], [0, 3, true], "tre bugie su tre")
	return true


func t_confronto_accusa_tutto() -> bool:
	var s := gioca_confronto(func(_f: Dictionary) -> bool: return false)
	uguale([s.esito, s.segni, Confronto.smascherato(s)], ["crollato", 3, false], "accusare a caso non conviene")
	return true


func t_confronto_tace() -> bool:
	var s := gioca_confronto(func(_f: Dictionary) -> bool: return true)
	uguale([s.esito, s.segni, Confronto.smascherato(s)], ["finito", 0, false], "tacere non costa segni ma lo salva")
	s = Confronto.inizia()
	for vero: bool in [true, true, true, false, true, false, true, true, true]:
		s = Confronto.rispondi(copione.testi.stanze.rovere.frasi, s, vero)
	uguale([s.scoperte, Confronto.smascherato(s)], [2, true], "due su tre bastano")
	return true


func t_partita_valida() -> bool:
	var p := Storia.nuova(7)
	uguale(Storia.valida(archivio, p), true, "partita nuova")
	p = Storia.avanti(Storia.chiudi(archivio, p, rispondi(apri(1), [["quaglia_museo", true]])))
	uguale(Storia.valida(archivio, p), true, "dopo il capitolo 1")
	uguale(Storia.valida(archivio, str_to_var(var_to_str(p))), true, "anche dopo averla scritta e riletta")
	return true


## Salvataggi con i pezzi giusti al posto sbagliato: farebbero cadere la schermata degli esiti.
func _rovina_il_verbale() -> void:
	var letta := Storia.chiudi(archivio, Storia.nuova(7), rispondi(apri(1), [["quaglia_casa", true]]))
	uguale(Storia.valida(archivio, letta), true, "esito da leggere")
	uguale(copione.testi.stanze.rovere.frasi.size(), Confronto.FRASI, "le frasi di Rovere")
	var voce: Dictionary = letta.verbale[0]
	var quattro := {"capitolo": 4, "ramo": "cortesia", "segni": [0, 0, 0, 0], "esiti": ["bene", "bene", "bene", "male"]}
	uguale(Storia.valida(archivio, letta.merged(quattro, true)), true, "esito del confronto")
	for cambio: Dictionary in [
		{"verbale": []}, {"verbale": [voce.merged({"chi": "boh"}, true)]}, {"verbale": [voce.merged({"esito": "boh"}, true)]},
		{"verbale": [voce.merged({"conflitti": [0]}, true)]},
		{"capitolo": 5, "ramo": "cortesia", "segni": [0, 0, 0, 0, 0], "esiti": ["bene", "bene", "bene", "male"]},
		quattro.merged({"esiti": ["bene", "bene", "bene", "uscito"]}, true),
		quattro.merged({"risposte_rovere": range(10).map(func(_i: int) -> bool: return true)}, true),
	]:
		uguale(Storia.valida(archivio, letta.merged(cambio, true)), false, "scartata: %s" % cambio)


func t_partita_rovinata() -> bool:
	var buona := Storia.avanti(Storia.chiudi(archivio, Storia.nuova(7), rispondi(apri(1), [["quaglia_casa", true]])))
	for cambio: Dictionary in [
		{"capitolo": 9}, {"capitolo": "due"}, {"fase": "boh"}, {"ramo": "x"}, {"usciti": ["marte"]}, {"segni": [1, 2, 3]},
		{"verbale": [{"id": "non_esiste"}]}, {"verbale": [3]}, {"versione": 0}, {"finale": 12}, {"segni": ["a"]}, {"rovere": 4},
	]:
		uguale(Storia.valida(archivio, buona.merged(cambio, true)), false, "scartata: %s" % cambio)
	var monca := buona.duplicate()
	monca.erase("usciti")
	uguale(Storia.valida(archivio, monca), false, "manca un pezzo")
	_rovina_il_verbale()
	uguale(Storia.valida(archivio, "ciao"), false, "non e' una partita")
	return true


func t_stato_mai_mutato() -> bool:
	var s := apri(2, [["quaglia_casa", true]])
	var copia := s.duplicate(true)
	Capitolo.rispondi(archivio, s, "valsecchi_nina", true)
	Capitolo.prova(archivio, s, "valsecchi_undici")
	Capitolo.silenzio(archivio, s, "valsecchi_solo")
	uguale(s, copia, "lo stato di partenza non cambia")
	return true


## Gioca un capitolo; `scegli` riceve (stato, id, rng). Dopo ogni mossa chiama `controlla(prima, mossa, dopo)`.
func gioca(stato: Dictionary, rng: RandomNumberGenerator, scegli: Callable, controlla: Callable) -> Dictionary:
	while stato.esito == "in_corso":
		var mossa := RegiaStoria.prossima(archivio, stato, rng)
		var dopo := Capitolo.prova(archivio, stato, mossa.id) if mossa.tipo == "prova" \
			else Capitolo.rispondi(archivio, stato, mossa.id, scegli.call(stato, mossa.id, rng))
		controlla.call(stato, mossa, dopo)
		stato = dopo
	return stato


func a_caso(_s: Dictionary, _id: String, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < 0.5


## Tre capitoli di fila con risposte a caso, seguendo il bivio.
func tre_capitoli(seme: int, controlla: Callable, scegli := a_caso) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var p := Storia.nuova(seme)
	for i in 3:
		p = Storia.avanti(Storia.chiudi(archivio, p, gioca(Capitolo.apri(copione, p), rng, scegli, controlla)))
	return p


func t_sempre_una_risposta_sicura() -> bool:
	var controlla := func(prima: Dictionary, mossa: Dictionary, dopo: Dictionary) -> void:
		pretendi(not dopo.mondi.is_empty(), "restano sempre serate possibili")
		pretendi(dopo.esito != "scoperto" or not dopo.appena.is_empty(), "si sa sempre quale segreto e' uscito")
		if mossa.tipo == "prova":
			return
		# L'unica trappola senza uscita se l'e' costruita il giocatore, dicendo che c'era una donna.
		if Capitolo.valori(archivio, prima.mondi, "compagnia") == ["nina", "contessa"] and mossa.id.ends_with("_contessa"):
			return
		pretendi(Capitolo.sicura(archivio, prima, mossa.id, true) or Capitolo.sicura(archivio, prima, mossa.id, false),
			"risposta sicura a %s" % mossa.id)
		var voce: Dictionary = dopo.verbale.back()
		pretendi(voce.esito != "contraddizione" or not voce.conflitti.is_empty(), "contraddizione spiegata: %s" % mossa.id)
	for seme in PARTITE:
		tre_capitoli(seme, controlla)
	passati += 1
	return true


func t_domande_della_stanza_giusta() -> bool:
	var controlla := func(prima: Dictionary, mossa: Dictionary, _dopo: Dictionary) -> void:
		var usate: Array = prima.verbale.slice(prima.da).map(func(v: Dictionary) -> String: return v.id)
		pretendi(mossa.id.begins_with(prima.caso.stanza + "_"), "%s chiesta da %s" % [mossa.id, prima.caso.stanza])
		pretendi(not mossa.id in usate, "%s non si ripete" % mossa.id)
	for seme in PARTITE:
		tre_capitoli(1000 + seme, controlla)
	passati += 1
	return true


func t_giudice_sempre_onesto() -> bool:
	var niente := func(_p: Dictionary, _m: Dictionary, _d: Dictionary) -> void: pass
	var vere := 0
	for seme in PARTITE:
		var p := tre_capitoli(2000 + seme, niente)
		var rng := RandomNumberGenerator.new()
		rng.seed = seme
		var s := Capitolo.apri(copione, p.merged({"capitolo": 5}, true))
		for turno: Dictionary in Giudice.scaletta(rng):
			var id := Giudice.frase(archivio, s, turno.fatto, turno.vera, rng)
			var valore: String = archivio.domande[id].condizione[turno.fatto][0]
			for segreto: Dictionary in s.caso.segreti:
				pretendi(valore != segreto.valore, "il giudice non nomina un segreto nascosto: %s" % id)
			var si := Capitolo.sicura(archivio, s, id, true)
			pretendi(si or Capitolo.sicura(archivio, s, id, false), "il giudice ha una risposta sicura: %s" % id)
			vere += 1 if si else 0
			s = Capitolo.rispondi(archivio, s, id, si)
		uguale(s.esito, "salvo", "chi ricorda tutto arriva alle tre domande") if s.esito != "salvo" else pretendi(true, "")
	var quota := float(vere) / (PARTITE * 6)
	uguale(quota > 0.35 and quota < 0.7, true, "ne' sempre si' ne' sempre no (%.2f)" % quota)
	return true


## Ricorda tutto, ma su un fatto dice sempre la verita': il segreto prima o poi esce.
func chi_dice_la_verita(fatto: String, vero: String) -> Callable:
	var memoria := GiocatoriStoria.con_memoria(99)
	return func(a: Archivio, s: Dictionary, id: String, rng: RandomNumberGenerator) -> bool:
		var condizione: Dictionary = a.domande[id].condizione
		if condizione.keys() == [fatto] and vero in Capitolo.valori(a, s.mondi, fatto):
			return vero in condizione[fatto]
		return memoria.call(a, s, id, rng)


## Per ogni finale: chi gioca cosi' ci arriva davvero, passando da tutti e cinque i capitoli.
func t_sei_finali_giocati() -> bool:
	var tutto := GiocatoriStoria.con_memoria(99)
	var casi := {
		Storia.Finale.SGUARDO: [tutto, 1.0, [true, false, true]],
		Storia.Finale.CHIODO: [tutto, 1.0, [false, false]],
		Storia.Finale.DUE_TAZZE: [chi_dice_la_verita("compagnia", "nina"), 1.0, [false]],
		Storia.Finale.ULTIMO_TRAM: [tutto, 1.0, [true, false, false]],
		Storia.Finale.MANO_ECCELLENTE: [tutto, 0.0, [true, true, true]],
		Storia.Finale.ALTRA_SERA: [chi_dice_la_verita("oggetto", "valigia"), 1.0, [false]],
	}
	for finale: int in casi:
		var visti := {}
		for seme in 25:
			visti[GiocatoriStoria.partita(copione, seme, casi[finale][0], casi[finale][1], casi[finale][2]).finale] = true
		uguale(visti.has(finale), true, "si arriva a «%s» (visti %s)" % [copione.finale(finale).titolo, visti.keys()])
	return true


func t_varianti_dei_finali() -> bool:
	for caso: Array in [[4, [], "Nina ti scrive ogni mese"], [4, ["nina"], "Nina è due piani più sotto"], [5, ["nina"], "un cugino del professore"]]:
		var p := Storia.nuova(1).merged({"finale": caso[0], "usciti": caso[1], "fase": "finale"}, true)
		var testo := " ".join(copione.scelti(copione.finale(caso[0]).blocchi, Storia.contesto(archivio, p)).map(
			func(b: Dictionary) -> String: return b.testo))
		uguale(testo.contains(caso[2]), true, "finale %d con usciti %s" % [caso[0], caso[1]])
	var senza := copione.scelti(copione.finale(5).blocchi, {"attive": ["senza_nina"], "nascosti": []})
	uguale(senza.size(), 4, "senza Nina il cugino non c'entra")
	return true


## Nessun salvataggio vero va scartato: ogni passaggio di partite giocate in tutti i modi, scritto e riletto.
func t_partite_vere_valide() -> bool:
	var a_caso := func(_a: Archivio, _s: Dictionary, _id: String, r: RandomNumberGenerator) -> bool: return r.randf() < 0.5
	var visti := []
	var controlla := func(p: Dictionary) -> Dictionary:
		visti.append(p.fase)
		pretendi(Storia.valida(archivio, str_to_var(var_to_str(p))), "salvataggio vero scartato: %s" % p)
		return p
	for seme in 60:
		var modo: Callable = a_caso if seme % 2 == 0 else GiocatoriStoria.con_memoria(seme % 7)
		var rng := RandomNumberGenerator.new()
		rng.seed = seme
		var p := Storia.nuova(seme)
		for i in 3:
			p = controlla.call(Storia.chiudi(archivio, p, GiocatoriStoria.capitolo(copione, p, modo, rng)))
			p = controlla.call(Storia.avanti(p))
		controlla.call(GiocatoriStoria.partita(copione, seme, modo, rng.randf(), [rng.randf() < 0.5, true, rng.randf() < 0.5]))
	uguale([visti.size(), visti.count("finale")], [420, 60], "salvataggi controllati")
	return true


## Quaglia rilegge solo quello che ha scritto: «“Tam”. Cioè, tram. Va bene?» a chi ha negato il tram sarebbe un inganno.
func t_quaglia_rilegge_il_vero() -> bool:
	var riletture := 0
	for seme in 120:
		var rng := RandomNumberGenerator.new()
		rng.seed = seme
		var s := Capitolo.apri(copione, Storia.nuova(seme))
		while s.esito == "in_corso":
			var id: String = RegiaStoria.prossima(archivio, s, rng).id
			if id.begins_with("quaglia_r_"):
				var fatto: String = archivio.domande[id].condizione.keys()[0]
				var valore: String = archivio.domande[id].condizione[fatto][0]
				pretendi(Capitolo.detto(archivio, s.verbale, fatto, valore), "rilegge una cosa mai detta: %s" % id)
				riletture += 1
			s = Capitolo.rispondi(archivio, s, id, rng.randf() < 0.5)
	uguale(riletture > 10, true, "le riletture capitano ancora (%d)" % riletture)
	return true
