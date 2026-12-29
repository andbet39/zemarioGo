# La notte senza mattino: piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** dopo il finale con la notte il giocatore apre una mappa del regno, completa la missione del faro, libera il Mago e torna con lui nel vecchio mondo, senza che nessuno perda i progressi.

**Architecture:** le missioni sono gruppi di stanze normali, elencate in `Places`; la mappa e il menu di pausa leggono solo quell'elenco. L'eroe conserva movimento e vita, mentre armi, modello e icone passano a un `Character`. Fiamma, vento e bracieri di missione sono pezzi riutilizzabili. Il salvataggio resta un elenco di nomi, con versione, copia di riserva e campi sconosciuti conservati.

**Tech Stack:** Godot 4.7.2, GDScript, fisica Jolt, Blender 5.2.2 e Python per asset e stanze, KayKit in glTF/GLB.

**Spec:** `docs/superpowers/specs/2026-12-29-espansione-notte-design.md`

## Da dove si parte

- Verificato il 2026-12-29 su una copia: `tools/test.sh` dà **205 ok, 0 fail** in circa 20 secondi, e `make_rooms.py` ricrea le nove stanze identiche a quelle pubblicate.
- Si lavora sul branch `notte`, creato da `poc-metroidvania`. **Non si fa push e non si aggiorna `web/`** prima dell'ultimo STOP: quello è il gioco pubblicato.
- L'utente parla italiano e giudica il gioco. Agli **STOP** ci si ferma e si aspetta la sua prova.

| Fase | Task | Alla fine l'utente prova |
|---|---|---|
| A. Prova della notte | 1 | una stanza buia con la fiamma, su Mac e nel browser |
| B. Progressi al sicuro | 2-4 | esportare e importare la partita |
| C. Eroe, fiamma e vento | 5-7 | la fiamma e il vento in una stanza di prova |
| D. Il regno di notte | 8-10 | dal finale alla mappa |
| E. Salire al faro | 11-12 | Scogliera e Scala |
| F. Il Mago | 13-15 | guardiano, Mago e faro acceso |
| G. Ritorno e pubblicazione | 16-17 | la partita intera |

La fase B viene prima della C, diversamente dalla spec: così ogni progresso nuovo nasce già protetto.

## Global Constraints

- Nuove avventure si pubblicano senza far perdere i progressi a chi sta già giocando.
- I nomi pubblicati non si cambiano né si riusano: progressi, stanze, ingressi con braciere, faville. `config/name` resta `Il tramonto eterno`.
- Un salvataggio della POC si carica sempre. I conti del finale restano 18 faville e 2 cuori.
- Nessun tasto nuovo: `move_left`, `move_right`, `jump`, `sword`, `hammer`, `pause`. Tutto funziona anche con i tasti a schermo.
- Movimento e salto identici per tutti i personaggi. Misure dei livelli: gradino massimo 4, vuoto massimo 6.
- La fiamma non ha un tempo limite. Il vento non fa danno e non spinge. Dal punto in cui si spegne all'ultimo braciere acceso: 15 secondi al massimo.
- Rosso acceso solo per mantello, chiome e stendardi; azzurro acceso solo per gli occhi di colosso e Re. Fiamma, dardo e lume sono **ambra**.
- Testi in italiano, brevi. Tre iscrizioni in tutto nel faro, nessuna favilla.
- I pacchetti `KayKit_*` non si modificano. Ogni effetto nuovo va in `visual/fx/warmup.gd`, ogni suono in `tools/audio/make_audio.py`.
- `python3 tools/rooms/make_rooms.py` si lancia **sempre con il nome della stanza**: senza, riscrive tutto.
- Il codice segue lo stile esistente: GDScript tipizzato, commenti `##` in italiano.
- 60 fotogrammi al secondo sul Mac; nel browser non meno di oggi nelle stesse stanze.

## Review Focus

1. **Pagina vecchia rimasta nel browser** che apre un salvataggio più nuovo: i dati che non conosce restano nel file. (Task 3)
2. **Codice incollato male**, con spazi, tagliato o di altro genere: si rifiuta con un messaggio e la partita in corso resta com'era. (Task 4)
3. **Raffica durante il cambio stanza o il velo nero**: la fiamma non si spegne mentre non si può reagire. (Task 7)
4. **Nuova partita dopo aver giocato con il Mago**: si comincia con Arthur, senza armi. (Task 13)
5. **Gioco chiuso tra la resa del guardiano e l'accensione del faro**: rientrando la missione si può finire. (Task 15)

## Struttura dei file

| File | Responsabilità |
|---|---|
| `core/game_state.gd` (mod.) | Versione, copia di riserva, personaggio attivo, campi sconosciuti |
| `core/save_code.gd` | Partita ↔ codice da copiare |
| `core/places.gd` | Elenco dei luoghi e loro stato |
| `hero/characters/character.gd`, `arthur.gd`, `ambrosius.gd` | Modello, due azioni, armi e icone di ciascuno |
| `hero/dart.gd`, `hero/lume.gd` (+ `.tscn`) | Dardo e lume del Mago |
| `world/flame/carried_flame.gd`, `mission_brazier.gd`, `brazier_lock.gd`, `wind_zone.gd`, `beacon.gd` (+ `.tscn`) | Fiamma portata, bracieri, apertura del cancello, raffiche, faro |
| `world/hidden_slab.gd` (+ `.tscn`) | Piattaforma che esiste solo alla luce del lume |
| `world/scenery/window_tint.gd`, `far_beam.tscn` | Finestre lunari, fascio all'orizzonte |
| `enemies/keeper.gd` (+ `.tscn`), `rooms/keeper_arena.gd` | Guardiano e suo scontro |
| `ui/realm_map.gd`, `ui/dawn.gd` (+ `.tscn`) | Mappa del regno, le due righe dopo il finale |
| `rooms/faro_scogliera.tscn`, `faro_scala.tscn`, `faro_lanterna.tscn` | La missione |

**Progressi nuovi, definitivi una volta pubblicati:** `notte`, `mago`, `heart_lume`, `seen/<luogo>`, `faro/scogliera_a|b|c`, `faro/scala_1|2|3`, `faro/cancello`, `faro/lanterna`, `faro/guardiano`, `faro/acceso`. L'identificativo del Mago è `mago`: il nome Ambrosius è provvisorio e compare solo nei testi.

---

## Fase A. Prova della notte

### Task 1: Si gioca bene al buio? (usa e getta)

**Files:** solo sul branch `prova-notte`, che non si unisce. Modifica libera di `world/scenery/backdrop.gd` e `hero/hero.tscn`.

- [ ] **Step 1:** crea `notte` da `poc-metroidvania`, poi `prova-notte` da `notte`.
- [ ] **Step 2:** forza `night = 1.0` nelle stanze, con cielo calcolato una volta sola (`Sky.PROCESS_MODE_QUALITY`), e aggiungi accanto all'eroe una luce ambra: `OmniLight3D`, raggio 7, energia 2,5.
- [ ] **Step 3:** immagini di Bosco (8,0), (25,-8), (44,0) e della Cripta (32,0) con `tools/look.sh`. Guardale: eroe, nemici e bordi devono distinguersi a colpo d'occhio.
- [ ] **Step 4:** `tools/fps.sh` negli stessi punti, prima su `notte` e poi su `prova-notte`. Atteso: almeno 60 sul Mac.
- [ ] **Step 5:** `tools/web.sh --prova` e confronto della fluidità nel browser con la versione attuale.
- [ ] **Step 6:** annota in fondo a questo piano, sotto "Esito della prova", i valori scelti per luce dell'eroe, luce ambientale, luna e raggio della fiamma. Commit dell'annotazione su `notte`.

**STOP.** L'utente prova sul Mac e nel browser. Se non si legge bene si correggono i valori qui, prima di andare avanti.

---

## Direzione artistica

Richiesta dell'utente (29 dicembre 2026): asset nuovi e di grande effetto, luci da gioco di prima fascia. Vale per ogni task che mostra qualcosa.

**Idea guida:** il buio è blu e freddo, tutto ciò che è vivo è ambra. La luna disegna i bordi, la fiamma scopre i colori.

| Elemento | Come | Task |
|---|---|---|
| Luna sui bordi | `BACK_COLOR` in `dusk.gdshaderinc`, usato da `painted`, `foliage` e `light_shaft`: di notte i raggi dalle finestre diventano lunari | 8 |
| Via Lattea | nel cielo, solo di notte | 8 |
| Banchi di nebbia | `mist.gdshader`, tre veli dietro e uno davanti | 8, 11 |
| Fiamma viva | `flame.gdshader` su un rettangolo, si piega correndo; scintille, alone, luce con ombre (senza ombre nel browser) | 6 |
| Braciere dei serpenti | `sea_brazier` | 6 |
| Guardiano con il mantello | `cloak_statue`: è il riparo dal vento, si riconosce dalla sagoma | 7, 11 |
| Costa | `basalt`, `basalt_arch`, `wreck`, `sea_lantern`, con il loro riflesso nel mare | 11 |
| Torre | `faro_tower`, visibile da tutta la Scogliera: è la meta | 11 |
| Grande lente | `faro_lens`, al centro della Lanterna | 15 |
| Fascio del faro | `beam.gdshader`, luce che spazza la scena, bagliore quando punta chi guarda | 15 |

I pezzi della costa sono già in `tools/blender/make_faro.py`. Shader e fiamma della prova stanno sul branch `prova-notte`: si riportano nel task indicato, con le loro prove. Restano da modellare: interno della Scala, Mago e guardiano, mappa del regno.

La luna più forte (`ROOM_MOON`) vale solo nelle stanze: il finale conserva `NIGHT_SUN`.

## Fase B. Progressi al sicuro

### Task 2: Nomi pubblicati e salvataggi della POC congelati

**Files:**
- Create: `tools/published.gd`, `tools/published.sh`, `tests/fixtures/published.json`, `tests/fixtures/saves/v1_inizio.json`, `v1_meta.json`, `v1_dopo_il_re.json`, `v1_tutto.json`
- Modify: `tests/test_case.gd`
- Test: `tests/test_published.gd`

**Interfaces:**
- Produces: `published.json` = `{"flags": [String], "entries": {"<stanza>": [String]}}`; `PublishedNames.collect() -> Dictionary` (in `tools/published.gd`, `class_name PublishedNames`), stesso formato, letto dalle stanze di `rooms/` esclusa `test_room`.
- `TestCase` guadagna `install_save(file: String)` (copia un file di `tests/fixtures/saves/` in `GameState.save_path`), `write_save(text: String)` e `saved() -> Dictionary` (contenuto attuale del file).

- [ ] **Step 1:** scrivi `collect()`: progressi da `Ember.flag()`, `Pickup.flag` (se vuoto, `item`), `BreakableRock.flag`, `Enemy.defeat_flag`, più `boss` e `visited/<stanza>`; ingressi da ogni `RoomEntry`. `tools/published.sh` **aggiunge** i nomi nuovi al file e non ne toglie mai.
- [ ] **Step 2:** genera `published.json`. Atteso: 18 `ember/`, 9 `visited/`, `sword`, `hammer`, `heart`, `heart_cripta`, `rock_bosco`, `rock_d1`, `rock_d2`, `passo_armored`, `boss`.
- [ ] **Step 3:** crea i quattro salvataggi **con il codice attuale**, chiamando `GameState.set_flag`, `set_checkpoint` e `save_game`. Inizio: nessun progresso né braciere. Metà: `sword`, `hammer`, `rock_d2`, 5 faville, braciere di `d2`. Dopo il Re: più `boss` e `passo_armored`, braciere del Bosco. Tutto: tutti i nomi pubblicati.
- [ ] **Step 4:** scrivi le prove:

```gdscript
func test_no_published_name_disappears() -> void:
	var now := PublishedNames.collect()
	for id: String in _published().flags:
		check(id in now.flags, "sparito: " + id)
	for room: String in _published().entries:
		for entry: String in _published().entries[room]:
			check(entry in now.entries.get(room, []), "sparito l'ingresso %s/%s" % [room, entry])

func test_every_old_save_loads_whole() -> void:
	for file in DirAccess.get_files_at("res://tests/fixtures/saves"):
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/" + file))
		install_save(file)
		check(GameState.load_game(), file)
		for id: String in old.flags:
			check(GameState.has_flag(id), "%s ha perso %s" % [file, id])
		eq([GameState.checkpoint_room, GameState.deaths, GameState.play_time], [old.room, int(old.deaths), old.time], file)

func test_project_name_never_changes() -> void:
	eq(ProjectSettings.get_setting("application/config/name"), "Il tramonto eterno", "cartella dei salvataggi")
```

- [ ] **Step 5:** `tools/test.sh published` → `3 ok, 0 fail`. Poi rinomina per prova una favilla in una stanza, verifica che fallisca con `sparito: ember/…` e ripristina.
- [ ] **Step 6:** commit `test: nomi pubblicati e salvataggi della POC congelati`.

### Task 3: Salvataggio con versione e copia di riserva

**Files:**
- Modify: `core/game_state.gd`, `tests/run.gd` (`_reset` toglie anche `.bak`, `.v1`, `.rotto`), `ui/ending.gd` (`stats`)
- Test: `tests/test_save_upgrade.gd`

**Interfaces:**
- Produces: `const SAVE_VERSION := 2`; `const POC_HEARTS: Array[String] = ["heart", "heart_cripta"]`; `var character := "arthur"`; `func poc_hearts() -> int`. File: campi di oggi più `"version"` e `"character"`.
- `max_points()` continua a contare ogni progresso `heart*`; `Ending.stats()` usa `poc_hearts()`.

- [ ] **Step 1:** scrivi le prove che falliscono:

```gdscript
func test_first_upgrade_keeps_a_copy() -> void:
	install_save("v1_meta.json")
	var before := FileAccess.get_file_as_string(GameState.save_path)
	GameState.load_game()
	GameState.set_flag("notte")
	eq(FileAccess.get_file_as_string(GameState.save_path + ".v1"), before, "copia della POC")
	eq(saved().version, 2.0, "versione")
	eq(saved().character, "arthur", "personaggio")

func test_broken_save_comes_back_from_the_copy() -> void:
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	write_save("{rotto")
	check(GameState.has_save() and GameState.load_game(), "recuperato")
	check(GameState.has_flag("sword"), "al più si perde l'ultimo passo")

func test_broken_save_without_copy_is_set_aside() -> void:
	write_save("{rotto")
	GameState.new_game()
	GameState.save_game()
	eq(FileAccess.get_file_as_string(GameState.save_path + ".rotto"), "{rotto", "messo da parte")
	check(GameState.has_save(), "la partita nuova c'è")

func test_broken_file_never_replaces_the_good_copy() -> void:
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	write_save("{rotto")
	GameState.save_game()
	check(JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path + ".bak")) != null, "copia ancora buona")

func test_newer_save_keeps_what_we_do_not_know() -> void:
	write_save(JSON.stringify({"version": 9, "flags": ["sword", "futuro/x"], "room": "", "entry": "", "deaths": 0, "time": 0.0, "novita": {"a": 1}}))
	GameState.load_game()
	GameState.set_flag("hammer")
	check("futuro/x" in saved().flags, "progresso sconosciuto")
	eq(saved().novita, {"a": 1.0}, "campo sconosciuto")
	eq(saved().version, 9.0, "la versione non torna indietro")

func test_new_heart_adds_life_but_not_to_the_ending() -> void:
	for id in ["heart", "heart_cripta", "heart_lume"]:
		GameState.set_flag(id)
	eq([GameState.max_points(), GameState.poc_hearts()], [12, 2], "vita e conti")
```

- [ ] **Step 2:** `tools/test.sh save_upgrade` → fallisce.
- [ ] **Step 3:** implementa. Lettura: file, poi `.bak`. Scrittura: provvisorio; se il file attuale è leggibile diventa `.bak`, altrimenti `.rotto`; poi cambio di nome. La copia `.v1` si fa al caricamento, una volta sola, se manca `version`. I campi sconosciuti si tengono da parte e si riscrivono. `new_game()` azzera anche personaggio e campi sconosciuti.
- [ ] **Step 4:** `tools/test.sh` intero → tutte ok, comprese quelle esistenti senza modificarle.
- [ ] **Step 5:** commit `feat: salvataggio con versione e copia di riserva`.

### Task 4: Codice della partita

**Files:**
- Create: `core/save_code.gd`
- Modify: `core/game_state.gd`, `ui/options.gd`, `ui/title.gd`, `ui/pause.gd`
- Test: `tests/test_save_code.gd`

**Interfaces:**
- Consumes: formato del Task 3.
- Produces: `SaveCode.pack(data: Dictionary) -> String`, `SaveCode.unpack(code: String) -> Dictionary` (vuoto se non valido); `GameState.export_code() -> String`, `GameState.import_code(code: String) -> bool`; `Options.can_import: bool`, vero solo nel titolo.
- Formato: `TRAMONTO1.` + base64 del JSON compresso (deflate) + `.` + primi 8 caratteri dell'MD5 della parte in base64 (così un codice rovinato si scarta prima di decomprimerlo). Limite alla decompressione: 65536 byte.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_code_round_trip() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	var code := GameState.export_code()
	check(code.begins_with("TRAMONTO1.") and code.length() < 1500, "lungo %d" % code.length())
	GameState.new_game()
	check(GameState.import_code(code), "importato")
	eq(GameState.count_flags("ember/"), 18, "faville")
	check(GameState.load_game() and GameState.has_flag("boss"), "anche su disco")

func test_code_survives_spaces_and_line_breaks() -> void:
	GameState.set_flag("sword")
	var code := GameState.export_code()
	GameState.new_game()
	check(GameState.import_code("  " + code.insert(20, "\n").insert(40, " ") + "\n"), "spazi e a capo")
	check(GameState.has_flag("sword"), "progressi")

func test_bad_code_leaves_the_game_alone() -> void:
	GameState.set_flag("sword")
	var code := GameState.export_code()
	var before := FileAccess.get_file_as_string(GameState.save_path)
	for bad: String in ["", "ciao", code.left(-5), code.replace("TRAMONTO1", "TRAMONTO9"), "TRAMONTO1.AAAA.00000000"]:
		check(not GameState.import_code(bad), "rifiutato: " + bad.left(20))
	check(GameState.has_flag("sword"), "in memoria")
	eq(FileAccess.get_file_as_string(GameState.save_path), before, "su disco")
```

- [ ] **Step 2:** verifica che falliscano, implementa, `tools/test.sh save_code` → `3 ok, 0 fail`.
- [ ] **Step 3:** pulsanti in `Options`: "Copia il codice della partita", visibile se c'è una partita, e "Riprendi da un codice", solo nel titolo e con la conferma già usata per la nuova partita se c'è un salvataggio. Sul Mac: `DisplayServer.clipboard_set` e un `LineEdit`. Nel browser: `window.prompt` tramite `JavaScriptBridge.eval`, con i testi passati da `JSON.stringify`, perché su telefono tastiera e appunti di Godot non sono affidabili. Messaggi: "Codice copiato", "Questo codice non è valido".
- [ ] **Step 4:** aggiungi a `tests/test_screens.gd` `test_code_buttons`: nel titolo senza salvataggio si vede solo "Riprendi da un codice"; in pausa solo "Copia il codice della partita".
- [ ] **Step 5:** `tools/test.sh screens`, poi commit `feat: codice per portare la partita altrove`.

**STOP.** L'utente copia il codice dal Mac e riprende la partita in un browser servito con `tools/web.sh --wifi`, anche dal telefono.

---

## Fase C. Eroe, fiamma e vento

### Task 5: L'eroe separato dal personaggio

Nessun cambiamento visibile: le prove esistenti devono passare **senza modificarle**.

**Files:**
- Create: `hero/characters/character.gd`, `hero/characters/arthur.gd`
- Modify: `hero/hero.gd`, `visual/character_visual.gd`, `core/room_manager.gd` (`equip_hero`), `ui/kit_icons.gd`, `ui/touch_pad.gd`
- Test: `tests/test_character.gd`

**Interfaces:**
- Produces:

```gdscript
class_name Character extends RefCounted
const ALL: Dictionary[String, String]                              # id -> script; ora solo "arthur"
var id: String
var title: String
var model: PackedScene
var attacks: Array[Hero.Attack]                                    # [azione "sword", azione "hammer"]
static func make(p_id: String) -> Character                        # sconosciuto -> Arthur
static func available() -> Array[String]                           # Arthur sempre, gli altri se liberati
static func owned_actions(p_id: String) -> Array[String]           # dai progressi: "sword", "hammer"
func owns(hero: Hero, attack: Hero.Attack) -> bool
func strike(hero: Hero, attack: Hero.Attack) -> void               # effetto del colpo
func dress(hero: Hero, attack: Hero.Attack) -> void                # oggetti in mano e sulla schiena
func draw_icon(canvas: CanvasItem, action: String, at: Vector2, scale: float) -> void
```

- `Hero.character: Character`, `Hero.set_character(id: String) -> void`, `Hero.hitbox(attack: Attack) -> Hitbox`; `Hero.Attack` guadagna `heavy: bool` (fermo mentre colpisce, solo a terra), vero per il martello. `Hero.sword_attack` e `Hero.hammer_attack` restano dove sono.
- `CharacterVisual.change_model(scene: PackedScene) -> void`: conserva verso, livelli di luce e animazione di fondo.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_unknown_character_is_arthur() -> void:
	eq(Character.make("boh").id, "arthur", "ripiego")

func test_owned_actions_follow_progress() -> void:
	eq(Character.owned_actions("arthur"), [] as Array[String], "all'inizio")
	GameState.set_flag("sword")
	eq(Character.owned_actions("arthur"), ["sword"] as Array[String], "con la spada")

func test_changing_model_keeps_pose_and_side() -> void:
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	var visual := RoomManager.hero.visual
	visual.set_facing(-1)
	visual.set_base(&"Running_A")
	visual.change_model(load("res://KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb"))
	await frames(3)
	eq(visual.base, &"Running_A", "animazione")
	eq(visual.find_children("*", "Skeleton3D", true, false).size(), 1, "un solo scheletro")
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		eq(mesh.layers, 3, "illuminato come l'eroe")
```

- [ ] **Step 2:** sposta in `Arthur` il contenuto di `_strike`, `_owns` e `_show_weapons`; sostituisci ogni confronto `== hammer_attack` di movimento con `heavy`; icone e tasti a schermo chiedono a `Character`.
- [ ] **Step 3:** `tools/test.sh` intero → tutte ok. Con `tools/act.sh` confronta un fendente e una martellata con quelli di `poc-metroidvania`: identici.
- [ ] **Step 4:** commit `refactor: armi e aspetto passano dal personaggio`.

### Task 6: Fiamma e bracieri di missione

**Files:**
- Create: `world/flame/carried_flame.gd/.tscn`, `mission_brazier.gd/.tscn`, `brazier_lock.gd`
- Modify: `hero/hero.tscn`, `hero/hero.gd`, `world/checkpoint.gd` (parti ridefinibili), `core/room_manager.gd`, `visual/fx/warmup.gd`, `tools/audio/make_audio.py` (`flame_on`, `flame_out`)
- Test: `tests/test_flame.gd`

**Interfaces:**
- Produces: `CarriedFlame` con `is_lit: bool`, `light()`, `put_out()`, segnali `lit` e `went_out`; `Hero.flame: CarriedFlame`.
- `MissionBrazier extends Checkpoint` con `@export var flag: String`, `@export var starts_lit: bool`, `func is_burning() -> bool`, `func ignite() -> void`; gruppo `ignitable`.
- `BrazierLock extends Node` con `@export var needs: Array[String]`, `@export var opens: String`: quando ci sono tutti i progressi imposta `opens`.

Regole: braciere acceso → cura, salva, dà la fiamma. Spento e fiamma accesa → si accende. Spento senza fiamma → "Serve una fiamma". La fiamma si spegne quando `Hero.hurt` parte (vale anche per le cadute), alla ripartenza dopo la morte e lasciando la missione; **resta accesa** passando tra due stanze della stessa missione.

- [ ] **Step 1:** scrivi le prove. Prepara la stanza `tests/fixtures/room_a.tscn` con due bracieri aggiunti da codice, A (`starts_lit`, x = 8) e B (`flag = "faro/scogliera_b"`, x = 14):

```gdscript
func test_flame_travels_from_brazier_to_brazier()      # tocca A: flame.is_lit; tocca B: B.is_burning() e progresso salvato
func test_cold_brazier_without_flame_does_nothing()    # tocca B: non brucia, checkpoint invariato, hint "Serve una fiamma"
func test_a_hit_puts_it_out()                          # take_hit nemico: not flame.is_lit
func test_an_ignored_hit_does_not()                    # con set_invulnerable: flame.is_lit
func test_a_fall_puts_it_out()                         # hero.fall(): not flame.is_lit
func test_lit_brazier_stays_lit_and_restarts_there()   # reset + load_game + start_from_save: B.is_burning(), eroe a B
func test_lock_opens_in_any_order()                    # per le 6 permutazioni di faro/scala_1..3: faro/cancello solo dopo la terza
```

- [ ] **Step 2:** verifica che falliscano, implementa, `tools/test.sh flame` → `7 ok, 0 fail`. La fiamma usa i valori del Task 1, segue la spalla con un leggero ritardo e non ha collisioni.
- [ ] **Step 3:** `tools/test.sh` intero, poi commit `feat: fiamma da portare e bracieri di missione`.

### Task 7: Vento e stanza di prova

**Files:**
- Create: `world/flame/wind_zone.gd/.tscn`, `rooms/faro_prova.tscn` (da togliere alla fine del Task 11)
- Modify: `visual/fx/warmup.gd`, `tools/audio/make_audio.py` (`wind_warn`, `gust`), `tools/rooms/layouts.json`, `tools/rooms/make_rooms.py`
- Test: `tests/test_wind.gd`

**Interfaces:**
- Produces: `WindZone extends Area3D` con `@export var period := 4.0`, `warning := 1.0`, `gust := 1.2`, `direction := -1` (verso in cui soffia), `reach := 4.0`, `gust_on_first_entry := false`; `func is_sheltered(feet: Vector3) -> bool`; `func phase() -> StringName` (`&"calm"`, `&"warning"`, `&"gust"`); segnali `warned`, `blew`.

**Regola del riparo:** due raggi controvento, a 0,8 e 1,7 dai piedi, lunghi `reach`, sul livello `mondo`. Si è al riparo se **entrambi** incontrano qualcosa. All'aperto `reach` è 4; dentro la Scala è 40, così un masso ripara tutto il corridoio finché è intero.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_gust_in_the_open_puts_the_flame_out()
func test_gust_behind_a_two_unit_wall_does_not()       # blocco alto 2 a 3 unità controvento
func test_low_wall_is_not_enough()                     # ostacolo alto 1: si spegne
func test_warning_comes_one_second_before()            # warned, poi blew dopo 60 fotogrammi (±2)
func test_wind_never_hurts_or_pushes()                 # vita e velocità invariate durante la raffica
func test_breaking_the_rock_lets_the_wind_in()         # reach 40: is_sheltered vero, take_hit HAMMER al masso, poi falso
func test_no_gust_while_the_veil_is_down()             # RoomManager.transitioning: il ritmo riparte da "calm" all'arrivo
```

- [ ] **Step 2:** verifica che falliscano, implementa, `tools/test.sh wind` → `7 ok, 0 fail`.
- [ ] **Step 3:** segnali per chi gioca: un secondo prima parte `wind_warn`, foglie e polvere cominciano a correre e la fiamma si piega; con la raffica particelle fitte. Lo stesso avviso si vede anche senza audio.
- [ ] **Step 4:** stanza di prova lunga 60 unità con due bracieri, quattro ripari a distanze 8, 13 e 18, un Minion e un tratto con masso.
- [ ] **Step 5:** commit `feat: vento che spegne la fiamma`.

**STOP.** L'utente prova la fiamma e il vento. Si va avanti quando perdere la fiamma sembra colpa propria e non del gioco. I valori scelti si riportano qui.

Valori proposti alla prova (29/12/2026, in attesa del giudizio dell'utente): ritmo 4,0 s, avviso 1,0 s, raffica 1,2 s, riparo 4 unità, tolleranza 0,12 s. Senza nemici, un percorso automatico arriva al secondo braciere partendo fino a 0,4 s dopo la fine della raffica; a 0,6 s perde la fiamma.

---

## Fase D. Il regno di notte

### Task 8: La notte nelle stanze

**Files:**
- Create: `world/scenery/window_tint.gd`, `world/scenery/far_beam.tscn`
- Modify: `world/scenery/backdrop.gd/.tscn`, `world/scenery/shaders/light_shaft.gdshader`, `window_light.tscn`, `world/crypt/rose_light.tscn`
- Test: `tests/test_night.gd`

**Interfaces:**
- Produces: `Backdrop.settle_night() -> void`: notte fissa, cielo calcolato una volta, colosso addormentato. `Backdrop._ready` la chiama se il genitore è una `Room` e c'è il progresso `notte`. `Backdrop.wink(seconds: float) -> void`: il colosso apre gli occhi un istante. `FarBeam` visibile solo con `faro/acceso`.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_rooms_are_dark_only_after_the_night()        # senza "notte": night == 0.0; con: 1.0, in tutte e nove
func test_title_and_ending_keep_their_sunset()         # con "notte": Backdrop del titolo a 0.0
func test_night_survives_changing_room()               # radura -> bosco: parametro globale dusk_night ancora 1.0
func test_indoor_air_goes_back_to_night()              # cripta: uscendo dalla zona, ambient_light_color è quella notturna
func test_still_night_does_not_redraw_the_sky()        # sky.process_mode != PROCESS_MODE_REALTIME
func test_windows_turn_to_moonlight()                  # Pool.light_color più blu che rossa
func test_beam_appears_when_the_lighthouse_is_lit()
```

- [ ] **Step 2:** verifica che falliscano, implementa con i valori del Task 1, `tools/test.sh night` → `7 ok, 0 fail`.
- [ ] **Step 3:** `FLAGS=notte tools/look.sh` su due punti per ciascuna delle nove stanze: guarda ogni immagine e correggi dove bordi o nemici si perdono.
- [ ] **Step 4:** `FLAGS=notte tools/fps.sh` negli stessi punti: almeno 60.
- [ ] **Step 5:** commit `feat: il vecchio mondo di notte`.

### Task 9: Luoghi, mappa del regno e viaggio

**Files:**
- Create: `core/places.gd`, `ui/realm_map.gd/.tscn`
- Modify: `core/room_manager.gd`, `ui/pause.gd`, `world/checkpoint.gd`
- Test: `tests/test_places.gd`, `tests/test_realm.gd`

**Interfaces:**
- Produces:

```gdscript
class_name Places
enum State { DARK, OPEN, DONE }
const LIST := {
	"regno": {"title": "Il vecchio regno", "at": Vector2(0.24, 0.62), "room": "res://rooms/bosco.tscn", "entry": "checkpoint", "needs": "notte", "done": ""},
	"faro": {"title": "Il faro spento", "at": Vector2(0.62, 0.44), "room": "res://rooms/faro_scogliera.tscn", "entry": "start", "needs": "notte", "done": "faro/acceso"},
}
const FAR_LIGHTS: Array[Vector2]                       # quattro lumi senza nome
# Fino al Task 11 la stanza del faro è res://rooms/faro_prova.tscn, con lo stesso ingresso "start".
static func state(id: String) -> State
static func is_new(id: String) -> bool                 # OPEN e mai scelto: manca seen/<id>
static func of_room(path: String) -> String            # "faro" per le stanze faro_*, "" per le altre
```

- `RoomManager.open_realm() -> void`, `travel(id: String) -> void`, `near_fire() -> bool` (eroe entro 2 unità da un braciere acceso).
- `PauseMenu.travel_button`, `leave_button`, `character_button` (quest'ultimo resta nascosto fino al Task 13).
- `RealmMap.choose(id: String) -> void`, `RealmMap.back_button`.

- [ ] **Step 1:** scrivi le prove:

```gdscript
# test_places.gd
func test_states_follow_progress()                     # faro: DARK, con "notte" OPEN, con "faro/acceso" DONE
func test_late_players_find_new_places_open()          # carica v1_tutto + "notte": faro OPEN e is_new
func test_done_places_stay_reachable()
func test_every_place_leads_to_a_real_entry()
# test_realm.gd
func test_travel_only_near_a_fire_and_only_at_night()  # visibilità di travel_button nei 4 casi
func test_leave_mission_only_inside_a_mission()
func test_travel_puts_the_hero_at_the_entry_healed()
func test_back_returns_to_the_last_fire_with_progress()
func test_dark_places_cannot_be_chosen()
func test_map_works_with_keys_and_touch()              # un pulsante ha sempre il fuoco; ogni luogo tocca almeno 88x88 px
func test_mission_pause_hides_the_old_map()
```

- [ ] **Step 2:** verifica che falliscano, implementa. La mappa è una schermata aperta con `show_screen`; "Indietro" riparte dall'ultimo braciere. Ogni luogo è un vero `Button` posato sul disegno. Stile: colori `INK` e `PAPER` di `WorldMap`, fondo notturno. Suggerimento al primo braciere di notte: "In pausa, accanto al fuoco, puoi viaggiare".
- [ ] **Step 3:** `tools/test.sh places` e `tools/test.sh realm` → 4 e 7 ok. Aggiungi la mappa a `tools/screens.gd` (si lancia con `"$GODOT" --path . --resolution 1280x720 res://tools/run.tscn -- screens <argomenti>`) e fanne un'immagine a 1280×720 e a 844×390: scritte leggibili, nulla fuori schermo.
- [ ] **Step 4:** commit `feat: mappa del regno e viaggio dai bracieri`.

### Task 10: Dal finale alla notte

**Files:**
- Create: `ui/dawn.gd/.tscn`
- Modify: `ui/prologue.gd` (righe e uscita ridefinibili), `ui/ending.gd`, `world/end_trigger.gd`, `core/room_manager.gd`
- Test: `tests/test_dawn.gd`

**Interfaces:**
- Consumes: `Places`, `RoomManager.open_realm()`.
- Produces: `Prologue.lines() -> Array[String]`, `Prologue.proceed() -> void`; `Dawn extends Prologue`; `RoomManager.start_night() -> void`: chiamata **dopo** le due righe, imposta `notte`, braciere `res://rooms/bosco.tscn` / `checkpoint`, e riparte da lì; `Ending.wait_button: Button`.

Testo esatto: `"Arthur aspettò il mattino."`, `"Il mattino non venne."` Pulsante: `"Aspetta il mattino"`, primo della lista.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_wait_button_only_when_night_fell()           # Re vivo: nessun pulsante
func test_waiting_leads_to_the_wood_at_night()         # preme, salta le righe: bosco, "notte", vita piena, progressi intatti
func test_restart_is_still_there()
func test_finished_poc_save_reaches_the_night()        # v1_dopo_il_re: Passo (38,0), finale, pulsante, bosco
func test_pass_gate_opens_the_map_at_night()           # con "notte" EndTrigger porta a RealmMap, non a Ending
func test_quitting_during_the_lines_loses_nothing()    # reset a metà: ricaricando "notte" manca ma "boss" c'è, e il finale si ripete
```

- [ ] **Step 2:** verifica che falliscano, implementa, `tools/test.sh dawn` → `6 ok, 0 fail`. `tools/test.sh screens` ancora tutto ok.
- [ ] **Step 3:** `tools/test.sh` intero, poi commit `feat: la notte continua dopo il finale`.

**STOP.** L'utente parte da una partita finita, aspetta il mattino, gira il vecchio mondo di notte e apre la mappa. Il Faro porta ancora alla stanza di prova del vento.

---

## Fase E. Salire al faro

Le piante sono un punto di partenza, in caselle da 2: `[nome, x, y, larghezza, altezza]`. Si correggono finché `tools/routes.sh` le percorre. Le regole sotto invece sono vincoli.

### Task 11: La Scogliera

**Files:**
- Create: `rooms/faro_scogliera.tscn` (generata)
- Modify: `tools/rooms/layouts.json`, `tools/rooms/make_rooms.py`, `tools/routes.sh`, `core/places.gd`, `tests/test_room_layouts.gd`, `tests/test_room_routes_b.gd`; togli `faro_prova`
- Test: `tests/test_faro.gd`

**Pianta:** `G1 -4,0,17,3` · `G2 34,0,13,3` · `G3 64,0,12,3` · `Parete -4,14,1,7` · ripari alti 2: `R1 14,2,1,1`, `R2 24,2,1,1`, `R3 40,2,1,1`, `R4 54,2,1,1`, `R5 70,2,1,1`. Bracieri: `a` x 6 (`starts_lit`), `b` x 44, `c` x 80. Uscita a x 86 verso `faro_scala#from_scogliera`. Ingressi: `start` x 2, `scogliera_a|b|c` ai bracieri, `from_scala` x 83. Minion a x 50, predone a x 74. Vento da destra, `reach 4`; la zona fra x 8 e 13 ha `gust_on_first_entry`.

**Regole provate:** nessun tratto scoperto più lungo di quanto si percorre in una calma, con margine; mai più di 15 secondi dal braciere precedente.

- [ ] **Step 1:** scrivi in `test_faro.gd`:

```gdscript
const MARGIN := 0.7

## Il tratto scoperto più lungo lungo la strada, camminando a passi di 0,5.
func _longest_exposed(room: Room, route: Dictionary) -> float

func test_every_exposed_stretch_fits_in_a_calm() -> void:
	# (period - gust) * run_speed * MARGIN = (4.0 - 1.2) * 8.5 * 0.7 = 16.7
	for route: Dictionary in RouteBot.routes("faro_scogliera"):
		check(_longest_exposed(_room, route) <= 16.7, route.name)

func test_braziers_are_close_enough() -> void:
	# 15 s a 8,5 unità al secondo, con lo stesso margine: 89 unità di strada.
	check(_farthest_between_braziers(_room) <= 89.0, "bracieri lontani")

func test_first_gust_teaches_without_hurting() -> void     # entrando con la fiamma: spenta, vita invariata
func test_inscription_text() -> void                       # eq con il testo della spec, parola per parola
```

- [ ] **Step 2:** genera con `python3 tools/rooms/make_rooms.py faro_scogliera`. Scenografia: `outside`, `shore`, `battlefield`, `graves`, `tower` in lontananza; lago in vista. `Places` porta alla stanza vera.
- [ ] **Step 3:** `tools/routes.sh faro_scogliera` senza strade ferme, poi `tools/test.sh room`, `tools/test.sh faro`, `tools/test.sh places`.
- [ ] **Step 4:** immagini con `tools/look.sh` in x 6, 24, 46, 70: i ripari si riconoscono come tali senza leggere nulla.
- [ ] **Step 5:** commit `feat: la Scogliera`.

### Task 12: La Scala

**Files:**
- Create: `rooms/faro_scala.tscn`
- Modify: come nel Task 11, più `world/breakable_rock.gd`
- Test: `tests/test_faro.gd`

**Interfaces:**
- Produces: `BreakableRock.gone_flag: String`: se quel progresso c'è, il masso non compare. Con `flag` vuoto il masso torna rientrando.
- `test_embers_and_names` accetta un masso senza `flag` solo se ha `gone_flag`.

**Pianta:** tre piani larghi 36 (x 0-36), pavimenti a y 0, 10 e 20, Su ogni piano: riparo fisso alto 2 a x 18, braciere `scala_k` a x 22, masso di 1×2 caselle a x 26, poi la salita e, a destra, una finestra alta 6 da cui entra il vento (`WindZone` del piano, `reach 40`). La salita è di lastre sospese a x 29 (4 sopra il pavimento) e x 33 (8 sopra), spesse una casella: il lato inferiore sta ad almeno 2 dal pavimento, così **non riparano** chi è sotto. Sulla prima lastra un parapetto alto 2 fa da riparo a metà salita. Tratti scoperti previsti con il masso rotto: circa 15 e 10. Ingressi e uscite nei due sensi. Iscrizione: *"Un masso ferma il vento. Toglilo, e dovrai fermarlo tu."* In cima il cancello, `open_flag = "faro/cancello"`, verso `faro_lanterna#from_scala`. `BrazierLock`: `faro/scala_1..3` → `faro/cancello`. I massi hanno `gone_flag = "faro/cancello"`. Corazzato al piano 2, mago scheletro al piano 3.

- [ ] **Step 1:** aggiungi le prove:

```gdscript
func test_rock_shelters_the_whole_floor() -> void          # per ogni piano: scala_k al riparo con il masso intero, scoperto senza
func test_stairs_solvable_with_every_rock_already_broken() -> void:
	# Il caso peggiore: tutto rotto subito, vento ovunque. Restano i ripari fissi.
	_break_all_rocks()
	check(_longest_exposed(_room, _route("salita")) <= 16.7, "si passa lo stesso")

func test_rocks_return_until_the_gate_opens() -> void      # rotto ed esci: torna; con faro/cancello: non c'è
func test_lit_braziers_stay_when_leaving() -> void
func test_gate_needs_all_three() -> void
```

- [ ] **Step 2:** implementa `gone_flag`, genera la stanza, `tools/routes.sh faro_scala`: "salita" e "discesa" percorribili con il cancello aperto.
- [ ] **Step 3:** `tools/test.sh faro`, `tools/test.sh room`, `tools/test.sh full_loop`. Immagini dei tre piani: masso, finestra e braciere visibili **insieme** nella stessa inquadratura, altrimenti l'enigma non si capisce.
- [ ] **Step 4:** commit `feat: la Scala`.

**STOP.** L'utente gioca Scogliera e Scala dalla mappa. Domanda: ha capito da solo il legame tra masso e vento?

---

## Fase F. Il Mago

### Task 13: Il Mago giocabile

**Files:**
- Create: `hero/characters/ambrosius.gd`, `hero/dart.gd/.tscn`, `hero/lume.gd/.tscn`, `world/hidden_slab.gd/.tscn`
- Modify: `hero/characters/character.gd`, `core/hit.gd`, `core/room_manager.gd`, `ui/pause.gd`, `visual/fx/warmup.gd`, `tools/audio/make_audio.py` (`dart`, `lume`, `reveal`)
- Test: `tests/test_mago.gd`

**Interfaces:**
- Consumes: `Character`, `MissionBrazier.ignite()`, gruppo `ignitable`.
- Produces: `Hit.Type.SPELL`, **in coda** all'enumerazione; `RoomManager.change_character(id: String) -> void` (salva subito, vita invariata, fiamma spenta, solo se disponibile); `HiddenSlab.reveal(seconds: float) -> void`, `HiddenSlab.is_solid() -> bool`.

| Valore | Dardo (azione `sword`) | Lume (azione `hammer`) |
|---|---|---|
| Durata dell'azione | 0,45 s, parte a 0,15 | 0,60 s, parte a 0,25 |
| Volo | velocità 18, portata 9 | velocità 12, portata 10 o fino a un muro, poi resta sospeso 1,2 s |
| Effetto | 1 danno `SPELL`, si ferma al primo bersaglio | accende gli `ignitable` entro 1,5; rivela gli `HiddenSlab` entro 6 per 5 s |
| In aria | sì | sì |

Modello `Mage.glb`, bastone `staff.gltf` in mano, animazione `Throw` sulla parte alta. Una lastra lampeggia nell'ultimo secondo e non diventa solida finché l'eroe la occupa; da nascosta mostra un debole luccichio. Un solo lume alla volta.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_mago_only_after_being_freed()                # available(): ["arthur"], poi ["arthur", "mago"]
func test_same_run_and_jump()                          # altezza e distanza di un salto uguali ad Arthur (±0,05)
func test_dart_hits_far_and_stops_at_range()           # minion a 7: colpito; a 11: no
func test_shield_stops_dart_and_lume()                 # Armored: shield_up, vita invariata
func test_dart_pops_enemy_embers()
func test_mago_cannot_break_rocks()
func test_lume_lights_a_brazier_across_a_gap()
func test_hidden_slab_holds_for_five_seconds()         # solida a 4,8 s, non più a 5,2
func test_slab_never_traps_the_hero()
func test_change_only_near_a_fire_and_life_stays()
func test_character_is_remembered_and_new_game_is_arthur()  # ricaricando: mago; new_game: arthur senza armi
func test_icons_and_touch_buttons_follow_the_character()
```

- [ ] **Step 2:** verifica che falliscano, implementa, `tools/test.sh mago` → `12 ok, 0 fail`.
- [ ] **Step 3:** `tools/act.sh` per dardo e lume, istante per istante: la mano e il bastone accompagnano il lancio. Se `Throw` non convince, aggiungi `Attack_Dart` e `Attack_Lume` in `tools/blender/make_attacks.py`, sulla parte alta del corpo.
- [ ] **Step 4:** ripeti le strade di `test_room_routes_a/b` anche con il Mago, con i massi già rotti. `tools/test.sh routes` tutto ok.
- [ ] **Step 5:** commit `feat: il Mago giocabile`.

### Task 14: Il guardiano

**Files:**
- Create: `enemies/keeper.gd/.tscn`
- Modify: `visual/fx/warmup.gd`, `tests/fixtures/monsters.tscn`
- Test: `tests/test_keeper.gd`

**Interfaces:**
- Consumes: `Enemy`, `SoulOrb`, `WindZone`.
- Produces: `Keeper extends Enemy` con `@export var posts: Array[float]` (tre x), `@export var wind: WindZone`, `func wake() -> void`, `func is_open() -> bool`, `var phase: int`, segnale `yielded`.

**Valori:** vita 9; seconda fase a 4 o meno. Ciclo: compare in un punto diverso dal precedente, lancia 2 braci (3 nella seconda fase) a velocità 7 e a 0,7 s l'una dall'altra, poi si inginocchia al suo lume per 2,5 s: solo allora è `is_open()`. Chiuso, i colpi tornano `BLOCKED` con scintille, il salto in testa rimbalza senza danno. Un'apertura può togliergli al massimo 3 punti. Nella seconda fase si accende il vento. A zero non muore: posa ferma, segnale `yielded`, nessun danno da contatto, nessun oggetto lasciato.

- [ ] **Step 1:** scrivi le prove:

```gdscript
func test_untouchable_until_he_kneels()
func test_sword_hammer_and_stomp_work_when_open()
func test_never_twice_at_the_same_post()               # 20 cicli
func test_one_opening_costs_three_at_most()
func test_second_phase_brings_three_embers_and_wind()
func test_he_yields_instead_of_dying()                 # vita 0: yielded una volta, nodo ancora presente, contatto innocuo
func test_opening_is_long_enough()                     # 2,5 s > corsa tra i punti più lontani + 2 fendenti
```

- [ ] **Step 2:** verifica che falliscano, implementa, `tools/test.sh keeper` → `7 ok, 0 fail`.
- [ ] **Step 3:** commit `feat: il guardiano del faro`.

### Task 15: La Lanterna e il faro acceso

**Files:**
- Create: `rooms/faro_lanterna.tscn`, `rooms/keeper_arena.gd`, `world/flame/beacon.gd/.tscn`
- Modify: `tools/rooms/layouts.json`, `tools/rooms/make_rooms.py`, `core/places.gd`, elenchi delle stanze nelle prove e in `tools/routes.sh`
- Test: `tests/test_faro.gd`

**Interfaces:**
- Consumes: `Keeper`, `RoomManager.change_character`, `Backdrop.wink`, `RoomManager.open_realm`.
- Produces: `KeeperArena extends Area3D` con `@export var keeper: Keeper`, `@export var entrance: Gate`; `Beacon extends Node3D`, gruppo `ignitable`, `ignite()`, `is_burning()`.

**Pianta:** `Sala -4,0,17,3` (x da -4 a 30) · `Pilastro 40,0,2,8`. Braciere `faro/lanterna` a x 4; ingressi `from_scala` a x 2 e `lanterna` a x 4. Arena da x 8 a 28, posti del guardiano a x 11, 18, 25. Faro a (40,5, 1,3). Il vuoto è di 10: con tolleranza e larghezza del corpo un salto ne copre circa 7,7. Il lume lanciato da x 29 lo raggiunge. Ingressi e uscite verso la Scala nei due sensi. Iscrizione: *"Se leggi questo, la notte è venuta. Spegni pure me, ma non il lume."* Nel vuoto si cade come altrove.

**Sequenza:** braciere → arena chiusa → `yielded` → progressi `faro/guardiano` e `mago`, riga *"È già notte? Allora posso smettere di aspettare."* → si passa al Mago, con suggerimento "Lume: premi K (Y sul gamepad)" → lume sul faro → `faro/acceso`, fascio sul lago, `wink(1.5)`, 6 secondi per guardare → `open_realm()`, con il Faro completato.

- [ ] **Step 1:** aggiungi le prove:

```gdscript
func test_beacon_is_out_of_reach_for_a_jump() -> void       # salto vero dal bordo: si cade; lume da x 29: si accende
func test_yielding_frees_the_mage_and_switches() -> void
func test_lighting_the_beacon_completes_the_place() -> void # DONE, si apre RealmMap
func test_quit_after_the_fight_can_still_finish() -> void:
	# Partita ripresa con faro/guardiano e mago ma senza faro/acceso, e Arthur attivo.
	# Arena aperta, guardiano assente, braciere acceso: si cambia personaggio e si accende il faro.
func test_dying_in_the_fight_restarts_at_the_near_fire() -> void
func test_arthur_gets_a_hint_at_the_edge() -> void          # "Solo il Mago può arrivarci"
```

- [ ] **Step 2:** verifica che falliscano, implementa, genera la stanza. `tools/test.sh faro` e `tools/test.sh room` ok.
- [ ] **Step 3:** gioca la missione intera dalla mappa, senza saltare nulla, e cronometrala: tra 8 e 10 minuti alla prima partita è l'obiettivo; annota il tempo.
- [ ] **Step 4:** `tools/test.sh` intero, poi commit `feat: la Lanterna, e il faro si accende`.

**STOP.** L'utente gioca la missione completa. Domande: il Mago sembra diverso da Arthur? Alla fine viene voglia di riaprire la mappa?

---

## Fase G. Ritorno e pubblicazione

### Task 16: Il passaggio nella Cripta

**Files:**
- Modify: `tools/rooms/layouts.json`, `tools/rooms/make_rooms.py` (`cripta`), `rooms/cripta.tscn`, `tests/test_room_routes_b.gd`
- Test: `tests/test_mago.gd`

**Pianta:** blocco `Nicchia 61,7,2,1` sopra il cuore già esistente, con il cuore nuovo (`item = "heart"`, `flag = "heart_lume"`) in vista e un lume spento accanto; `HiddenSlab` larga 4 a (58,5, 3,2). Da terra (y 0) la nicchia non si raggiunge con nessun salto. Il luccichio della lastra si nota già con Arthur. La stanza non cambia in altro modo.

- [ ] **Step 1:** prove: `test_crypt_niche_unreachable_without_lume`, `test_crypt_niche_reached_with_lume` (il cuore dà 2 punti vita in più e non entra nei conti del finale), `test_crypt_old_routes_unchanged`.
- [ ] **Step 2:** prima di rigenerare: `python3 tools/rooms/make_rooms.py cripta` non deve produrre differenze in `git diff`. Se ne produce, qualcuno ha ritoccato la stanza a mano: si aggiungono i pezzi nella scena, senza rigenerare.
- [ ] **Step 3:** percorri la Cripta con il Mago e con i nemici presenti: il corazzato si deve poter evitare, perché il Mago non rompe lo scudo.
- [ ] **Step 4:** `tools/test.sh mago`, `published`, `room`; commit `feat: un cuore che si vede solo con il lume`.

### Task 17: Giro completo e versione pubblicabile

**Files:**
- Modify: `tests/test_full_loop.gd`, `tools/play.gd`, `README.md`, `tests/fixtures/published.json`, `tests/fixtures/saves/`
- Test: `tests/test_full_loop.gd`

- [ ] **Step 1:** aggiungi `test_loop_from_ending_to_lit_lighthouse` (finale → notte → mappa → tre stanze → faro acceso) e `test_quit_and_continue_at_every_new_flag`, che per ogni progresso nuovo ricarica e controlla che la mappa e almeno un braciere siano raggiungibili.
- [ ] **Step 2:** `tools/play.sh` prosegue oltre il finale fino al faro acceso. Atteso: nessun blocco, e con `--vedi` nessuno scatto segnalato.
- [ ] **Step 3:** `tools/published.sh` aggiunge i nomi nuovi; crea `v2_faro.json` e `v2_mago.json` come nel Task 2.
- [ ] **Step 4:** README: storia, personaggi, mappa del regno, "Aggiungere una missione" (stanze, voce in `Places`, prefisso, `tools/published.sh`) e la regola "I nomi pubblicati non si cambiano".
- [ ] **Step 5:** `tools/test.sh` intero e `tools/fps.sh` nelle tre stanze nuove: almeno 60.
- [ ] **Step 6: aggiornamento vero nel browser.** Servi la versione **pubblicata oggi** (`git worktree` di `poc-metroidvania`, cartella `web/`) su `localhost:8060`, gioca fino a un braciere e chiudi. Servi la versione nuova allo **stesso indirizzo**, apri e premi "Continua". Atteso: stessa stanza, stessi oggetti, stesse faville. Ripeti con una partita finita.
- [ ] **Step 7:** sul telefono, con `tools/web.sh --wifi`: mappa, cambio personaggio, "Lascia la missione" e codice della partita si usano con le dita.
- [ ] **Step 8:** commit `feat: la notte senza mattino, giro completo`.

**STOP finale.** L'utente gioca tutto. **Solo con il suo sì esplicito:** unione in `poc-metroidvania`, `tools/web.sh --vercel`, commit di `web/` e push, sempre allo stesso indirizzo pubblico. Dopo la pubblicazione i nomi nuovi sono definitivi: è l'ultimo momento per cambiarli.

---

## Esito della prova

**Task 1, 29 dicembre 2026** (branch `prova-notte`, stanza `rooms/prova_faro.tscn`). In attesa della prova dell'utente.

| Valore | Scelto |
|---|---|
| Luce dell'eroe (`KeyLight`) | 1,5 di notte (2,4 di giorno) |
| Luce ambientale | `NIGHT_AMBIENT` (0,24 0,30 0,70), invariata |
| Luna nelle stanze (`ROOM_MOON`) | 1,25, nebbia volumetrica 0,12; il finale resta a 0,55 |
| Densità della nebbia volumetrica | 0,003 |
| Fiamma | raggio 7, energia 2,5, attenuazione 1,1, colore (1, 0,62, 0,30) |

Fluidità, senza sincronia verticale, a 3024x1890 sul Mac (nessun fotogramma oltre 16,7 ms):

| Punto | Giorno | Notte |
|---|---|---|
| Bosco 8,0 / 25,-8 / 44,0 | 129 / 114 / 123 | 120 / 106 / 116 |
| Cripta 32,0 | 110 | 105 |
| Costa del faro 7,0 / 41,0 / 62,4 | - | 115 / 122 / 125 |

"Giorno" è misurato su `prova-notte` senza la notte, non sul branch `notte`.
Nel browser a 1280x720: 120 fps (il massimo dello schermo) nel Bosco di giorno, di notte e, da fermi, sulla costa. Correndo sulla costa, tre singhiozzi fino a 67 ms alla prima comparsa degli effetti: vanno in `warmup.gd` (Task 6 e 11). Telefono non provato.

Da ricordare: accendere e spegnere la fiamma deve fermare l'animazione precedente, altrimenti resta visibile da spenta.

Ritmo del vento: da compilare nel Task 7.
