class_name ProvaBase
extends SceneTree
## Impalcatura comune ai test della storia: esegue le funzioni t_* dichiarate dalla sottoclasse.
## Argomenti facoltativi: i nomi dei test da eseguire.

var passati := 0
var falliti := 0


func elenco() -> Array[String]:
	return []


func _initialize() -> void:
	await process_frame
	prepara()
	var scelti := OS.get_cmdline_user_args()
	for nome in elenco():
		if not scelti.is_empty() and not nome in scelti:
			continue
		if await call(nome) != true:
			falliti += 1
			push_error("FALLITO %s: non terminato" % nome)
	print("%s: %d passati, %d falliti" % [get_script().resource_path.get_file().get_basename(), passati, falliti])
	quit(1 if falliti > 0 else 0)


func prepara() -> void:
	pass


func uguale(avuto: Variant, atteso: Variant, nome: String) -> void:
	if avuto == atteso:
		passati += 1
	else:
		falliti += 1
		push_error("FALLITO %s: atteso %s, avuto %s" % [nome, atteso, avuto])


## Come `uguale`, ma nei cicli lunghi conta e parla solo se va male.
func pretendi(vero: bool, nome: String) -> void:
	if not vero:
		falliti += 1
		push_error("FALLITO %s" % nome)
