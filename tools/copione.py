#!/usr/bin/env python3
"""Ricava data/storia.json dal copione docs/storia.md. I testi del gioco si cambiano nel copione, poi si rilancia questo.

Uso: tools/copione.py            scrive data/storia.json
     tools/copione.py --controlla  esce con 1 se il file non e' aggiornato
"""
import json
import pathlib
import re
import sys

RADICE = pathlib.Path(__file__).resolve().parent.parent
COPIONE = RADICE / "docs/storia.md"
USCITA = RADICE / "data/storia.json"

CONDIZIONI = {
    "casa": ("luogo", "casa"), "non a casa": ("luogo", "museo cinema osteria"), "cinema": ("luogo", "cinema"),
    "osteria": ("luogo", "osteria"), "cinema o osteria": ("luogo", "cinema osteria"), "museo": ("luogo", "museo"),
    "non al museo": ("luogo", "casa cinema osteria"),
    "tram": ("mezzo", "tram"), "a piedi": ("mezzo", "piedi"), "auto": ("mezzo", "auto"), "tram o auto": ("mezzo", "tram auto"),
    "senza compagnia": ("compagnia", "solo"), "Nina, Aldo o la contessa": ("compagnia", "nina aldo contessa"),
    "Nina o la contessa": ("compagnia", "nina contessa"), "Nina": ("compagnia", "nina"), "Aldo": ("compagnia", "aldo"),
    "contessa": ("compagnia", "contessa"),
    "non dopo mezzanotte": ("rientro", "mai dieci mezzanotte"), "mai fuori, o prima delle dieci": ("rientro", "mai dieci"),
    "dopo mezzanotte": ("rientro", "tardi"),
    "niente": ("oggetto", "niente"), "ombrello": ("oggetto", "ombrello"), "valigia": ("oggetto", "valigia"),
    "fiori": ("oggetto", "fiori"), "castagne, zuppa o pesce": ("cena", "castagne zuppa pesce"),
    "castagne": ("cena", "castagne"), "zuppa": ("cena", "zuppa"), "pesce": ("cena", "pesce"),
}
INTERROGATORIO = "solo qualcuno donna nina aldo contessa mezzanotte dieci tardi alibi tram"
NOMI_DOMANDE = {
    "quaglia": "casa fuori cinema osteria locale cartolina museo tram tram3 piedi auto ruote r_cinema r_osteria r_casa r_tram",
    "valsecchi": INTERROGATORIO, "malaspina": INTERROGATORIO,
    "canarino": "niente ombrello valigia fiori mangiato castagne zuppa pesce museo nina tardi alibi",
}
# Il copione scrive la domanda sull'alibi per il cinema e aggiunge «anche per casa e osteria».
VARIANTI_ALIBI = {
    "valsecchi": ("Era al cinema?", {"casa": "Era a casa?", "osteria": "Era all'osteria?"}),
    "malaspina": ("“cinema”", {"casa": "“casa”", "osteria": "“osteria”"}),
    "canarino": ("E la storia del cinema è vera?",
                 {"casa": "E la storia che eri a casa è vera?", "osteria": "E la storia dell'osteria è vera?"}),
}
VARIANTI_RICORDO = {"casa": ("del cinema", "di casa tua"), "osteria": ("del cinema", "dell'osteria")}
RIGA_NOME_FATTO = "Se il nome lo fai davanti al giudice"     # l'altro sottotitolo di «Due tazze»
CONDIZIONALI = {
    "Se vieni da «Cortesia»": "cortesia", "Se vieni da «La lampada»": "lampada", "Con un segno, invece": "un_segno",
    "Se il nome di Nina non è mai uscito": "senza_nina", "Se è uscito, davanti al giudice o prima": "con_nina",
    "Se il nome di Nina è uscito": "con_nina", RIGA_NOME_FATTO: "nome_fatto",
}
ESITI = {
    "Bene": "bene", "Male": "male", "Il museo è uscito": "uscito", "Nina è uscita": "uscito", "La valigia è uscita": "uscito",
    "In ogni caso, quella sera": "sempre", "Smascherato": "bene", "Intatto": "male",
}


def errore(messaggio):
    sys.exit(f"copione.py: {messaggio}")


def trova(schema, testo, cosa):
    m = re.search(schema, testo, re.S | re.M)
    return m if m else errore(f"non trovo {cosa}")


def sezioni(testo, livello):
    """{titolo: corpo} per le intestazioni del livello dato."""
    pezzi = re.split(rf"^{'#' * livello} (.+)$", testo, flags=re.M)
    return dict(zip([t.strip() for t in pezzi[1::2]], pezzi[2::2]))


def unisci(testo):
    return re.sub(r"\s*\n\s*", " ", testo.strip())


def maiuscola(testo):
    return testo[0].upper() + testo[1:]


def bbcode(testo):
    testo = re.sub(r"\*\*(.+?)\*\*", r"[b]\1[/b]", unisci(testo))
    return re.sub(r"\*(.+?)\*", r"[i]\1[/i]", testo)


def paragrafi(testo):
    return [p.strip() for p in re.split(r"\n\s*\n", testo) if p.strip() and p.strip() != "---"]


def giornale(paragrafo, se):
    righe = re.sub(r"^> ?", "", paragrafo, flags=re.M)
    for p in paragrafi(righe):
        titolo = re.fullmatch(r"\*\*(.+)\*\*", p)
        yield blocco("titolo", titolo.group(1), se) if titolo else blocco("giornale", bbcode(p), se)


def blocco(tipo, testo, se=""):
    return {"tipo": tipo, "testo": testo} | ({"se": se} if se else {})


def blocchi(testo):
    """Paragrafi del copione in blocchi da mostrare. Le note fra parentesi *( … )* sono per chi scrive, non per chi gioca."""
    esito, se = [], ""
    for p in paragrafi(testo):
        if p.startswith("*("):
            continue
        if p == "Solo se hai fatto il nome di Aldo:":
            se = "aldo"
            continue
        if p.startswith(">"):
            esito += giornale(p, se)
            se = ""
            continue
        condizionale = re.match(r"\*([^*]+):\*\s+(.+)", p, re.S)
        if condizionale and condizionale.group(1) in CONDIZIONALI:
            chiave = CONDIZIONALI[condizionale.group(1)]
            if chiave == "un_segno":
                esito[-1] = esito[-1] | {"se": "zero_segni"}
            esito.append(blocco("testo", bbcode(maiuscola(condizionale.group(2))), chiave))
        elif p.startswith("- "):
            esito += [blocco("punto", bbcode(v)) for v in re.split(r"\n- ", p[2:])]
        elif p.startswith("**Da nascondere: "):
            m = trova(r"\*\*Da nascondere: ([^.]+)\.(.*?)\*\* (.+)", p, "la riga «Da nascondere»")
            esito.append(blocco("nascondi", unisci(m.group(1))) | {"ancora": unisci(m.group(2)), "puoi": unisci(m.group(3))})
        elif re.fullmatch(r"\*[^*]+\*", p):
            esito.append(blocco("nota", unisci(p.strip("*"))))
        else:
            esito.append(blocco("testo", bbcode(p)))
    return esito


def etichettati(testo):
    """{etichetta: corpo} per i paragrafi che cominciano con **Etichetta**."""
    pezzi = re.split(r"^\*\*([^*\n]+?):?\*\*(.*)$", testo, flags=re.M)
    esito = {}
    for etichetta, resto, corpo in zip(pezzi[1::3], pezzi[2::3], pezzi[3::3]):
        resto = "" if re.match(r"\s*(\*\(|→)", resto) else resto
        esito[etichetta] = (resto + corpo).strip()
    return esito


def esiti(testo):
    return {ESITI[k]: blocchi(v) for k, v in etichettati(testo).items() if k in ESITI}


def reazione(testo):
    return bbcode(maiuscola(re.sub(r"\*\(.*?\)\*", "", paragrafi(etichettati(testo)["Se ti contraddici"])[0]).strip()))


def domande(testo, stanza):
    righe = re.findall(r"^- «(.+?)» `sì = (.+?)`", testo, re.M)
    nomi = NOMI_DOMANDE[stanza].split()
    if len(righe) != len(nomi):
        errore(f"{stanza}: {len(righe)} domande nel copione, {len(nomi)} nomi")
    esito = []
    for nome, (frase, si) in zip(nomi, righe):
        fatto, valori = CONDIZIONI.get(si) or errore(f"condizione sconosciuta: {si}")
        voce = {"id": f"{stanza}_{nome}", "stanza": stanza, "testo": frase, "condizione": {fatto: valori.split()}}
        esito += varianti_alibi(voce, stanza) if nome == "alibi" else [voce | speciale(nome, stanza, voce)]
    return esito


def speciale(nome, stanza, voce):
    if nome.startswith("r_"):      # si rilegge solo quello che e' stato detto davvero
        return {"ricapitola": True, "premessa": {fatto: valori[0] for fatto, valori in voce["condizione"].items()}}
    if nome == "contessa":
        return {"smentita": "contessa"}
    if nome == "tram" and stanza == "valsecchi":      # «Mi diceva del tram»: solo se glielo hai detto
        return {"premessa": {"mezzo": "tram"}}
    return {}


def varianti_alibi(voce, stanza):
    da, altre = VARIANTI_ALIBI[stanza]
    if da not in voce["testo"]:
        errore(f"{stanza}: la domanda sull'alibi e' cambiata")
    esito = []
    for luogo, a in ({"cinema": da} | altre).items():
        v = voce | {"id": f"{voce['id']}_{luogo}", "testo": voce["testo"].replace(da, a),
                    "condizione": {"luogo": [luogo]}, "ricapitola": True}
        esito.append(v if stanza == "valsecchi" else v | {"premessa": {"luogo": luogo}})
    return esito


def trabocchetti(stanza, film, pappagallo):
    return [{"id": f"{stanza}_{nome}", "stanza": stanza, "testo": testo, "condizione": {}, "smentita": nome,
             "premessa": {"luogo": luogo}}
            for nome, luogo, testo in [("film", "cinema", film), ("pappagallo", "osteria", pappagallo)]]


def prova(stanza, testo):
    return {"id": f"{stanza}_undici", "stanza": stanza, "testo": testo, "condizione": {"mezzo": ["tram"], "rientro": ["tardi"]}}


def pagina(titolo, testo, sottotitolo=""):
    return {"titolo": titolo, "blocchi": blocchi(testo)} | ({"sottotitolo": sottotitolo} if sottotitolo else {})


def intestazione(titolo, testo):
    m = trova(r"Capitolo (\d)\. (.+)", titolo, "il numero del capitolo")
    return {"numero": int(m.group(1)), "titolo": m.group(2),
            "sottotitolo": unisci(trova(r"^\*([^*]+)\*$", testo, "il sottotitolo").group(1))}


def stanza_semplice(testo, nome, giornale_titolo):
    s = sezioni(testo, 3)
    return {"pagine": [pagina(giornale_titolo, s[giornale_titolo]), pagina("La stanza", s["La stanza"]),
                       pagina("Quello che sai solo tu", s["Quello che sai solo tu"])],
            "reazione": reazione(s["Le domande"]), "esiti": esiti(s["Come finisce"])}


def capitolo_due(testo):
    """Le due stanze del bivio, con giornale e segreti in comune."""
    s = sezioni(testo, 3)
    gazzetta = "La Gazzetta, edizione del pomeriggio"
    stanze, elenco, prove = {}, [], []
    for nome, titolo in [("valsecchi", "2A. Cortesia"), ("malaspina", "2B. La lampada")]:
        corpo = s[titolo]
        scena, resto = corpo.split("**Le domande**")
        sottotitolo = trova(r"^\*([^*]+)\*$", scena, "chi interroga").group(1)
        stanze[nome] = {
            "pagine": [pagina(gazzetta, s[gazzetta]),
                       pagina(titolo[4:], scena.replace(f"*{sottotitolo}*", "", 1), unisci(sottotitolo)),
                       pagina("Quello che sai solo tu", s["Quello che sai solo tu"])],
            "reazione": reazione(resto), "esiti": esiti(resto)}
        elenco += domande(resto, nome)
        if nome == "valsecchi":
            film = trova(r"hai detto cinema: «(.+?)»", resto, "il film").group(1)
            pappagallo = trova(r"hai detto osteria: «(.+?)»", resto, "il pappagallo").group(1)
            undici = trova(r"prima di mezzanotte: «(.+?)»", resto, "le undici persone").group(1)
        else:
            riga = trova(r"senza cortesia: (.+?)\n\n", resto, "le tre domande").group(1)
            film, pappagallo, undici = re.findall(r"«(.+?)»", riga, re.S)
        elenco += trabocchetti(nome, film, pappagallo)
        prove.append(prova(nome, undici))
    return stanze, elenco, prove


def confronto(testo):
    s = sezioni(testo, 3)
    corpo = s["Le frasi di Rovere"]
    scoperte = {int(n): bbcode(t) for n, t in re.findall(r"^\*Frase (\d)\.\* (.+?)\n\n", corpo, re.M | re.S)}
    frasi = []
    for numero, frase, giusta, perche in re.findall(r"^\| (\d) \| «(.+?)» \| (.+?) \| ?(.*?) ?\|$", corpo, re.M):
        mente = "Mente" in giusta
        frasi.append({"testo": frase, "mente": mente, "perche": perche.strip()}
                     | ({"scoperta": scoperte[int(numero)]} if mente else {}))
    tradito = trova(r"^\*Frase 9:\* (.+?)\n\n", corpo, "la reazione alla frase 9").group(1)
    frasi[8]["accusa"] = bbcode(tradito)
    return {"pagine": [pagina("La Gazzetta di Torrescura", s["La Gazzetta di Torrescura"]), pagina("La stanza", s["La stanza"]),
                       pagina("Quello che sai solo tu", s["Quello che sai solo tu"])],
            "frasi": frasi, "senza_prove": bbcode(trova(r"^\*Accusa senza prove:\* (.+?)\n\n", corpo, "«senza prove»").group(1)),
            "esiti": esiti(s["Come finisce"])}


def domanda_libera(frase, corpo):
    """Una domanda senza verbale: «Se rispondi sì, …» e «Se rispondi no, …»."""
    corpo = re.sub(r"\*\(.*?\)\*", "", corpo).strip()
    schema = r"Se rispondi (sì|no), (.+?)(?=\nSe rispondi|\n\n|\Z)"
    reazioni = {r: bbcode(maiuscola(t)) for r, t in re.findall(schema, corpo, re.S)}
    if len(reazioni) != 2:
        errore(f"«{frase}» deve avere una reazione al sì e una al no")
    avanzi = paragrafi(re.sub(schema, "", corpo, flags=re.S))
    if avanzi:
        errore(f"dopo «{frase}» c'è del testo che nel gioco andrebbe perso: {avanzi[0]}")
    return {"testo": frase, "si": reazioni["sì"], "no": reazioni["no"]}


def giudice(testo):
    s = sezioni(testo, 3)
    prima, seconda = s["Prima parte: le tue parole"], s["Seconda parte: tre domande"]
    nomi = {"il luogo": "luogo", "la compagnia": "compagnia", "il rientro": "rientro", "il mezzo": "mezzo",
            "l'oggetto": "oggetto", "la cena": "cena"}
    frasi = {nomi[f]: t for t, f in re.findall(r"^- «(.+?)» `(.+?)`$", prima, re.M)}
    parti = re.split(r"^\*\*\d\. «(.+?)»\*\*$", seconda, flags=re.M)
    tre = [domanda_libera(frase, corpo) for frase, corpo in zip(parti[1::2], parti[2::2])]
    porta = trova(r"^\*\*«(.+?)»\*\*$(.+)", s["La porta"], "la domanda della porta")
    return {"pagine": [pagina("La Gazzetta", s["La Gazzetta"]), pagina("La stanza", s["La stanza"]),
                       pagina("Quello che sai solo tu", s["Quello che sai solo tu"])],
            "reazione": reazione(prima), "frasi": frasi, "intermezzo": blocchi(parti[0]), "domande": tre,
            "porta": domanda_libera(porta.group(1), porta.group(2))}


def finali(testo):
    esito = []
    for gruppo, corpo in sezioni(testo, 3).items():
        for titolo, storia in sezioni(corpo, 4).items():
            numero, nome = titolo.split(". ", 1)
            riga, *tutti = blocchi(storia)
            altre = {b["se"]: b["testo"] for b in tutti if b.get("se") == "nome_fatto"}
            esito.append({"numero": int(numero), "titolo": nome, "libero": "libertà" in gruppo, "riga": riga["testo"]}
                         | ({"riga_se": altre} if altre else {})
                         | {"blocchi": [b for b in tutti if b.get("se") not in altre]})
    return esito


def costruisci():
    testo = COPIONE.read_text(encoding="utf-8")
    parti = sezioni(testo, 2)
    capitoli = [(t, c) for t, c in parti.items() if t.startswith("Capitolo ")]
    if len(capitoli) != 5:
        errore(f"{len(capitoli)} capitoli invece di 5")
    uno, due, tre, quattro, cinque = (c for _, c in capitoli)
    stanze_due, domande_due, prove = capitolo_due(due)
    ricordo = trova(r"una riga sola: \*(.+?)\*", tre, "la riga sul cinema").group(1)
    messa = trova(r"— (Domenica messa .+?)\n\n", re.sub(r"\n> ", " ", uno) + "\n\n", "la messa").group(1)
    brevi = unisci(re.sub(r"^> ?", "", uno, flags=re.M))
    smentite = {"film": trova(r"(Cinema Aurora: .+?) —", brevi, "la pellicola").group(1),
                "pappagallo": trova(r"(Osteria del Molo: .+?) —", brevi, "il pappagallo morto").group(1),
                "contessa": unisci(messa)}
    elenco = domande(sezioni(uno, 3)["Le domande"], "quaglia") + domande_due + domande(sezioni(tre, 3)["Le domande"], "canarino")
    for d in elenco:
        if "smentita" in d:
            d["smentita"] = smentite[d["smentita"]]
        if d["id"].startswith("canarino_alibi_"):
            da, a = VARIANTI_RICORDO.get(d["id"].rsplit("_", 1)[1], ("", ""))
            d["dopo"] = ricordo.replace(da, a) if da else ricordo
    return {
        "titolo": trova(r"^# ([^\n]+)$", testo, "il titolo").group(1), "prologo": blocchi(parti["Prologo"]),
        "capitoli": [intestazione(t, c) for t, c in capitoli],
        "stanze": {"quaglia": stanza_semplice(uno, "quaglia", "La Gazzetta di Torrescura"), **stanze_due,
                   "canarino": stanza_semplice(tre, "canarino", "Mezza pagina di giornale"),
                   "rovere": confronto(quattro), "giudice": giudice(cinque)},
        "domande": elenco, "prove": prove, "finali": finali(parti["I finali"]),
    }


def main():
    nuovo = json.dumps(costruisci(), ensure_ascii=False, indent=1) + "\n"
    if "--controlla" in sys.argv:
        if not USCITA.exists() or USCITA.read_text(encoding="utf-8") != nuovo:
            errore("data/storia.json non corrisponde al copione: rilancia tools/copione.py")
        return
    USCITA.write_text(nuovo, encoding="utf-8")


if __name__ == "__main__":
    main()
