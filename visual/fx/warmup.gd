extends Node3D
## Mostra per un istante, minuscolo e dentro l'eroe, ogni effetto del combattimento. Così la scheda
## grafica lo prepara all'avvio e il primo colpo non fa singhiozzare il gioco.

const SCENES: Array[PackedScene] = [
	preload("res://visual/fx/slash.tscn"),
	preload("res://visual/fx/dust.tscn"),
	preload("res://visual/fx/sparks.tscn"),
	preload("res://visual/fx/glint.tscn"),
	preload("res://visual/fx/gather.tscn"),
	preload("res://visual/fx/orb_pop.tscn"),
	preload("res://visual/fx/stars.tscn"),
	preload("res://visual/fx/splash.tscn"),
	preload("res://visual/fx/bubbles.tscn"),
	preload("res://visual/fx/blast.tscn"),
]
const SPELLS: Array[PackedScene] = [preload("res://hero/dart.tscn"), preload("res://hero/lume.tscn"), preload("res://hero/sickle.tscn")]
const LUME := preload("res://hero/lume.tscn")
const SPELL_SECONDS := 0.4
## Lo strato dell'eroe, che la sua luce rischiara sempre.
const LIT_LAYER := 2
const STAR_NEAR := preload("res://world/scenery/shaders/star_near.gdshader")


func _ready() -> void:
	scale = Vector3.ONE * 0.001
	for scene in SCENES:
		var effect: Node3D = scene.instantiate()
		for particles: CPUParticles3D in ([effect] + effect.get_children()).filter(func(n: Node) -> bool: return n is CPUParticles3D):
			particles.local_coords = true
		add_child(effect)
	for scene in SPELLS:
		_show_briefly(scene.instantiate())
	_show_briefly(_lit_lume())
	# Le stelle non aspettano di trovarne una: all'inizio il cielo è vuoto, e la prima si raccoglie giocando.
	var near := ShaderMaterial.new()
	near.shader = STAR_NEAR
	_show_briefly(_card(QuadMesh.new(), near))
	_show_briefly(_card(StarField.star_mesh(), StarField.look))
	_show_briefly(_card(QuadMesh.new(), CharacterVisual.STAR_CLOAK))


## Il lume com'è in volo, dentro la sua luce, e con l'onda che apre quando si ferma: per il browser un oggetto
## illuminato vuole un programma diverso da quello di uno al buio.
func _lit_lume() -> Node3D:
	var lume: Node3D = LUME.instantiate()
	for part: GeometryInstance3D in lume.find_children("*", "GeometryInstance3D", true, false):
		part.layers = LIT_LAYER
		part.visible = true
	return lume


func _card(mesh: Mesh, material: Material) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.mesh = mesh
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return card


func _show_briefly(node: Node3D) -> void:
	add_child(node)
	get_tree().create_timer(SPELL_SECONDS).timeout.connect(node.queue_free)
