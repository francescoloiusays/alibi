extends SceneTree
## Percentuali della storia per tipo di giocatore. Uso: tools/simula_storia.sh   |   ... -- verbale <seme> per leggerne una.

const PARTITE := 120

var copione: Copione


func _initialize() -> void:
	copione = Copione.carica()
	var argomenti := OS.get_cmdline_user_args()
	if argomenti.size() > 1 and argomenti[0] == "verbale":
		_leggi(int(argomenti[1]))
	else:
		_conta(" ".join(argomenti))
	quit()


func _giocatori() -> Dictionary:
	var sempre := func(v: bool) -> Callable:
		return func(_a: Archivio, _s: Dictionary, _i: String, _r: RandomNumberGenerator) -> bool: return v
	return {
		"ricorda tutto": GiocatoriStoria.con_memoria(99), "ricorda 8 frasi": GiocatoriStoria.con_memoria(8),
		"ricorda 4 frasi": GiocatoriStoria.con_memoria(4), "non ricorda": GiocatoriStoria.con_memoria(0),
		"senza giornale": GiocatoriStoria.con_memoria(99, false), "sempre si": sempre.call(true), "sempre no": sempre.call(false),
		"a caso": func(_a: Archivio, _s: Dictionary, _i: String, r: RandomNumberGenerator) -> bool: return r.randf() < 0.5,
	}


func _conta(nome: String) -> void:
	var finali := {}
	var segni := [0, 0, 0, 0, 0]
	var bene := [0, 0, 0]
	var usciti := {"museo": 0, "nina": 0, "valigia": 0}
	for i in PARTITE:
		var p := GiocatoriStoria.partita(copione, 1000 + i, _giocatori()[nome], 0.8, [false])
		finali[p.finale] = finali.get(p.finale, 0) + 1
		for c in p.segni.size():
			segni[c] += p.segni[c]
		for c in 3:
			bene[c] += 1 if p.esiti[c] == "bene" else 0
		for u: String in p.usciti:
			usciti[u] += 1
	var quota := func(n: int) -> String: return "%d%%" % roundi(100.0 * n / PARTITE)
	print("%-16s nega e tace: chiodo %s, due tazze %s, altra sera %s | bene ai cap. 1-3: %s | segni medi: %s | usciti: %s" % [nome,
		quota.call(finali.get(2, 0)), quota.call(finali.get(3, 0)), quota.call(finali.get(6, 0)),
		" ".join(bene.map(quota)), " ".join(segni.map(func(n: int) -> String: return "%.1f" % (float(n) / PARTITE))),
		" ".join(usciti.values().map(quota))])


func _leggi(seme: int) -> void:
	var p := GiocatoriStoria.partita(copione, seme, GiocatoriStoria.con_memoria(4), 0.8, [false])
	for v: Dictionary in p.verbale:
		print("%-10s %s  %s %s" % [v.chi, copione.archivio.testo(v.id), "PROVA" if v.tipo == "prova" else ("Sì" if v.valore else "No"),
			"" if v.esito == "ok" else "<< %s %s" % [v.esito, v.conflitti]])
	print(p.esiti, p.segni, p.usciti, " rovere ", p.rovere, " finale ", p.finale)
