class_name Storia
extends RefCounted
## La partita della storia: bivi, segni, segreti usciti e finali. Funzioni pure.
##
## partita = {versione, seme, livello, capitolo 1-5, fase, ramo, verbale, usciti, segni, esiti, rovere, risposte_rovere, nome_fatto, finale}
##   fase: capitolo (da giocare) | esito (giocato, si legge com'e' finita) | finale
##   ramo: cortesia (Valsecchi) | lampada (Malaspina), deciso dal capitolo 1
##   livello: facile | normale | difficile (vedi Livello)
##   segni ed esiti: uno per capitolo giocato    rovere: vero se smascherato
##   nome_fatto: vero se il nome di Nina esce rispondendo al giudice, senza cancelliere

const VERSIONE := 1
const CAPITOLI := 5
const CAPITOLI_CON_SEGRETO := 3     # negli altri due non c'e' un segreto nuovo da coprire
const SEGNI_PER_CHIUDERE_BENE := 1
const SEGNI_CHE_PESANO := 5         # oltre, davanti al giudice si parte con un segno
const FASI: Array[String] = ["capitolo", "esito", "finale"]
const RAMI: Array[String] = ["", "cortesia", "lampada"]
const ESITI: Array[String] = ["bene", "male", "uscito"]
const STANZE: Array[String] = ["quaglia", "valsecchi", "malaspina", "canarino", "rovere", "giudice"]
const ESITI_DI_UNA_VOCE: Array[String] = ["ok", "giornale", "silenzio", "contraddizione", "smentita", "scoperto"]
const ESITI_CON_CONFLITTI: Array[String] = ["contraddizione", "smentita", "scoperto"]     # gli altri non citano altre frasi
const VOCE_DI_ESEMPIO := {"tipo": "", "id": "", "valore": true, "esito": "", "conflitti": [], "valida": true, "chi": ""}

enum Finale { NESSUNO, SGUARDO, CHIODO, DUE_TAZZE, ULTIMO_TRAM, MANO_ECCELLENTE, ALTRA_SERA }


static func nuova(seme: int, livello := Livello.COPIONE) -> Dictionary:
	return {"versione": VERSIONE, "seme": seme, "livello": livello, "capitolo": 1, "fase": "capitolo", "ramo": "", "verbale": [],
		"usciti": [], "segni": [], "esiti": [], "rovere": false, "risposte_rovere": [], "nome_fatto": false, "finale": Finale.NESSUNO}


static func stanza(partita: Dictionary) -> String:
	match partita.capitolo:
		1: return "quaglia"
		2: return "valsecchi" if partita.ramo == "cortesia" else "malaspina"
		3: return "canarino"
		4: return "rovere"
	return "giudice"


static func segni_totali(partita: Dictionary) -> int:
	return partita.segni.reduce(func(a: int, b: int) -> int: return a + b, 0)


static func segni_di_partenza(partita: Dictionary) -> int:
	return 1 if partita.capitolo == CAPITOLI and segni_totali(partita) > SEGNI_CHE_PESANO else 0


## Fine di un capitolo con interrogatorio (1, 2, 3). Conta solo il segreto di quel capitolo, come nel copione:
## uno vecchio che esce adesso resta a verbale e pesa sul finale.
static func chiudi(_archivio: Archivio, partita: Dictionary, stato: Dictionary) -> Dictionary:
	var esito := "bene"
	if stato.esito == "scoperto":
		esito = "uscito"
	elif stato.segni > SEGNI_PER_CHIUDERE_BENE:
		esito = "male"
	var ramo: String = partita.ramo
	if partita.capitolo == 1:
		ramo = "cortesia" if esito == "bene" else "lampada"
	return partita.merged({"verbale": stato.verbale, "usciti": stato.usciti, "segni": partita.segni + [stato.segni],
		"esiti": partita.esiti + [esito], "ramo": ramo, "fase": "esito"}, true)


static func chiudi_confronto(partita: Dictionary, stato: Dictionary) -> Dictionary:
	var smascherato := Confronto.smascherato(stato)
	return partita.merged({"rovere": smascherato, "risposte_rovere": stato.risposte, "segni": partita.segni + [stato.segni],
		"esiti": partita.esiti + ["bene" if smascherato else "male"], "fase": "esito"}, true)


## La domanda della porta tocca solo a chi ha negato e non si e' fatto scappare niente: e' gia' in salvo, ma non lo sa.
static func chiede_della_porta(usciti: Array, risposte: Array) -> bool:
	return usciti.is_empty() and not risposte.is_empty() and not risposte[0]


## Le partite salvate prima della domanda della porta non hanno «nome_fatto», quelle prima dei livelli erano tutte difficili.
static func completa(partita: Variant) -> Variant:
	return {"nome_fatto": false, "livello": Livello.COPIONE}.merged(partita, true) if partita is Dictionary else partita


## risposte: quelle senza cancelliere, [ammetti, fai il nome, falso] oppure [neghi] o [neghi, fai il nome]. Vuote se sei crollato prima.
static func chiudi_giudice(partita: Dictionary, stato: Dictionary, risposte: Array) -> Dictionary:
	var nome_fatto: bool = risposte.size() > 1 and risposte[1] and not "nina" in stato.usciti
	var usciti: Array = stato.usciti + (["nina"] if nome_fatto else [])
	return partita.merged({"verbale": stato.verbale, "usciti": usciti, "nome_fatto": nome_fatto, "segni": partita.segni + [stato.segni], "fase": "finale",
		"finale": finale(usciti, partita.rovere, stato.esito == "crollato", risposte)}, true)


static func avanti(partita: Dictionary) -> Dictionary:
	return partita.merged({"capitolo": mini(partita.capitolo + 1, CAPITOLI), "fase": "capitolo"}, true)


static func finale(usciti: Array, rovere: bool, crollato: bool, risposte: Array) -> int:
	if crollato:
		return Finale.ALTRA_SERA
	if not risposte[0]:
		if "museo" in usciti or "valigia" in usciti:
			return Finale.ALTRA_SERA
		return Finale.DUE_TAZZE if "nina" in usciti else Finale.CHIODO
	if not risposte[2]:
		return Finale.ULTIMO_TRAM
	return Finale.SGUARDO if rovere else Finale.MANO_ECCELLENTE


## Quali varianti del copione valgono adesso, e quali segreti dei capitoli prima sono ancora coperti.
static func contesto(archivio: Archivio, partita: Dictionary) -> Dictionary:
	var attive := [partita.ramo, "con_nina" if "nina" in partita.usciti else "senza_nina"]
	if not partita.segni.is_empty():
		attive.append("zero_segni" if partita.segni.back() == 0 else "un_segno")
	if Capitolo.detto(archivio, partita.verbale, "compagnia", "aldo"):
		attive.append("aldo")
	if partita.nome_fatto:
		attive.append("nome_fatto")
	var vecchi := archivio.segreti.filter(func(s: Dictionary) -> bool:
		return s.capitolo < partita.capitolo and not s.id in partita.usciti)
	return {"attive": attive, "nascosti": vecchi.map(func(s: Dictionary) -> String: return s.id)}


## Controlla una partita letta dal telefono: meglio ricominciare che bloccarsi a meta'.
static func valida(archivio: Archivio, partita: Variant) -> bool:
	if not partita is Dictionary:
		return false
	var modello := nuova(0)
	for chiave: String in modello:
		if typeof(partita.get(chiave)) != typeof(modello[chiave]):
			return false
	var id_segreti := archivio.segreti.map(func(s: Dictionary) -> String: return s.id)
	return partita.versione == VERSIONE and Livello.TUTTI.has(partita.livello) and _punto_valido(partita) and _conti_validi(partita) \
		and partita.risposte_rovere.size() <= Confronto.FRASI \
		and partita.risposte_rovere.all(func(r: Variant) -> bool: return r is bool) \
		and partita.usciti.all(func(u: Variant) -> bool: return u in id_segreti) \
		and _verbale_valido(archivio, partita.verbale) and _esito_leggibile(partita)


## Capitolo, fase, ramo e finale stanno insieme?
static func _punto_valido(partita: Dictionary) -> bool:
	return partita.capitolo in range(1, CAPITOLI + 1) and partita.fase in FASI \
		and partita.ramo in RAMI and (partita.capitolo == 1 or partita.ramo != "") \
		and partita.finale in Finale.values() and (partita.fase == "finale") == (partita.finale != Finale.NESSUNO) \
		and (partita.fase == "capitolo" or (partita.fase == "finale") == (partita.capitolo == CAPITOLI))


static func _conti_validi(partita: Dictionary) -> bool:
	var giocati: int = partita.capitolo - (1 if partita.fase == "capitolo" else 0)
	return partita.segni.size() == giocati and partita.segni.all(func(s: Variant) -> bool: return s is int) \
		and partita.esiti.size() == mini(giocati, CAPITOLI - 1) and partita.esiti.all(func(e: Variant) -> bool: return e in ESITI) \
		and not "uscito" in partita.esiti.slice(CAPITOLI_CON_SEGRETO)


## La schermata degli esiti rilegge le voci del capitolo appena finito: devono esserci.
static func _esito_leggibile(partita: Dictionary) -> bool:
	if partita.fase != "esito" or partita.capitolo > CAPITOLI_CON_SEGRETO:
		return true
	return partita.verbale.any(func(v: Dictionary) -> bool: return v.chi == stanza(partita))


static func _verbale_valido(archivio: Archivio, verbale: Array) -> bool:
	for v: Variant in verbale:
		if not v is Dictionary:
			return false
		for chiave: String in VOCE_DI_ESEMPIO:
			if typeof(v.get(chiave)) != typeof(VOCE_DI_ESEMPIO[chiave]):
				return false
		if not archivio.domande.has(v.id) and not archivio.prove.has(v.id):
			return false
		if not v.chi in STANZE or not v.esito in (ESITI_DI_UNA_VOCE if v.conflitti.is_empty() else ESITI_CON_CONFLITTI):
			return false
		if not v.conflitti.all(func(i: Variant) -> bool: return i is int and i >= 0 and i < verbale.size()):
			return false
	return not Interrogatorio.rigioca(archivio, archivio.tutti_i_mondi(), verbale).is_empty()
