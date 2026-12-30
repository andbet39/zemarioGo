# Il personaggio scelto dal titolo: piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nella schermata principale si vede e si cambia il personaggio con cui riprendere la partita.

**Architecture:** il titolo carica la partita appena si apre, senza avviarla, e passa a un nuovo pezzo, `CharacterChoice`, chi si può scegliere. `CharacterChoice` veste la figura già presente sulla riva e mostra frecce, nome e comandi. "Continua" usa la scelta e la salva subito.

**Tech Stack:** Godot 4.7.2, GDScript, prove con `tools/test.sh`.

**Spec:** `docs/superpowers/specs/2026-12-30-citta-sommersa-design.md`, sezione 5. È la prima delle tre tappe della sezione 11.

## Da dove si parte

- Verificato il 2026-12-30: `tools/test.sh` dà **351 ok, 0 fail** in 40 secondi. Durante il lavoro si lancia solo il filtro del task.
- Si lavora sul branch `personaggio-nel-titolo`, creato da `poc-metroidvania`. **Niente push e niente `web/`** prima dello STOP: quello è il gioco pubblicato.
- Posizioni, colori e comandi qui sotto vengono da un prototipo usa e getta, guardato a 1280×720, 1024×768 e 1560×720. Ecco come appare:

![Con Ambrosius libero](../specs/citta-sommersa/titolo-ambrosius.jpg)
![Ambrosius non ancora libero](../specs/citta-sommersa/titolo-sagoma.jpg)

## Global Constraints

- "Continua" riparte sempre dall'ultimo fuoco. "Nuova partita" comincia sempre con Arthur, senza armi.
- Nessun tasto nuovo. Si usano `ui_left` e `ui_right`, già frecce, croce e levetta. Tutto funziona anche con mouse e dita.
- Nessun progresso, stanza o ingresso nuovo nel salvataggio; `tests/fixtures/published.json` non cambia.
- Il cambio accanto ai bracieri resta com'è.
- Testi in italiano. GDScript tipizzato, commenti `##` in italiano, come il codice esistente.
- `ui/title.tscn` non si tocca: la figura è il nodo `Knight` che c'è già.

## Review Focus

1. **Levetta tenuta di lato**, che manda molti eventi: un solo cambio. (Task 1)
2. **Sinistra e destra premute nelle Opzioni o davanti a una conferma**: il personaggio non cambia di nascosto. Sul volume non succede comunque, perché quella voce tiene il tasto per sé; sulle altre sì. (Task 1)
3. **Codice della partita copiato dopo aver scelto**: copiarlo rilegge il file, ma la scelta resta. (Task 1)
4. **Partita di una versione più nuova**, con un personaggio che questa non conosce: si vede Arthur, e se non si tocca nulla il nome sconosciuto resta nel file. (Task 1)
5. **Salvataggio illeggibile o assente dopo aver giocato**: nessun personaggio della partita precedente resta selezionabile. (Task 2)

## Struttura dei file

| File | Responsabilità |
|---|---|
| `ui/character_choice.gd` (nuovo) | Chi si può scegliere, figura, sagome, frecce, nome e comandi |
| `ui/title.gd` (mod.) | Legge la partita, crea la scelta, scrive la voce "Continua come…", la usa per riprendere |
| `tests/test_title_choice.gd` (nuovo) | Tutte le prove di questa tappa |
| `tools/screens.gd` (mod.) | Immagini del titolo nei due casi nuovi |
| `README.md` (mod.) | Una riga per chi gioca, una per chi aggiunge personaggi |

---

### Task 1: Scegliere chi riprende la partita

**Files:**
- Create: `ui/character_choice.gd`
- Modify: `ui/title.gd` (`_ready`, `_build`, `_continue`, `_swap`)
- Test: `tests/test_title_choice.gd`

**Interfaces:**
- Consumes: `Character.available() -> Array[String]`, `Character.make(id) -> Character` (`model`, `title`, `controls`), `CharacterVisual.change_model(scene)`, `GameState.load_game() -> bool`, `GameState.save_game()`, `TouchPad.INK`, `TouchPad.SHADE`.
- Produces: `class_name CharacterChoice extends Control`
  - `func _init(figure: CharacterVisual, ids: Array[String], current: String) -> void`
  - `var chosen: String`
  - `var arrows: Array[Button]`: sinistra e destra; vuoto se c'è un solo personaggio
  - `signal changed`
  - `func step(way: int) -> void`: `-1` o `1`, ricomincia da capo in fondo all'elenco
  - in `TitleScreen`: `var choice: CharacterChoice`

- [ ] **Step 1: Branch e documenti.** Crea `personaggio-nel-titolo`. Primo commit con spec, immagini, script della prova e questo piano: `docs: progetto della città sommersa e piano del personaggio nel titolo`.

- [ ] **Step 2: Scrivi le prove che falliscono** in `tests/test_title_choice.gd` (`extends TestCase`).

```gdscript
const ROOM := "res://tests/fixtures/room_a.tscn"

## Una partita salvata, poi il gioco riaperto da capo sul titolo.
func _start(who := "arthur", flags := ["sword", "hammer", "mago"]) -> TitleScreen:
	for id: String in flags:
		GameState.set_flag(id)
	GameState.set_checkpoint(ROOM, "checkpoint")
	GameState.character = who
	GameState.save_game()
	GameState.new_game()
	await RoomManager.show_title()
	return RoomManager.screen as TitleScreen

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)
```

| Prova | Cosa fa | Cosa pretende |
|---|---|---|
| `test_last_used_is_on_the_shore` | `_start("mago")` | `chosen == "mago"`; `$Knight.model == Character.make("mago").model`; voce `"Continua come Ambrosius"` |
| `test_keys_change_who_continues` | `_start()`, `KEY_RIGHT` | `"mago"`, voce aggiornata, fuoco ancora su `continue_button`; altro `KEY_RIGHT` → `"arthur"`; `KEY_LEFT` → `"mago"` |
| `test_arrows_change_too` | `choice.arrows[1].pressed.emit()` | `"mago"`; le due frecce hanno `focus_mode == FOCUS_NONE` e stanno dentro lo schermo |
| `test_continue_uses_and_saves_the_choice` | `KEY_RIGHT`, poi `continue_button` | appena `current_room` c'è: `RoomManager.hero.character.id == "mago"`, `saved().character == "mago"`, stanza `ROOM` |
| `test_held_stick_changes_once` | 6 `InputEventJoypadMotion` su `JOY_AXIS_LEFT_X`: 0.55, 0.7, 0.9, 1.0, 1.0, 0.95, uno per fotogramma | `changed` emesso 1 volta; tornata a 0 e di nuovo a 1, 2 volte |
| `test_options_do_not_change_it` | apre le Opzioni con `TitleScreen._open(true)`, poi `KEY_RIGHT` con il fuoco su "Riprendi da un codice" | `chosen == "arthur"`, `choice.is_visible_in_tree() == false`; con `_open(false)` torna visibile |
| `test_hidden_while_confirming` | `new_button`, `KEY_RIGHT` | conferma visibile, scelta nascosta, `chosen == "arthur"` |
| `test_copying_the_code_keeps_the_choice` | `KEY_RIGHT`, `Options.code()`, `continue_button` | si gioca con `"mago"` |
| `test_new_game_is_always_arthur` | `_start("mago")`, nuova partita, conferma, `Prologue.skip()` (con `start_room = ROOM`, da rimettere a posto) | eroe `"arthur"`, `Character.owned_actions("arthur")` vuoto |
| `test_unknown_character_survives` | `_start("ranger")`, `continue_button` | figura di Arthur; `saved().character == "ranger"` |

- [ ] **Step 3:** `tools/test.sh title_choice` → fallisce: `choice` non esiste.

- [ ] **Step 4: Scrivi `ui/character_choice.gd`.** Occupa tutto lo schermo con `mouse_filter = MOUSE_FILTER_IGNORE`. Con un solo `id` non crea né frecce né scritte: un nodo creato e mai messo in scena fa fallire `tools/test.sh` alla chiusura.
  - **Comandi:** `_unhandled_input` con `Input.is_action_just_pressed_by_event(azione, event)`. `event.is_action_pressed()` non basta: la levetta manda un evento a ogni movimento. Si ignora tutto se non è visibile o se `RoomManager.transitioning`.
  - **`step`:** cambia `chosen`, modello e scritte, suona `&"ui_move"` a -6 dB, emette `changed`. Un `chosen` sconosciuto non è nell'elenco: il primo passo porta comunque a un personaggio vero.
  - **A ogni fotogramma** segue la figura, perché la telecamera del titolo si muove: `camera.unproject_position()`, come `RealmMap._follow()`.

| Elemento | Valore |
|---|---|
| Frecce | pulsanti 76×76, senza fuoco e senza stile, centrati a ±1.62 dalla figura, a 1.1 da terra |
| Disegno | cerchio `TouchPad.SHADE` raggio 28, opacità 0.42 (0.6 sotto il puntatore); triangolo `TouchPad.INK` largo 22 e alto 30, opacità 0.85 (1.0) |
| Nome | 34 px, bordo 9, centrato, 84 px sopra il punto a 2.75 da terra |
| Comandi (`Character.controls`) | 21 px, bordo 9, 38 px sopra lo stesso punto; nascosti con `RoomManager.touch.in_use` |

- [ ] **Step 5: Collega il titolo.** In `_ready`, prima di `_build()`, `GameState.load_game()`: se riesce si passano `Character.available()` e `GameState.character`, altrimenti `[Character.FIRST]` e `Character.FIRST`. La scelta va nello stesso `CanvasLayer` del menu ed è visibile solo quando lo è `_menu`. Con due o più personaggi la voce è `"Continua come %s"`, altrimenti resta `"Continua"`. In `_continue()`, dopo `load_game()`, se `choice.chosen` è diverso da `GameState.character` lo si assegna e si chiama `save_game()`.

- [ ] **Step 6:** `tools/test.sh title_choice` → `10 ok, 0 fail`. Poi, uno alla volta perché ognuno reimporta il progetto, `tools/test.sh screens`, `tools/test.sh test_mago.gd` e `tools/test.sh save` → tutto ok.

- [ ] **Step 7:** commit `feat: il personaggio si sceglie dal titolo`.

---

### Task 2: La sagoma di chi non è ancora libero

**Files:**
- Modify: `ui/character_choice.gd`, `ui/title.gd`
- Test: `tests/test_title_choice.gd`

**Interfaces:**
- Consumes: `CharacterChoice` e `_start()` del Task 1.
- Produces: in `CharacterChoice`, `func show_locked(ids: Array[String]) -> void` e `var shades: Array[CharacterVisual]`.

- [ ] **Step 1: Scrivi le prove che falliscono.**

| Prova | Cosa fa | Cosa pretende |
|---|---|---|
| `test_locked_friend_is_a_dark_shape` | `_start("arthur", ["sword"])` | `shades.size() == 1`; ogni sua `MeshInstance3D` ha un `material_override` non illuminato; `arrows` vuoto; voce `"Continua"`; nessuna `Label` visibile con `"Ambrosius"` |
| `test_nothing_to_choose_when_alone` | come sopra, `KEY_RIGHT` | `chosen == "arthur"` |
| `test_no_shapes_once_free` | `_start()` | `shades` vuoto |
| `test_without_a_save_only_arthur` | `GameState.save_enabled = false`, progresso `mago` e personaggio `mago` in memoria, `show_title()`; poi di nuovo con `{rotto` nel file | figura di Arthur, `shades` e `arrows` vuoti, `continue_button` nascosto |

- [ ] **Step 2:** `tools/test.sh title_choice` → le nuove falliscono.

- [ ] **Step 3: Implementa.** Il titolo chiama `show_locked` solo se la partita si è caricata, con gli id di `Character.ALL` che non sono in `available()`. Ogni sagoma è un `CharacterVisual` accanto alla figura: la prima in `(10.75, 0, -1.3)`, le eventuali altre 1.7 più a sinistra, girata a `PI * 0.92`, con un `StandardMaterial3D` unshaded `Color(0.035, 0.02, 0.07)`. A sinistra e non a destra: accanto al fuoco una figura tutta nera sembra un errore.

- [ ] **Step 4:** `tools/test.sh title_choice` → `14 ok, 0 fail`. Commit `feat: nel titolo si intravede chi è ancora da liberare`.

---

### Task 3: Immagini, istruzioni e prova finale

**Files:**
- Modify: `tools/screens.gd`, `README.md`

- [ ] **Step 1:** in `tools/screens.gd` aggiungi `title_mago` e `title_dark`. Scrivono una partita provvisoria in `user://screens_<pid>.json` e la cancellano alla fine, copie comprese: la partita vera non si tocca.
- [ ] **Step 2:** fai le due immagini a 1280×720, 1024×768 e 844×390 e confrontale con quelle qui sopra: nome, comandi e frecce leggibili, nulla fuori schermo, nulla sopra il menu.
- [ ] **Step 3:** `README.md`. In "Giocare", dopo la frase sul cambio al braciere: *"Oppure nella schermata principale, con sinistra e destra, prima di premere Continua."* In "Aggiungere un personaggio": chi è in `Character.ALL` compare da solo nel titolo, prima come sagoma e poi tra le scelte.
- [ ] **Step 4:** `tools/test.sh` → `365 ok, 0 fail`. `tools/web.sh` → nessun "MANCA QUALCOSA". Commit `docs: come si sceglie il personaggio dal titolo`.

- [ ] **STOP: prova dell'utente.** Dall'editor con F5, e con `tools/web.sh --prova` nel browser: cambiare con tastiera, mouse e, se c'è, gamepad; continuare; tornare al titolo. Nel browser si guarda anche che il primo cambio non faccia uno scatto.

- [ ] **Step 5, solo dopo il suo sì:** `tools/web.sh --vercel`, commit `build: versione web con la scelta del personaggio`, poi unione in `poc-metroidvania`. Il push pubblica il gioco: si fa solo se lo chiede.
