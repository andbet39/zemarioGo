extends Character
## Il cavaliere: spada che colpisce anche in corsa, martello lento che rompe.

const SWORD := preload("res://KayKit_Adventurers_2.0_FREE/Assets/gltf/sword_1handed.gltf")
const HAMMER := preload("res://assets/props/hammer.glb")
const SLASH := preload("res://visual/fx/slash.tscn")
const SICKLE := preload("res://hero/sickle.tscn")
## Il martello a riposo: di traverso sulla schiena, con la testa in basso.
const HAMMER_ON_BACK := Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(145.0)), Vector3(-0.3, 0.52, -0.4))


func _init() -> void:
	title = "Arthur"
	model = preload("res://KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb")
	attacks = [Hero.sword_attack, Hero.hammer_attack]
	controls = "J  spada     K  martello"


func _owned_actions() -> Array[String]:
	var owned: Array[String] = []
	for action: String in ["sword", "hammer"]:
		if GameState.has_flag(action):
			owned.append(action)
	return owned


func owns(hero: Hero, attack: Hero.Attack) -> bool:
	return hero.has_sword if attack == Hero.sword_attack else hero.has_hammer


func strike(hero: Hero, attack: Hero.Attack) -> void:
	hero.hitbox(attack).activate(attack.damage, attack.type, attack.strike_to - attack.strike_from)
	if attack == Hero.sword_attack:
		var slash: Node3D = SLASH.instantiate()
		slash.position = Vector3(hero.facing * 0.1, 1.1, 0.5)
		slash.scale.x = hero.facing
		hero.add_child(slash)
		Sound.play(&"swing", -5.0, 0.12)
		if hero.is_unhurt() and StarSky.is_complete("spada"):
			(SICKLE.instantiate() as Sickle).launch(hero)
	else:
		var dust: Node3D = Hero.DUST.instantiate()
		dust.position = hero.position + Vector3(hero.facing * 1.7, 0.1, 0.2)
		hero.get_parent().add_child(dust)
		Sound.play(&"slam", -4.0)
		SideCamera.shake_from(hero, 0.15, 0.2)


## Spada in mano e martello sulla schiena; durante la martellata il contrario.
func dress(hero: Hero, attack: Hero.Attack) -> void:
	var swinging := attack == Hero.hammer_attack
	if swinging:
		hero.visual.attach(Hero.HAND, HAMMER)
	elif hero.has_sword:
		hero.visual.attach(Hero.HAND, SWORD)
	else:
		hero.visual.clear(Hero.HAND)
	if hero.has_hammer and not swinging:
		hero.visual.attach(Hero.BACK, HAMMER, HAMMER_ON_BACK)
	else:
		hero.visual.clear(Hero.BACK)


func draw_icon(canvas: CanvasItem, action: String, at: Vector2, scale: float, alpha := 1.0, edge := Color.TRANSPARENT) -> void:
	var steel := Color(STEEL, alpha)
	var bronze := Color(BRONZE, alpha)
	if action == "sword":
		stroke(canvas, at + Vector2(-14, 14) * scale, at + Vector2(24, -24) * scale, 9.0 * scale, steel, edge)
		stroke(canvas, at + Vector2(-21, 3) * scale, at + Vector2(-3, 21) * scale, 7.0 * scale, bronze, edge)
		stroke(canvas, at + Vector2(-25, 25) * scale, at + Vector2(-15, 15) * scale, 7.0 * scale, bronze, edge)
	else:
		stroke(canvas, at + Vector2(-24, 26) * scale, at + Vector2(9, -9) * scale, 7.0 * scale, bronze, edge)
		stroke(canvas, at + Vector2(-8, -24) * scale, at + Vector2(24, 8) * scale, 21.0 * scale, steel, edge)
