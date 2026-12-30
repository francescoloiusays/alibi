class_name Seduta
extends RefCounted
## Quello che la schermata dell'interrogatorio chiede a chi conduce: la prossima mossa e la reazione a ogni risposta.
## Ogni inquirente ha la sua sottoclasse; la schermata non conosce le regole.
##
## avviso = {tipo: "avviso", titolo, testo, nota, tono, suono}
##   tono: guaio (foglio rosso, colpo di lampada) | prova | calmo

const ASPETTO := {
	"volto": "ispettore", "titolo": "DOMANDA", "secondi": 0.0, "segni_visibili": true, "basso": true, "appunti": false,
	"si": "Sì", "no": "No", "pausa": "L'ispettore è andato a prendere un caffè.",
}

const RIPENSACI := "RIPENSACI"
const ANCORA: Array[String] = ["da adesso gli errori contano", "puoi sbagliare ancora una volta", "puoi sbagliare ancora due volte"]     # per quanti ne restano

var stato: Dictionary = {}
var domanda := ""
var aspetto: Dictionary = ASPETTO
var perdonati := 0              # errori che ancora non contano (vedi Livello)
var da_ripetere := false        # l'ultima risposta non vale: torna la stessa domanda


static func avviso(titolo: String, testo: String, nota := "", tono := "calmo", suono := "") -> Dictionary:
	return {"tipo": "avviso", "titolo": titolo, "testo": testo, "nota": nota, "tono": tono, "suono": suono}


## {tipo: "domanda", titolo, testo} | un avviso | {tipo: "fine"}
func prossima() -> Dictionary:
	return {"tipo": "fine"}


## Un avviso, oppure {} se si va avanti senza dire niente.
func rispondi(_si: bool) -> Dictionary:
	return {}


func silenzio() -> Dictionary:
	return {}


## Le righe da rileggere durante l'interrogatorio, se l'aspetto dice che si puo'.
func appunti() -> Array:
	return []


func finita() -> bool:
	return stato.esito != "in_corso"


func segni() -> int:
	return stato.segni


func fatte() -> int:
	return Interrogatorio.domande_fatte(stato)


func totale() -> int:
	return stato.caso.domande


## Un errore che non conta: niente entra a verbale e si risponde di nuovo.
func _perdona(testo: String, titolo := RIPENSACI) -> Dictionary:
	perdonati -= 1
	da_ripetere = true
	return avviso(titolo, testo, "Rispondi di nuovo: %s." % ANCORA[perdonati])


func _chiedi(testo: String) -> Dictionary:
	return {"tipo": "domanda", "titolo": aspetto.titolo, "testo": testo}
