extends Node
const MOD_ID := "InventoryManagement+"

var _patch_inventory: GDScript
var _patch_inventory_slot: GDScript
var _patch_game_menu: GDScript
var _config: Dictionary

var _cached_fusion_screen: FusionScreen = null

func _init_mod(cfg: Dictionary) -> void:
    _config = cfg
    
func _register_inputs() -> void:
    _add_action("fuse", _config.get("fuse", "F"))
    _add_action("trash_item", _config.get("trash_item", "Delete"))

func _add_action(action_name: String, key_string: String) -> void:
    if InputMap.has_action(action_name):
        InputMap.erase_action(action_name)

    var keycode: Key = OS.find_keycode_from_string(key_string)
    if keycode == KEY_NONE:
        ModLoader.log_mod(MOD_ID, "WARNING: unknown key '%s' for action '%s'" % [key_string, action_name])
        return

    var event := InputEventKey.new()
    event.physical_keycode = keycode

    InputMap.add_action(action_name)
    InputMap.action_add_event(action_name, event)
    ModLoader.log_mod(MOD_ID, "Registered action '%s' -> %s" % [action_name, key_string])


func _game_ready() -> void:
    _register_inputs()
    
    if InputMap.has_action("fuse"):
        var events = InputMap.action_get_events("fuse")
        ModLoader.log_mod(MOD_ID, "Debug: 'fuse' has %d events assigned." % events.size())
    
    _patch_inventory = load("res://mods/InventoryManagement+/patch_inventory.gd")
    _patch_inventory_slot = load("res://mods/InventoryManagement+/patch_inventory_slot.gd")
    _patch_game_menu = load("res://mods/InventoryManagement+/patch_game_menu.gd")

    if not _patch_inventory or not _patch_inventory_slot or not _patch_game_menu:
            ModLoader.log_mod(MOD_ID, "ERROR: InventoryManagement+ failed to load! If you see this, please tell it the author of this mod.")
            return
    
    for inv in [
        Ref.player_inventory,
        Ref.player_hotbar,
        Ref.player_fusion_source,
        Ref.player_fusion_result,
        Ref.player_equipment,
    ]:
        if is_instance_valid(inv):
            _patch_node(inv, _patch_inventory)
    
    get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
    var patch_to_apply: GDScript = null
    
    var script : GDScript = node.get_script()
    var path : String = script.resource_path if script else ""
    
    if node is Inventory:
        patch_to_apply = _patch_inventory

    if node is GameMenu:
        patch_to_apply = _patch_game_menu
    if node is InventorySlot:
        if path == "res://main/ui/menu/game_menu/inventory_widget/inventory_slot/inventory_slot.gd":
            patch_to_apply = _patch_inventory_slot

    if patch_to_apply:
        _patch_node(node, patch_to_apply)
        
func _patch_node(node: Node, new_script: GDScript) -> void:
    if not node.is_node_ready():
        await node.ready
    var saved_data := {}
    for prop in node.get_property_list():
        if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
            saved_data[prop.name] = node.get(prop.name)
    node.set_script(new_script)
    
    for key in saved_data:
        node.set(key, saved_data[key])

    if node.has_method("initialize"):
        if node is InventorySlot:
            node.initialize(node.get("item"), false, node.get("index"))
        else:
            node.initialize()



func _process(_delta: float) -> void:
    if Input.is_action_just_pressed("fuse"):
        if not is_instance_valid(_cached_fusion_screen):
            _cached_fusion_screen = _find_fusion_screen()
        
        if _cached_fusion_screen:
            if not _cached_fusion_screen.has_node("%FusionTimer"): return
            var timer :Timer = _cached_fusion_screen.get_node("%FusionTimer")
            if timer.time_left > 0.0: return
            _cached_fusion_screen._on_fusion_button_down()
            _cached_fusion_screen._on_fusion_button_pressed()
            _cached_fusion_screen._on_fusion_button_up()
    if Input.is_action_just_pressed("trash_item"):
        var slot = InventorySlot.hovered_slot
        if slot == null or slot.item == null or slot.infinite or slot.locked: return
        if slot.inventory:
            slot.inventory.set_item(slot.index, null)
        if slot.has_node("%TrashSound"):
            slot.get_node("%TrashSound").play()
            

func _find_fusion_screen(node: Node = get_tree().root) -> FusionScreen:
    if node is FusionScreen:
        return node

    for child in node.get_children():
        var found = _find_fusion_screen(child)
        if found:
            return found
    return null
