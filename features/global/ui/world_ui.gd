class_name WorldUI
extends Node

@export var faith_progress_bar: FaithProgressBar
@export var machine_ui: MachineUI
@export var spirit_ui: SpiritUI
@export var build_menu_button: Button
@export var build_selection_panel: MachineBuildSelectionPanel
@export var hotbar: Hotbar
@export var map: Map
@export var map_regions: Node
@export var tutorial_overlay: TutorialOverlay
@export var item_stack_list_panel: ItemStackListPanel
@export var cutscene_layer: CanvasLayer
@export var cutscene_player: VideoStreamPlayer
@export var music_player: AudioStreamPlayer
@export var help_overlay: HelpPanel
@export var telescope: Telescope
@export var offering_machine: OfferingMachine

var _gate: FeatureGate
var _was_paused := false
## Visibility of each HUD node before it was hidden, restored on show.
var _hud_visibility: Dictionary[Node, bool] = {}


func _ready() -> void:
	build_menu_button.pressed.connect(_on_build_menu_pressed)
	cutscene_player.finished.connect(_on_cutscene_finished)

	if map_regions == null:
		return
	for region : MapAreaTrigger in map_regions.get_children():
		region.region_entered.connect(_update_map)


func play_cutscene(stream: VideoStream) -> bool:
	if cutscene_player.is_playing() or stream == null:
		return false
	cutscene_player.stream = stream
	if cutscene_layer != null:
		cutscene_layer.show()
	cutscene_player.show()
	_was_paused = get_tree().paused
	get_tree().paused = true
	cutscene_player.play()
	return true


func _on_cutscene_finished() -> void:
	cutscene_player.hide()
	if cutscene_layer != null:
		cutscene_layer.hide()
	get_tree().paused = _was_paused
	music_player.play()


func _exit_tree() -> void:
	if cutscene_player.visible:
		get_tree().paused = _was_paused

func configure(
	faith: FaithManager,
	placement: MachinePlacementController,
	job_board: JobBoard,
	telescope_assembly: TelescopeAssembly,
	offering_machine: OfferingMachine,
	gate: FeatureGate = null,
	tutorial: TutorialDirector = null,
) -> void:
	faith_progress_bar.bind(faith)
	build_selection_panel.configure(placement)
	_bind_gate(gate)
	tutorial_overlay.bind(tutorial)
	spirit_ui.bind(job_board)
	spirit_ui.wander_requested.connect(_on_wander_requested)
	_bind_telescope(telescope_assembly)
	_bind_offering_machine(offering_machine)

func _bind_telescope(telescope_assembly: TelescopeAssembly) -> void:
	if telescope_assembly != null:
		telescope_assembly.telescope.help_requested.connect(_on_help_requested)

func _bind_offering_machine(machine: OfferingMachine) -> void:
	if machine != null:
		machine.all_stages_completed.connect(_on_demo_completed)

func _bind_gate(gate: FeatureGate) -> void:
	if _gate != null:
		_gate.changed.disconnect(_apply_gate)
	_gate = gate
	if _gate != null:
		_gate.changed.connect(_apply_gate)
	_apply_gate()


func _apply_gate() -> void:
	var build_allowed := FeatureGate.check(_gate, GameFeature.Id.BUILD_MENU)
	build_menu_button.disabled = not build_allowed
	if not build_allowed:
		build_selection_panel.close()
	if not FeatureGate.check(_gate, GameFeature.Id.MACHINE_UI):
		machine_ui.close()
	hotbar.set_interactive(FeatureGate.check(_gate, GameFeature.Id.HOTBAR))


func _on_build_menu_pressed() -> void:
	if build_selection_panel.visible:
		build_selection_panel.close()
	else:
		build_selection_panel.open()
		
func _on_wander_requested(target: Npc) -> void:
	if is_instance_valid(target):
		target.wander()

func toggle_map() -> void:
	map.visible = not map.visible
	map.fade_in_discovered_queue()
	
func _update_map(id: StringName) -> void:
	map.discover_region(id)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_map"):
		toggle_map()
		get_viewport().set_input_as_handled()
		


## Hides every HUD element (hotbar, faith bar, build button, panels, tutorial...)
## except the cutscene layer, and restores each one's previous visibility.
func set_hud_hidden(hidden: bool) -> void:
	if hidden:
		if not _hud_visibility.is_empty():
			return
		for node in _hud_nodes():
			_hud_visibility[node] = node.visible
			node.visible = false
	else:
		for node: Node in _hud_visibility:
			if is_instance_valid(node):
				node.visible = _hud_visibility[node]
		_hud_visibility.clear()


func _hud_nodes() -> Array[Node]:
	var nodes: Array[Node] = []
	for child in get_children():
		if child is CanvasItem:
			nodes.append(child)
	# CanvasLayers don't inherit visibility from their parents, so collect them all.
	for layer in find_children("*", "CanvasLayer", true, false):
		if layer != cutscene_layer:
			nodes.append(layer)
	return nodes

func _on_help_requested(text: String) -> void:
	help_overlay.open(text)

func _on_demo_completed(text: String) -> void:
	help_overlay.open(text)
