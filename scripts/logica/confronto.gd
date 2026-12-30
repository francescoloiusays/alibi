class_name Confronto
extends RefCounted
## Capitolo 4: Rovere racconta, tu dici «È vero» o «Mente». Funzioni pure.
##
## stato = {risposte: [bool], segni, scoperte, esito: in_corso | finito | crollato}

const FRASI := 9
const BUGIE_PER_SMASCHERARLO := 2


static func inizia() -> Dictionary:
	return {"risposte": [], "segni": 0, "scoperte": 0, "esito": "in_corso"}


## `vero`: true se rispondi «È vero». Un'accusa senza prove costa un segno; una bugia lasciata passare no.
static func rispondi(frasi: Array, stato: Dictionary, vero: bool) -> Dictionary:
	if stato.esito != "in_corso":
		return stato
	var frase: Dictionary = frasi[stato.risposte.size()]
	var nuovo := stato.merged({
		"risposte": stato.risposte + [vero],
		"segni": stato.segni + (1 if not vero and not frase.mente else 0),
		"scoperte": stato.scoperte + (1 if not vero and frase.mente else 0),
	}, true)
	var esito := "in_corso"
	if nuovo.segni >= Interrogatorio.SEGNI_MASSIMI:
		esito = "crollato"
	elif nuovo.risposte.size() == frasi.size():
		esito = "finito"
	return nuovo.merged({"esito": esito}, true)


static func smascherato(stato: Dictionary) -> bool:
	return stato.esito == "finito" and stato.scoperte >= BUGIE_PER_SMASCHERARLO
