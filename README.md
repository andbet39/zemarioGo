# Il tramonto eterno

Un metroidvania 2.5D in Godot 4.7: si gioca di lato, in un mondo tutto in 3D.
Cent'anni fa il Re Aldric ordinò al sole di non tramontare. Tu sei Arthur, l'ultimo cavaliere, e porti la notte.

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

Si può anche saltare in testa ai nemici. Il martello rompe scudi e massi crepati.
Il pulsante in alto a destra, nel titolo e in pausa, mette il gioco a tutto schermo (su iPhone Safari può non permetterlo: lì non compare).
Con lo schermo tattile compaiono i tasti semitrasparenti in basso; toccando tastiera o gamepad spariscono.
Il gioco salva da solo ai bracieri e a ogni oggetto trovato. Ci sono due finali.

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

- `rooms/` nove stanze. Si collegano con `RoomExit` e `RoomEntry` (`world/`).
- `core/` partita e salvataggio (`GameState`), cambio stanza (`RoomManager`), suoni (`Sound`), preferenze (`Settings`).
- `hero/`, `enemies/`, `world/`, `ui/`, `visual/` eroe, mostri, oggetti del mondo, schermate, animazioni ed effetti.
- `assets/` tutto ciò che è stato creato per questo gioco; le cartelle `KayKit_*` sono i pacchetti originali, mai modificati.

### Provare una stanza

Apri la scena della stanza e premi F6: si parte con tutte le armi e senza toccare il salvataggio.

### Aggiungere una stanza

1. In `tools/rooms/layouts.json` scrivi i blocchi (`nome, x, y, larghezza, altezza` in caselle da 2) e le strade da percorrere.
2. In `tools/rooms/make_rooms.py` aggiungi una funzione `@room` con scenografia, mostri, ingressi e uscite.
3. `python3 tools/rooms/make_rooms.py nome` crea `rooms/nome.tscn`. **Attenzione:** riscrive da capo, anche i ritocchi fatti a mano nell'editor.
4. Aggiungi il nome a `ROOMS` in `tests/test_room_layouts.gd` e `ui/world_map.gd`, e a uno dei due `tests/test_room_routes_*.gd`.
5. `tools/routes.sh nome` fa percorrere le strade all'eroe vero; `tools/test.sh room` controlla le regole.

### Aggiungere un mostro

Estendi `Enemy` (`enemies/enemy.gd`) e scrivi il suo comportamento in `_think()`. Vita, contatto, salto in testa e morte
ci sono già. `enemies/minion.gd` è l'esempio più corto. Gli effetti nuovi vanno aggiunti a `visual/fx/warmup.gd`.

## Attrezzi

Il percorso di Godot e Blender sta in `tools/env.sh`.

| Comando | Cosa fa |
|---|---|
| `tools/test.sh [filtro]` | prove automatiche |
| `tools/play.sh [--vedi]` | gioca da solo la partita intera; con `--vedi` apre la finestra e segnala gli scatti |
| `tools/fps.sh res://rooms/x.tscn x,y …` | fotogrammi al secondo in più punti |
| `tools/web.sh [--prova \| --wifi \| --vercel]` | versione per il browser, con controllo dei pezzi mancanti |
| `tools/look.sh res://rooms/x.tscn prefisso x,y …` | immagini di una stanza |
| `tools/routes.sh [stanza …]` | percorre le strade delle stanze |
| `tools/blender/build.sh [pezzo …]` | rigenera i modelli da `make_crypt.py` e `make_world.py` |
| `tools/audio/build.sh [suono …]` | rigenera suoni e musiche da `make_audio.py` |

## Crediti

Personaggi, armi, alberi e animazioni di base: [KayKit](https://kaylousberg.com) di Kay Lousberg, licenza CC0.
Cripta, castello, oggetti, suoni e musiche: creati per questo progetto con Blender e Python.
Carattere delle scritte nel browser: [EB Garamond](https://github.com/octaviopardo/EBGaramond12), licenza SIL OFL 1.1 (`fonts/eb_garamond/OFL.txt`).
