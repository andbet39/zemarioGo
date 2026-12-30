class_name MosaicPuzzle
extends Node3D
## L'enigma dell'Archivio. Le cornici delle cinque costellazioni hanno i colori delle campane: suonate da sinistra a
## destra, come si legge un libro, aprono la nicchia. L'origine è al centro del pannello di mezzo.

const ORDER: Array[int] = [0, 1, 0, 2, 1]
const FLAG := "citta/mosaico"
const PANELS: Array[PackedScene] = [
	preload("res://assets/city/mosaic_spada.glb"),
	preload("res://assets/city/mosaic_corona.glb"),
	preload("res://assets/city/mosaic_torre.glb"),
	preload("res://assets/city/mosaic_lanterna.glb"),
	preload("res://assets/city/mosaic_campana.glb"),
]
const STEP := 4.1
const LIT := 2.6

var _step := 0
var _glows: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []


func _ready() -> void:
	for i in PANELS.size():
		var panel: Node3D = PANELS[i].instantiate()
		panel.position.x = (i - 2) * STEP
		add_child(panel)
		_glows.append(panel.find_child("*_glow", true, false))
		var light := OmniLight3D.new()
		light.position = Vector3((i - 2) * STEP, 0.0, 1.6)
		light.light_color = Water.COLORS[ORDER[i]].lerp(Color.WHITE, 0.4)
		light.omni_range = 4.0
		light.light_volumetric_fog_energy = 0.0
		add_child(light)
		_lights.append(light)
	for bell: WaterBell in get_parent().get_parent().find_children("*", "WaterBell", true, false):
		bell.rung.connect(_on_rung)
	if GameState.has_flag(FLAG):
		_step = ORDER.size()
	_show()


## Quanti rintocchi giusti di fila.
func step() -> int:
	return _step


## Quali pannelli sono accesi, da sinistra.
func panels() -> Array[bool]:
	var lit: Array[bool] = []
	for glow in _glows:
		lit.append(glow.visible)
	return lit


func _on_rung(level: int) -> void:
	if _step == ORDER.size():
		return
	if level == ORDER[_step]:
		_step += 1
	else:
		_step = 1 if level == ORDER[0] else 0
		Sound.play(&"bell_dull", -8.0)
	_show()
	if _step == ORDER.size():
		Sound.play(&"reveal")
		SideCamera.shake_from(self, 0.15, 0.5)
		GameState.set_flag(FLAG)


func _show() -> void:
	for i in _glows.size():
		_glows[i].visible = i < _step
		_lights[i].light_energy = LIT if i < _step else 0.0
