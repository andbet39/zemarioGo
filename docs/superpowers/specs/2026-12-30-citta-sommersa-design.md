# La città sommersa e il cielo da riaccendere: design

Legenda: **[Tu]** = richiesto o scelto da te. **[Mia]** = proposta mia, correggibile.

## 1. Intento

Tre cose, nate dalla stessa richiesta:

1. **Una nuova missione centrata sull'esplorazione**: la città sommersa, più lunga del Faro, con più stanze, oggetti nuovi e un'ambientazione diversa. **[Tu]**
2. **Un progresso vero che attraversa tutto il gioco** e fa tornare anche nei livelli già finiti. **[Tu]**
3. **La scelta del personaggio dalla schermata principale.** **[Tu]**

Niente personaggi nuovi per ora. Al loro posto mostri nuovi, **orchi e goblin**, fatti in Blender nello stile attuale. **[Tu]**

**La domanda a cui risponde:** finita la città, il giocatore torna di sua volontà nella Radura, perché sa che lì c'è ancora qualcosa?

## 2. La storia [Mia]

Le campane della città segnavano le ore. Quando il Re fermò il sole continuarono a suonare, e il Re la fece sommergere. Ora che è tornata la notte, dal lago sono tornati anche i **predoni**, goblin e orchi: raccolgono le stelle cadute e il loro capo, il **Campanaro**, tiene alta l'acqua per nascondere il bottino.

In cima al campanile Arthur, o Ambrosius, suona la prima ora dopo cent'anni. Il tempo riparte: da quel momento un'alba è possibile, ma il cielo è ancora mezzo vuoto. Le stelle mancanti sono cadute nei luoghi che il giocatore conosce già.

## 3. Obiettivi e limiti [Mia]

**Obiettivi**
- Una missione di nove stanze, 25-30 minuti alla prima partita (il Faro era pensato per 8-10).
- Una sola idea nuova, l'acqua che sale e scende, che cambia il significato di ogni stanza.
- Il giocatore decide in che ordine visitare i tre quartieri.
- Ogni stanza già pubblicata che ha qualcosa da offrire lo dice sulla mappa.
- La missione si completa per intero con ciascuno dei due personaggi, stelle facoltative escluse.
- Nessuno perde progressi: chi ha già finito il Faro trova la città aperta e le sue faville già in cielo.

**Fuori da questo progetto:** personaggi nuovi, nuoto, tasti nuovi, negozi, livelli ed esperienza, oggetti da portare in tasca, altre missioni.

**Sarebbe un fallimento se**
- non si capisse, guardando una stanza, dove arriverà l'acqua;
- si potesse restare bloccati a un livello d'acqua sbagliato;
- la città fosse lunga perché si va avanti e indietro, non perché c'è da scoprire;
- tornare nelle vecchie stanze sembrasse un elenco di commissioni;
- i goblin rubassero qualcosa di già conquistato;
- orchi e goblin sembrassero venire da un altro gioco.

## 4. Approcci considerati

**L'acqua**

| Approccio | Pro | Contro |
|---|---|---|
| **Tre livelli comandati dalle campane (scelto) [Mia]** | Il giocatore decide quando cambiare il mondo; ogni stanza vale tre volte | Ogni stanza va verificata a tre livelli |
| Marea che sale e scende da sola | Atmosfera, tensione | Si aspetta, e l'errore sembra colpa dell'orologio |
| Nuoto | Libertà di movimento | Animazioni, comandi e regole nuove per una sola missione |

**Il progresso di tutto il gioco**

| Approccio | Pro | Contro |
|---|---|---|
| **Stelle e costellazioni (scelto) [Mia]** | Dà valore alle faville già raccolte, si vede guardando in alto, porta al finale vero | Bisogna aggiungere qualcosa nelle stanze già rifinite |
| Esperienza e livelli | Cresce sempre | Premia la ripetizione, non l'esplorazione |
| Sfide a tempo nelle stanze finite | Costa poco | Piace a pochi e non racconta nulla |

**I mostri**

| Approccio | Pro | Contro |
|---|---|---|
| **Corpi nuovi sullo scheletro KayKit (scelto, provato in Blender) [Tu]** | Animazioni già pronte, proporzioni e stile coerenti | Le spalle larghe dell'orco chiedono un ritocco alle animazioni |
| Ricolorare gli scheletri attuali | Immediato | Non sono orchi e goblin |
| Scheletri e animazioni da zero | Libertà totale | Molto lavoro, rischio di stile diverso |

**La scelta del personaggio**

| Approccio | Pro | Contro |
|---|---|---|
| **La figura sulla riva del titolo è chi userai (scelto) [Mia]** | Nessuna schermata in più, si vede subito chi hai liberato | Vale solo per riprendere una partita |
| Una schermata di selezione | Classica | Con due personaggi sembra vuota |
| La scelta anche all'inizio di una partita nuova | Più libertà | Ambrosius non può rompere il masso della Sala del Martello né lo scudo del Re: si resterebbe bloccati |

## 5. La scelta del personaggio nel titolo [Mia]

```
  Il tramonto                                  \o/   <- chi userai
  eterno                                     <  |  >
                                               / \
  > Continua come Ambrosius                 Ambrosius
    Nuova partita                       J dardo  K lume
    Opzioni
```

- Nella schermata principale sinistra e destra cambiano la figura sulla riva; con mouse e dita si toccano le due frecce. La voce diventa "Continua come Ambrosius".
- All'apertura c'è l'ultimo personaggio usato.
- Chi non ha ancora liberato Ambrosius vede accanto ad Arthur una sagoma scura, senza nome. Senza una partita salvata c'è solo Arthur.
- "Continua" riparte sempre dall'ultimo fuoco, dove cambiare è già permesso oggi: nessun nuovo modo di restare bloccati.
- "Nuova partita" comincia sempre con Arthur.
- Il cambio accanto ai bracieri resta com'è.

## 6. Riaccendere il cielo [Mia]

### Le stelle
- **Ogni favilla è una stella.** Le 18 del vecchio regno, appena si riprende la partita, sono già in cielo.
- Se ne aggiungono 22: 10 cadute nelle stanze già pubblicate e 12 nella città. In tutto **40**.
- Raccoglierne una la fa salire e accendere al suo posto. Il cielo si vede di notte in tutte le stanze aperte e, per intero, nella nuova pagina **"Il cielo"** del menu di pausa: costellazioni, posti ancora vuoti, stanze in cui cercare.
- Le stelle nuove, i loro segni sulla mappa e la pagina "Il cielo" compaiono solo dopo il finale con la notte: la prima partita, fino al Re, non cambia.
- Nel Faro avevamo deciso di non mettere faville, perché il premio era il Mago. Le quattro stelle cadute cambiano quella scelta: servono a farci tornare.

### Le costellazioni

| Costellazione | Dove | Stelle | Quando è completa |
|---|---|---|---|
| **La Spada** | Radura, Bosco, Passo | 6 faville + 2 cadute | A vita piena il colpo di spada lancia una falce di luce a 5 metri; il dardo trapassa il primo nemico |
| **La Corona** | Catacombe, Sala del Martello, Trono, Cripta | 6 + 2 | Un cuore in più |
| **La Torre** | Torre, Mura | 6 + 2 | La mappa mostra il punto esatto delle stelle che mancano |
| **La Lanterna** | le tre stanze del Faro | 4 cadute | Il lume resta sospeso e rivela per il doppio del tempo |
| **La Campana** | la città sommersa | 12 | Un mantello di stelle per entrambi i personaggi |

Nessun premio cambia il salto: tutte le strade e i segreti esistenti restano validi.

### Le dieci stelle cadute
- **Sette con il lume di Ambrosius**, raggiungibili da subito: una nel Bosco, nelle Catacombe, nella Sala del Trono, nella Torre, nella Scogliera, nella Scala e nella Lanterna.
- **Tre con il lago abbassato**, dopo la città: Radura, Mura, Scogliera. Dove c'era solo un vuoto affiora una riva percorribile.
- Ognuna si annuncia con un segno visibile dalla strada principale, come già fa il cuore del lume nella Cripta.

### Tornare deve essere comodo
- La mappa delle stanze segna le stelle mancanti accanto a quelle trovate, come oggi per le faville.
- **Tre bracieri nuovi** nel vecchio regno, visibili solo di notte: Mura, Torre, Cripta.
- Sulla mappa del regno, se in un luogo sono accesi più fuochi, si sceglie da quale partire. Vale anche per il Faro e per la città. I due fuochi di oggi nel vecchio regno, Bosco e Sala del Martello, sono sempre disponibili: di notte ci si è già passati. Sotto ogni nome c'è il conto delle stelle.

### L'alba
- Con **32 stelle su 40** e la campana grande suonata, il menu accanto a un braciere offre "Aspetta l'alba". È la stessa frase del finale con la notte, ma stavolta: *"Arthur aspettò il mattino. E il mattino venne."* Vale con entrambi i personaggi.
- Senza la città si arriva al massimo a 25; senza cercare le stelle cadute, a 30. Per l'alba servono entrambe, ma otto stelle si possono mancare.
- È il finale vero: il cielo gira, il sole sorge, il colosso si sveglia, poi i conti della partita. Con tutte e 40 c'è una riga in più.
- Dopo si torna al fuoco: *"Poi venne un'altra notte, come deve essere."* Le stanze restano di notte, così le missioni future continuano a funzionare. La schermata del titolo, da allora, è all'alba.

## 7. La città sommersa [Mia]

![Acqua alta](citta-sommersa/acqua-alta.jpg)
![Acqua bassa](citta-sommersa/acqua-bassa.jpg)

*Immagini della prova in Blender: stesso punto, acqua alta e acqua bassa.*

### Le campane e l'acqua
- L'acqua ha tre livelli, uguali in tutta la città, distanti circa 5 metri. La prima volta si arriva con acqua alta.
- Ogni campana porta l'acqua al **proprio** livello, quante volte si vuole. Si suona colpendola con qualunque arma, dardo compreso; il lume le passa attraverso.

| Campana | Segno | Nota | Livello |
|---|---|---|---|
| Oro | tre onde | acuta | Acqua alta |
| Azzurra | due onde | media | Acqua media |
| Rossa | un'onda | grave | Acqua bassa |

- **Sui muri tre fasce di mosaico**, con gli stessi colori e segni, dicono fin dove arriverà. Un indicatore a tre tacche accanto ai cuori dice dov'è adesso.
- L'acqua è tagliata davanti come un acquario: si vede cosa c'è sotto anche quando è alta.
- Sale e scende in circa 3 secondi. Fino alle ginocchia si cammina; dove è profonda vale come una caduta di oggi: mezzo cuore e si torna sull'ultimo terreno asciutto.
- Ciò che galleggia (zattere, relitti, barili) si muove con l'acqua e fa da ascensore.
- I mostri sorpresi dall'acqua spariscono in una nuvola di bolle e tornano quando si rientra nella stanza: **suonare al momento giusto è anche un'arma**.
- Il livello resta quando si cambia stanza, si muore o si chiude il gioco.

### La mappa

```
 sopra        [4 Tetti di rame]===(zattera)===+        [9 Campanile]
                      |                       |              |
                (scala di corda)              |        (tre catene)
                      |                       |              |
 alta   [1 Approdo]--[2 Mercato]              |              |
             |            |                   |              |
 media       |            +-----------[3 PIAZZA DELLE MAREE]-+
             |                          |     |      |
             |            +-------------+     |      +--------[6 Cantiere]
             |            |                   |                    |
             |     [5 Giardino]               |                    |
             |       |    |                   |                    |
 bassa       +-------+    +--[8 Archivio]--[7 Cisterne]------------+
```

| Passaggio | Si percorre con acqua | Condizione |
|---|---|---|
| Approdo - Mercato | qualunque | |
| Mercato - Piazza | media, bassa | |
| Piazza - Tetti | alta | la zattera sale fino al balcone |
| Tetti - Mercato | qualunque | scala di corda, da calare la prima volta dai Tetti |
| Piazza - Giardino | media, bassa | |
| Piazza - Cantiere | media, bassa | |
| Cantiere - Cisterne | bassa | |
| Cisterne - Piazza | bassa | si apre la prima volta dalle Cisterne |
| Giardino - Approdo | bassa | |
| Giardino - Archivio | media, bassa | pietre nascoste: serve il lume |
| Cisterne - Archivio | bassa | masso: martello, bomba o carica di un orco |
| Piazza - Campanile | qualunque | tre catene spezzate |

### Il percorso
Il cancello del Campanile è chiuso da **tre catene** enormi che attraversano la Piazza. Ognuna finisce a un argano in fondo a un quartiere: **Tetti, Giardino, Cisterne**, in qualunque ordine. Colpire l'argano spezza la catena, e dalla Piazza la si vede cadere. L'Archivio è facoltativo.

| Stanza | Cosa si scopre | Chi c'è | Stelle |
|---|---|---|---|
| **1. Approdo** | Si arriva in barca. L'acqua profonda. Un goblin ruba una stella sotto gli occhi e scappa | Goblin ladro | 1, sotto il molo, con acqua bassa |
| **2. Mercato** | La strada è chiusa da una porta sommersa, ben visibile. Accanto, la prima campana, azzurra | Goblin bombarolo, il ladro dell'Approdo | 1, quella rubata |
| **3. Piazza delle maree** | Il cuore della città: tre campane insieme, la zattera, le tre catene. La campana rossa è imbavagliata dai goblin finché non se ne suona una altrove | Predoni di passaggio | 1, in fondo alla vasca |
| **4. Tetti di rame** | Cupole e gronde sotto il cielo; tra un tetto e l'altro galleggiano detriti | Orco sfondatore | 2 |
| **5. Giardino di corallo** | Anemoni che lanciano in alto quando hanno i piedi nell'acqua e si afflosciano all'asciutto | Goblin bombaroli e ladri | 2, una con il lume |
| **6. Cantiere dei relitti** | Navi inclinate come rampe; in cima a una, la prima campana rossa | Orco dell'ancora, ladro | 1, rubata |
| **7. Cisterne** | Una foresta di colonne quasi al buio, rischiarata da ciò che vive nell'acqua | Tutti i predoni insieme | 1, dietro un masso |
| **8. Archivio** | Tre campane e un solo enigma. Sul soffitto, in mosaico, le cinque costellazioni | Scheletri della città | 2 |
| **9. Campanile** | Il Campanaro, poi la salita e la campana grande | Il Campanaro | 1, durante la salita |

### Non si resta mai bloccati
Bracieri: Approdo, Piazza, Tetti (accanto alla scala di corda), Giardino, Cantiere, Cisterne, Campanile. Si accendono al tocco e restano accesi. La fiamma da portare resta un'idea del Faro.

Quattro regole valgono per ogni stanza:
1. **Un braciere è sempre all'asciutto**, a qualunque livello. Quello delle Cisterne sta in una sacca d'aria dove l'acqua non entra.
2. **Da ogni braciere, a ogni livello, si raggiunge una campana o una strada che ci porta.** Accanto a quelli del Giardino e del Cantiere c'è un'azzurra; nella sacca delle Cisterne una rossa.
3. **Una campana sta sempre sopra il livello che chiama**: suonarla non sommerge chi la suona, nemmeno da lontano con il dardo.
4. **Le due porte di un passaggio stanno alla stessa quota**: non si entra mai in una stanza sott'acqua.

### Il finale della missione
Battuto il Campanaro, si suona la campana caduta e l'acqua riempie la torre portando la zattera in cima. Si suona la campana grande: *"Suonò la prima ora, dopo cent'anni."* Il lago si abbassa in tutto il regno, il colosso apre entrambi gli occhi e guarda le stelle. Sulla mappa del regno le rive emergono; nelle vecchie stanze si aprono i passaggi delle tre stelle. Nella città le campane continuano a funzionare, per cercare ciò che manca.

### Il racconto
Quattro iscrizioni: Approdo, Piazza, Archivio, Campanile. Le prime due:
- *"Le nostre campane dicevano l'ora. Quando il sole si fermò, continuarono a dirla."*
- *"Il Re ordinò il silenzio. Suonammo più forte. Allora mandò l'acqua."*

## 8. I predoni [Mia, stile approvato da te]

![Orco e goblin](citta-sommersa/predoni.jpg)

*L'orco dell'ancora e il goblin nella prova. Le forme restano queste.*

| Mostro | Vita | Cosa fa | Come si batte |
|---|---|---|---|
| **Goblin ladro** | 1 | Non attacca. Afferra una stella ancora da raccogliere e scappa, un po' più lento dell'eroe, tra pochi nascondigli della stessa stanza | Raggiungerlo o tagliargli la strada: lascia la stella |
| **Goblin bombarolo** | 2 | Lancia bombe ad arco con la miccia accesa; feriscono anche gli altri mostri e rompono i massi. In acqua si spengono | Avvicinarsi, o colpire la bomba e rispedirla |
| **Orco sfondatore** | 5 | Raschia il piede, poi carica. Di fronte, in corsa, i colpi rimbalzano. Spacca i massi | Farlo sbattere contro un muro: resta stordito 2 secondi |
| **Orco dell'ancora** | 6 | Colpi lenti e larghi; schianta l'ancora e un'onda corre sul pavimento. Toglie un cuore intero | Saltare l'onda e colpire mentre l'ancora è incastrata |

- Il ladro **non tocca mai le stelle già in cielo**. Quello dell'Approdo fugge nel Mercato e lì resta. Se lo si perde, torna al suo posto rientrando.
- Orchi e goblin sono presentati uno alla volta, poi mescolati.
- Il ladro e l'orco dell'ancora sono quelli della prova. Bombarolo e sfondatore usano gli stessi corpi, con attrezzi, vestiti e colori diversi: devono distinguersi a colpo d'occhio dalla sagoma.

### Il Campanaro
Un orco enorme che combatte con il battaglio di una campana. L'arena è la base del campanile: due sporgenze ai lati e, al centro, una grande campana caduta.

- **Suona lui:** l'acqua invade il pavimento per qualche secondo. Bisogna essere sulle sporgenze o su ciò che galleggia.
- **Suoni tu mentre lui è accanto alla campana:** il rintocco non muove l'acqua, ma lo stordisce. È il momento di colpire, e usa ciò che la missione ha insegnato. Ogni stordimento gli costa al massimo 4 di vita.
- Fuori da quel momento i colpi rimbalzano, salvo un attimo dopo ogni suo schianto a terra.
- **Tre fasi:** da solo; poi con un bombarolo, le cui bombe possono anche suonare la campana; infine l'acqua cambia due volte di seguito e le sporgenze cedono, una alla volta, per poi tornare: resta sempre un punto asciutto.
- Vita 18 (il Re ne ha 24, il guardiano del Faro 9). Morendo si riparte dal braciere davanti all'arena.

## 9. Oggetti nuovi da creare in Blender [Mia]

- **Architettura:** arcate a strisce chiare e rosse, colonne, cupole di rame, balaustre, gradinate, fasce di mosaico, porte e archi sommersi, la torre campanaria, cisterne a volta, scaffali dell'archivio.
- **Meccanismi:** tre campane e la campana grande, telaio della Piazza, argani, catene giganti, zattera, relitti, barili, scala di corda.
- **Vita sott'acqua:** coralli, alghe, anemoni, cirripedi, mosaico spezzato, creature luminose.
- **Predoni:** tenda a strisce, casse, bandiere, lanterne, bombe, ancora, battaglio.
- **Suoni:** tre note di campana e quella grande, acqua che sale e scende, goblin, orco, miccia, scoppio. Una musica per la città e una per il Campanaro.

**Punto di partenza:** i modelli della prova. Approvando questo progetto i loro script entrano in `tools/blender/`, riscritti e alleggeriti come gli altri.

**Limiti di peso**
- Mostri: massimo 9.000 triangoli ciascuno, come i personaggi attuali più pesanti. Nella prova il goblin ne ha circa 14.000 e l'orco 20.000.
- Versione browser: oggi 65 MB, massimo 80 alla fine.

## 10. Struttura tecnica [Mia]

**Situazione di oggi**
- Una missione si aggiunge con stanze `citta_*`, una voce in `Places.LIST`, un modello sulla mappa del regno e una mappa delle stanze. Uno dei quattro lumi lontani della mappa diventa la città.
- Lago e riflesso hanno una quota fissa in `world/scenery/backdrop.tscn`: vanno resi mobili insieme.
- `GameState` ricorda solo progressi che si accendono e non si spengono più. Il livello dell'acqua va in un campo nuovo del salvataggio; le versioni vecchie del gioco conservano già i campi che non conoscono.
- L'eroe che cade torna sull'ultimo terreno largo e fermo: ora dev'essere anche asciutto al livello attuale.
- I massi si rompono solo con un colpo di tipo martello: bombe e cariche devono valere altrettanto.
- Il titolo oggi non legge la partita finché non si preme "Continua": per mostrare il personaggio deve leggerla prima, senza avviarla.
- Nel finale della prima parte si contano solo i progressi `ember/`. Le stelle nuove usano un altro prefisso, così quei conti non cambiano.

| Parte | Responsabilità |
|---|---|
| Acqua | Livello attuale, movimento, superficie e taglio frontale, zona di caduta, avviso a chi galleggia e ai mostri |
| Campana d'acqua | Riceve un colpo, suona, chiede un livello |
| Galleggiante | Segue l'acqua entro due quote |
| Argano e catene | Un progresso per ciascuno; con tutti e tre si apre il cancello, come già fanno i bracieri della Scala |
| Stella | Come la favilla, con un prefisso suo; può essere portata da un ladro |
| Cielo | Elenco delle 40 stelle, costellazioni, premi; disegno nello sfondo e nella pagina di pausa |
| Predoni | Quattro comportamenti sopra la base comune dei mostri |

**Nomi nel salvataggio** (una volta pubblicati non cambiano): `citta/…`, `stella/<stanza>/<nome>`, `heart_corona`, `alba`, stanze `citta_approdo`, `citta_mercato`, `citta_piazza`, `citta_tetti`, `citta_giardino`, `citta_cantiere`, `citta_cisterne`, `citta_archivio`, `citta_campanile`.

**Quando si apre:** con `faro/acceso`. Il fascio del faro scopre i tetti in mezzo al lago, e a quel punto Ambrosius c'è già. Chi ha già finito il Faro la trova subito, segnata come nuova.

## 11. Ordine di lavoro

Tre tappe, ognuna con il suo piano. La prima si può pubblicare da sola. **La seconda e la terza si pubblicano insieme**: da sola la seconda mostrerebbe un'alba impossibile da raggiungere.

1. **Il personaggio nel titolo.**
2. **Il cielo.** Stelle, costellazioni, premi, pagina nel menu, sette stelle con il lume, tre bracieri, scelta del fuoco, scena dell'alba.
3. **La città.**
   1. **Prova in Godot:** una stanza con acqua, tre campane, un goblin e un orco, su Mac e nel browser. Si va avanti solo se si legge bene ed è fluida. Lo giudichi tu.
   2. Acqua, campane, galleggianti e i quattro predoni.
   3. Approdo, Mercato, Piazza. Lo giudichi tu, prima di costruire il resto.
   4. Tetti, Giardino, Cantiere, Cisterne, Archivio.
   5. Campanile, Campanaro, finale.
   6. Il lago abbassato e le tre stelle nel vecchio regno.
   7. Giro completo e versione per il browser.

## 12. Quando è finita

**Verifiche**
- Dal Faro acceso si arriva all'alba senza errori; tutte le prove attuali passano ancora.
- I salvataggi di prova delle versioni pubblicate si caricano senza perdere nulla; con 18 faville si vedono 18 stelle.
- Le quattro regole contro i blocchi sono controllate da una prova automatica: ogni stanza, ogni braciere, tutti e tre i livelli.
- Le strade principali sono percorribili da Arthur e da Ambrosius, e i tre quartieri in tutti e sei gli ordini.
- Tutte le 40 stelle si possono raccogliere anche a missione conclusa.
- 60 fotogrammi al secondo sul Mac; nel browser non meno di quanto fa oggi il Faro.

**L'idea funziona se**, facendola provare a qualcuno senza spiegazioni:
- dopo la prima campana prevede dove arriverà l'acqua prima di suonare la seconda;
- insegue il ladro senza che nessuno glielo dica;
- finita la città apre la pagina del cielo e sceglie da solo dove tornare.

## 13. Lasciato a chi costruisce

Disposizione precisa delle stanze, posizione delle stelle entro le regole date, quote esatte dei livelli, tempi e distanze dei predoni, enigma dell'Archivio, forma delle costellazioni, due iscrizioni, miniatura sulla mappa del regno, dettagli della scena dell'alba. I valori di vita sono di partenza e si regolano giocando.
