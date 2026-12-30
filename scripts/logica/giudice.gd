class_name Giudice
extends RefCounted
## Le sei frasi che il giudice Sanfelice si fa rileggere: alcune giuste, altre no.

const ORDINE: Array[String] = ["luogo", "compagnia", "rientro", "mezzo", "oggetto", "cena"]
const MORTA := "contessa"      # il giudice legge il giornale: non la nomina
const SOLO_IN_CASA: Array[String] = ["nessuno", "mai"]


## Sei turni {fatto, vera}, tre volte vera e tre no, in ordine sparso.
static func scaletta(rng: RandomNumberGenerator) -> Array:
	var vere := GeneraCaso.mescola([true, true, true, false, false, false], rng)
	return range(ORDINE.size()).map(func(i: int) -> Dictionary: return {"fatto": ORDINE[i], "vera": vere[i]})


## L'id della frase da leggere. Se su quel fatto non hai mai preso posizione, ne propone una ancora possibile.
static func frase(archivio: Archivio, stato: Dictionary, fatto: String, vera: bool, rng: RandomNumberGenerator) -> String:
	var possibili := Capitolo.valori(archivio, stato.mondi, fatto)
	var da_evitare: Array = [MORTA] + stato.caso.segreti.map(func(s: Dictionary) -> String: return s.valore)
	var giuste := possibili.filter(func(v: String) -> bool: return not v in da_evitare)
	var dette := _dette(archivio, stato.verbale, fatto)
	var sbagliate: Array = archivio.fatti[fatto].valori.keys().filter(func(v: String) -> bool:
		return not v in possibili and not v in da_evitare and not v in dette and not v in SOLO_IN_CASA \
			and not archivio.segreti.any(func(s: Dictionary) -> bool: return s.valore == v))
	var prima := giuste if vera else sbagliate
	var fonte: Array = prima if not prima.is_empty() else (sbagliate if vera else giuste)
	if fonte.is_empty():
		fonte = possibili
	return Copione.id_giudice(fatto, fonte[rng.randi_range(0, fonte.size() - 1)])


## Tutto quello che hai affermato almeno una volta, anche se poi e' caduto: leggerlo come falso sarebbe scorretto.
static func _dette(archivio: Archivio, verbale: Array, fatto: String) -> Array:
	var esito := []
	for v: Dictionary in verbale:
		if v.tipo == "risposta" and v.valore:
			esito.append_array(archivio.domande[v.id].condizione.get(fatto, []))
	return esito
