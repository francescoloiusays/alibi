# Alibi

Ti interrogano. Rispondi sì o no, e ricordati le bugie che hai detto.
Prototipo per telefono, in Godot 4.7.2, completamente offline.

## Giocare
- **Online:** https://francescoloiusays.github.io/alibi/, da qualsiasi rete e a Mac spento. Per aggiornarla, dopo il commit:
  `bash tools/pubblica.sh` (fa i test, esporta e carica).
- **Nel browser, dal Mac:** `python3 -m http.server 3152 --bind 127.0.0.1 --directory build/web`, poi http://localhost:3152
- **Sul telefono, per provare senza pubblicare:** `python3 tools/telefono.py`, poi in Safari l'indirizzo che scrive, con lo stesso Wi-Fi del Mac. Safari avvisa che la
  connessione non è privata, perché il certificato è fatto in casa: *Mostra dettagli* → *visita questo sito web*. Dopo una nuova
  esportazione va riavviato. L'indirizzo cambia con la rete, e con lui i salvataggi.
- **In Godot:** apri `project.godot` e premi F5.
- **Comandi:** swipe a destra = sì, a sinistra = no. Vanno bene anche i due pulsanti o le frecce. Esc = pausa.

## Due modi di giocare
- **La notte di San Martino:** la storia, cinque capitoli e sei finali. Si salva da sola alla fine di ogni capitolo.
  Prima di cominciare si sceglie il livello: Facile, Normale o Difficile (il copione com'è scritto, senza aiuti). Gli aiuti stanno in
  `scripts/logica/livello.gd`. I finali non ancora scoperti non anticipano niente.
- **Casi sciolti:** interrogatori generati, uno dopo l'altro, sempre più difficili.

## Cambiare la storia
Il testo sta tutto in `docs/storia.md`. Dopo una modifica: `python3 tools/copione.py`, che lo porta nel gioco
(`data/storia.json`, da non toccare a mano) e avvisa se qualcosa non torna.
I numeri (quante domande, quanti secondi, segni visibili o no) stanno in `data/stanze.json`.

## Dove stanno le cose
- `data/domande.json`: le domande dei casi sciolti. `condizione` dice in quali serate la risposta vera è «sì».
- `data/fatti.json`: fatti, regole di buon senso, segreti e prove.
- `scripts/logica/`: regole, senza grafica. `genera_caso.gd` contiene la tabella dei livelli.
- `scripts/sedute/`: chi interroga e come reagisce. La schermata dell'interrogatorio è una sola per tutti.
- `scripts/vista/`: schermate, suoni, salvataggio. `ritratti.gd` dice per ognuno stanza, luce e colore; `stile.gd` ha la tavolozza.
- `assets/noir/`: le immagini di volti e stanze e gli shader che le accendono.
- `arte/`: gli script Blender che fanno quelle immagini. Non finiscono nel gioco.
- `docs/design.md`: regole e criteri per decidere se tenere il gioco.

## Aggiungere una domanda
Una riga in `data/domande.json`. La regola d'oro: **sia il «sì» sia il «no» devono voler dire una cosa sola.**
«Aldo era per conto suo?» non va bene: «no» può voler dire che era con qualcun altro.

## Cambiare un volto o una stanza
Serve Blender 5.3 con l'add-on MPFB. I volti sono in `arte/persone.py` (lineamenti, espressioni, luce), i vestiti in
`arte/scena.py`, le stanze in `arte/stanze.py`. Le immagini di lavoro vanno in una cartella a parte, per esempio `~/alibi_arte`:
```
arte/rendi_tutti.sh ~/alibi_arte/volti 1024 28 quaglia      # senza nomi li rifa' tutti: circa 12 minuti
arte/rendi_scene.sh ~/alibi_arte/scene 1280 64 soffitta      # senza nomi le rifa' tutte: circa 15 minuti
python3 arte/impacchetta.py ~/alibi_arte/volti ~/alibi_arte/scene .
```
L'ultimo comando aggiorna anche `data/occhi.json`, che dice al gioco dove disegnare le pupille.
Una prova veloce si fa con larghezza 400 e 16 campioni.

## Controlli
- `tests/tutti.sh`: tutti i test, in parallelo (circa 20 secondi).
- `godot --path . --resolution 360x360 --script res://tests/esegui_test_disegno.gd`: disegna davvero e legge i pixel (apre una
  finestra per pochi secondi). Da rifare quando si toccano gli shader.
- `python3 tools/monte_carlo.py`: il metodo Monte Carlo. Gioca da solo circa 5000 partite, a tutti e tre i livelli, in poco più di un minuto, ricontrolla ogni risposta e scrive il
  resoconto in `docs/monte_carlo.txt`: guasti, finali, domande mai uscite, durata. Da rifare dopo ogni modifica a copione, domande o regole.
- `python3 tools/scimmia.py`: tocca, striscia, mette in pausa e chiude il gioco a caso sulle schermate vere (36.000 mosse, mezzo minuto).
  Usa una cartella di salvataggio a parte: le partite vere non si toccano. Da rifare quando si cambia una schermata.
- `tools/simula_storia.sh`: dove arriva ogni tipo di giocatore nella storia. Con `-- verbale <numero>` si legge una partita intera.
- `tools/provino_storia.tscn -- <cartella> <volti|letture|interrogatori|porta|finali|livelli>`: salva in PNG le schermate della storia.
- `tools/simula.sh`: percentuale di vittorie per tipo di giocatore e livello.
- `tools/provino.tscn`: il gioco si gioca da solo e si registra con `--write-movie`.
- `python3 tools/genera_suoni.py`: rifà i suoni.

Font: Alegreya e Fira Mono, licenza OFL (in `assets/font`). I volti partono dai modelli MakeHuman (CC0).
