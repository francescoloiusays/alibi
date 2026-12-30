class_name Livello
extends RefCounted
## Quanto aiuta la storia. «Difficile» e' il copione com'e' scritto; gli altri due aggiungono aiuti e non toccano ne' le regole ne' i finali.
##
##   perdonati: errori che non contano, in ogni capitolo; la domanda torna
##   tempo: per quanto si moltiplica il conto alla rovescia (0 = nessuno)
##   ripasso: prima di ogni interrogatorio si rilegge il verbale
##   appunti: il verbale si rilegge anche durante l'interrogatorio

const COPIONE := "difficile"
const CONSIGLIATO := "normale"
const TUTTI := {
	"facile": {"nome": "Facile", "spiega": "Senza limite di tempo. Rileggi le tue risposte quando vuoi. Tre errori perdonati a capitolo.",
		"perdonati": 3, "tempo": 0.0, "ripasso": true, "appunti": true},
	"normale": {"nome": "Normale", "spiega": "Più tempo per rispondere. Prima di un interrogatorio rileggi le tue risposte. Un errore perdonato a capitolo.",
		"perdonati": 1, "tempo": 1.5, "ripasso": true, "appunti": false},
	"difficile": {"nome": "Difficile", "spiega": "Nessun aiuto. Conta solo quello che ti ricordi.",
		"perdonati": 0, "tempo": 1.0, "ripasso": false, "appunti": false},
}


static func di(partita: Dictionary) -> Dictionary:
	return TUTTI[partita.livello]
