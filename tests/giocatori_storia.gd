class_name GiocatoriStoria
extends RefCounted
## Giocatori simulati della storia, per i test e per tools/simula_storia.gd.
## Una strategia riceve (archivio, stato, id, rng) e restituisce true per «si'».


## Ricorda le ultime `quante` frasi dette e, se `legge`, anche il giornale.
static func con_memoria(quante: int, legge := true) -> Callable:
	return func(archivio: Archivio, stato: Dictionary, id: String, rng: RandomNumberGenerator) -> bool:
		if archivio.domande[id].condizione.is_empty():
			return false if legge else rng.randf() < 0.5
		var ricordi := PackedInt32Array()
		for m in archivio.mondi.size():
			if stato.caso.puliti[m] == 1 and (not legge or archivio.mondi[m].compagnia != "contessa"):
				ricordi.append(m)
		var valide: Array = stato.verbale.filter(func(v: Dictionary) -> bool: return v.valida)
		for v: Dictionary in valide.slice(maxi(0, valide.size() - quante)):
			var ristretti := Nucleo.filtra(archivio, ricordi, v.id, v.valore)
			if not ristretti.is_empty():
				ricordi = ristretti
		var si := not Nucleo.filtra(archivio, ricordi, id, true).is_empty()
		var no := not Nucleo.filtra(archivio, ricordi, id, false).is_empty()
		return rng.randf() < 0.5 if si and no else si


static func capitolo(copione: Copione, partita: Dictionary, strategia: Callable, rng: RandomNumberGenerator) -> Dictionary:
	var stato := Capitolo.apri(copione, partita)
	while stato.esito == "in_corso":
		var mossa := RegiaStoria.prossima(copione.archivio, stato, rng)
		stato = Capitolo.prova(copione.archivio, stato, mossa.id) if mossa.tipo == "prova" \
			else Capitolo.rispondi(copione.archivio, stato, mossa.id, strategia.call(copione.archivio, stato, mossa.id, rng))
	return stato


## `attenzione`: probabilita' di riconoscere ogni frase di Rovere. `ultime`: le tre risposte al giudice.
static func partita(copione: Copione, seme: int, strategia: Callable, attenzione: float, ultime: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var p := Storia.nuova(seme)
	for i in 3:
		p = Storia.avanti(Storia.chiudi(copione.archivio, p, capitolo(copione, p, strategia, rng)))
	var frasi: Array = copione.testi.stanze.rovere.frasi
	var c := Confronto.inizia()
	while c.esito == "in_corso":
		var giusta: bool = not frasi[c.risposte.size()].mente
		c = Confronto.rispondi(frasi, c, giusta if rng.randf() < attenzione else not giusta)
	p = Storia.avanti(Storia.chiudi_confronto(p, c))
	var s := Capitolo.apri(copione, p)
	for turno: Dictionary in Giudice.scaletta(rng):
		if s.esito == "in_corso":
			var id := Giudice.frase(copione.archivio, s, turno.fatto, turno.vera, rng)
			s = Capitolo.rispondi(copione.archivio, s, id, strategia.call(copione.archivio, s, id, rng))
	return Storia.chiudi_giudice(p, s, [] if s.esito == "crollato" else ultime)
