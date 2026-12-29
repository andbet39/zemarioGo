# POC metroidvania 2.5D: piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** un giro completo giocabile in 6 stanze: trovi la spada, il corazzato ti ferma, trovi il martello nel dungeon, torni e lo batti.

**Architecture:** ogni stanza è una scena Godot composta con pezzi riutilizzabili e ritoccabile nell'editor. Due autoload, `GameState` (progressi e salvataggio) e `RoomManager` (cambio stanza), tengono insieme il gioco. Ogni colpo è un oggetto `Hit` con un tipo, e chi lo riceve decide come reagire.

**Tech Stack:** Godot 4.7.2, GDScript, fisica Jolt, Blender 5.2.2 da riga di comando, pacchetti KayKit in glTF/GLB.

**Spec:** `docs/superpowers/specs/2026-12-29-poc-metroidvania-design.md`

## Global Constraints

- Il progetto Godot è quello già creato dall'utente nella cartella principale. Si modifica, non si ricrea.
- I modelli KayKit si usano direttamente dalle loro cartelle, solo in formato glTF/GLB; i file dei pacchetti non si modificano. In `assets/` va solo ciò che creiamo noi.
- Se l'editor è aperto, `project.godot` può essere sovrascritto: prima di modificarlo chiedere all'utente di chiudere l'editor, poi farglielo riaprire.
- Movimento solo sul piano X/Y: ogni corpo mobile ha `axis_lock_linear_z = true` e `z = 0`.
- Griglia di 2 unità. Un salto pieno supera un gradino di 4 unità e un vuoto di 6. Niente doppio salto.
- Vita in mezzi cuori: eroe 6 punti, 8 con il cuore extra. Un colpo toglie 1 punto, quelli del boss 2.
- Spada 1 danno, martello 2 danni solo a terra, salto in testa 1 danno.
- Testi a schermo in italiano; nomi di file, classi e funzioni in inglese.
- Nessuna dipendenza esterna, nessun audio.
- 60 fotogrammi al secondo sul Mac dell'utente.

**Comandi usati ovunque**

```bash
export GODOT=/Users/andrea.terzani/Downloads/Godot.app/Contents/MacOS/Godot
export BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
tools/test.sh            # tutti i test
tools/test.sh hero       # solo i file di test che contengono "hero"
tools/shot.sh res://rooms/bosco.tscn out.png 12 6   # immagine centrata su x=12, y=6
```

**Fatti verificati prima di scrivere il piano**
- Le scene dei personaggi hanno percorso `Rig_Medium/Skeleton3D`; le librerie di animazione usano gli stessi percorsi e funzionano su tutti i personaggi senza conversione.
- Nessuna animazione importata è in ciclo: `Idle_A`, `Running_A`, `Walking_A`, `Jump_Idle` vanno messe in ciclo da codice.
- I modelli guardano verso +Z: `rotation.y = PI/2` li gira verso +X.
- Un'animazione creata con script in Blender ed esportata in GLB arriva in Godot con i percorsi corretti.
- Con velocità 8,5, spinta 21, gravità 50 in salita e 75 in discesa, e un corpo largo 0,8, il salto sale di 4,24 e copre 6,5 in orizzontale.
- `--headless --fixed-fps 60` esegue la fisica più veloce del tempo reale, con gli autoload attivi.

## Review Focus

1. **Testa e contatto nello stesso istante** (o due Minion affiancati): vince il salto, nessun danno all'eroe. → Task 5
2. **Colpo o seconda uscita durante la dissolvenza:** un solo cambio stanza e nessun danno. → Task 8
3. **Stanza rinominata a mano dopo un salvataggio:** si riparte dalla Radura con i progressi intatti. → Task 8
4. **Stanza avviata da sola nell'editor (F6):** funziona e non tocca il salvataggio vero. → Task 8
5. **Caduta nel vuoto con l'ultimo mezzo cuore:** una sola morte, ripartenza dal checkpoint. → Task 8

## Struttura dei file

| Percorso | Responsabilità |
|---|---|
| `core/hit.gd`, `health.gd`, `hitbox.gd`, `hurtbox.gd` | Colpi e vita, comuni a tutti |
| `core/game_state.gd` | Autoload: progressi e salvataggio |
| `core/room_manager.gd` | Autoload: cambio stanza, eroe, dissolvenza |
| `visual/character_visual.gd` | Modello, animazioni, oggetti in mano |
| `hero/hero.gd`, `hero.tscn`, `side_camera.gd` | Eroe e telecamera |
| `enemies/enemy.gd` | Base comune |
| `enemies/minion.*`, `armored.*`, `boss.*`, `shockwave.*` | Un mostro per scena |
| `world/terrain_block.*` | Piattaforma o muro ridimensionabile |
| `world/room.gd`, `room_entry.gd`, `room_exit.*` | Stanza e collegamenti |
| `world/pickup.*`, `breakable_rock.*`, `gate.*`, `checkpoint.*`, `kill_zone.*`, `heart_drop.*` | Oggetti del mondo |
| `ui/hud.*`, `title.*`, `pause.*`, `ending.*` | Interfaccia |
| `rooms/radura`, `bosco`, `passo`, `d1`, `d2`, `d3` (`.tscn`) | Le sei stanze |
| `assets/animations/`, `assets/props/` | Asset creati in Blender |
| `tests/` | Test |
| `tools/` | `test.sh`, `shot.sh`, `blender/*.py` |

**Livelli di collisione:** 1 mondo, 2 eroe, 3 nemici, 4 hurtbox eroe, 5 hurtbox nemici e massi, 6 trigger. Eroe e nemici non si bloccano fisicamente.

---

## Fase A: movimento

### Task 1: Progetto, test e movimento dell'eroe

**Files:**
- Modify: `.gitignore`, `project.godot`
- Create: `tools/test.sh`, `tools/shot.sh`, `tests/run.gd` + `.tscn`, `tests/test_case.gd`, `tests/shot.gd` + `.tscn`, `world/terrain_block.gd` + `.tscn`, `hero/hero.gd` + `.tscn`, `hero/side_camera.gd`, `rooms/test_room.tscn`
- Test: `tests/test_hero_move.gd`

**Interfaces — Produces:**
- `class_name TestCase extends Node`: `check(ok: bool, msg: String)`, `eq(got, want, msg: String)`, `frames(n: int)` (attesa di n passi di fisica). Il runner esegue ogni metodo `test_*`, anche asincrono, con un'istanza nuova per metodo, ed esce con 1 se qualcosa fallisce.
- `class_name TerrainBlock extends StaticBody3D` (`@tool`): `@export var cells: Vector2i`, `@export var style: Style` con `enum Style { GRASS, DUNGEON }`. Origine nell'angolo in alto a sinistra; profondità 4 unità, da z = -3 a z = 1 (il fronte vicino al piano di gioco non copre l'eroe).
- `class_name Hero extends CharacterBody3D`: `run_speed = 8.5`, `jump_speed = 21.0`, `gravity_up = 50.0`, `gravity_down = 75.0`, `max_fall = 30.0`, `coyote_time = 0.1`, `jump_buffer = 0.1`, `jump_cut = 0.45` (tutti `@export`); `facing: int` (1 o -1); `control_enabled: bool`.
- `class_name SideCamera extends Camera3D`: `target: Node3D`, `bounds: Rect2`, `snap()`. Campo visivo 30°, distanza 22.
- Azioni: `move_left`, `move_right`, `jump`, `sword`, `hammer`, `pause`, con i tasti e i pulsanti della sezione 5 della spec.

- [ ] **Step 1:** `git init`. Aggiungere a `.gitignore`: `.DS_Store`, `*.blend1`, `KayKit_*/**/fbx*/`, `KayKit_*/**/obj/` (i formati doppi che non usiamo). Primo commit con documenti, progetto e pacchetti.
- [ ] **Step 2:** Aggiungere a `project.godot` nome del gioco, finestra 1280×720 e azioni; Forward+, Jolt e `canvas_items` ci sono già. Creare il runner. `tools/test.sh` esegue `--headless --import`, poi `--headless --fixed-fps 60 --path . res://tests/run.tscn -- <filtro>`, e fallisce anche se l'output contiene `SCRIPT ERROR`.
- [ ] **Step 3:** Scrivere i test. `_floor(x, y, w)` e `_hero(x, y)` sono funzioni locali che creano terreno ed eroe.

```gdscript
func test_full_jump_clears_step_of_4():      # tasto tenuto
	check(await _jump_height(60) >= 4.1, "salto pieno")
func test_short_press_jumps_lower():         # tasto rilasciato dopo 3 frame
	check(await _jump_height(3) < 2.6, "salto breve")
func test_running_jump_clears_gap_of_6():
	check(await _run_and_jump_over(6.0), "vuoto da 6")
func test_cannot_clear_gap_of_8():
	check(not await _run_and_jump_over(8.0), "vuoto da 8")
func test_coyote_jump():                     # salto premuto 5 frame dopo il bordo: sale; 10 frame dopo: no
func test_jump_buffer():                     # premuto 5 frame prima di toccare terra: rimbalza; 10 frame prima: no
func test_stays_on_plane():                  # dopo 120 frame di corsa e salti: eq(hero.position.z, 0.0, "z")
func test_control_disabled_ignores_input():  # control_enabled = false: la x non cambia
```

- [ ] **Step 4:** `tools/test.sh hero_move` → fallisce perché `Hero` non esiste.
- [ ] **Step 5:** Implementare `TerrainBlock` (per ora una scatola colorata: verde o grigia), `Hero` con collisione a scatola 0,8 × 2,2 × 0,8, e `SideCamera`. In aria il controllo orizzontale è pieno; da fermo a piena velocità in circa 0,08 s.
- [ ] **Step 6:** `tools/test.sh hero_move` → `8 ok, 0 fail`.
- [ ] **Step 7:** Comporre `test_room.tscn`: pianura, gradini da 2 e 4, vuoti da 4 e 6, un soffitto basso. Impostarla come scena principale provvisoria.
- [ ] **Step 8:** `tools/shot.sh` su `test_room`; guardare l'immagine: eroe, piattaforme e bordi sono nell'inquadratura.
- [ ] **Step 9:** Commit `feat: movimento eroe e stanza di prova`.

### Task 2: Cavaliere animato

**Files:**
- Create: `visual/character_visual.gd`
- Modify: `hero/hero.gd`, `hero/hero.tscn`
- Test: `tests/test_character_visual.gd`

**Interfaces — Produces:** `class_name CharacterVisual extends Node3D`
- `@export var model: PackedScene`
- `set_base(anim: StringName, speed := 1.0)`: animazione di fondo in ciclo, con sfumatura di 0,1 s; solo clip elencate in `BASE_CLIPS`
- `stop_action()`, `is_action_playing() -> bool`
- `play_action(anim: StringName, duration: float, upper_body := false)`: la riproduce una volta, adattata alla durata richiesta. Con `upper_body` le gambe continuano l'animazione di fondo.
- `attach(slot: StringName, scene: PackedScene)` e `clear(slot)`, con slot `handslot.r` e `handslot.l`
- `set_facing(dir: int)`, `flash()`

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_all_characters_play_all_clips():
	# per Knight, Skeleton_Minion, Skeleton_Warrior: ogni clip delle due librerie esiste e nessuna traccia punta a un osso mancante
func test_loops_enabled():
	# Idle_A, Running_A, Walking_A, Jump_Idle hanno loop_mode == Animation.LOOP_LINEAR
func test_attach_puts_scene_on_bone():
	# dopo attach(&"handslot.r", spada) esiste un BoneAttachment3D con bone_name "handslot.r" e un figlio; clear lo rimuove
func test_facing():
	visual.set_facing(-1); await frames(15)
	check(visual.global_basis.z.x < -0.99, "guarda a sinistra")
```

- [ ] **Step 2:** `tools/test.sh character_visual` → fallisce.
- [ ] **Step 3:** Implementare con un `AnimationTree` creato da codice: un nodo di transizione per il fondo e un `OneShot` filtrato su `spine`, `chest`, `head` e braccia per le azioni della parte alta.
- [ ] **Step 4:** Collegare l'eroe: `Idle_A` fermo, `Running_A` in corsa, `Jump_Idle` in aria, `Jump_Land` all'atterraggio, senza mai ritardare i comandi.
- [ ] **Step 5:** `tools/test.sh` → tutto passa. Screenshot da fermo, in corsa e in salto.
- [ ] **Step 6:** Commit `feat: cavaliere animato`.

> **STOP: prova dell'utente.** L'utente gioca in `test_room`. Non si procede finché il salto non gli sembra piacevole. I valori si regolano negli `@export` di `Hero`; se cambia la portata del salto, si aggiornano i test del Task 1 e le misure in Global Constraints.

---

## Fase B: combattimento

### Task 3: Animazioni di attacco in Blender

**Files:**
- Create: `tools/blender/make_attacks.py`, `assets/animations/attacks.glb`
- Modify: `visual/character_visual.gd` (aggiunge la terza libreria)
- Test: `tests/test_attack_clips.gd`

**Interfaces — Produces:** le clip, con l'impatto alla frazione di durata indicata:

| Clip | Durata | Impatto | Movimento |
|---|---|---|---|
| `Attack_Sword` | 0,35 s | 0,35 | fendente orizzontale rapido, braccio destro |
| `Attack_Hammer` | 0,70 s | 0,55 | due mani sopra la testa, colpo a terra |
| `Attack_Warrior` | 1,00 s | 0,60 | caricamento lento e ben visibile, poi ascia dall'alto |

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_clips_exist_with_length():   # le tre durate, tolleranza 0.05
func test_hand_is_forward_at_impact(): # per ogni clip, all'impatto: handslot.r ha z > 0.5 rispetto a hips
func test_hammer_goes_from_high_to_low():
	# Attack_Hammer: y di handslot.r al 30% > y di head; all'impatto < y di hips + 0.3
```

- [ ] **Step 2:** `tools/test.sh attack_clips` → fallisce.
- [ ] **Step 3:** Scrivere lo script: importa `Knight.glb`, elimina le mesh, crea le tre azioni con chiavi su busto, testa e braccia, esporta in GLB. Si lancia con `$BLENDER -b --python-exit-code 1 --python tools/blender/make_attacks.py -- <Knight.glb> <attacks.glb>`. Se nella sessione c'è mcp-for-blender, si può usare per rifinire le pose, ma lo script resta la fonte.
- [ ] **Step 4:** `tools/test.sh attack_clips` → passa.
- [ ] **Step 5:** Screenshot di ogni clip a inizio, caricamento, impatto e fine, di lato, con spada o ascia in mano. Correggere arti che attraversano il corpo e pose illeggibili.
- [ ] **Step 6:** Commit `feat: animazioni di attacco`.

### Task 4: Colpi, vita e attacchi dell'eroe

**Files:**
- Create: `core/hit.gd`, `health.gd`, `hitbox.gd`, `hurtbox.gd`
- Modify: `hero/hero.gd`, `hero.tscn`
- Test: `tests/test_combat.gd`

**Interfaces — Produces:**
- `class_name Hit extends RefCounted`: `enum Type { SWORD, HAMMER, STOMP, ENEMY }`, `enum Result { IGNORED, BLOCKED, HURT }`, `_init(damage: int, type: Type, source_x: float)`
- `class_name Health extends Node`: `@export var max_points: int`, `points: int`, segnali `changed(points: int, max_points: int)` e `died()`, `damage(n: int)`, `heal(n: int)`, `reset()`. `died` parte una volta sola.
- `class_name Hurtbox extends Area3D`: `@export var target: Node`, `receive(hit: Hit) -> Hit.Result`, che chiama `target.take_hit(hit)`
- `class_name Hitbox extends Area3D`: `activate(damage: int, type: Hit.Type, seconds: float)`, `deactivate()`, segnale `landed(result: Hit.Result, target: Node)`. Colpisce ogni bersaglio una volta per attivazione.
- `Hero`: `has_sword: bool`, `has_hammer: bool`, `take_hit(hit) -> Hit.Result`, `is_invulnerable() -> bool`, `set_invulnerable(seconds: float)`, `bounce()` (velocità verticale 14), segnale `died()`

- [ ] **Step 1:** Scrivere i test, con un bersaglio finto che registra i colpi.

```gdscript
func test_sword_hits_once_for_1():       # un attacco: 1 colpo, danno 1, tipo SWORD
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
```

- [ ] **Step 2:** `tools/test.sh combat` → fallisce.
- [ ] **Step 3:** Implementare. Spada: durata 0,35 s, attiva da 0,08 a 0,20, area 1,8 × 1,6 davanti all'eroe, si può usare correndo. Martello: durata 0,70 s, attivo da 0,35 a 0,50, area 2,2 × 2,4, l'eroe si ferma. Spinta subita: 7 orizzontale, 8 verticale, comandi sospesi per 0,2 s. Durante l'invulnerabilità il modello lampeggia. In mano: `sword_1handed`; per il martello, `axe_2handed` come segnaposto fino al Task 10.
- [ ] **Step 4:** `tools/test.sh` → tutto passa.
- [ ] **Step 5:** Commit `feat: colpi, vita e attacchi`.

### Task 5: Minion e salto in testa

**Files:**
- Create: `enemies/enemy.gd`, `minion.gd` + `.tscn`, `world/heart_drop.gd` + `.tscn`
- Modify: `rooms/test_room.tscn`
- Test: `tests/test_minion.gd`

**Interfaces:**
- Consumes: tutto il Task 4.
- Produces: `class_name Enemy extends CharacterBody3D`: `@export var defeat_flag: String` (vuoto = ritorna a ogni ingresso), `@export var contact_damage := 1`, `@export var drop_chance := 0.25`, `health: Health`, segnale `defeated()`, `take_hit(hit) -> Hit.Result` (sovrascrivibile), `top_y() -> float`, `patrol(speed: float)` (si gira a bordi e muri).

**Regola del salto in testa:** vale quando l'eroe sta scendendo e i suoi piedi sono sopra il 60% dell'altezza del nemico. Il nemico riceve `Hit(1, STOMP)`, l'eroe rimbalza e ha 0,15 s di immunità al contatto, qualunque sia il risultato. La valuta un solo punto del codice, `Enemy`, prima del danno da contatto.

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_turns_at_edge_and_wall():         # 600 frame su piattaforma di 8 unità: mai caduto, direzione cambiata almeno 2 volte
func test_stomp_kills_and_bounces():        # 1 vita: muore, hero.velocity.y > 10, vita eroe invariata
func test_side_contact_hurts_hero():        # eroe a terra: -1 punto, Minion vivo
func test_stomp_wins_over_contact():        # Review Focus 1: due Minion affiancati, l'eroe cade in mezzo: 0 danni
func test_sword_kills():
func test_drop_heals_one_point():           # drop_chance = 1.0, eroe a 3 punti: raccoglie, 4
func test_dead_enemy_does_not_hurt():       # contatto durante l'animazione di morte: 0 danni
```

- [ ] **Step 2:** `tools/test.sh minion` → fallisce.
- [ ] **Step 3:** Implementare. Minion: `Skeleton_Minion`, vita 1, velocità 2,5, `Walking_A`; alla morte `Death_A`, poi sparisce dopo 1 s.
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Aggiungere due Minion in `test_room` e fare uno screenshot.
- [ ] **Step 5:** Commit `feat: Minion e salto in testa`.

### Task 6: Corazzato

**Files:**
- Create: `enemies/armored.gd` + `.tscn`
- Modify: `rooms/test_room.tscn`
- Test: `tests/test_armored.gd`

**Interfaces — Produces:** `class_name Armored extends Enemy`: `shield_up: bool`, `@export var zone_half_width := 6.0`, segnale `shield_broken()`, metodo sovrascrivibile `on_shield_broken()`.

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_shield_blocks_sword_and_stomp_from_both_sides():
	for x in [-1.0, 1.0]:
		eq(a.take_hit(Hit.new(1, Hit.Type.SWORD, x)), Hit.Result.BLOCKED, "spada")
		eq(a.take_hit(Hit.new(1, Hit.Type.STOMP, x)), Hit.Result.BLOCKED, "salto")
	eq(a.health.points, 4, "vita intatta")
func test_hammer_breaks_shield_without_damage():  # BLOCKED, shield_up == false, vita 4
func test_after_break_sword_and_stomp_hurt():     # spada e salto: vita 2
func test_blocked_stomp_bounces_hero_unhurt():
func test_attack_is_telegraphed():                # dall'inizio di Attack_Warrior al primo danno passano almeno 0,55 s
func test_never_leaves_zone():                    # eroe fuori zona per 600 frame: resta entro zone_half_width
```

- [ ] **Step 2:** `tools/test.sh armored` → fallisce.
- [ ] **Step 3:** Implementare. `Skeleton_Warrior`, `Skeleton_Shield_Large_A`, `Skeleton_Axe`, vita 4, velocità 2; attacca quando l'eroe è entro 2,5 unità, con 1 s di pausa tra gli attacchi. Colpo parato: scintille, 0,05 s di fermo immagine, l'eroe arretra di circa 1 unità. Rottura: lo scudo vola via e il corazzato barcolla per 0,8 s (`Hit_B`). Danno di ascia e contatto: 1 punto.
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Aggiungerlo a `test_room`; screenshot del caricamento e della parata.
- [ ] **Step 5:** Commit `feat: corazzato con scudo`.

> **STOP: prova dell'utente.** Il combattimento in `test_room`: la parata si capisce? Il martello pesa abbastanza?

---

## Fase C: mondo collegato

### Task 7: Stato di gioco e salvataggio

**Files:**
- Create: `core/game_state.gd` (autoload `GameState`)
- Test: `tests/test_game_state.gd`

**Interfaces — Produces:**
- `save_path := "user://save.json"`, `save_enabled := true`
- `new_game()`, `has_save() -> bool` (vero solo se il file è leggibile), `load_game() -> bool`, `save_game()`
- `has_flag(id: String) -> bool`, `set_flag(id: String)` (salva subito), segnale `flag_set(id: String)`
- `max_points() -> int` (6, oppure 8 con il flag `heart`)
- `checkpoint_room: String`, `checkpoint_entry: String`, `set_checkpoint(room: String, entry: String)` (salva subito)
- `deaths: int`, `play_time: float`
- Identificativi usati: `sword`, `hammer`, `heart`, `rock_bosco`, `rock_d2`, `passo_armored`, `boss`

- [ ] **Step 1:** Scrivere i test, con `save_path` su un file temporaneo diverso per ogni processo (i file di test girano in parallelo).

```gdscript
func test_round_trip():                      # flag, checkpoint, morti e tempo sopravvivono a save + load
func test_set_flag_saves_immediately():      # set_flag, poi nuova istanza + load_game: has_flag è vero
func test_missing_file():                    # has_save() e load_game() falsi, nessun errore
func test_corrupt_file_is_ignored():         # contenuti "", "{", "[]", "{\"flags\":3}": load_game() falso, new_game() funziona
func test_save_disabled_writes_nothing():
func test_max_points():                      # 6; dopo set_flag("heart"): 8
```

- [ ] **Step 2:** `tools/test.sh game_state` → fallisce.
- [ ] **Step 3:** Implementare in JSON. Scrivere su file temporaneo e poi rinominare, così un'interruzione non rovina il salvataggio. `play_time` avanza solo durante il gioco, non in pausa o nei menu.
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Commit `feat: stato di gioco e salvataggio`.

### Task 8: Stanze, uscite, morte e cadute

**Files:**
- Create: `core/room_manager.gd` (autoload `RoomManager`), `world/room.gd`, `room_entry.gd`, `room_exit.gd` + `.tscn`, `kill_zone.gd` + `.tscn`, `tests/fixtures/room_a.tscn`, `room_b.tscn`
- Modify: `hero/hero.gd`
- Test: `tests/test_rooms_flow.gd`

**Interfaces — Produces:**
- `class_name Room extends Node3D`: `@export var bounds: Rect2`, `@export var dark := false`, `entry(id: String) -> RoomEntry`
- `class_name RoomEntry extends Marker3D`: il nome del nodo è l'identificativo; `@export var facing := 1`
- `class_name RoomExit extends Area3D`: `@export_file("*.tscn") var target_room: String`, `@export var target_entry: String`
- `RoomManager`: `START_ROOM := "res://rooms/radura.tscn"`, `START_ENTRY := "start"`, `current_room: Room`, `hero: Hero`, `transitioning: bool`, `go_to(room: String, entry: String)`, `respawn()`, `start_from_save()`, `adopt(room: Room)`, segnale `room_changed(room: Room)`
- `Hero.fall()`, `Hero.last_safe_position: Vector3`

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_exit_moves_hero_to_entry():             # posizione e verso dell'ingresso di arrivo
func test_health_kept_between_rooms():
func test_enemies_return_unless_flagged():        # defeat_flag vuoto: torna; valorizzato e battuto: non torna
func test_death_respawns_full_health():           # deaths == 1, stanza del checkpoint, flag conservati
func test_fall_costs_one_and_returns_to_safe():   # 5 punti, posizione su terreno solido
func test_fall_with_last_point_is_one_death():    # Review Focus 5: 1 punto, caduta: deaths == 1
func test_second_exit_during_fade_ignored():      # Review Focus 2: due go_to consecutivi: room_changed una volta
func test_no_damage_during_fade():                # Review Focus 2
func test_missing_room_falls_back_to_start():     # Review Focus 3: checkpoint inesistente: radura, flag conservati
func test_missing_entry_uses_first_entry():
func test_adopted_room_does_not_touch_save():     # Review Focus 4: file di salvataggio identico prima e dopo
```

Finché la Radura non esiste, il test usa `START_ROOM` puntato a `room_a`: dichiararlo `var`, non `const`.

- [ ] **Step 2:** `tools/test.sh rooms_flow` → fallisce.
- [ ] **Step 3:** Implementare. Dissolvenza totale 0,3 s, con comandi sospesi ed eroe invulnerabile. L'eroe è una sola istanza, conservata tra le stanze. `Room._ready` chiama `adopt(self)` se nessuno sta gestendo le stanze: disattiva il salvataggio e crea l'eroe con spada e martello. `last_safe_position` si aggiorna ogni 0,2 s, solo con terreno sotto entrambi i lati a ±1 unità. A ogni ingresso `RoomManager` allinea `has_sword`, `has_hammer` e la vita massima dell'eroe ai flag di `GameState`. "Continua" e la ripartenza dopo la morte riempiono la vita. In `Enemy`: se `defeat_flag` è già impostato il nemico non compare; alla morte lo imposta.
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Commit `feat: stanze collegate, morte e cadute`.

### Task 9: Oggetti del mondo e indicatori a schermo

**Files:**
- Create: `world/pickup.*`, `breakable_rock.*`, `gate.*`, `checkpoint.*`, `ui/hud.*` (`.gd` + `.tscn`)
- Test: `tests/test_world_objects.gd`

**Interfaces — Produces:**
- `Pickup`: `@export_enum("sword", "hammer", "heart") var item: String`; imposta il flag omonimo, applica l'effetto e mostra il suggerimento
- `BreakableRock`: `@export var flag: String`, `@export var cells: Vector2i`, `take_hit(hit)`
- `Gate`: `@export var open_flag: String`, `open()`, `close()`, `is_open: bool`
- `Checkpoint`: `@export var entry_id: String`
- `Hud`: `show_hint(text: String)`, visibile per 4 s

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_pickup_sets_flag_and_is_gone_on_return():
func test_heart_raises_max_and_heals():        # eroe a 3 punti: 8 su 8
func test_rock_ignores_sword_breaks_with_hammer():  # spada: BLOCKED; martello: flag impostato, passaggio libero
func test_broken_rock_stays_broken():
func test_gate_opens_on_flag():                # chiuso; set_flag: aperto; al rientro: già aperto
func test_checkpoint_saves_and_heals():        # punti al massimo, checkpoint_room e checkpoint_entry corretti
func test_hud_shows_half_hearts():             # 5 punti su 6: 2 pieni, 1 mezzo, 0 vuoti
```

- [ ] **Step 2:** `tools/test.sh world_objects` → fallisce.
- [ ] **Step 3:** Implementare. Modelli: `chest` per il martello, `wall_gated` per il cancello, `torch_lit` con luce per il checkpoint. Suggerimenti: "Spada: premi J (X sul gamepad)" e "Martello: premi K (Y sul gamepad)". Per il cuore: "Un cuore in più!".
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Screenshot degli indicatori con 5 punti su 6. Commit `feat: oggetti del mondo e indicatori`.

---

## Fase D: aspetto e contenuti

### Task 10: Martello, terreno e masso in Blender

> **Già fatto dopo la fase A:** il terreno non viene da Blender ma è generato da `world/terrain_mesh.gd` (roccia con bordo erboso e muratura), con test in `tests/test_scenery.gd`. Dei passi sotto restano solo martello, masso e frammenti.

**Files:**
- Create: `tools/blender/make_props.py`, `assets/props/{hammer,grass_top,grass_body,grass_edge,grass_thin,rock_block,rock_chunk}.glb`
- Modify: `world/terrain_block.gd`, `breakable_rock.*`, `hero/hero.gd` (martello al posto dell'ascia)
- Test: `tests/test_props.gd`

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_props_fit_grid():        # pezzi del terreno e rock_block: ingombro 2 × 2 × 2 (grass_thin alto 0.5), tolleranza 0.1
func test_hammer_size():           # lunghezza tra 1.6 e 2.0, impugnatura all'origine
func test_block_mesh_matches_collision():  # cells (3, 2) nei due stili: ingombro visivo e collisione coincidono entro 0.15
```

- [ ] **Step 2:** `tools/test.sh props` → fallisce.
- [ ] **Step 3:** Scrivere lo script: spigoli smussati e tinte piatte campionate dalle texture KayKit, `rock_block` ricavato da `Rock_3_A_Color1`. Il martello ha la stessa impugnatura di `axe_2handed`.
- [ ] **Step 4:** In `TerrainBlock` sostituire la scatola con i pezzi, ripetuti con `MultiMeshInstance3D`. Stile `DUNGEON`: `floor_tile_small` sopra e `floor_foundation_front` davanti. L'anteprima si aggiorna nell'editor quando cambia `cells`.
- [ ] **Step 5:** `tools/test.sh` → tutto passa. Screenshot di `test_room` nei due stili e del cavaliere con il martello, accanto a un albero e a una roccia KayKit: devono sembrare della stessa famiglia. Commit `feat: asset mancanti`.

### Task 11: Schermate

**Files:**
- Create: `ui/title.*`, `pause.*`, `ending.*` (`.gd` + `.tscn`)
- Modify: `project.godot` (scena principale: `title.tscn`)
- Test: `tests/test_screens.gd`

- [ ] **Step 1:** Scrivere i test.

```gdscript
func test_continue_hidden_without_valid_save():     # assente e corrotto
func test_new_game_asks_before_overwriting():       # con salvataggio: compare la conferma; "Annulla" non lo tocca
func test_pause_stops_game_and_time():
func test_pause_ignored_during_fade():
func test_ending_shows_stats():                     # 125 s, 3 morti, cuore trovato: "2:05", "3", "Sì"
func test_ending_restart_starts_new_game():         # flag vuoti, si parte dalla Radura
```

- [ ] **Step 2:** `tools/test.sh screens` → fallisce.
- [ ] **Step 3:** Implementare, usabili solo da tastiera o solo da gamepad. Pausa: "Riprendi" e "Torna al titolo". `Ending` si apre con `RoomManager.finish()`, da aggiungere, chiamato dal trigger oltre il cancello del Passo.
- [ ] **Step 4:** `tools/test.sh` → tutto passa. Screenshot delle tre schermate. Commit `feat: schermate`.

### Task 12: Radura, Bosco e Passo

> **Scenografia pronta da riusare** (vedi `rooms/test_room.tscn`): `world/scenery/backdrop.tscn` (cielo, sole, lago, colosso, luci), `ForestLayer` per alberi e primo piano, `Shore`, `fireflies.tscn`, `falling_leaves.tscn`; per il dungeon `torch.tscn`, `window_light.tscn`, `AmbienceZone`. La direzione artistica è nella sezione 8 della spec.

**Files:**
- Create: `rooms/radura.tscn`, `bosco.tscn`, `passo.tscn`
- Test: `tests/test_room_layouts.gd`

| Stanza | Celle | Contenuto obbligato | Ingressi |
|---|---|---|---|
| Radura | 28 × 8 | due salti facili, spada a terra in un passaggio obbligato, poi 1 Minion | `start`, `from_bosco` |
| Bosco | 24 × 14 | checkpoint vicino all'ingresso, 3 Minion, cuore in alto dietro `rock_bosco` e visibile dal basso, ingresso del dungeon in basso | `from_radura`, `from_passo`, `from_d1`, `from_d3`, `checkpoint` |
| Passo | 20 × 7 | corazzato con `defeat_flag = "passo_armored"`, cancello con lo stesso flag, poi trigger finale | `from_bosco` |

- [ ] **Step 1:** Scrivere i test sulle stanze esistenti; il Task 13 e il 14 li estendono alle altre.

```gdscript
func test_every_exit_leads_to_real_entry():
func test_exits_are_two_way():               # A→B implica B→A; unica eccezione D3→Bosco (from_d3)
func test_entries_are_safe():                # terreno entro 1 unità sotto, almeno 2 unità da ogni uscita e 5 da ogni nemico
func test_blockers_have_no_gap():            # sopra e sotto ogni masso e cancello, spazio libero < 0.5
func test_room_covers_camera():              # bounds almeno 22 × 12 unità
func test_kill_zone_under_every_gap():      # sotto ogni vuoto e sotto tutta la larghezza di bounds
func test_everything_on_plane():             # nemici, oggetti e ingressi con z == 0
func test_foreground_is_low():               # decorazioni con z > 2: alte al massimo 1 unità sopra il terreno vicino
```

- [ ] **Step 2:** `tools/test.sh room_layouts` → fallisce.
- [ ] **Step 3:** Comporre le tre stanze con `TerrainBlock` e oggetti. Salti obbligati: gradini fino a 4 e vuoti fino a 5, per lasciare margine; 6 solo per percorsi facoltativi. Sfondo con alberi e rocce a z tra -4 e -14, luce calda, foschia leggera.
- [ ] **Step 4:** `tools/test.sh` → tutto passa.
- [ ] **Step 5:** Percorrere ogni stanza nei due sensi e fare screenshot a ogni schermata di larghezza. Controllare che nulla copra il piano di gioco e che il cuore si veda dal percorso basso del Bosco.
- [ ] **Step 6:** Commit `feat: stanze di superficie`.

### Task 13: Dungeon D1 e D2

**Files:**
- Create: `rooms/d1.tscn`, `d2.tscn`
- Modify: `tests/test_room_layouts.gd`

| Stanza | Celle | Contenuto obbligato | Ingressi |
|---|---|---|---|
| D1 | 26 × 8 | piattaforme con 3 vuoti, 3 Minion | `from_bosco`, `from_d2` |
| D2 | 20 × 7 | forziere con il martello, poi `rock_d2`, poi checkpoint, poi uscita | `from_d1`, `from_d3`, `checkpoint` |

- [ ] **Step 1:** Estendere i test a D1 e D2 e aggiungere `test_d2_order()`: lungo x, martello < masso < checkpoint < uscita verso D3.
- [ ] **Step 2:** `tools/test.sh room_layouts` → fallisce.
- [ ] **Step 3:** Comporre le stanze con `dark = true`: luce ambiente bassa e torce ogni 8 unità circa. Muri, pilastri e stendardi sullo sfondo.
- [ ] **Step 4:** `tools/test.sh` → tutto passa, tranne il collegamento verso D3, che resta in attesa del Task 14 ed è saltato esplicitamente.
- [ ] **Step 5:** Percorrerle nei due sensi; gli screenshot devono mostrare chiaramente bordi e vuoti anche al buio. Commit `feat: dungeon D1 e D2`.

### Task 14: Boss e D3

**Files:**
- Create: `enemies/boss.gd` + `.tscn`, `shockwave.gd` + `.tscn`, `rooms/d3.tscn`, `rooms/boss_arena.gd`
- Modify: `tests/test_room_layouts.gd`
- Test: `tests/test_boss.gd`

**Interfaces:**
- Consumes: `Armored`, `Gate`.
- Produces: `class_name Boss extends Armored`: `active: bool`, `STUN_SECONDS := 4.0`. `defeat_flag = "boss"`, vita 8, 2 punti di danno per ogni attacco e per il contatto, scala 1,8. D3: 14 × 7 celle, ingresso `from_d2`.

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
- [ ] **Step 3:** Implementare. Fendente: `Attack_Warrior` in 1,1 s. Colpo a terra: `Attack_Hammer` in 1,3 s, con un'onda alta 1 unità che va verso l'eroe a velocità 9. Pausa tra gli attacchi: 1,2 s. Stordito: `Hit_B`, poi `Idle_B`, con stelle sopra la testa. Lo scontro inizia quando l'eroe è a 6 unità dall'ingresso. Nell'arena, la scorciatoia porta a `bosco.tscn`, ingresso `from_d3`.
- [ ] **Step 4:** Togliere l'eccezione del Task 13. `tools/test.sh` → tutto passa, senza test saltati.
- [ ] **Step 5:** Screenshot di fendente, onda, stordimento e arena aperta. Commit `feat: boss e D3`.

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
- [ ] **Step 4:** Misurare i fotogrammi in ogni stanza con `--print-fps`: mai sotto 60.
- [ ] **Step 5:** `README.md`: come avviare il gioco, comandi, come aggiungere una stanza e un mostro, come rigenerare gli asset, crediti KayKit.
- [ ] **Step 6:** Commit `feat: giro completo della POC`.

> **STOP: prova dell'utente** e, se possibile, di una persona che non conosce il gioco, con le tre domande della sezione 12 della spec. L'esito decide se e come espandere.
