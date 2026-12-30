# Alibi: design del prototipo

## Scheda del prototipo
- **Domanda:** ricordarsi le proprie bugie sotto pressione è divertente?
- **Gesto centrale:** swipe a destra = sì, a sinistra = no.
- **Codice:** da tenere (la logica è testata e separata dalla grafica).
- **Si tiene se:** chi non l'ha mai visto risponde entro 30 secondi senza spiegazioni, e dopo aver perso
  rilegge il verbale e riparte senza che glielo si chieda.
- **Si butta se:** chi perde dice «non è vero, non ho detto questo» anche dopo aver letto il verbale,
  oppure vince rispondendo a caso.

## Regole
1. Il fascicolo mostra la verità (3 o 4 fatti) e il segreto da non far uscire.
2. L'ispettore fa da 8 a 14 domande. Ogni risposta restringe l'insieme delle serate ancora possibili.
3. **Contraddizione:** se dopo la risposta nessuna serata è possibile, prendi un segno. La risposta
   non vale: resta quello che avevi detto prima.
4. **Prova:** ogni tanto l'ispettore mostra una prova, sempre vera. Se smentisce qualcosa che hai detto,
   prendi un segno e quella dichiarazione cade.
5. **Silenzio:** se il tempo scade, prendi un segno.
6. Tre segni e crolli.
7. **Segreto scoperto:** se per esclusione resta solo il segreto, hai perso subito. Dire sempre «no»
   quindi non funziona.
8. Di ogni cosa ce n'è una sola: un luogo, una compagnia, un mezzo, un oggetto, un piatto.

## Garanzie del motore (verificate dai test)
- Esiste sempre almeno una risposta che non fa perdere né segni né il segreto.
- Ogni contraddizione è spiegata nel verbale con il minor numero possibile di frasi.
- Le domande trappola si appoggiano ad al massimo due frasi dette prima, non all'ultima.

## La storia: regole in più
Il copione è `docs/storia.md`. Qui solo quello che il copione non dice.
- **Il verbale è uno solo.** Quello che dici a Quaglia vale con tutti, fino al giudice.
- **Segreto di un capitolo prima:** se esce più tardi l'interrogatorio continua. L'esito del capitolo guarda solo
  il segreto di quel capitolo, come nel copione; quello uscito resta a verbale e pesa sul finale.
- **Le undici persone sul tram:** costano un segno se smentiscono qualcosa, come tutte le prove. Fanno cadere solo le dichiarazioni che smentiscono. Se così resterebbe scoperto
  il museo, si riapre anche il luogo e si può scegliere un altro alibi.
- **La Gazzetta:** film, pappagallo e contessa si smentiscono da soli. Dire «sì» costa un segno.
- **Quaglia rilegge** solo quello che gli hai detto davvero.
- **Segni nascosti** con la Valsecchi e il Canarino: il conto arriva nel verbale di fine capitolo.
- **Il giudice** legge solo frasi a cui chi ricorda tutto può rispondere, e non nomina i segreti rimasti nascosti.
- **La porta:** chi nega senza che sia uscito niente è già in salvo, ma non lo sa. Il giudice gli offre di tornare a casa se fa un nome.
  «Sì» porta a Due tazze, «no» al Chiodo. Se un segreto era già uscito la domanda non arriva e il finale è quello della tabella.
- **Salvataggio** alla fine di ogni interrogatorio. Se si chiude a metà, il capitolo ricomincia.

### Tre livelli (30 dicembre 2026)
Il primo giocatore vero finiva sempre in Un'altra sera, come dicevano le simulazioni. Il copione non si tocca: è il livello Difficile.
Gli altri due aggiungono aiuti alla memoria, non cambiano regole, domande o finali.

| | Facile | Normale | Difficile |
|---|---|---|---|
| Errori perdonati a capitolo | 3 | 1 | 0 |
| Conto alla rovescia | nessuno | una volta e mezza | quello del copione |
| Rilegge il verbale prima dell'interrogatorio | sì | sì | no |
| Lo rilegge anche durante | sì | no | no |
| Un'altra sera, per chi ricorda le ultime 4 o 6 frasi | 1% | 15-28% | 61-64% |

- **Errore perdonato:** contraddizione, giornale, segreto, tempo scaduto o accusa sbagliata a Rovere. Non entra niente a verbale, il foglio
  «Ripensaci» mostra che cosa non torna e la stessa domanda si ripresenta. Vale anche con chi nasconde i segni: è un aiuto, non lo dice l'inquirente.
- **Le ultime domande del giudice** non si perdonano: lì non si sbaglia, si sceglie.
- **Il livello vale per tutta la storia.** Le storie salvate prima dei livelli continuano a Difficile.
- **Finali non scoperti:** solo «Finale non ancora scoperto…», senza numero e senza dire se si esce liberi.

### Dove si arriva a Difficile (120 partite per tipo, negando davanti al giudice e tacendo sulla porta)
| Chi gioca | Il chiodo | Due tazze | Un'altra sera |
|---|---|---|---|
| ricorda tutto | 100% | 0% | 0% |
| ricorda le ultime 8 frasi | 67% | 0% | 33% |
| ricorda le ultime 4 frasi | 43% | 0% | 58% |
| non ricorda niente | 16% | 2% | 83% |
| risponde a caso | 4% | 2% | 94% |
| dice sempre no | 3% | 0% | 97% |
| dice sempre sì | 10% | 0% | 90% |

### Cosa ha detto il Monte Carlo (29 dicembre 2026, resoconto intero in `docs/monte_carlo.txt`)
- Nessun errore di regole. Escono tutte le domande, sia della storia sia dei casi sciolti.
- Capitoli da 1,4 a 2 minuti, casi sciolti sotto il minuto.
- Chi segue uno schema senza leggere vince la storia al massimo 5 volte su 100.
- **Due tazze usciva circa una volta su cento.** Serviva che uscisse Nina e nient'altro prima del giudice. Il 30 dicembre è stata aggiunta la
  domanda della porta: ora esce dal 7 al 26% per chi ricorda qualcosa (se metà fa il nome), tutto preso dal Chiodo. Gli altri finali non cambiano.
- **Chi ricorda solo le ultime 4-6 frasi finisce in Un'altra sera sei o sette volte su dieci.** Il 30 dicembre
  è successo anche alla prima persona vera: da lì i tre livelli.

## Aspetto: noir
Riferimenti: Sin City, Limbo, Inside. Niente di cartoon.
- **Bianco, nero e un solo colore.** Il rosso vuol dire guaio o segreto: carta della contraddizione, ultimi secondi, DA NASCONDERE.
  Nei volti ognuno ha al massimo un dettaglio colorato: le labbra della Valsecchi, la stufa di Quaglia. L'unico giallo è la camicia del Canarino.
- **I volti escono dal buio.** Tre luci rese una per una e mescolate dallo shader: quando la lampada oscilla, le ombre si spostano in faccia.
- **Quando ti contraddici** la luce salta, per un attimo restano solo gli occhi, poi il volto è furioso e più vicino.
- **Le stanze sono in nebbia e controluce**, le persone lontane sono sagome.
- **Quando si esce liberi non piove più**, come nel copione.
- La tavolozza sta in `stile.gd`; un test controlla che non entrino altri colori e che il testo resti leggibile (contrasto 4,5:1).

## Fuori dal prototipo
Acquisti, traduzioni, salvataggio a metà interrogatorio, prova su telefono vero.
