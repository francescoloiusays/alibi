class_name Interrogatorio
extends RefCounted
## Regole dell'interrogatorio. Funzioni pure: ricevono uno stato e ne restituiscono uno nuovo.
##
## stato = {caso, mondi, verbale, segni, esito}
##   esito: in_corso | salvo | crollato (tre segni) | scoperto (il segreto e' uscito)
##   da (solo nella storia): indice del verbale da cui comincia il capitolo
## voce del verbale = {tipo: risposta|silenzio|prova, id, valore, esito, conflitti, valida}
##   conflitti: indici delle voci precedenti che spiegano il guaio

const SEGNI_MASSIMI := 3


static func inizia(archivio: Archivio, caso: Dictionary) -> Dictionary:
	return {"caso": caso, "mondi": archivio.tutti_i_mondi(), "verbale": [], "segni": 0, "esito": "in_corso"}


static func rispondi(archivio: Archivio, stato: Dictionary, id: String, valore: bool) -> Dictionary:
	if stato.esito != "in_corso":
		return stato
	var mondi := Nucleo.filtra(archivio, stato.mondi, id, valore)
	if valore and _smentita_dal_giornale(archivio, id, mondi):
		return _avanza(stato, _voce("risposta", id, valore, "giornale", [], false), stato.mondi, 1)
	if mondi.is_empty():
		var base := Nucleo.filtra(archivio, archivio.tutti_i_mondi(), id, valore)
		var voce := _voce("risposta", id, valore, "contraddizione", spiega(archivio, stato.verbale, base), false)
		return _avanza(stato, voce, stato.mondi, 1)
	if not ha_mondo_pulito(stato.caso, mondi):
		var puliti := Nucleo.filtra(archivio, _puliti(stato.caso), id, valore)
		var voce := _voce("risposta", id, valore, "scoperto", spiega(archivio, stato.verbale, puliti), true)
		return _avanza(stato, voce, mondi, 0, "scoperto")
	return _avanza(stato, _voce("risposta", id, valore, "ok", [], true), mondi, 0)


static func silenzio(_archivio: Archivio, stato: Dictionary, id: String) -> Dictionary:
	if stato.esito != "in_corso":
		return stato
	return _avanza(stato, _voce("silenzio", id, false, "silenzio", [], false), stato.mondi, 1)


## Le prove sono sempre vere: se smentiscono qualcosa, quella dichiarazione cade.
static func presenta_prova(archivio: Archivio, stato: Dictionary, id: String) -> Dictionary:
	if stato.esito != "in_corso":
		return stato
	var base := Nucleo.filtra(archivio, archivio.tutti_i_mondi(), id, true)
	var verbale: Array = stato.verbale
	var smentite: Array[int] = []     # tutte le frasi da citare; cade solo la piu' recente
	var mondi := rigioca(archivio, base, verbale)
	while mondi.is_empty():
		var frasi := spiega(archivio, verbale, base).filter(
			func(i: int) -> bool: return verbale[i].tipo != "prova")
		var caduta: int = frasi.max()
		for i: int in frasi:
			if not i in smentite:
				smentite.append(i)
		verbale = _con_voce(verbale, caduta, verbale[caduta].merged({"valida": false}, true))
		mondi = rigioca(archivio, base, verbale)
	smentite.sort()
	var smentito := not smentite.is_empty()
	var voce := _voce("prova", id, true, "smentita" if smentito else "ok", smentite, true)
	return _avanza(stato.merged({"verbale": verbale}, true), voce, mondi, 1 if smentito else 0)


## Mette a verbale una prova gia' valutata altrove (nella storia: Capitolo.prova).
static func aggiungi_prova(stato: Dictionary, id: String, mondi: PackedInt32Array, smentite: Array) -> Dictionary:
	return _avanza(stato, _voce("prova", id, true, "smentita", smentite, true), mondi, 1)


static func ha_mondo_pulito(caso: Dictionary, mondi: PackedInt32Array) -> bool:
	for m in mondi:
		if caso.puliti[m] == 1:
			return true
	return false


## Vero se rispondere cosi' non costa ne' un segno ne' il segreto.
static func risposta_sicura(archivio: Archivio, stato: Dictionary, id: String, valore: bool) -> bool:
	return ha_mondo_pulito(stato.caso, Nucleo.filtra(archivio, stato.mondi, id, valore))


static func domande_fatte(stato: Dictionary) -> int:
	return stato.verbale.slice(stato.get("da", 0)).filter(func(v: Dictionary) -> bool: return v.tipo != "prova").size()


## L'esito che lo stato avrebbe contando solo segni e domande.
static func esito_naturale(stato: Dictionary) -> String:
	if stato.segni >= SEGNI_MASSIMI:
		return "crollato"
	return "salvo" if domande_fatte(stato) >= stato.caso.domande else "in_corso"


## Un «sì» che il giornale smentisce. Se contraddice gia' il verbale, conta la contraddizione.
static func _smentita_dal_giornale(archivio: Archivio, id: String, mondi: PackedInt32Array) -> bool:
	var domanda: Dictionary = archivio.domande[id]
	return domanda.has("smentita") and (domanda.condizione.is_empty() or not mondi.is_empty())


static func _avanza(stato: Dictionary, voce: Dictionary, mondi: PackedInt32Array, segni: int, esito := "") -> Dictionary:
	var nuovo := stato.merged({
		"mondi": mondi, "segni": stato.segni + segni, "verbale": stato.verbale + [voce],
	}, true)
	return nuovo.merged({"esito": esito_naturale(nuovo) if esito.is_empty() else esito}, true)


static func _voce(tipo: String, id: String, valore: bool, esito: String, conflitti: Array, valida: bool) -> Dictionary:
	return {"tipo": tipo, "id": id, "valore": valore, "esito": esito, "conflitti": conflitti, "valida": valida}


static func _con_voce(verbale: Array, indice: int, voce: Dictionary) -> Array:
	return verbale.slice(0, indice) + [voce] + verbale.slice(indice + 1)


## Indici del verbale (solo voci valide) che insieme escludono tutti i mondi di base.
static func spiega(archivio: Archivio, verbale: Array, base: PackedInt32Array) -> Array:
	var indici := range(verbale.size()).filter(func(i: int) -> bool: return verbale[i].valida)
	var valide := indici.map(func(i: int) -> Dictionary: return verbale[i])
	return Nucleo.minimo(archivio, base, valide).map(func(k: int) -> int: return indici[k])


static func spiega_contraddizione(archivio: Archivio, stato: Dictionary, id: String, valore: bool) -> Array:
	return spiega(archivio, stato.verbale, Nucleo.filtra(archivio, archivio.tutti_i_mondi(), id, valore))


static func rigioca(archivio: Archivio, base: PackedInt32Array, verbale: Array) -> PackedInt32Array:
	var mondi := base
	for v: Dictionary in verbale:
		if v.valida:
			mondi = Nucleo.filtra(archivio, mondi, v.id, v.valore)
	return mondi


static func _puliti(caso: Dictionary) -> PackedInt32Array:
	var esito := PackedInt32Array()
	for m in caso.puliti.size():
		if caso.puliti[m] == 1:
			esito.append(m)
	return esito
