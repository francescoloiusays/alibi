class_name Persona
extends RefCounted
## Un giocatore sorteggiato: quanto ricorda, se legge il giornale, quanto si distrae, quanto spesso resta zitto.

const MEMORIE: Array[int] = [0, 2, 4, 6, 8, 12, 99]
const QUOTA_CHE_RAGIONA := 0.8      # gli altri rispondono a caso o sempre uguale

var nome := ""
var memoria := 0
var attenzione := 0.0       # quante frasi di Rovere riconosce
var _distrazione := 0.0
var _silenzio := 0.0
var _testa: Callable        # nella storia
var _testa_casi: Callable
var _rng: RandomNumberGenerator


static func a_sorte(rng: RandomNumberGenerator) -> Persona:
	var p := Persona.new()
	p._rng = rng
	p.attenzione = rng.randf_range(0.3, 1.0)
	p._distrazione = rng.randf_range(0.0, 0.12)
	p._silenzio = rng.randf_range(0.0, 0.08)
	if rng.randf() < QUOTA_CHE_RAGIONA:
		p.memoria = MEMORIE[rng.randi_range(0, MEMORIE.size() - 1)]
		p.nome = "ricorda %s" % ("tutto" if p.memoria == 99 else str(p.memoria))
		p._testa = GiocatoriStoria.con_memoria(p.memoria, rng.randf() < 0.8)
		p._testa_casi = Giocatori.con_memoria(p.memoria)
	else:
		p.nome = "non ragiona"
		var quota: float = [0.0, 0.5, 1.0][rng.randi_range(0, 2)]
		p._testa = func(_a: Archivio, _s: Dictionary, _i: String, r: RandomNumberGenerator) -> bool: return r.randf() < quota
		p._testa_casi = p._testa
	return p


## Chi non sbaglia mai: ricorda tutto, legge il giornale, riconosce tutte le frasi di Rovere.
static func perfetta(rng: RandomNumberGenerator) -> Persona:
	var p := Persona.new()
	p._rng = rng
	p.nome = "perfetto"
	p.memoria = 99
	p.attenzione = 1.0
	p._testa = GiocatoriStoria.con_memoria(99)
	p._testa_casi = Giocatori.con_memoria(99)
	return p


## Chi non legge le domande: risponde secondo uno schema (turno -> si'/no), anche a Rovere e al giudice.
static func automa(suo_nome: String, schema: Callable, rng: RandomNumberGenerator) -> Persona:
	var p := Persona.new()
	p._rng = rng
	p.nome = suo_nome
	p.attenzione = -1.0
	var turno := [0]
	p._testa = func(_a: Archivio, _s: Dictionary, _i: String, r: RandomNumberGenerator) -> bool:
		turno[0] += 1
		return schema.call(turno[0] - 1, r)
	p._testa_casi = p._testa
	return p


func sta_zitta(a_tempo: bool) -> bool:
	return a_tempo and _rng.randf() < _silenzio


func risponde(archivio: Archivio, stato: Dictionary, id: String, nella_storia: bool) -> bool:
	var detto: bool = (_testa if nella_storia else _testa_casi).call(archivio, stato, id, _rng)
	return not detto if _rng.randf() < _distrazione else detto


## La domanda torna perche' l'errore non contava: chi ragiona cambia risposta, salvo distrazioni. Gli altri tirano dritto.
func ci_ripensa(prima: bool) -> bool:
	if nome == "non ragiona" or attenzione < 0.0:
		return prima
	return prima if _rng.randf() < _distrazione else not prima


## «È vero» o «Mente», e le tre domande senza cancelliere: li' non c'e' niente da ricordare.
func risponde_libera(giusta: bool) -> bool:
	if attenzione < 0.0:
		return _testa.call(null, {}, "", _rng)
	return giusta if _rng.randf() < attenzione else not giusta
