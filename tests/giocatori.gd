class_name Giocatori
extends RefCounted
## Giocatori simulati, per i test e per il bilanciamento (tools/simula.gd).


static func partita(archivio: Archivio, livello: int, seme: int, strategia: Callable) -> Dictionary:
	var stato := Interrogatorio.inizia(archivio, GeneraCaso.genera(archivio, livello, seme))
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	while stato.esito == "in_corso":
		var mossa := ScegliMossa.prossima(archivio, stato, rng)
		if mossa.tipo == "prova":
			stato = Interrogatorio.presenta_prova(archivio, stato, mossa.id)
		else:
			stato = Interrogatorio.rispondi(archivio, stato, mossa.id, strategia.call(archivio, stato, mossa.id, rng))
	return stato


## Le serate compatibili con il fascicolo in cui nessun segreto e' vero.
static func versione_ideale(archivio: Archivio, caso: Dictionary) -> PackedInt32Array:
	var segreti: Array = caso.segreti.map(func(s: Dictionary) -> String: return s.fatto)
	var esito := PackedInt32Array()
	for i in archivio.mondi.size():
		if caso.puliti[i] == 1 and caso.verita.keys().all(func(f: String) -> bool:
				return f in segreti or archivio.mondi[i][f] == caso.verita[f]):
			esito.append(i)
	return esito


## Ricorda le ultime `quante` cose dette, oltre al fascicolo. Con un numero alto ricorda tutto.
static func con_memoria(quante: int) -> Callable:
	return func(archivio: Archivio, stato: Dictionary, id: String, rng: RandomNumberGenerator) -> bool:
		var ricordi := versione_ideale(archivio, stato.caso)
		var valide: Array = stato.verbale.filter(func(v: Dictionary) -> bool: return v.valida)
		for v: Dictionary in valide.slice(maxi(0, valide.size() - quante)):
			var ristretti := Nucleo.filtra(archivio, ricordi, v.id, v.valore)
			if not ristretti.is_empty():
				ricordi = ristretti
		var si := not Nucleo.filtra(archivio, ricordi, id, true).is_empty()
		var no := not Nucleo.filtra(archivio, ricordi, id, false).is_empty()
		return rng.randf() < 0.5 if si and no else si


static func sempre(valore: bool) -> Callable:
	return func(_a: Archivio, _s: Dictionary, _i: String, _r: RandomNumberGenerator) -> bool: return valore


static func a_caso() -> Callable:
	return func(_a: Archivio, _s: Dictionary, _i: String, r: RandomNumberGenerator) -> bool: return r.randf() < 0.5
