# POC metroidvania 2.5D: piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (scelta dell'utente: esecuzione diretta, senza subagenti) to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** un giro completo giocabile in 6 stanze: trovi la spada, il corazzato ti ferma, trovi il martello nel dungeon, torni e lo batti.

**Architecture:** ogni stanza è una scena Godot composta con pezzi riutilizzabili e ritoccabile nell'editor. Due autoload, `GameState` (progressi e salvataggio) e `RoomManager` (cambio stanza), tengono insieme il gioco. Ogni colpo è un oggetto `Hit` con un tipo, e chi lo riceve decide come reagire.

**Tech Stack:** Godot 4.7.2, GDScript, fisica Jolt, Blender 5.2.2 da riga di comando, pacchetti KayKit in glTF/GLB.

**Spec:** `docs/superpowers/specs/2026-12-29-poc-metroidvania-design.md`

---

## Per la nuova chat: da dove si parte

L'utente scrive in italiano e vuole risposte in italiano, in parole semplici. È lui a giudicare il gioco: agli **STOP** ci si ferma e si aspetta la sua prova.

| Fase | Contenuto | Stato |
|---|---|---|
| A | Task 1-2: movimento, cavaliere animato | **Fatta.** Fisica approvata dall'utente: non si tocca |
| A+ | Ambientazione «il tramonto che non finisce mai» | **Fatta** in `rooms/test_room.tscn`, su richiesta dell'utente. Asticella: «un gioco dall'ambientazione memorabile» |
| B | Task 3-6: attacchi, combattimento, Minion, corazzato | **Fatta**, in attesa della prova dell'utente (STOP a fine Task 6) |
| C | Task 7-9: salvataggio, stanze collegate, oggetti | Da fare |
| D | Task 10-15: asset, schermate, sei stanze, boss, giro completo | Da fare |

Si lavora nella cartella principale, sul branch `poc-metroidvania`. `main` contiene solo la base. Non c'è un remoto e non si pubblica nulla.

**Messaggio da incollare nella nuova chat**, una fase per chat:

```text
Leggi docs/superpowers/plans/2026-12-29-poc-metroidvania.md e la spec collegata.
Esegui la fase B (Task 3-6) in questa sessione, con superpowers:executing-plans,
sul branch poc-metroidvania. Fermati allo STOP di fine fase per la mia prova.
```

**Il diario** `.superpowers/sdd/2026-12-29-poc-metroidvania/progress.md` segna i Task 1 e 2 come completi. È ignorato da git: se manca, valgono questa tabella e `git log`.

### Cosa c'è già e si riusa

| Pezzo | A cosa serve |
|---|---|
| `Hero` (`hero/hero.gd`) | Corsa e salto; `facing`, `control_enabled`, `visual`. Gruppo `hero`. Le sue mesh hanno `layers = 3` e `KeyLight` illumina solo il livello 2 |
| `SideCamera` (`hero/side_camera.gd`) | `target`, `bounds: Rect2`, `snap()`, `view_rect()`. Inquadra 21 × 11,8 unità, da 2,9 sotto a 8,9 sopra i piedi dell'eroe |
| `CharacterVisual` (`visual/character_visual.gd`) | `model`, `set_base(anim, speed)`, `play_action(anim, duration, upper_body)`, `stop_action()`, `is_action_playing()`, `attach(slot, scene)`, `clear(slot)`, `set_facing(dir)`, `flash()`, `static library()` |
| `TerrainBlock` (`world/terrain_block.tscn`) | `cells` (celle da 2 unità), `style` GRASS o DUNGEON, `grass_density`. Origine in alto a sinistra, profondità da z = -3 a z = 1. L'aspetto si genera da solo |
| `world/scenery/backdrop.tscn` | Cielo, sole, luci, lago, colosso che segue l'eroe, spada gigante |
| `ForestLayer`, `Shore`, `Ridge` | Fasce di alberi e cespugli, riva, colline |
| `fireflies.tscn`, `falling_leaves.tscn`, `torch.tscn`, `window_light.tscn` | Lucciole, foglie, torce tremolanti, lame di sole |
| `AmbienceZone` (`world/scenery/ambience_zone.gd`) | Cambia l'aria quando l'eroe entra. Va collegata a `WorldEnvironment`, `Fill` e `Sun` del Backdrop |
| `world/scenery/materials/` | `colossus_eyes.tres` è l'azzurro degli occhi, da usare anche per il boss |
| `Hit`, `Health`, `Hurtbox`, `Hitbox` (`core/`) | Colpi e vita. Il livello di collisione di `Hurtbox` si imposta nella scena |
| `Hero`, combattimento | `has_sword`, `has_hammer`, `take_hit`, `push_from`, `bounce`, `freeze`, `is_alive()`. Spada in mano, martello sulla schiena. `health.reset()` lo rimette in piedi |
| `Enemy`, `Minion`, `Armored` (`enemies/`) | Un nuovo mostro eredita `enemy.tscn` e scrive `_think()`. La larghezza del contatto è la costante `HALF_WIDTH`: per il boss ingrandito va resa regolabile |
| `CharacterVisual.set_guard(on)` | Scudo davanti al corpo, sotto ogni altra azione. Clip `Guard` e `Block` in `attacks.glb` |
| `visual/fx/` | `slash`, `dust`, `sparks`, `glint`, `Flung.throw()`. **Ogni effetto nuovo va aggiunto a `warmup.gd`**, altrimenti la prima volta il gioco fa uno scatto |
| `assets/props/hammer.glb`, `heart.glb` | Martello (approvato dall'utente) e cuore, da `tools/blender/make_props.py` |
| `rooms/test_room.gd` | Vita a schermo e ripartenza, solo per la stanza di prova: sparisce con i Task 8 e 9 |
| `TestCase` (`tests/test_case.gd`) | `check(ok, msg)`, `eq(got, want, msg)`, `frames(n)`. Il runner esegue ogni metodo `test_*` con un'istanza nuova |

### Comandi

```bash
tools/test.sh                 # tutti i test: oggi 82 ok, 0 fail
tools/test.sh hero            # solo i file di test che contengono "hero"
tools/shot.sh res://rooms/test_room.tscn /tmp/a.png 12 6     # immagine con telecamera fissa in x=12, y=6
tools/look.sh res://rooms/test_room.tscn /tmp/b 37,0 70,2    # porta l'eroe in quei punti, telecamera del gioco
tools/act.sh res://rooms/test_room.tscn /tmp/c.png 72,0 sword 4,8,12   # un'azione, istante per istante
tools/fps.sh res://rooms/test_room.tscn 40,0 74,0            # fotogrammi al secondo a 3024x1890
tools/routes.sh               # fa percorrere all'eroe le piante di tools/rooms/layouts.json
source tools/env.sh           # definisce $GODOT e $BLENDER
```

`tools/rooms/scene_writer.py` scrive scene `.tscn` da Python; `make_test_room.py` è l'esempio completo di come è composta la stanza di prova. Servono per la **prima versione** di una stanza: rilanciarli cancella i ritocchi fatti nell'editor.

### Decisioni già prese

- **Editor aperto:** Godot può riscrivere `project.godot`. Prima dei Task 7, 8 e 11, che lo modificano, chiedere all'utente di chiudere l'editor. Non chiudere mai i suoi programmi.
- **Interpolazione della fisica attiva:** dopo ogni spostamento istantaneo dell'eroe chiamare `reset_physics_interpolation()` e `camera.snap()`, altrimenti si vede una scia.
- **Niente `Jump_Start`:** la clip comincia con un piegamento che farebbe sembrare in ritardo il salto.
- **I file di test girano in parallelo** in processi diversi: non devono condividere file su disco.
- **Terreno generato da codice**, non da Blender.
- **La telecamera è stata alzata dopo l'approvazione della fisica** (`HEIGHT_OFFSET` da 2 a 3) per mostrare cielo e lago. L'utente è avvisato; se la trova scomoda, si riabbassa.
- **Difetto minore rimandato:** la visiera del cavaliere entra di poco nei muri.

### Trappole incontrate

- **Sotto il livello del lago si vede il cielo capovolto**, cioè il riflesso. Dove la telecamera scende sotto y = 0 serve un fondale: un `TerrainBlock` in z = -3,2 con la cima a y = -0,9, più largo della stanza di almeno 2 unità per lato. Provato nella grotta del Bosco.
- **La nebbia del sole attraversa i tetti** e colora di arancione gli interni. `AmbienceZone` la spegne: ogni interno ne ha una.
- **Un gradino a meno di 8 unità da un vuoto è una trappola:** chi salta dal gradino atterra nel vuoto.
- **Lo scheletro non restituisce la posa modificata** da un `SkeletonModifier3D`: nei test si legge con un `BoneAttachment3D`.
- **Le immagini possono restare in attesa** se la finestra di Godot è coperta. Se dopo 20 secondi non c'è il file, chiudere quel processo e rilanciare.
- **Godot riscrive i file `.import`** delle texture KayKit la prima volta che finiscono su un modello 3D. È normale: si salvano nel commit.
- **`unregister_class` alla chiusura di Blender** è un messaggio innocuo; conta il codice d'uscita.

---

## Global Constraints

- Il progetto Godot è quello già creato dall'utente nella cartella principale. Si modifica, non si ricrea.
- I modelli KayKit si usano direttamente dalle loro cartelle, solo in formato glTF/GLB; modelli e texture non si modificano. In `assets/` va solo ciò che creiamo noi.
- **I valori di movimento di `Hero` non si cambiano**: velocità 8,5, spinta 21, gravità 50 in salita e 75 in discesa.
- Movimento solo sul piano X/Y: ogni corpo mobile ha `axis_lock_linear_z = true` e `z = 0`.
- Griglia di 2 unità. Un salto pieno supera un gradino di 4 unità e un vuoto di 6. Salti obbligati: gradini fino a 3 e vuoti fino a 5; vuoto di 4 se si sale di 2. Niente doppio salto.
- Vita in mezzi cuori: eroe 6 punti, 8 con il cuore extra. Un colpo toglie 1 punto, quelli del boss 2.
- Spada 1 danno, martello 2 danni solo a terra, salto in testa 1 danno.
- **Colori:** rosso acceso solo per mantello, chiome di brace e stendardi. Azzurro acceso solo per gli occhi del colosso e del boss; quelli degli altri mostri sono arancio.
- **Leggibilità:** nessuna decorazione copre eroe, nemici o piattaforme. Eroe, armi e nemici hanno `layers = 3`, così la luce dell'eroe li stacca dallo sfondo.
- Testi a schermo in italiano; nomi di file, classi e funzioni in inglese.
- Nessuna dipendenza esterna, nessun audio.
- 60 fotogrammi al secondo sul Mac dell'utente a 3024×1890: `tools/fps.sh` mai sotto 75 di media, fotogramma peggiore sotto 16,7 ms. Oggi: 105-141.

**Livelli di collisione:** 1 mondo, 2 eroe, 3 nemici, 4 hurtbox eroe, 5 hurtbox nemici e massi, 6 trigger. Eroe e nemici non si bloccano fisicamente.

**A ogni task:** test scritto prima e visto fallire; `tools/test.sh` completo verde prima del commit; per ciò che si vede, immagini guardate davvero, non solo generate.

## Review Focus

1. **Testa e contatto nello stesso istante** (o due Minion affiancati): vince il salto, nessun danno all'eroe. → Task 5
2. **Colpo o seconda uscita durante la dissolvenza:** un solo cambio stanza e nessun danno. → Task 8
3. **Stanza rinominata a mano dopo un salvataggio:** si riparte dalla Radura con i progressi intatti. → Task 8
4. **Stanza avviata da sola nell'editor (F6):** funziona e non tocca il salvataggio vero. → Task 8
5. **Caduta nel vuoto con l'ultimo mezzo cuore:** una sola morte, ripartenza dal checkpoint. → Task 8

## File da creare

| Percorso | Responsabilità |
|---|---|
| `core/hit.gd`, `health.gd`, `hitbox.gd`, `hurtbox.gd` | Colpi e vita, comuni a tutti |
| `core/game_state.gd`, `core/room_manager.gd` | Autoload: progressi e salvataggio; cambio stanza, eroe, dissolvenza |
| `visual/fx/*.tscn` | Effetti brevi: scia, polvere, scintille |
| `enemies/enemy.gd`, `minion.*`, `armored.*`, `boss.*`, `shockwave.*` | Base comune e un mostro per scena |
| `world/room.gd`, `room_entry.gd`, `room_exit.*`, `kill_zone.*` | Stanza, collegamenti, cadute |
| `world/pickup.*`, `breakable_rock.*`, `gate.*`, `checkpoint.*`, `heart_drop.*` | Oggetti del mondo |
| `ui/theme.tres`, `hud.*`, `title.*`, `pause.*`, `ending.*` | Interfaccia |
| `rooms/radura`, `bosco`, `passo`, `d1`, `d2`, `d3` (`.tscn`) | Le sei stanze |
| `assets/animations/attacks.glb`, `assets/props/*.glb` | Asset creati in Blender |
| `tools/blender/*.py` | Script che li rigenerano |

---

## Fase A: movimento (fatta)

### Task 1: Progetto, test e movimento dell'eroe

- [x] Completo, commit `f205fbe`. Test: `test_hero_move.gd`, `test_side_camera.gd`.

### Task 2: Cavaliere animato

- [x] Completo, commit `45d0493`. Test: `test_character_visual.gd`. Ambientazione: commit `3fac6ef`, test `test_scenery.gd`.

---

## Fase B: combattimento

### Task 3: Animazioni di attacco in Blender

**Files:**
- Create: `tools/blender/make_attacks.py`, `assets/animations/attacks.glb`
- Modify: `visual/character_visual.gd` (terza voce in `LIBRARIES`)
- Test: `tests/test_attack_clips.gd`

**Interfaces — Produces:** tre clip in `CharacterVisual.library()`. L'impatto è una frazione della durata.

| Clip | Durata | Impatto | Movimento |
|---|---|---|---|
| `Attack_Sword` | 0,35 s | 0,35 | fendente orizzontale rapido, braccio destro |
| `Attack_Hammer` | 0,70 s | 0,55 | due mani sopra la testa, colpo a terra |
| `Attack_Warrior` | 1,00 s | 0,60 | caricamento lento e ben visibile, poi ascia dall'alto |

**Pose chiave**, espresse in ciò che si deve vedere di lato:

| Clip | Inizio | Caricamento | Impatto | Fine |
|---|---|---|---|---|
| `Attack_Sword` | posa di riposo | 20%: busto girato indietro, mano destra dietro la spalla | mano davanti all'altezza del petto, braccio teso | 60%: mano oltre il fianco opposto, poi riposo |
| `Attack_Hammer` | riposo | 30%: mani unite sopra e dietro la testa, busto inarcato | mani davanti sotto i fianchi, busto piegato in avanti | ferma fino all'80%, poi riposo |
| `Attack_Warrior` | riposo | 15-50%: ascia alta dietro la testa, **ferma**, busto inarcato | mano davanti all'altezza delle ginocchia | ferma fino all'85%, poi riposo |

- [x] **Step 1:** Scrivere i test. La posizione delle ossa si legge con un `AnimationPlayer` portato all'istante voluto con `seek(t, true)`.

```gdscript
func test_clips_exist_with_length():   # 0.35, 0.70, 1.00; tolleranza 0.02
func test_tracks_match_characters():   # nessuna traccia punta a un osso mancante in Knight, Skeleton_Warrior
func test_hand_is_forward_at_impact(): # per ogni clip, all'impatto: handslot.r ha z > 0.5 rispetto a hips
func test_hammer_goes_from_high_to_low():
	# Attack_Hammer: y di handslot.r al 30% > y di head; all'impatto < y di hips + 0.3
func test_warrior_windup_is_held():
	# Attack_Warrior: tra il 20% e il 50% handslot.r resta sopra head e si sposta meno di 0.15
```

- [x] **Step 2:** `tools/test.sh attack_clips` → fallisce: le clip non esistono.
- [x] **Step 3:** Scrivere lo script. **Ricetta verificata** (tre clip in un solo GLB, durate esatte):
  1. `read_factory_settings(use_empty=True)`, `render.fps = 60`, importare `Knight.glb`, eliminare le mesh e tutte le azioni importate;
  2. per ogni clip: nuova azione, chiavi con `rotation_mode = 'QUATERNION'` su `spine`, `chest`, `head`, `upperarm`, `lowerarm` e `wrist` dei due lati, poi una traccia NLA con il nome della clip;
  3. `export_scene.gltf(export_format='GLB', export_animations=True, export_animation_mode='NLA_TRACKS')`.

  Le pose si definiscono in una tabella `clip → istante → osso → gradi`. Lancio: `$BLENDER -b --python-exit-code 1 --python tools/blender/make_attacks.py -- KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb assets/animations/attacks.glb`. Se nella sessione c'è mcp-for-blender si può usare per rifinire le pose, ma lo script resta la fonte.
- [x] **Step 4:** `tools/test.sh attack_clips` → `5 ok, 0 fail`.
- [x] **Step 5:** Immagini di ogni clip a inizio, caricamento, impatto e fine, di lato, con `sword_1handed`, `axe_2handed` e `Skeleton_Axe` in mano. Correggere arti che attraversano il corpo e pose illeggibili: **la sagoma deve bastare a capire quale attacco è**.
- [x] **Step 6:** Commit `feat: animazioni di attacco`.

### Task 4: Colpi, vita e attacchi dell'eroe

**Files:**
- Create: `core/hit.gd`, `health.gd`, `hitbox.gd`, `hurtbox.gd`, `visual/fx/slash.tscn`, `visual/fx/dust.tscn`
- Modify: `hero/hero.gd`, `hero/hero.tscn`, `hero/side_camera.gd`
- Test: `tests/test_combat.gd`

**Interfaces — Produces:**
- `class_name Hit extends RefCounted`: `enum Type { SWORD, HAMMER, STOMP, ENEMY }`, `enum Result { IGNORED, BLOCKED, HURT }`, `_init(damage: int, type: Type, source_x: float)`
- `class_name Health extends Node`: `@export var max_points: int`, `points: int`, segnali `changed(points: int, max_points: int)` e `died()`, `damage(n: int)`, `heal(n: int)`, `reset()`. `died` parte una volta sola fino a `reset()`.
- `class_name Hurtbox extends Area3D`: `@export var target: Node`, `receive(hit: Hit) -> Hit.Result`, che chiama `target.take_hit(hit)`
- `class_name Hitbox extends Area3D`: `activate(damage: int, type: Hit.Type, seconds: float)`, `deactivate()`, segnale `landed(result: Hit.Result, target: Node)`. Finché è attiva guarda `get_overlapping_areas()` a ogni passo di fisica e colpisce ogni bersaglio una volta sola: così prende anche chi era già dentro.
- `Hero`: `health: Health`, `has_sword: bool`, `has_hammer: bool`, `take_hit(hit) -> Hit.Result`, `is_invulnerable() -> bool`, `set_invulnerable(seconds: float)`, `bounce()` (velocità verticale 14), `freeze(seconds: float)`, segnale `died()`
- `SideCamera.shake(strength: float, seconds: float)`

- [x] **Step 1:** Scrivere i test, con un bersaglio finto che registra i colpi.

```gdscript
func test_sword_hits_once_for_1():       # un attacco: 1 colpo, danno 1, tipo SWORD
func test_hits_target_already_inside():  # bersaglio già sovrapposto quando la spada si attiva: 1 colpo
func test_no_sword_no_attack():          # has_sword = false: 0 colpi
func test_sword_works_in_air():
func test_hammer_hits_for_2():
func test_hammer_not_in_air():
func test_mashing_never_overlaps():      # J e K premuti a ogni frame per 60 frame: mai due hitbox attive insieme
func test_hurt_then_invulnerable_1s():
	eq(hero.take_hit(e), Hit.Result.HURT, "primo"); eq(hero.take_hit(e), Hit.Result.IGNORED, "subito dopo")
	await frames(61); eq(hero.take_hit(e), Hit.Result.HURT, "dopo 1 s")
func test_knockback_away_from_source():  # source_x a destra: l'eroe si sposta a sinistra
func test_died_emitted_once():
func test_weapon_is_lit_like_hero():     # ogni mesh in handslot.r ha layers == 3
func test_shake_ends_where_it_started(): # dopo la durata, la telecamera è dove sarebbe senza scossa
```

- [x] **Step 2:** `tools/test.sh combat` → fallisce.
- [x] **Step 3:** Implementare con questi valori.

| | Spada | Martello |
|---|---|---|
| Durata | 0,35 s | 0,70 s |
| Attiva da / a | 0,08 / 0,20 s | 0,35 / 0,50 s |
| Area davanti all'eroe | 1,8 × 1,6 | 2,2 × 2,4 |
| Animazione | `Attack_Sword`, solo parte alta: si usa correndo e in aria | `Attack_Hammer`, corpo intero: l'eroe si ferma |
| In mano | `sword_1handed` | `axe_2handed`, segnaposto fino al Task 10 |

  Colpo subito: spinta 7 orizzontale e 8 verticale, comandi sospesi 0,2 s, `Hit_A`, lampo bianco, poi il modello lampeggia per la durata dell'invulnerabilità. In mano resta l'ultima arma usata; la spada se nessuna.
- [x] **Step 4:** Dare peso ai colpi. Spada: scia ad arco di 0,12 s, `freeze` di 0,04 s sui colpi andati a segno. Martello: polvere a terra, scossa 0,15 per 0,2 s, `freeze` di 0,07 s. `freeze` sospende solo eroe e bersaglio: `Engine.time_scale` non si tocca, perché renderebbe i test instabili.
- [x] **Step 5:** `tools/test.sh` → tutto passa. Immagini di spada e martello all'impatto.
- [x] **Step 6:** Commit `feat: colpi, vita e attacchi`.

### Task 5: Minion e salto in testa

**Files:**
- Create: `enemies/enemy.gd`, `minion.gd` + `.tscn`, `world/heart_drop.gd` + `.tscn`, `world/scenery/materials/enemy_eyes.tres`
- Modify: `rooms/test_room.tscn`
- Test: `tests/test_minion.gd`

**Interfaces:**
- Consumes: tutto il Task 4.
- Produces: `class_name Enemy extends CharacterBody3D`:
  - `@export var defeat_flag: String` (vuoto = ritorna a ogni ingresso), `@export var contact_damage := 1`, `@export var drop_chance := 0.25`, `@export var zone_half_width := 0.0` (distanza massima dal punto di partenza; 0 = nessun limite), `@export var body_height := 2.2`
  - `health: Health`, `visual: CharacterVisual`, segnale `defeated()`, `take_hit(hit) -> Hit.Result` (sovrascrivibile), `top_y() -> float`, `patrol(speed: float)` (si gira a bordi, muri e fine zona), `freeze(seconds: float)`

**Regola del salto in testa:** vale quando l'eroe sta scendendo e i suoi piedi sono sopra il 60% dell'altezza del nemico. Il nemico riceve `Hit(1, STOMP)`, l'eroe rimbalza e ha 0,15 s di immunità al contatto, qualunque sia il risultato. La valuta un solo punto del codice, `Enemy`, prima del danno da contatto.

- [x] **Step 1:** Scrivere i test.

```gdscript
func test_turns_at_edge_and_wall():         # 600 frame su piattaforma di 8 unità: mai caduto, direzione cambiata almeno 2 volte
func test_stays_in_zone():                  # zone_half_width = 3: mai oltre 3 unità dalla partenza
func test_stomp_kills_and_bounces():        # 1 vita: muore, hero.velocity.y > 10, vita eroe invariata
func test_stomp_at_max_fall_speed():        # eroe che cade da 12 unità: è comunque un salto in testa
func test_side_contact_hurts_hero():        # eroe a terra: -1 punto, Minion vivo
func test_stomp_wins_over_contact():        # Review Focus 1: due Minion affiancati, l'eroe cade in mezzo: 0 danni
func test_sword_kills():
func test_drop_heals_one_point():           # drop_chance = 1.0, eroe a 3 punti: raccoglie, 4
func test_dead_enemy_does_not_hurt():       # contatto durante l'animazione di morte: 0 danni
```

- [x] **Step 2:** `tools/test.sh minion` → fallisce.
- [x] **Step 3:** Implementare. `Skeleton_Minion` (alto 2,2), vita 1, velocità 2,5, `Walking_A`. Alla morte `Death_A` e polvere, sparisce dopo 1 s. Le mesh `*_Eyes` usano `enemy_eyes.tres`: arancio acceso, non illuminato, così al buio si vedono prima gli occhi e poi il mostro. Il cuore lasciato cade a terra, pulsa e sparisce dopo 8 s.
- [x] **Step 4:** `tools/test.sh` → tutto passa. Aggiungere due Minion in `test_room`, uno nel bosco e uno nella cripta (x = 24 e x = 60), e guardare le immagini: si distinguono dallo sfondo in entrambi.
- [x] **Step 5:** Commit `feat: Minion e salto in testa`.

### Task 6: Corazzato

**Files:**
- Create: `enemies/armored.gd` + `.tscn`, `visual/fx/sparks.tscn`
- Modify: `rooms/test_room.tscn`
- Test: `tests/test_armored.gd`

**Interfaces — Produces:** `class_name Armored extends Enemy`: `shield_up: bool`, segnale `shield_broken()`, metodo sovrascrivibile `on_shield_broken()`, `attack_impact_seconds: float`. `zone_half_width` predefinito 6.

- [x] **Step 1:** Scrivere i test.

```gdscript
func test_shield_blocks_sword_and_stomp_from_both_sides():
	for x in [-1.0, 1.0]:
		eq(a.take_hit(Hit.new(1, Hit.Type.SWORD, x)), Hit.Result.BLOCKED, "spada")
		eq(a.take_hit(Hit.new(1, Hit.Type.STOMP, x)), Hit.Result.BLOCKED, "salto")
	eq(a.health.points, 4, "vita intatta")
func test_hammer_breaks_shield_without_damage():  # BLOCKED, shield_up == false, vita 4
func test_after_break_sword_and_stomp_hurt():     # spada e salto: vita 2
func test_blocked_stomp_bounces_hero_unhurt():
func test_blocked_sword_pushes_hero_back():       # l'eroe arretra tra 0.7 e 1.3 unità
func test_attack_is_telegraphed():                # dall'inizio di Attack_Warrior al primo danno passano almeno 0,55 s
func test_attack_can_be_dodged():                 # eroe che si allontana durante il caricamento: 0 danni
func test_never_leaves_zone():                    # eroe fuori zona per 600 frame: resta entro zone_half_width
```

- [x] **Step 2:** `tools/test.sh armored` → fallisce.
- [x] **Step 3:** Implementare. `Skeleton_Warrior`, `Skeleton_Shield_Large_A` in `handslot.l`, `Skeleton_Axe` in `handslot.r`, vita 4, velocità 2. Comportamento: con l'eroe in zona lo guarda e avanza; entro 2,5 unità attacca; poi 1 s di pausa; senza eroe torna al centro. Il verso si fissa all'inizio del caricamento. Ascia attiva da 0,58 a 0,72 s, area 2,4 × 2,2. Ascia e contatto: 1 punto.
- [x] **Step 4:** Rendere chiara la parata, perché è l'informazione su cui si regge il gioco: **colpo parato** = scintille sullo scudo, `freeze` di 0,05 s, eroe respinto di circa 1 unità, scudo che si alza; **rottura** = lo scudo vola via ad arco verso la telecamera, scossa 0,25, il corazzato barcolla 0,8 s (`Hit_B`).
- [x] **Step 5:** `tools/test.sh` → tutto passa. Aggiungerlo a `test_room` a x = 74 (zona 3) e guardare le immagini di caricamento, parata e rottura.
- [x] **Step 6:** Commit `feat: corazzato con scudo`. Nella stanza di prova l'eroe parte con spada e martello.

> **STOP: prova dell'utente.** Il combattimento in `test_room`: la parata si capisce? Il martello pesa abbastanza?

---

## Fase C: mondo collegato

### Task 7: Stato di gioco e salvataggio

**Files:**
- Create: `core/game_state.gd` (autoload `GameState`)
- Modify: `project.godot`, `tests/run.gd`
- Test: `tests/test_game_state.gd`

**Interfaces — Produces:**
- `save_path := "user://save.json"`, `save_enabled := true`
- `new_game()`, `has_save() -> bool` (vero solo se il file è leggibile), `load_game() -> bool`, `save_game()`
- `has_flag(id: String) -> bool`, `set_flag(id: String)` (salva subito), segnale `flag_set(id: String)`
- `max_points() -> int` (6, oppure 8 con il flag `heart`)
- `checkpoint_room: String`, `checkpoint_entry: String`, `set_checkpoint(room: String, entry: String)` (salva subito)
- `deaths: int`, `play_time: float`
- Identificativi usati: `sword`, `hammer`, `heart`, `rock_bosco`, `rock_d2`, `passo_armored`, `boss`

- [ ] **Step 1:** In `tests/run.gd`, prima di ogni test: `GameState.save_path = "user://test_%d.json" % OS.get_process_id()` e `new_game()`; alla fine il file si cancella. **Senza questo i test sovrascriverebbero la partita vera dell'utente**, perché gli autoload sono attivi anche nei test.
- [ ] **Step 2:** Scrivere i test.

```gdscript
func test_round_trip():                      # flag, checkpoint, morti e tempo sopravvivono a save + load
func test_set_flag_saves_immediately():      # set_flag, poi nuova istanza + load_game: has_flag è vero
func test_missing_file():                    # has_save() e load_game() falsi, nessun errore
func test_corrupt_file_is_ignored():         # contenuti "", "{", "[]", "{\"flags\":3}": load_game() falso, new_game() funziona
func test_save_disabled_writes_nothing():
func test_max_points():                      # 6; dopo set_flag("heart"): 8
func test_runner_never_uses_real_save():     # GameState.save_path != "user://save.json"
```

- [ ] **Step 3:** `tools/test.sh game_state` → fallisce.
- [ ] **Step 4:** Implementare in JSON. Scrivere su file temporaneo e poi rinominare, così un'interruzione non rovina il salvataggio. `play_time` avanza solo durante il gioco, non in pausa o nei menu.
- [ ] **Step 5:** `tools/test.sh` → tutto passa. Commit `feat: stato di gioco e salvataggio`.

### Task 8: Stanze, uscite, morte e cadute

**Files:**
- Create: `core/room_manager.gd` (autoload `RoomManager`), `world/room.gd`, `room_entry.gd`, `room_exit.gd` + `.tscn`, `kill_zone.gd` + `.tscn`, `tests/fixtures/room_a.tscn`, `room_b.tscn`
- Modify: `hero/hero.gd`, `enemies/enemy.gd`, `project.godot`
- Test: `tests/test_rooms_flow.gd`

**Interfaces — Produces:**
- `class_name Room extends Node3D`: `@export var bounds: Rect2`, `entry(id: String) -> RoomEntry`
- `class_name RoomEntry extends Marker3D`: il nome del nodo è l'identificativo; `@export var facing := 1`
- `class_name RoomExit extends Area3D`: `@export_file("*.tscn") var target_room: String`, `@export var target_entry: String`, `@export var height := 12.0` (larga 1 unità)
- `RoomManager`: `var start_room := "res://rooms/radura.tscn"`, `const START_ENTRY := "start"`, `current_room: Room`, `hero: Hero`, `camera: SideCamera`, `transitioning: bool`, `go_to(room: String, entry: String)`, `respawn()`, `start_from_save()`, `adopt(room: Room)`, segnale `room_changed(room: Room)`
- `Hero.fall()`, `Hero.last_safe_position: Vector3`

- [ ] **Step 1:** Scrivere i test. Finché la Radura non esiste, usano `start_room` puntato a `room_a`.

```gdscript
func test_exit_moves_hero_to_entry():             # posizione e verso dell'ingresso di arrivo
func test_camera_is_on_hero_right_after_change(): # nessuno scivolamento: view_rect contiene l'eroe al primo frame
func test_only_one_world_environment():           # dopo il cambio, un solo WorldEnvironment nell'albero
func test_health_kept_between_rooms():
func test_enemies_return_unless_flagged():        # defeat_flag vuoto: torna; valorizzato e battuto: non torna
func test_death_respawns_full_health():           # deaths == 1, stanza del checkpoint, flag conservati
func test_fall_costs_one_and_returns_to_safe():   # 5 punti, posizione su terreno solido
func test_fall_with_last_point_is_one_death():    # Review Focus 5: 1 punto, caduta: deaths == 1
func test_second_exit_during_fade_ignored():      # Review Focus 2: due go_to consecutivi: room_changed una volta
func test_no_damage_during_fade():                # Review Focus 2
func test_missing_room_falls_back_to_start():     # Review Focus 3: checkpoint inesistente: stanza iniziale, flag conservati
func test_missing_entry_uses_first_entry():
func test_adopted_room_does_not_touch_save():     # Review Focus 4: file di salvataggio identico prima e dopo
```

- [ ] **Step 2:** `tools/test.sh rooms_flow` → fallisce.
- [ ] **Step 3:** Implementare `RoomManager`. Possiede una sola istanza di eroe, telecamera e velo nero, conservate tra le stanze. Cambio: velo in 0,15 s, si libera la vecchia stanza **prima** di aggiungere la nuova, eroe all'ingresso, `reset_physics_interpolation()`, `camera.bounds = room.bounds`, `camera.snap()`, velo via in 0,15 s. Durante il cambio comandi sospesi ed eroe invulnerabile.
- [ ] **Step 4:** Implementare il resto.
  - `Room._ready` chiama `RoomManager.adopt(self)` in differita se nessuno sta gestendo le stanze: `save_enabled = false`, eroe con spada e martello al primo ingresso.
  - `last_safe_position` si aggiorna ogni 0,2 s, solo con terreno sotto entrambi i lati a ±1 unità.
  - A ogni ingresso si allineano ai flag `has_sword`, `has_hammer` e vita massima. "Continua" e la ripartenza riempiono la vita.
  - Morte: `Death_A`, velo dopo 0,9 s, poi `respawn()`.
  - `Enemy`: con `defeat_flag` già impostato non compare; alla morte lo imposta.
- [ ] **Step 5:** `tools/test.sh` → tutto passa. Commit `feat: stanze collegate, morte e cadute`.

### Task 9: Oggetti del mondo e indicatori a schermo

**Files:**
- Create: `world/pickup.*`, `breakable_rock.*`, `gate.*`, `checkpoint.*`, `ui/theme.tres`, `ui/hud.*` (`.gd` + `.tscn`)
- Modify: `core/room_manager.gd` (possiede l'`Hud`)
- Test: `tests/test_world_objects.gd`

**Interfaces — Produces:**
- `Pickup`: `@export_enum("sword", "hammer", "heart") var item: String`, `@export var trigger_height := 4.0`; imposta il flag omonimo, applica l'effetto e mostra il suggerimento
- `BreakableRock`: `@export var flag: String`, `@export var cells: Vector2i`, `take_hit(hit)`. Origine in alto a sinistra, come `TerrainBlock`
- `Gate`: `@export var open_flag: String`, `open()`, `close()`, `is_open: bool`. Occupa 2 × 4 unità, origine in basso al centro
- `Checkpoint`: `@export var entry_id: String`
- `Hud`: `show_hint(text: String)`, visibile per 4 s

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_pickup_sets_flag_and_is_gone_on_return():
func test_pickup_cannot_be_jumped_over():      # corridoio alto 4: corsa e salto attraverso l'oggetto: raccolto
func test_heart_raises_max_and_heals():        # eroe a 3 punti: 8 su 8
func test_rock_ignores_sword_breaks_with_hammer():  # spada: BLOCKED; martello: flag impostato, passaggio libero
func test_broken_rock_stays_broken():
func test_gate_opens_on_flag():                # chiuso; set_flag: aperto; al rientro: già aperto
func test_checkpoint_saves_and_heals():        # punti al massimo, checkpoint_room e checkpoint_entry corretti
func test_hud_shows_half_hearts():             # 5 punti su 6: 2 pieni, 1 mezzo, 0 vuoti
```

- [ ] **Step 2:** `tools/test.sh world_objects` → fallisce.
- [ ] **Step 3:** Implementare la logica.
- [ ] **Step 4:** Curare l'aspetto.
  - **Spada:** piantata nel terreno come quella gigante nel lago, sotto una lama di luce (`light_shaft.gdshader`).
  - **Martello:** in `chest`, con il coperchio (`chest_lid`) che si apre.
  - **Cuore:** sospeso, pulsa.
  - **Checkpoint:** `column` con sopra `torch.tscn`; spento finché non lo si tocca, poi si accende con una vampata.
  - **Cancello:** segnaposto `wall_gated` largo 2 (scala x 0,5) fino al Task 10; si apre salendo di 4 in 0,8 s. Visto di lato, un cancello girato sarebbe solo una linea: deve restare **di fronte alla telecamera**.
  - **Masso:** segnaposto `Rock_3_A_Color1` scalato fino al Task 10. Con la spada fa scintille e trema.
  - **A schermo:** cuori e icone disegnati con `_draw`, senza immagini. `theme.tres` usa un `SystemFont`: Cochin, Baskerville, Georgia.
- [ ] **Step 5:** Suggerimenti: "Spada: premi J (X sul gamepad)", "Martello: premi K (Y sul gamepad)", "Un cuore in più!".
- [ ] **Step 6:** `tools/test.sh` → tutto passa. Immagini di ogni oggetto e degli indicatori con 5 punti su 6. Commit `feat: oggetti del mondo e indicatori`.

> **STOP: prova dell'utente**, breve. Le due stanze di prova collegate, con masso, cancello, checkpoint e morte: il passaggio è fluido?

---

## Fase D: aspetto e contenuti

### Task 10: Martello, masso e cancello in Blender

> Il martello è già fatto e in uso: restano masso, frammenti e cancello, da aggiungere a `make_props.py`.

**Files:**
- Create: `tools/blender/make_props.py`, `assets/props/{hammer,rock_block,rock_chunk,gate}.glb`
- Modify: `world/breakable_rock.*`, `world/gate.*`, `hero/hero.gd` (martello al posto dell'ascia)
- Test: `tests/test_props.gd`

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_rock_block_fits_cell():  # ingombro 2 × 2 × 2, tolleranza 0.15, origine in basso al centro
func test_gate_fits_opening():     # ingombro 2 × 4 × 1, tolleranza 0.1, origine in basso al centro
func test_hammer_size():           # lunghezza tra 1.6 e 2.0; impugnatura all'origine, come axe_2handed (da -0.43 a 1.29)
```

- [ ] **Step 2:** `tools/test.sh props` → fallisce.
- [ ] **Step 3:** Scrivere lo script: spigoli smussati, tinte piatte campionate dalle texture KayKit. `rock_block` nasce da `Rock_3_A_Color1`, con crepe visibili che lo distinguono dalle rocce decorative. `gate` è una grata di ferro con barre larghe e ben distanziate. Il martello ha la testa larga almeno 0,7, leggibile di lato.
- [ ] **Step 4:** Sostituire i segnaposto. Alla rottura del masso, 8 `rock_chunk` volano via e spariscono in 1 s.
- [ ] **Step 5:** `tools/test.sh` → tutto passa. Immagini del cavaliere con il martello accanto a un albero, una roccia e il cancello: devono sembrare della stessa famiglia. Commit `feat: martello, masso e cancello`.

### Task 11: Schermate

**Files:**
- Create: `ui/title.*`, `pause.*`, `ending.*` (`.gd` + `.tscn`)
- Modify: `project.godot` (scena principale: `ui/title.tscn`), `core/room_manager.gd` (`finish()`)
- Test: `tests/test_screens.gd`

**Interfaces — Produces:** `RoomManager.finish()`, che apre `Ending`; lo chiama il trigger oltre il cancello del Passo.

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_continue_hidden_without_valid_save():     # assente e corrotto
func test_new_game_asks_before_overwriting():       # con salvataggio: compare la conferma; "Annulla" non lo tocca
func test_pause_stops_game_and_time():
func test_pause_ignored_during_fade():
func test_ending_shows_stats():                     # 125 s, 3 morti, cuore trovato: "2:05", "3", "Sì"
func test_ending_restart_starts_new_game():         # flag vuoti, si parte dalla Radura
func test_every_screen_has_focus():                 # all'apertura un pulsante ha il fuoco: si usa senza mouse
```

- [ ] **Step 2:** `tools/test.sh screens` → fallisce.
- [ ] **Step 3:** Implementare, usabili solo da tastiera o solo da gamepad. **Titolo:** il `Backdrop` vero con il colosso, telecamera che scorre lentissima, titolo e pulsanti in basso a sinistra. **Pausa:** il gioco fermo e scurito, "Riprendi" e "Torna al titolo". **Finale:** lago e colosso, poi tempo, morti, cuore e "Ricomincia".
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Immagini delle tre schermate. Commit `feat: schermate`.

### Come si compone una stanza (Task 12-14)

**Le misure sotto sono provate:** `tools/routes.sh` ha fatto percorrere all'eroe vero ogni strada, nei due sensi e con tre anticipi di salto diversi. I dati stanno in `tools/rooms/layouts.json`. Se si sposta un blocco, si aggiorna il file e si rilancia.

- Blocchi: `nome (x, y) celle`, dove (x, y) è l'angolo in alto a sinistra. Uscite larghe 1 e alte quanto l'apertura: non si scavalcano.
- **Superficie:** `Backdrop`, `Shore`, `ForestLayer` come in `make_test_room.py`. Spostando il `Backdrop` in x si sceglie dove appare il colosso.
- **Dungeon:** pareti KayKit da 4 × 4 in z = -3,4, righe a y = 0, 4 e 8, da 2 unità prima a 2 dopo i limiti della stanza; una torcia ogni 8 unità circa; `window_light` davanti alle finestre. Sotto i vuoti, un fondale `DUNGEON` in z = -3,2. Una `AmbienceZone` grande quanto la stanza, con `seconds = 0.05`.
- **`KillZone`** a y = -7 per tutta la larghezza; nel Bosco non serve, perché nessun vuoto è mortale.
- **Ogni stanza ha un'immagine da ricordare**, indicata nella sua scheda. Va controllata per prima negli screenshot.

### Task 12: Radura, Bosco e Passo

**Files:**
- Create: `rooms/radura.tscn`, `bosco.tscn`, `passo.tscn`, `tests/route_bot.gd` (il percorso di `tools/routes.gd`, reso riusabile)
- Modify: `tools/routes.gd`
- Test: `tests/test_room_layouts.gd`, `tests/test_room_routes.gd`

**Radura** · limiti `Rect2(-2, -5, 60, 17)`
- Blocchi: MuroSx (-4, 12) 1×9 · A (-2, 0) 7×3 · B (16, 0) 9×3 · Arco (24, 12) 1×4, `DUNGEON` · C (38, 0) 11×3
- Vuoti di 4 a x = 12 e x = 34. Spada a x = 25, sotto l'arco alto 4: si passa per forza di lì.
- Minion a x = 46, zona 6.
- Ingressi: `start` (2, 0) →, `from_bosco` (54, 0) ←. Uscita x = 57,5 → Bosco `from_radura`.
- **Da ricordare:** prendi la spada e, pochi passi dopo, quella gigante si staglia davanti al sole mentre il colosso entra in scena da destra. `Backdrop` a x = +40 (visto in prova a x = 30).

**Bosco** · limiti `Rect2(-2, -12, 56, 26)`
- Blocchi: A (-4, 0) 9×6 · ScalaAlta (14, -2) 1×5 · ScalaBassa (16, -5) 1×3 · Grotta (18, -8) 11×2 · Roccia (38, -2) 9×5 · B (19, 0) 18×1 · GradinoMensola (32, 3) 2×2 · Mensola (38, 6) 6×1 · Tetto (40, 12) 5×1 · ChiusuraDx (48, 10) 1×3
- Fondale: (-6, -0,9) 32×8 in z = -3,2, senza erba.
- Checkpoint a x = 8. Minion a x = 26 (zona 5), x = 44 (zona 4) e nella grotta a x = 27 (zona 4).
- Cuore a (45, 6), chiuso da `rock_bosco` in (40, 10) 1×2. Si vede dal percorso basso.
- Ingressi: `from_radura` (2, 0) →, `checkpoint` (8, 0) →, `from_d3` (11, 0) →, `from_passo` (50, 0) ←, `from_d1` (33, -8) ←. Uscite: x = -1,5 → Radura; x = 53,5 → Passo; (36,5, -8) alta 6, in un portale di cripta con due torce → D1.
- **Da ricordare:** dietro il cuore, nella camera sospesa, si affaccia il volto del colosso. `Backdrop` a x = 0.

**Passo** · limiti `Rect2(-2, -5, 44, 17)`
- Blocchi: Suolo (-4, 0) 25×3 · Gradino (8, 2) 2×1 · Architrave (30, 12) 1×4, `DUNGEON`
- Corazzato a x = 22, zona 6, `defeat_flag = "passo_armored"`. Cancello a x = 31, `open_flag` uguale. Trigger finale a x = 38.
- Ingresso `from_bosco` (2, 0) →. Uscita x = -1,5 → Bosco `from_passo`.
- **Da ricordare:** il corazzato in controluce e, dietro di lui, il colosso che eclissa il sole. `Backdrop` a x = -17. Alberi quasi assenti, rovine e stendardi strappati.

- [ ] **Step 1:** Scrivere i test sulle stanze esistenti; i Task 13 e 14 li estendono.

```gdscript
# test_room_layouts.gd
func test_every_exit_leads_to_real_entry():
func test_exits_are_two_way():               # A→B implica B→A; unica eccezione D3→Bosco (from_d3)
func test_entries_are_safe():                # terreno entro 1 unità sotto, almeno 2 unità da ogni uscita e 5 da ogni nemico
func test_blockers_have_no_gap():            # sopra e sotto ogni masso e cancello, spazio libero < 0.5
func test_room_covers_camera():              # bounds almeno 22 × 12 unità
func test_kill_zone_under_every_gap():       # sotto ogni vuoto senza fondo e per tutta la larghezza
func test_everything_on_plane():             # nemici, oggetti e ingressi con z == 0
func test_foreground_is_low():               # decorazioni con z > 2: alte al massimo 1 unità sopra il terreno vicino
func test_no_upside_down_sky():              # dove la telecamera può scendere sotto y = 0 c'è un fondale in z = -3,2
# test_room_routes.gd
func test_every_route_is_walkable():         # strade di layouts.json nelle stanze vere, senza nemici, passaggi aperti
func test_closed_gate_and_rock_stop_the_hero():  # 900 frame di corsa e salti: mai oltre il Passo né nella camera del cuore
```

- [ ] **Step 2:** `tools/test.sh room_` → fallisce.
- [ ] **Step 3:** Comporre le tre stanze con un generatore per ciascuna in `tools/rooms/`, a partire da `make_test_room.py`.
- [ ] **Step 4:** `tools/test.sh` → tutto passa.
- [ ] **Step 5:** `tools/look.sh` ogni 10 unità in ogni stanza. Controllare: l'immagine da ricordare c'è; nulla copre il piano di gioco; i bordi dei vuoti si leggono. Poi `tools/fps.sh` in tre punti per stanza.
- [ ] **Step 6:** Commit `feat: stanze di superficie`.

> **STOP: prova dell'utente.** La superficie: è il mondo che vuole? Da qui in poi le stanze sono sue da ritoccare nell'editor: i generatori non si rilanciano più senza chiedere.

### Task 13: Dungeon D1 e D2

**Files:**
- Create: `rooms/d1.tscn`, `d2.tscn`
- Modify: `tests/test_room_layouts.gd`, `tests/test_room_routes.gd`

**D1** · limiti `Rect2(-2, -5, 56, 17)`
- Blocchi, tutti `DUNGEON`: G1 (-4, 0) 6×3 · G2 (13, 0) 5×3 · G3 (27, 2) 4×4 · G4 (39, 0) 9×3 · Volta (-4, 13) 31×1
- Vuoti di 5, 4 (salendo di 2) e 4. Minion a x = 19 (zona 3), x = 31 (zona 3) e x = 44 (zona 4).
- Ingressi: `from_bosco` (2, 0) →, `from_d2` (50, 0) ←. Uscite: x = -1,5 → Bosco `from_d1`; x = 53,5 → D2 `from_d1`.
- **Da ricordare:** nel buio, tre coppie di occhi arancio accese prima che si vedano i mostri.

**D2** · limiti `Rect2(-2, -5, 44, 17)`
- Blocchi, tutti `DUNGEON`: Suolo (-4, 0) 25×3 · Volta (-4, 13) 25×1 · Architrave (18, 12) 3×4
- Forziere col martello a x = 10. `rock_d2` in (20, 4) 1×2. Checkpoint a x = 30. Nessun nemico.
- Ingressi: `from_d1` (2, 0) →, `checkpoint` (30, 0) →, `from_d3` (38, 0) ←. Uscite: x = -1,5 → D1 `from_d2`; x = 41,5 → D3 `from_d2`.
- **Da ricordare:** il forziere in un'unica, grande lama di tramonto, in una sala altrimenti buia.

- [ ] **Step 1:** Estendere i test a D1 e D2 e aggiungere `test_d2_order()`: lungo x, martello < masso < checkpoint < uscita verso D3.
- [ ] **Step 2:** `tools/test.sh room_` → fallisce.
- [ ] **Step 3:** Comporre le stanze. Muri, pilastri e stendardi sullo sfondo.
- [ ] **Step 4:** `tools/test.sh` → tutto passa, tranne il collegamento verso D3, che resta in attesa del Task 14 ed è saltato esplicitamente.
- [ ] **Step 5:** `tools/look.sh` ogni 10 unità: bordi e vuoti si vedono chiaramente anche al buio. `tools/fps.sh`: gli interni sono la parte più pesante. Commit `feat: dungeon D1 e D2`.

### Task 14: Boss e D3

**Files:**
- Create: `enemies/boss.gd` + `.tscn`, `shockwave.gd` + `.tscn`, `rooms/d3.tscn`, `rooms/boss_arena.gd`
- Modify: `tests/test_room_layouts.gd`, `tests/test_room_routes.gd`
- Test: `tests/test_boss.gd`

**Interfaces:**
- Consumes: `Armored`, `Gate`, `SideCamera.shake`.
- Produces: `class_name Boss extends Armored`: `active: bool`, `STUN_SECONDS := 4.0`. `defeat_flag = "boss"`, vita 8, 2 punti di danno per ogni attacco e per il contatto, scala 1,8.

**D3** · limiti `Rect2(-2, -5, 34, 17)`
- Blocchi, tutti `DUNGEON`: Suolo (-4, 0) 20×3 · Volta (-4, 13) 20×1 · ArchitraveSx (3, 12) 1×4 · ArchitraveDx (27, 12) 1×4
- Cancelli a x = 4 (aperto all'arrivo) e x = 28 (chiuso, `open_flag = "boss"`). Lo scontro inizia quando l'eroe supera x = 8. Boss a x = 22.
- Ingresso `from_d2` (1,5, 0) →. Uscite: x = -1,5 → D2 `from_d3`; x = 31,5 → Bosco `from_d3`.
- **Da ricordare:** la parete di fondo è crollata tra x = 9 e x = 21, da y = 4 in su, e il colosso guarda lo scontro con gli stessi occhi del boss. `Backdrop` a x = -32 (visto in prova).

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_invulnerable_with_shield():           # spada e salto: BLOCKED, vita 8
func test_hammer_stuns_4s_then_shield_returns():# vulnerabile a 3,9 s; a 4,1 s shield_up è vero
func test_takes_damage_only_while_stunned():
func test_alternates_slash_and_slam():          # quattro attacchi: fendente, onda, fendente, onda
func test_shockwave_can_be_jumped():            # eroe a terra: -2; eroe in salto sopra l'onda: 0
func test_arena_closes_then_opens_shortcut():   # ingresso chiuso durante lo scontro; alla morte: ingresso e scorciatoia aperti
func test_death_resets_fight():                 # morte dell'eroe: riparte da D2, il boss ha 8 punti
func test_defeated_boss_does_not_return():      # rientro: niente boss, scorciatoia aperta
```

- [ ] **Step 2:** `tools/test.sh boss` → fallisce.
- [ ] **Step 3:** Implementare. `Skeleton_Warrior` con `Skeleton_Shield_Large_A` e `axe_2handed`, occhi `colossus_eyes.tres`. Fendente: `Attack_Warrior` in 1,1 s. Colpo a terra: `Attack_Hammer` in 1,3 s, scossa 0,3, e un'onda alta 1 unità che va verso l'eroe a velocità 9. Pausa tra gli attacchi: 1,2 s. Stordito: `Hit_B`, poi `Idle_B`, occhi spenti e stelle sopra la testa.
- [ ] **Step 4:** Curare ingresso e fine. Ingresso: il cancello cade, gli occhi si accendono nel buio, poi il boss si alza (`Spawn_Ground`); 1,5 s in tutto, comandi attivi. Morte: `Death_A` lenta, gli occhi si spengono per ultimi, la scorciatoia si apre.
- [ ] **Step 5:** Togliere l'eccezione del Task 13. `tools/test.sh` → tutto passa, senza test saltati.
- [ ] **Step 6:** Immagini di ingresso, fendente, onda, stordimento e arena aperta. Commit `feat: boss e D3`.

### Task 15: Giro completo

**Files:**
- Create: `tests/test_full_loop.gd`, `README.md`
- Modify: valori e stanze dove la prova lo richiede

- [ ] **Step 1:** Scrivere i test di progressione, che caricano le stanze vere e usano colpi veri.

```gdscript
func test_loop_from_new_game_to_ending():
	# spada → Bosco → Passo → indietro → D1 → D2 martello e masso → Bosco → Passo → corazzato → finale, spostandosi con go_to
func test_without_hammer_nothing_opens():      # spada e salto su corazzato e massi: nessun flag nuovo
func test_quit_and_continue_at_every_flag():   # per ogni flag: nuovo GameState, load_game, stanza coerente con il flag
```

- [ ] **Step 2:** Eseguirli e correggere ciò che non funziona, finché `tools/test.sh` passa.
- [ ] **Step 3:** Giocare davvero il giro da "Nuova partita" al finale con la finestra aperta, senza spostarsi con `go_to`; ripeterlo passando dal boss e raccogliendo il cuore. Annotare la durata: obiettivo 8-10 minuti alla prima partita.
- [ ] **Step 4:** `tools/fps.sh` in ogni stanza, con i nemici: rispettare la soglia in Global Constraints. Se manca margine, ridurre prima nebbia volumetrica e SSAO in `twilight.tres`, poi le luci delle torce.
- [ ] **Step 5:** `README.md`: come avviare il gioco, comandi, come aggiungere una stanza e un mostro, come rigenerare gli asset, crediti KayKit.
- [ ] **Step 6:** Revisione finale di tutto il branch, come previsto da executing-plans. Commit `feat: giro completo della POC`.

> **STOP: prova dell'utente** e, se possibile, di una persona che non conosce il gioco, con le tre domande della sezione 12 della spec. L'esito decide se e come espandere.

---

## Proposte da confermare con l'utente

Non bloccano nulla e non vanno realizzate senza il suo sì.

1. **Nome del gioco**, da chiedere prima del Task 11. Proposta: "Il tramonto eterno". Senza risposta, il titolo usa questo.
2. **Il finale fa tramontare il sole.** Superato il Passo, il sole fermo da cent'anni scende davvero, escono le stelle e il colosso chiude gli occhi. Richiede di rendere variabile `SUN_DIR` in `dusk.gdshaderinc` e la luce del `Backdrop`.
