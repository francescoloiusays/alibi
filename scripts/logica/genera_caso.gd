class_name GeneraCaso
extends RefCounted
## Crea il fascicolo: verita', segreti da proteggere, prove che l'ispettore tirera' fuori.

const LIVELLI: Array[Dictionary] = [
	{"domande": 8, "secondi": 7.0, "fatti": 3, "segreti": 1, "turni_prove": [5]},
	{"domande": 10, "secondi": 6.0, "fatti": 3, "segreti": 1, "turni_prove": [5]},
	{"domande": 11, "secondi": 5.5, "fatti": 4, "segreti": 1, "turni_prove": [4, 8]},
	{"domande": 12, "secondi": 5.0, "fatti": 4, "segreti": 2, "turni_prove": [4, 8]},
	{"domande": 13, "secondi": 4.5, "fatti": 4, "segreti": 2, "turni_prove": [4, 9]},
	{"domande": 14, "secondi": 4.0, "fatti": 5, "segreti": 2, "turni_prove": [4, 8, 11]},
]


static func genera(archivio: Archivio, livello: int, seme: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var cfg := LIVELLI[clampi(livello, 0, LIVELLI.size() - 1)]
	var segreti := _pesca_segreti(archivio, cfg.segreti, rng)
	var fatti_segreti := segreti.map(func(s: Dictionary) -> String: return s.fatto)
	var mondo := _pesca_mondo(archivio, segreti, rng)
	# La cena resta fuori dal fascicolo: e' il dettaglio che il giocatore dovra' inventarsi.
	var altri := archivio.fatti.keys().filter(
		func(f: String) -> bool: return not f in fatti_segreti and f != "cena")
	altri = mescola(altri, rng).slice(0, cfg.fatti - segreti.size())
	var scelti := archivio.fatti.keys().filter(func(f: String) -> bool: return f in fatti_segreti or f in altri)
	var verita := {}
	for f: String in scelti:
		verita[f] = mondo[f]
	var prove := archivio.prove.keys().filter(func(id: String) -> bool:
		var p: Dictionary = archivio.prove[id]
		return p.fatto in altri and p.valore == mondo[p.fatto])
	return componi(archivio, {
		"verita": verita, "segreti": segreti, "prove": mescola(prove, rng), "turni_prove": cfg.turni_prove,
		"domande": cfg.domande, "secondi": cfg.secondi, "livello": livello,
	})


## Aggiunge al caso l'elenco dei mondi "puliti", cioe' quelli in cui nessun segreto e' vero.
static func componi(archivio: Archivio, dati: Dictionary) -> Dictionary:
	var puliti := PackedByteArray()
	for m in archivio.mondi:
		var pulito: bool = dati.segreti.all(func(s: Dictionary) -> bool: return m[s.fatto] != s.valore)
		puliti.append(1 if pulito else 0)
	return dati.merged({"puliti": puliti})


static func mescola(elenco: Array, rng: RandomNumberGenerator) -> Array:
	var resto := elenco.duplicate()
	var esito := []
	while not resto.is_empty():
		esito.append(resto.pop_at(rng.randi_range(0, resto.size() - 1)))
	return esito


static func _pesca_segreti(archivio: Archivio, quanti: int, rng: RandomNumberGenerator) -> Array:
	var scelti := []
	for s: Dictionary in mescola(archivio.segreti, rng):
		if scelti.size() < quanti and scelti.all(func(x: Dictionary) -> bool: return x.fatto != s.fatto):
			scelti.append(s)
	return scelti


static func _pesca_mondo(archivio: Archivio, segreti: Array, rng: RandomNumberGenerator) -> Dictionary:
	var adatti := archivio.mondi.filter(func(m: Dictionary) -> bool:
		return m.luogo != "casa" and segreti.all(func(s: Dictionary) -> bool: return m[s.fatto] == s.valore))
	return adatti[rng.randi_range(0, adatti.size() - 1)]
