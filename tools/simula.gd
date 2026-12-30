extends SceneTree
## Bilanciamento: percentuale di casi superati per livello e tipo di giocatore.
## Uso: tools/simula.sh  (un processo per giocatore, in parallelo)

const PARTITE := 100


func _initialize() -> void:
	var archivio := Archivio.carica()
	var giocatori := {
		"ricorda tutto": Giocatori.con_memoria(99), "ricorda 5 frasi": Giocatori.con_memoria(5),
		"ricorda 3 frasi": Giocatori.con_memoria(3), "solo fascicolo": Giocatori.con_memoria(0),
		"a caso": Giocatori.a_caso(), "sempre si": Giocatori.sempre(true), "sempre no": Giocatori.sempre(false),
	}
	var richiesto := " ".join(OS.get_cmdline_user_args())
	if richiesto == "generi":
		_generi(archivio)
	for nome: String in giocatori:
		if nome != richiesto:
			continue
		var riga := "%-16s" % nome
		for livello in GeneraCaso.LIVELLI.size():
			var salvi := 0
			for i in PARTITE:
				if Giocatori.partita(archivio, livello, 1000 + i, giocatori[nome]).esito == "salvo":
					salvi += 1
			riga += "%6d%%" % roundi(100.0 * salvi / PARTITE)
		print(riga)
	quit()


func _generi(archivio: Archivio) -> void:
	var conti := {}
	for i in PARTITE:
		var s := Giocatori.partita(archivio, 2, 5000 + i, Giocatori.con_memoria(99))
		var rigioca := Interrogatorio.inizia(archivio, s.caso)
		for v: Dictionary in s.verbale:
			if v.tipo == "prova":
				rigioca = Interrogatorio.presenta_prova(archivio, rigioca, v.id)
				continue
			var si := Interrogatorio.risposta_sicura(archivio, rigioca, v.id, true)
			var no := Interrogatorio.risposta_sicura(archivio, rigioca, v.id, false)
			var genere := "libera" if si and no else ("obbligata si" if si else "obbligata no")
			conti[genere] = conti.get(genere, 0) + 1
			rigioca = Interrogatorio.rispondi(archivio, rigioca, v.id, v.valore)
	print("Tipi di domanda al livello 3: ", conti)
