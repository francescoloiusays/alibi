# La notte di San Martino: piano

**Obiettivo:** giocare per intero `docs/storia.md` (cinque capitoli, sei finali) dentro Alibi.

**Architettura:** i testi si ricavano dal copione (`tools/copione.py` → `data/storia.json`), i numeri stanno in
`data/stanze.json`. La logica è fatta di funzioni pure sopra il motore che c'è già (`Archivio`, `Nucleo`, `Interrogatorio`).
La schermata dell'interrogatorio diventa unica per tutti: riceve una `Seduta`, che decide domande e reazioni.

**Copione:** `docs/storia.md`, approvato. Non si modifica.

## Vincoli
- Godot 4.7, verticale 720×1280, una mano, tutto offline. Funzioni sotto le 50 righe, file sotto le 800, stato mai mutato.
- Il testo narrativo viene solo dal copione. Le varianti che il copione chiede («anche per casa e osteria», «[…]») stanno in
  `tools/copione.py` e `data/stanze.json`, con un test che le elenca tutte.
- I casi casuali restano com'erano: i loro test non cambiano.

## Da non dimenticare (punti scoperti dal copione)
1. App chiusa in un punto qualunque: si riprende dal capitolo giusto, e un esito già deciso resta. → Attività 3 e 5
2. Salvataggio rovinato o di una versione vecchia: la storia riparte, i finali scoperti restano. → 3
3. Capitolo chiuso prima che un argomento sia stato toccato: le frasi del giudice hanno comunque una risposta giusta. → 4
4. Un segreto vecchio esce in un capitolo dopo: si continua; l'esito del capitolo segue il copione (conta solo il segreto di quella stanza). → 2
5. Testo lungo o schermo corto: niente tagliato, pulsante sempre raggiungibile. → 5

## Attività

### 1. Dati dal copione
- File: `tools/copione.py`, `data/storia.json` (generato), `data/stanze.json`, `scripts/logica/copione.gd`; modifica `archivio.gd`.
- `Copione.carica() -> Copione` con `archivio`, `stanze`, `testi`, `errori`; `pagine(stanza, contesto) -> Array`.
- Test: nessun errore nei dati; `storia.json` uguale a quello rigenerato; ogni battuta «…» del copione è nel gioco.

### 2. Capitoli 1-3
- File: `scripts/logica/capitolo.gd`, `scripts/logica/regia_storia.gd`; modifica `interrogatorio.gd`.
- `Capitolo.apri(copione, partita)`, `rispondi`, `silenzio`, `prova`, `sicura`, `valori`; `RegiaStoria.prossima(archivio, stato, rng)`.
- Test: contraddizione con un capitolo precedente; film, pappagallo e contessa smentiti dal giornale; le undici persone
  fanno cadere casa, mezzo e rientro ma lasciano un alibi possibile; segreto nuovo chiude, segreto vecchio no;
  in 300 partite c'è sempre una risposta sicura.

### 3. Storia: bivi, segni, salvataggio
- File: `scripts/logica/storia.gd`, `scripts/vista/memoria_storia.gd`.
- `nuova`, `stanza`, `chiudi`, `avanti`, `finale(usciti, rovere, crollato, risposte) -> int`, `valida`.
- Test: tabella dei finali del copione riga per riga; bivio del capitolo 2; più di cinque segni → uno in partenza.

### 4. Confronto e giudice
- File: `scripts/logica/confronto.gd`, `scripts/logica/giudice.gd`.
- Test: risposte giuste della tabella → smascherato; accusare tutto → tre segni; sei frasi, tre vere e tre no, mai un segreto
  nascosto fra quelle false.

### 5. Schermate
- File: `scripts/sedute/*.gd`, `schermata_racconto.gd`, `foglio_verbale.gd`, `percorso_storia.gd`, `ritratti.gd`, `tratti.gd`;
  modifica `gioco.gd`, `schermata_interrogatorio.gd`, `schermata_titolo.gd`, `ispettore.gd`.
- Test: una storia intera giocata dalle schermate; segni nascosti con Valsecchi e Canarino; senza tempo dal Canarino in poi;
  ripresa dopo la chiusura; pagine dentro lo schermo a 9:16.

### 6. Prova di tutti i percorsi
- File: `tools/simula_storia.gd`, `tools/provino_storia.gd`.
- Ogni finale raggiunto da un giocatore simulato; percentuali per tipo di giocatore; fotogrammi di tutte le schermate.
