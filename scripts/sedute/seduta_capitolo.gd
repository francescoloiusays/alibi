class_name SedutaCapitolo
extends Seduta
## Quaglia, Valsecchi, Malaspina e il Canarino: stesse regole, reazioni diverse.
##   segni visibili (Quaglia, Malaspina): ogni guaio si spiega subito
##   segni nascosti (Valsecchi, Canarino): lei non dice niente, lui smette di fischiettare; il conto arriva alla fine

const PRIMA_VERSIONE := "Resta valida la prima versione."
const NOTA_PROVA := "Quello che dicevi cade. Da qui valgono il tram e il rientro dopo mezzanotte."
const ESCE := "RIPENSACI, O ESCE IL SEGRETO"
const SERVE_UN_POSTO := " Ti serve un altro posto dove dire che eri."

var _copione: Copione
var _archivio: Archivio
var _rng := RandomNumberGenerator.new()
var _reagito := false


func _init(copione: Copione, partita: Dictionary) -> void:
	_copione = copione
	_archivio = copione.archivio
	_rng.seed = partita.seme * 10 + partita.capitolo
	var livello := Livello.di(partita)
	perdonati = livello.perdonati
	stato = Capitolo.apri(copione, partita)
	var stanza: Dictionary = copione.stanze[stato.caso.stanza]
	aspetto = ASPETTO.merged({
		"volto": stato.caso.stanza, "titolo": String(stanza.nome).to_upper(), "secondi": stanza.secondi * livello.tempo,
		"segni_visibili": stanza.segni_visibili, "basso": stanza.secondi > 0.0, "pausa": "La stanza aspetta.", "appunti": livello.appunti,
	}, true)


func prossima() -> Dictionary:
	if finita():
		return {"tipo": "fine"}
	if da_ripetere:
		return _ripeti()
	var mossa := RegiaStoria.prossima(_archivio, stato, _rng)
	if mossa.tipo == "prova":
		stato = Capitolo.prova(_archivio, stato, mossa.id)
		return _avviso_prova(stato.verbale.back())
	domanda = mossa.id
	return _chiedi(_archivio.testo(domanda))


func rispondi(si: bool) -> Dictionary:
	var dopo := Capitolo.rispondi(_archivio, stato, domanda, si)
	var voce: Dictionary = dopo.verbale.back()
	if perdonati > 0 and (dopo.segni > stato.segni or not dopo.appena.is_empty()):
		return _perdona(_spiega(voce), ESCE if voce.esito == "scoperto" else RIPENSACI)
	stato = dopo
	return _reazione(voce)


func appunti() -> Array:
	return RigheVerbale.finora(_copione, stato.verbale)


func _ripeti() -> Dictionary:
	da_ripetere = false
	return _chiedi(_archivio.testo(domanda))


func silenzio() -> Dictionary:
	if perdonati > 0:
		return _perdona("Non hai risposto in tempo.", "TEMPO SCADUTO")
	stato = Capitolo.silenzio(_archivio, stato, domanda)
	if not aspetto.segni_visibili:
		return avviso("SILENZIO", "Anche il silenzio è una risposta.")
	return avviso("SILENZIO", "Non risponde? Lo scrivo nel verbale.", "", "guaio", "segno")


func _reazione(voce: Dictionary) -> Dictionary:
	if voce.esito == "ok":
		var dopo: String = _archivio.domande[voce.id].get("dopo", "")
		return {} if dopo.is_empty() else avviso("", dopo)
	if not aspetto.segni_visibili:
		return _reazione_nascosta()
	var testo := _spiega(voce)
	if voce.esito == "scoperto":
		var usciti := " ".join(stato.appena.map(func(id: String) -> String: return _copione.segreto(id).avviso))
		return avviso("SEGRETO SCOPERTO", testo, usciti, "guaio", "scoperto")
	if voce.esito == "giornale":
		return avviso("LA GAZZETTA", testo, _nota_reazione("La Gazzetta non mente."), "guaio", "segno")
	return avviso("CONTRADDIZIONE", testo, _nota_reazione(PRIMA_VERSIONE), "guaio", "segno")


## Che cosa non torna in una risposta: la frase di adesso e quelle con cui litiga.
func _spiega(voce: Dictionary) -> String:
	var adesso := Testi.citazione(_archivio, voce)
	if voce.esito == "giornale":
		return "%s\nMa sul giornale: «%s»" % [adesso, _archivio.domande[voce.id].smentita]
	var prima := Testi.citazioni_storia(_copione, stato.verbale, voce.conflitti, stato.caso.stanza)
	if voce.esito == "scoperto":
		return adesso if prima.is_empty() else "%s\n%s" % [prima, adesso]
	return "Prima: %s\nAdesso: %s" % [prima, adesso]


## Il Canarino smette di fischiettare; la Valsecchi non batte ciglio.
func _reazione_nascosta() -> Dictionary:
	if stato.caso.stanza != "canarino" or not stato.appena.is_empty():
		return {}
	return avviso("", _copione.testi.stanze.canarino.reazione)


## La prima volta parla l'inquirente, poi basta la regola.
func _nota_reazione(regola: String) -> String:
	if _reagito:
		return regola
	_reagito = true
	return _copione.testi.stanze[stato.caso.stanza].reazione


func _avviso_prova(voce: Dictionary) -> Dictionary:
	var nota := NOTA_PROVA + (SERVE_UN_POSTO if "luogo" in stato.riaperti else "")
	var testo := "«%s»" % _archivio.testo(voce.id)
	if not aspetto.segni_visibili:
		return avviso("PROVA", testo, nota, "prova", "prova")
	var smentite := Testi.citazioni_storia(_copione, stato.verbale, voce.conflitti, stato.caso.stanza)
	return avviso("PROVA", "%s\nMa lei: %s" % [testo, smentite], nota, "guaio", "segno")
