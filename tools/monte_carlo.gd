extends SceneTree
## Monte Carlo sulle regole: partite intere con giocatori a sorte, ogni mossa ricontrollata da Invarianti.
## Uso: python3 tools/monte_carlo.py, che ne lancia tante insieme e fa il rapporto.
## Da solo: ... --script res://tools/monte_carlo.gd -- <storia|normale|facile|casi|perfetti|automi|scelte> <primo seme> <quante>
## Scrive una riga GUASTO per ogni problema, con il seme per rifarlo, e alla fine DATI {json}.

const GIRI_MASSIMI := 80            # oltre, l'interrogatorio non finisce piu'
const PAROLE_AL_SECONDO := 3.5      # lettura silenziosa tranquilla
const SECONDI_PER_DECIDERE := 1.5
const FILE_PROVA := "user://monte_carlo_%d.cfg"
const OGNI_QUANTE_SALVA := 20
const FOGLIO := Vector2(648, 396)     # il piu' piccolo: telefono 9:16, vedi SchermataInterrogatorio._disponi
const IMMAGINATE := 12              # partite di prova per ogni risposta (modo «scelte»)

var copione: Copione
var casi: Archivio
var modo := ""
var seme := 0
var guasti := 0
var conti := {}                     # nome -> quante volte
var tempi := {}                     # capitolo -> secondi stimati
var _secondi := 0.0
var _detto := false                 # l'ultima risposta data, per ripensarci
var _muta := false                  # oppure il tempo era scaduto: non c'e' niente da ripensare
var _foglio := CartaDomanda.new()


func _initialize() -> void:
	var argomenti := OS.get_cmdline_user_args()
	if argomenti.size() != 3:
		push_error("Servono tre argomenti: modo, primo seme, quante partite")
		quit(1)
		return
	root.add_child(_foglio)
	_foglio.misura = FOGLIO
	copione = Copione.carica()
	casi = Archivio.carica()
	modo = argomenti[0]
	for i in int(argomenti[2]):
		seme = int(argomenti[1]) + i
		match modo:
			"storia": _storia(Persona.a_sorte(_dado()))
			"normale", "facile": _storia(Persona.a_sorte(_dado()), modo)
			"perfetti": _storia(Persona.perfetta(_dado()))
			"casi": _caso(Persona.a_sorte(_dado()), seme % GeneraCaso.LIVELLI.size())
			"automi": _automi()
			"scelte": _scelte()
	print("DATI ", JSON.stringify({"conti": conti, "tempi": tempi, "guasti": guasti}))
	quit(0)


func _dado() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme * 7919 + 13
	return rng


func _conta(nome: String) -> void:
	conti[nome] = conti.get(nome, 0) + 1


func _segnala(trovati: Array) -> void:
	for g: String in trovati:
		guasti += 1
		print("GUASTO %s seme %d: %s" % [modo, seme, g])


func _leggi(testo: String) -> void:
	_secondi += testo.split(" ", false).size() / PAROLE_AL_SECONDO


# --- la storia, con le sedute vere ---

## Di suo gioca a «difficile», il copione com'e' scritto. Il tempo in piu' di «normale» e gli appunti di «facile» non li conta: i risultati veri sono un po' migliori.
func _storia(chi: Persona, livello := Livello.COPIONE) -> int:
	var storia := PercorsoStoria.new()
	storia.salva = false
	storia.copione = copione
	storia.partita = Storia.nuova(seme, livello)
	for b: Dictionary in copione.testi.prologo:
		_leggi(b.testo)
	while storia.partita.fase != "finale":
		_pagine(storia.partita)
		var capitolo: int = storia.partita.capitolo
		var seduta := storia._seduta()
		_siedi(seduta, chi, storia.partita)
		storia._registra(seduta.stato, seduta)
		_dopo_il_capitolo(storia.partita, capitolo, chi)
		if storia.partita.fase == "esito":
			storia.partita = Storia.avanti(storia.partita)
	var finale: int = storia.partita.finale
	_conta("finale/%s/%d" % [chi.nome, finale])
	storia.free()
	return finale


func _pagine(partita: Dictionary) -> void:
	var contesto := Storia.contesto(copione.archivio, partita)
	for pagina: Dictionary in copione.pagine(Storia.stanza(partita), contesto):
		_blocchi(pagina.blocchi, Storia.stanza(partita))


## I testi delle pagine possono avere i corsivi, ma non i segnaposto; ogni variante letta si conta.
func _blocchi(blocchi: Array, dove: String) -> void:
	if blocchi.is_empty():
		_segnala(["%s: pagina senza testo" % dove])
	for b: Dictionary in blocchi:
		var scritto: String = b.testo + b.get("ancora", "")
		_segnala(Invarianti.testo(_senza_marcatori(scritto), dove))
		_leggi(scritto)
		if b.has("se"):
			_conta("variante/%s/%s" % [b.se, b.testo.left(40)])


static func _senza_marcatori(scritto: String) -> String:
	for marca: String in ["[i]", "[/i]", "[b]", "[/b]"]:
		scritto = scritto.replace(marca, "")
	return scritto


func _dopo_il_capitolo(partita: Dictionary, capitolo: int, chi: Persona) -> void:
	var letta: Variant = partita
	if seme % OGNI_QUANTE_SALVA == 0:
		var file := FILE_PROVA % OS.get_process_id()
		MemoriaStoria.scrivi(partita, [], file)
		letta = MemoriaStoria.leggi(copione.archivio, file).partita
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	if letta != partita or not Storia.valida(copione.archivio, partita):
		_segnala(["capitolo %d: il salvataggio non si rilegge uguale" % capitolo])
	if partita.fase == "finale":
		var riga := copione.riga(partita.finale, Storia.contesto(copione.archivio, partita))
		_segnala(Invarianti.testo(riga, "sottotitolo del finale %d" % partita.finale))
		_leggi(riga)
		if not Storia.chiede_della_porta(partita.usciti, [false]) and partita.finale == Storia.Finale.CHIODO:
			_segnala(["il chiodo con %s gia' fuori" % [partita.usciti]])
		_blocchi(copione.scelti(copione.finale(partita.finale).blocchi, Storia.contesto(copione.archivio, partita)), "finale")
	else:
		var esiti: Dictionary = copione.testi.stanze[Storia.stanza(partita)].esiti
		_blocchi(copione.scelti(esiti[partita.esiti.back()], Storia.contesto(copione.archivio, partita)), "esito %d" % capitolo)
		_conta("esito/%d/%s/%s" % [capitolo, chi.nome, partita.esiti.back()])
	_conta("segni/%d/%d" % [capitolo, partita.segni.back()])
	_segna_tempo(str(capitolo))


func _segna_tempo(nome: String) -> void:
	tempi[nome] = tempi.get(nome, []) + [roundi(_secondi)]
	_secondi = 0.0


# --- un interrogatorio qualsiasi ---

func _siedi(seduta: Seduta, chi: Persona, partita: Dictionary) -> void:
	var chieste: Array[String] = []
	var ultima := ""
	for giro in GIRI_MASSIMI:
		var prima := seduta.stato
		var ripete := seduta.da_ripetere
		var mossa := seduta.prossima()
		if ripete and (mossa.tipo != "domanda" or mossa.testo != ultima):
			_segnala(["dopo un errore perdonato non torna la stessa domanda: %s" % ultima])
		ultima = mossa.get("testo", "")
		if mossa.tipo == "fine":
			_conta("inizio/%s/%s" % [seduta.aspetto.volto, "+".join(chieste.slice(0, 3))])
			if seduta.fatte() > seduta.totale():
				_segnala(["%d domande su %d" % [seduta.fatte(), seduta.totale()]])
			return
		if mossa.tipo == "avviso":
			_avviso(mossa)
			if not seduta is SedutaConfronto and seduta.stato.verbale.size() != prima.verbale.size():     # una prova, non l'intermezzo
				_voce(seduta, prima)
			continue
		_secondi += SECONDI_PER_DECIDERE
		_leggi(mossa.testo)
		_segnala(Invarianti.testo(mossa.testo, "domanda"))
		_ci_sta(mossa.titolo, mossa.testo, "")
		var reazione := _rispondi(seduta, chi, chieste, partita, ripete)
		if not reazione.is_empty():
			_avviso(reazione)
	_segnala(["l'interrogatorio non finisce"])


func _rispondi(seduta: Seduta, chi: Persona, chieste: Array[String], partita: Dictionary, ripete: bool) -> Dictionary:
	if ripete and not _muta:
		_detto = chi.ci_ripensa(_detto)
	_muta = false
	if seduta is SedutaConfronto:
		if not ripete:
			_detto = chi.risponde_libera(not copione.testi.stanze.rovere.frasi[seduta.stato.risposte.size()].mente)
		return seduta.rispondi(_detto)
	if seduta.stato.esito != "in_corso":
		return seduta.rispondi(chi.risponde_libera(_dado().randf() < 0.5 if partita.is_empty() else (seme >> seduta.risposte.size()) % 2 == 0))
	var nella_storia := not seduta is SedutaCaso
	var archivio := copione.archivio if nella_storia else casi
	var prima := seduta.stato
	if not ripete:
		chieste.append(seduta.domanda)
		_conta("domanda/%s" % seduta.domanda if nella_storia else "caso/%s" % seduta.domanda)
		_detto = chi.risponde(archivio, prima, seduta.domanda, nella_storia)
	_segnala(Invarianti.domanda(archivio, prima, seduta.domanda, func(id: String, si: bool) -> bool:
		return Capitolo.sicura(archivio, prima, id, si) if nella_storia else Interrogatorio.risposta_sicura(archivio, prima, id, si)))
	_muta = chi.sta_zitta(seduta.aspetto.secondi > 0.0)
	var reazione := seduta.silenzio() if _muta else seduta.rispondi(_detto)
	if seduta.da_ripetere:
		_conta("perdonato/%s" % seduta.aspetto.volto)
		if seduta.stato != prima:
			_segnala(["%s: un errore perdonato ha lasciato traccia" % seduta.domanda])
	else:
		_voce(seduta, prima)
	return reazione


## Dopo ogni risposta, silenzio o prova: se a verbale non entra niente, e' un guasto anche quello.
func _voce(seduta: Seduta, prima: Dictionary) -> void:
	_segnala(Invarianti.voce(casi if seduta is SedutaCaso else copione.archivio, prima, seduta.stato))


func _avviso(avviso: Dictionary) -> void:
	var tutto: String = avviso.testo + avviso.nota
	_segnala(Invarianti.testo(avviso.testo, "avviso %s" % avviso.titolo))
	_ci_sta(avviso.titolo, avviso.testo, avviso.nota)
	_leggi(tutto)


## Qui l'impaginazione non gira: il foglio si misura da solo. L'altezza vera la controllano la scimmia e i test.
func _ci_sta(titolo: String, testo: String, nota: String) -> void:
	_foglio.mostra(titolo, testo, nota)
	_conta("corpo/%d" % _foglio._testo.get_theme_font_size("font_size"))
	if not _foglio.ci_sta():
		_segnala(["il foglio sborda: %s | %s" % [testo.replace("\n", " / "), nota]])


# --- casi sciolti, automi, peso delle scelte ---

func _caso(chi: Persona, livello: int) -> bool:
	var seduta := SedutaCaso.new(casi, GeneraCaso.genera(casi, livello, seme), seme)
	_siedi(seduta, chi, {})
	_conta("livello/%d/%s/%s" % [livello + 1, chi.nome, seduta.stato.esito])
	_segna_tempo("caso")
	return seduta.stato.esito == "salvo"


func _schemi() -> Dictionary:
	return {
		"sempre sì": func(_t: int, _r: RandomNumberGenerator) -> bool: return true,
		"sempre no": func(_t: int, _r: RandomNumberGenerator) -> bool: return false,
		"sì, no, sì, no": func(t: int, _r: RandomNumberGenerator) -> bool: return t % 2 == 0,
		"no, sì, no, sì": func(t: int, _r: RandomNumberGenerator) -> bool: return t % 2 == 1,
		"un sì ogni tre": func(t: int, _r: RandomNumberGenerator) -> bool: return t % 3 == 2,
		"due sì ogni tre": func(t: int, _r: RandomNumberGenerator) -> bool: return t % 3 != 2,
		"a caso": func(_t: int, r: RandomNumberGenerator) -> bool: return r.randf() < 0.5,
	}


func _automi() -> void:
	var schemi := _schemi()
	for nome: String in schemi:
		_storia(Persona.automa(nome, schemi[nome], _dado()))
		_caso(Persona.automa(nome, schemi[nome], _dado()), seme % GeneraCaso.LIVELLI.size())


## Per ogni domanda dei capitoli 1-3 immagina come finirebbe il capitolo dopo un «sì» e dopo un «no».
func _scelte() -> void:
	var rng := _dado()
	var testa := GiocatoriStoria.con_memoria(6)
	var p := Storia.nuova(seme)
	for capitolo in 3:
		var stato := Capitolo.apri(copione, p)
		while stato.esito == "in_corso":
			var mossa := RegiaStoria.prossima(copione.archivio, stato, rng)
			if mossa.tipo == "prova":
				stato = Capitolo.prova(copione.archivio, stato, mossa.id)
				continue
			var si := _quanto_vale(stato, mossa.id, true, testa, rng)
			var no := _quanto_vale(stato, mossa.id, false, testa, rng)
			_conta("scelta/%d/%s" % [capitolo + 1, "libera" if absf(si - no) < 0.35 else ("giusto sì" if si > no else "giusto no")])
			stato = Capitolo.rispondi(copione.archivio, stato, mossa.id, testa.call(copione.archivio, stato, mossa.id, rng))
		p = Storia.avanti(Storia.chiudi(copione.archivio, p, stato))


## La quota di partite immaginate in cui il capitolo finisce bene.
func _quanto_vale(stato: Dictionary, id: String, si: bool, testa: Callable, rng: RandomNumberGenerator) -> float:
	var bene := 0
	for i in IMMAGINATE:
		var s := Capitolo.rispondi(copione.archivio, stato, id, si)
		while s.esito == "in_corso":
			var mossa := RegiaStoria.prossima(copione.archivio, s, rng)
			s = Capitolo.prova(copione.archivio, s, mossa.id) if mossa.tipo == "prova" \
				else Capitolo.rispondi(copione.archivio, s, mossa.id, testa.call(copione.archivio, s, mossa.id, rng))
		bene += 1 if s.esito == "salvo" and s.segni <= Storia.SEGNI_PER_CHIUDERE_BENE else 0
	return float(bene) / IMMAGINATE
