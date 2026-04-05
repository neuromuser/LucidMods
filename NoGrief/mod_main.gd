extends Node
const MOD_ID := "NoGrief"

var _patch_explosion: GDScript
var _patch_leviathan: GDScript
var _config: Dictionary

func _init_mod(cfg: Dictionary) -> void:
    _config = cfg
    ModLoader.log_mod(MOD_ID, "Initialized pocket=" + str(_config.get("dont_grief_pocket", true)) 
        + ", anchors=" + str(_config.get("dont_grief_near_anchors", true)))


func _game_ready() -> void:
    _patch_explosion = load("res://mods/NoGrief/patch_explosion.gd")
    _patch_leviathan = load("res://mods/NoGrief/patch_leviathan.gd")
   
    if not _patch_explosion:
            ModLoader.log_mod(MOD_ID, "ERROR: patch_explosion.gd failed to load")
            return
    if not _patch_leviathan:
        ModLoader.log_mod(MOD_ID, "ERROR: patch_leviathan.gd failed to load")
        return

    get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
    if node is Explosion:
        node.set_meta("dont_grief_pocket", _config.get("dont_grief_pocket", true))
        node.set_meta("dont_grief_near_anchors", _config.get("dont_grief_near_anchors", true))
        node.set_meta("anchors_antigrief_range", _config.get("anchors_antigrief_range", 100))
        node.set_script(_patch_explosion)
        ModLoader.log_mod(MOD_ID, "Patched Explosion: %s" % node.name)

    elif node is Leviathan:
        node.set_meta("dont_grief_pocket", _config.get("dont_grief_pocket", true))
        node.set_meta("dont_grief_near_anchors", _config.get("dont_grief_near_anchors", true))
        node.set_meta("anchors_antigrief_range", _config.get("anchors_antigrief_range", 100))
        node.set_script(_patch_leviathan)
        ModLoader.log_mod(MOD_ID, "Patched Leviathan: %s" % node.name)
    
func _on_config_changed(new_config: Dictionary) -> void:
    _config = new_config
    ModLoader.log_mod(MOD_ID, "Config updated")
