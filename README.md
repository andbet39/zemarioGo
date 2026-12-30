# Il tramonto eterno

Un metroidvania 2.5D in Godot 4.7: si gioca di lato, in un mondo tutto in 3D.
Cent'anni fa il Re Aldric ordinò al sole di non tramontare. Tu sei Arthur, l'ultimo cavaliere, e porti la notte.
Ma il mattino dopo non viene: il regno resta al buio, e sul lago si vedono lumi mai visti prima.

## Giocare

Apri il progetto con Godot 4.7 e premi F5 (la scena principale è `ui/title.tscn`), oppure:

```bash
godot --path .
```

| Azione | Tastiera | Gamepad |
|---|---|---|
| Muoversi | A D o frecce | levetta o croce |
| Saltare (tieni premuto per saltare più in alto) | Spazio | A |
| Spada | J | X |
| Martello | K | Y |
| Pausa e mappa | Esc | Start |

Ogni personaggio usa gli stessi tasti a modo suo. **Arthur** ha spada e martello. **Ambrosius**, il Mago, si trova nel faro:
lancia un dardo (tasto della spada) e il lume (tasto del martello), che accende i fuochi lontani e rivela pietre nascoste.
Si cambia personaggio dal menu di pausa, accanto a un braciere acceso.
Oppure nella schermata principale, con sinistra e destra, prima di premere Continua.

Dopo il finale con la notte, dal menu di pausa accanto a un braciere si apre la **mappa del regno**: da lì si parte per le
avventure e si torna nel vecchio regno, scegliendo da quale dei fuochi accesi ripartire. La prima è il faro spento: la
fiamma ti segue, ma le raffiche la spengono se non sei al riparo.

Di notte le faville sono stelle, e ognuna che prendi si accende in cielo. Altre stelle sono cadute dove il salto da solo
non arriva: il lume di Ambrosius aiuta a raggiungerle. In pausa, la pagina **Il cielo** mostra le costellazioni, dove
cercare le stelle che mancano e che cosa si vince completando una figura. Di notte ci sono anche bracieri nuovi, nella
Torre, sulle Mura e nella Cripta: una volta accesi ci si può ripartire.

Acceso il faro, sull'acqua si vede **la città sommersa**, in mano a goblin e orchi. Le sue campane, colpite con qualunque arma,
muovono l'acqua di tutta la città: quella d'oro la alza, l'azzurra la porta a metà, la rossa la abbassa, e ogni altezza apre strade
diverse. L'acqua fonda costa mezzo cuore. Spezzate le tre catene si sale al campanile.

Nel titolo, **Arena (prova)** apre lo scontro con il Divoratore di Soli, visto dall'alto. W A S D per muoversi in ogni
direzione, J tenuto premuto per la serie di fendenti, K per il martello, Spazio per la schivata. Gli scheletri dell'orda
cadono con un colpo; il martello li lancia, e addosso al boss fanno danno. Quelli di brace scoppiano. Uccidere, colpire e
schivare all'ultimo riempiono la barra azzurra: piena, il martello diventa la Furia, che svuota l'arena. I colpi al boss
consumano la sua guardia: rotta quella, crolla e tutto vale doppio. Il rosso a terra è ciò che sta per fare male, il freddo
non ferisce mai. Non tocca la partita e si può rifare quante volte si vuole.

Si può anche saltare in testa ai nemici. Il martello rompe scudi e massi crepati.
Il pulsante in alto a destra, nel titolo e in pausa, mette il gioco a tutto schermo (su iPhone Safari può non permetterlo: lì non compare).
Con lo schermo tattile compaiono i tasti semitrasparenti in basso; toccando tastiera o gamepad spariscono.
Il gioco salva da solo ai bracieri e a ogni oggetto trovato. I finali sono più di quanti se ne vedano alla prima partita.

### Nel browser

```bash
tools/web.sh --prova
```

Esporta il gioco in `build/web/` e lo serve su http://localhost:8060 (Ctrl+C per fermarlo). Con `--wifi` al posto di
`--prova` si apre anche dal telefono, sulla stessa rete. Servono i modelli di esportazione Web di Godot 4.7.2
(nell'editor: Editor > Gestisci modelli di esportazione). La cartella funziona su qualsiasi sito, senza impostazioni
particolari. Nel browser Godot disegna in modo più semplice: niente nebbia volumetrica, al suo posto quella normale.

Per pubblicarlo su Vercel: `tools/web.sh --vercel` aggiorna `web/`, poi commit e push. `vercel.json` dice già a Vercel
di servire quella cartella così com'è: basta importare il repository, senza cambiare le impostazioni.

## Com'è fatto

- `rooms/` le stanze: nove del vecchio regno, tre del faro (`faro_*`), nove della città (`citta_*`). Si collegano con `RoomExit` e `RoomEntry` (`world/`).
- `core/` partita e salvataggio (`GameState`), cambio stanza (`RoomManager`), suoni (`Sound`), preferenze (`Settings`).
- `hero/`, `enemies/`, `world/`, `ui/`, `visual/` eroe, mostri, oggetti del mondo, schermate, animazioni ed effetti.
- `arena/` lo scontro visto dall'alto: ha un eroe, un'orda, una telecamera e uno schermo suoi, e non usa le stanze. Gli effetti stanno in
  `arena/fx/`; boss, mosse, pavimento e frattura nascono da `tools/blender/make_arena_*.py`.
- `assets/` tutto ciò che è stato creato per questo gioco; le cartelle `KayKit_*` sono i pacchetti originali, mai modificati.

### Provare una stanza

Apri la scena della stanza e premi F6: si parte con tutte le armi e senza toccare il salvataggio.

### Aggiungere una stanza

1. In `tools/rooms/layouts.json` scrivi i blocchi (`nome, x, y, larghezza, altezza` in caselle da 2) e le strade da percorrere.
2. In `tools/rooms/make_rooms.py` aggiungi una funzione `@room` con scenografia, mostri, ingressi e uscite.
3. `python3 tools/rooms/make_rooms.py nome` crea `rooms/nome.tscn`. **Attenzione:** riscrive da capo, anche i ritocchi fatti a mano nell'editor.
4. Aggiungi il nome a `ROOMS` in `tests/test_room_layouts.gd` e `ui/world_map.gd`, e a uno dei due `tests/test_room_routes_*.gd`.
5. `tools/routes.sh nome` fa percorrere le strade all'eroe vero; `tools/test.sh room` controlla le regole.

Nelle stanze della città (`tools/rooms/city_rooms.py`) l'acqua ha tre livelli, 0 alta, 1 media e 2 bassa, a −0,6, −5,6 e −10,6.
Le campane sono `s.bell(nome, livello, x, y)`, ciò che galleggia `s.float(nome, pezzo, x, fondo)`, il posto sempre asciutto `s.dry(x, y)`.
Ogni strada in `layouts.json` dice da dove parte e dove arriva (`start`, `end`), a quali `levels` si può fare, se vale anche
al contrario (`back`), con che progressi (`needs`) e, se serve, con chi (`who`). `tools/test.sh city` le percorre con l'eroe vero e controlla,
con il grafo di `tests/city_graph.gd`, che da nessuna situazione si resti chiusi e che ogni stella si raggiunga a piedi.

### Aggiungere una stella

1. Nel generatore della stanza metti `s.star(nome, x, y, lastra_x, lastra_y)`: la stella, e la pietra del lume da cui
   la si prende. Poi rigenera la stanza.
2. In `core/star_sky.gd`, nella sua costellazione, aggiungi la voce con `id` (`stella/<stanza>/<nome>`), il posto nella
   figura (`spot`) e nella stanza (`at`, gli stessi `x, y`), e collegala in `lines`. Aggiorna i conti di `tests/test_star_sky.gd`.
3. In `tools/rooms/layouts.json`, fra le `stars` della stanza, scrivi il lancio: `name` (lo stesso nome di `s.star`),
   `from` (dove sta l'eroe), `cast` (da che parte lancia, -1 o 1) e `slab` (la pietra). La stanza deve essere in
   `tests/test_stars_a.gd` o `tests/test_stars_b.gd`, che provano che la stella si prende con il lume e non senza.

### Aggiungere una missione

1. Scegli un nome corto (`faro`) e chiama le stanze `<missione>_<stanza>`: la notte, la fiamma e "Lascia la missione" si regolano da soli.
2. Aggiungi le stanze come sopra. I bracieri sono `s.brazier(nome, x, y, ingresso, progresso)`, il vento è `s.wind(...)`.
3. In `core/places.gd` aggiungi una voce a `LIST`: titolo, posizione sulla mappa, stanza e ingresso d'arrivo, progresso che serve e progresso che la conclude.
   Chi ha già finito il resto la trova subito aperta, segnata come nuova.
4. In `ui/realm_map.gd` metti il modello del luogo sull'isola, e in `ui/mission_map.gd` la mappa delle stanze che si vede in pausa.
5. I progressi si chiamano `<missione>/<cosa>`. Quando si pubblica, `tools/published.sh` li aggiunge a quelli da non toccare più.

**I nomi pubblicati non si cambiano.** Progressi, stanze e ingressi stanno nei salvataggi di chi gioca: rinominarne uno cancella un suo
progresso. `tests/fixtures/published.json` li elenca e le prove se ne accorgono. Per lo stesso motivo non cambiano mai il nome del progetto
(`application/config/name`) né l'indirizzo del gioco nel browser.

### Aggiungere un personaggio

Estendi `Character` (`hero/characters/character.gd`), come `hero/characters/ambrosius.gd`: modello, clip, che cosa fanno i due tasti, icone. Corsa e salto
sono uguali per tutti, così ogni stanza resta percorribile da chiunque.
Chi è in `Character.ALL` compare da solo nella schermata principale: come sagoma scura finché non è libero, poi tra le scelte.

### Aggiungere un mostro

Estendi `Enemy` (`enemies/enemy.gd`) e scrivi il suo comportamento in `_think()`. Vita, contatto, salto in testa e morte
ci sono già. `enemies/minion.gd` è l'esempio più corto. Gli effetti nuovi vanno aggiunti a `visual/fx/warmup.gd`.

## Attrezzi

Il percorso di Godot e Blender sta in `tools/env.sh`.

| Comando | Cosa fa |
|---|---|
| `tools/test.sh [filtro]` | prove automatiche |
| `tools/play.sh [--vedi] [faro \| citta [mago]]` | gioca da solo la partita intera, faro compreso; con `--vedi` apre la finestra e segnala gli scatti; con `faro` o `citta` solo la missione |
| `tools/try.sh <stanza> [livello] [progressi …]` | apre una stanza da giocare, con l'acqua e i progressi che vuoi, senza toccare i salvataggi; `WHO=mago` per Ambrosius |
| `tools/arena.sh [riflessi=0.4] [partite=10] [fase=2] [foto=<cartella>]` | un bot gioca l'arena e stampa i conti; con `foto=` salva le immagini, con `WEB=1` come le disegna il browser |
| `tools/published.sh` | da lanciare quando si pubblica: aggiunge i nomi nuovi a quelli da non cambiare mai |
| `tools/fps.sh res://rooms/x.tscn x,y … [acqua]` | fotogrammi al secondo in più punti; con `acqua` anche mentre l'acqua della città si muove |
| `tools/web.sh [--prova \| --wifi \| --vercel]` | versione per il browser, con controllo dei pezzi mancanti |
| `tools/look.sh res://rooms/x.tscn prefisso x,y …` | immagini di una stanza |
| `tools/routes.sh [stanza …]` | percorre le strade delle stanze |
| `tools/blender/build.sh [pezzo …]` | rigenera i modelli dai file `tools/blender/make_*.py` |
| `tools/audio/build.sh [suono …]` | rigenera suoni e musiche da `make_audio.py` |

## Crediti

Personaggi, armi, alberi e animazioni di base: [KayKit](https://kaylousberg.com) di Kay Lousberg, licenza CC0.
Cripta, castello, oggetti, suoni e musiche: creati per questo progetto con Blender e Python.
Carattere delle scritte nel browser: [EB Garamond](https://github.com/octaviopardo/EBGaramond12), licenza SIL OFL 1.1 (`fonts/eb_garamond/OFL.txt`).
