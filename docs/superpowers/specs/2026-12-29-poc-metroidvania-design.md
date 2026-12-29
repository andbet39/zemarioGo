# POC metroidvania fantasy 2.5D: design

Legenda: **[Tu]** = richiesto o scelto da te. **[Mia]** = scelta mia, correggibile.

## 1. Intento

Un platform a vista laterale con grafica 3D e ambientazione fantasy. **[Tu]**

- **Mario** è il modo in cui ti muovi: controlli semplici e salto piacevole. **[Tu]**
- **Il primo Zelda** è il motivo per cui ti muovi: un mondo da esplorare e una progressione che permette di sfidare mostri sempre nuovi. **[Tu]**

La POC è piccola: un mondo ridotto, un dungeon, alcuni mostri. Se l'idea funziona, si espande. **[Tu]**

**La domanda a cui risponde:** è divertente esplorare, trovare un oggetto e tornare a battere il mostro che prima ti fermava?

## 2. Obiettivi e limiti

**Obiettivi**
- Un giro completo giocabile dall'inizio alla fine, circa 8-10 minuti alla prima partita. **[Mia]**
- Aree come scene Godot ritoccabili a mano nell'editor e collegate da uscite. **[Tu]**
- Aggiungere una stanza o un mostro senza modificare il codice esistente. **[Mia]**

**Fuori dalla POC [Mia]:** storia e dialoghi, negozi e monete, mappa a schermo, punti esperienza, altri oggetti oltre a spada e martello, menu elaborati, audio (nei pacchetti non ci sono suoni), versioni per telefono o console.

**Rimandato alla prima espansione [Tu: ridurre la POC; Mia: cosa tagliare]:** la Rupe, il pozzo con gli spuntoni, la sala del mago e la stanza di prova; lo scheletro chiodato e il mago; la seconda fase del boss.

**Sarebbe un fallimento se [Mia]**
- il salto risultasse impreciso o "galleggiante", anche con tutto il resto funzionante;
- il martello sembrasse solo una chiave e non un'arma;
- decorazioni in primo piano nascondessero eroe, nemici o piattaforme;
- il giocatore potesse restare bloccato senza via d'uscita.

## 3. Approcci considerati

| Approccio | Pro | Contro |
|---|---|---|
| **Stanze separate (scelto) [Tu]** | Ritoccabili nell'editor, facili da aggiungere e provare una alla volta | Breve transizione tra le aree |
| Livelli da file di testo | Varianti velocissime | Squadrati, non modificabili visivamente |
| Mondo unico continuo | Massimo senso di spazio aperto | Scomodo da modificare e far crescere |

## 4. Mondo

Sei stanze: tre in superficie e tre nel dungeon.

```
[ Radura ] -- [ Bosco ] -- [ Passo ] --> fine
  spada          |          corazzato
                 |
               [ D1 ] -- [ D2 ] -- [ D3 ]
              ingresso   martello    boss
```

### Superficie

| Stanza | Contenuto |
|---|---|
| **Radura** | Partenza. Salti facili, spada nel percorso obbligato, un Minion subito dopo. |
| **Bosco** | Snodo centrale su tre livelli: grotta, sentiero e una camera sospesa. Checkpoint e alcuni Minion. Tre uscite: Radura, Passo, dungeon in basso. In alto si vede il cuore extra, chiuso dietro un masso rompibile. |
| **Passo** | Corridoio con il corazzato e, alle sue spalle, un cancello che si apre solo quando muore. Scavalcarlo non basta. Si può sempre tornare indietro. Oltre il cancello c'è la schermata finale: tempo, morti, cuore extra trovato o no, pulsante per ricominciare. |

### Dungeon

| Stanza | Contenuto |
|---|---|
| **D1 Ingresso** | Piattaforme e Minion, con qualche vuoto da saltare. |
| **D2 Camera del martello** | Il martello in un forziere. Per proseguire bisogna rompere un masso: il gioco insegna l'oggetto senza testo. Subito dopo, il checkpoint prima del boss. |
| **D3 Boss** | Arena piatta. Alla vittoria si apre una scorciatoia verso il Bosco. |

Le stanze sono percorribili nei due sensi. In D2 il masso blocca solo la strada in avanti. L'arena si chiude durante lo scontro; se muori riparti dal checkpoint di D2. Il boss non è raggiungibile senza martello. La scorciatoia è a senso unico, da D3 al Bosco.

Il boss non è obbligatorio: con il martello si può tornare subito al Passo. È voluto, perché la scelta di dove andare è parte dell'esplorazione. **[Mia]**

## 5. Eroe

Cavaliere (`Knight`), alto circa 2,5 unità. **[Mia]**

| Azione | Tastiera | Gamepad |
|---|---|---|
| Muoversi | A/D o frecce | stick o croce |
| Saltare | Spazio | A |
| Spada | J | X |
| Martello | K | Y |
| Pausa | Esc | Start |

**Salto:** altezza variabile secondo la pressione; tolleranza di circa 0,1 s sia dopo aver lasciato il bordo sia prima di toccare terra; caduta più rapida della salita. Un salto pieno supera un gradino di 4 unità e un vuoto di 6. Questi due valori sono le misure con cui si costruiscono i livelli. Niente doppio salto.

**Spada:** rapida, 1 danno, usabile in aria.
**Martello:** lento, 2 danni, solo a terra; rompe scudi e massi.
**Salto in testa:** 1 danno e rimbalzo.

**Vita:** 3 cuori (4 con quello extra). Ogni colpo toglie mezzo cuore, quelli del boss uno intero. Dopo un colpo, 1 secondo di invulnerabilità e una piccola spinta. Alcuni nemici lasciano mezzo cuore.
**Caduta nei vuoti:** mezzo cuore e ritorno all'ultimo punto sicuro della stanza.

## 6. Mostri

| Nemico | Modello | Vita | Comportamento | Come si batte |
|---|---|---|---|---|
| Base | `Skeleton_Minion` | 1 | Cammina, si gira ai bordi e ai muri | Salto in testa o armi |
| Corazzato | `Skeleton_Warrior` con scudo grande | 4 | Avanza e colpisce dopo un preavviso leggibile; non lascia la sua zona | Il martello rompe lo scudo, poi armi o salto in testa |
| Boss | `Skeleton_Warrior` ingrandito circa 1,8 volte, con scudo e `axe_2handed` | 8 | Vedi sotto | Martello, poi spada |

**Corazzato con lo scudo:** è immune a spada e salto da ogni lato. Il colpo produce scintille e un piccolo rimbalzo, così si capisce che è protetto e non che l'attacco è andato a vuoto. Lo scudo rotto non torna finché non si rientra nella stanza.

**Boss:** alterna un fendente e un colpo a terra che genera un'onda da saltare. È protetto dallo scudo; il martello lo rompe e lo stordisce per circa 4 secondi, l'unico momento in cui subisce danni. Poi ne evoca un altro. Una sola fase. Se muori, lo scontro ricomincia da capo.

## 7. Regole del mondo

- **Checkpoint:** un braciere. Toccarlo salva e cura del tutto.
- **Morte:** si riparte dall'ultimo checkpoint, o dalla Radura, con oggetti e progressi conservati.
- **Permanenti e salvati subito:** spada, martello, cuore extra, massi rotti, cancello del Passo, boss sconfitto e scorciatoia.
- **Temporanei:** i nemici normali tornano quando si rientra nella stanza. Il corazzato del Passo, una volta battuto, non torna.
- **Salvataggio:** un solo file. Alla partenza: "Continua" (se esiste) o "Nuova partita", con conferma prima di sovrascrivere. Un file illeggibile viene ignorato senza bloccare il gioco.
- **Passaggio tra stanze:** dissolvenza breve, circa 0,3 s; si entra dal lato coerente con l'uscita.

## 8. Aspetto

- **Telecamera:** laterale, prospettica con campo visivo stretto, segue l'eroe con morbidezza e non esce dai limiti della stanza.
- **Tre fasce di profondità:** sfondo decorativo, piano di gioco, primo piano. Nel primo piano solo elementi bassi. Il movimento avviene solo sul piano di gioco.
- **Direzione artistica: il tramonto che non finisce mai [Tu: ambientazione memorabile; Mia: quale].** Il sole è fermo sull'orizzonte da cent'anni.
  - *Superficie:* controluce caldo su ombre viola. Bosco verde-azzurro con chiome color brace, erba che si piega al passaggio dell'eroe, lucciole, foglie che cadono, rovine di un regno caduto. In fondo, un lago riflette il sole.
  - *Il colosso:* uno scheletro grande come una montagna, immerso nel lago, con gli occhi azzurri accesi. Si vede da tutta la superficie e segue l'eroe con lo sguardo. Il boss è della stessa stirpe e ha gli stessi occhi.
  - *Dungeon:* cripta scura, torce tremolanti e lame di tramonto dalle finestre.
  - *Regole:* il rosso acceso è riservato a mantello, chiome di brace e stendardi; l'azzurro acceso solo agli occhi del colosso e del boss; quelli degli altri mostri sono arancio. L'eroe ha una luce propria e si stacca sempre dallo sfondo.
- **A schermo:** cuori in alto a sinistra e icone degli oggetti posseduti. Una breve indicazione del tasto quando si ottiene un'arma.

## 9. Asset

**Dai pacchetti KayKit [Tu], licenza CC0:** personaggi, armi, scudi, natura, dungeon. Si usano solo i file glTF/GLB.

**Verificato:** le due librerie contengono riposo, corsa, camminata, salto, colpo subito, morte, lancio e interazione. Personaggi e librerie usano gli stessi nomi di ossa e, sulle ossa principali confrontate, la stessa posa di riposo.

**Da creare in Blender [Tu: Blender per ciò che manca]:**
1. **Animazioni:** fendente di spada, colpo di martello (usato anche dal boss), attacco del corazzato.
2. **Martello** a due mani, nello stile dei pacchetti.
3. **Masso rompibile**, a partire dalle rocce esistenti, e i suoi frammenti.
4. **Cancello** a grata, leggibile di lato.

Il terreno non viene da Blender: lo genera il gioco, così ogni blocco si ridimensiona nell'editor. **[Mia]**

Il collegamento mcp-for-blender non è attivo nella sessione in cui è nato questo documento. Il ripiego è lanciare script Python in Blender, conservati nel progetto perché ogni asset sia rigenerabile. **[Mia]**

## 10. Struttura tecnica [Mia]

- **Godot 4.7, GDScript.** Il progetto è quello che hai creato nella cartella principale **[Tu]**; i modelli KayKit si usano direttamente dalle loro cartelle, senza modificarli.
- **Fisica 3D con asse Z bloccato.** Collisioni semplici, separate dai modelli decorativi.

| Parte | Responsabilità |
|---|---|
| Stanza | Limiti telecamera, punti d'ingresso, contenuto. Avviabile da sola nell'editor. |
| Uscita | Nell'editor si scelgono stanza e punto d'arrivo. |
| Gestore stanze | Cambio stanza, dissolvenza, posizionamento dell'eroe. |
| Stato di gioco | Oggetti, vita, elementi permanenti con identificativo unico, salvataggio. |
| Eroe | Movimento, attacchi, animazioni. Valori regolabili dall'editor. |
| Vita e colpi | Componenti comuni a eroe, nemici e massi. Ogni colpo ha danno e tipo: spada, martello, salto, nemico. |
| Nemico base | Vita, danno, morte; ogni mostro aggiunge solo il proprio comportamento. |

Ogni nemico decide come reagire al *tipo* di colpo. È ciò che permetterà di aggiungere oggetti e mostri senza riscrivere gli altri.

## 11. Ordine di lavoro

1. **Movimento:** cavaliere in una stanza di prova. Si va avanti solo quando saltare è piacevole; lo giudichi tu.
2. **Animazioni di attacco:** è il rischio tecnico maggiore, quindi si affronta presto.
3. **Combattimento** con Minion e corazzato.
4. **Stanze, uscite e salvataggio.**
5. **Asset mancanti:** martello, masso, cancello.
6. **Superficie, dungeon, boss, schermata finale.**

## 12. Quando è finita

**Verifiche**
- Il giro completo si conclude da nuova partita senza errori.
- Senza martello non si superano il Passo, il masso del Bosco o quello di D2.
- Uscendo e riprendendo la partita si conservano tutti gli elementi permanenti.
- Ogni collegamento tra stanze funziona nei due sensi, salvo la scorciatoia dopo il boss.
- 60 fotogrammi al secondo sul tuo Mac.

**L'idea funziona se**, facendola provare a qualcuno senza spiegazioni:
- dopo il martello torna al Passo di propria iniziativa;
- capisce da solo che il corazzato va affrontato più tardi;
- alla fine chiede cosa c'è dopo.

## 13. Lasciato a chi costruisce

Disposizione precisa di piattaforme e decorazioni, valori fini di velocità e gravità, tempi delle animazioni, effetti di impatto, aspetto dei cuori a schermo e organizzazione interna delle cartelle.
