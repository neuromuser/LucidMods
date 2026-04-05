extends Node
const MOD_ID := "durability_tweaks"

var _config: Dictionary
var _durability_dict: Dictionary

func _init_mod(cfg: Dictionary) -> void:
    _config = cfg


func _game_ready() -> void:
    for item_id in ItemMap.all_item_ids:
        var item: Item = ItemMap.map(item_id)
        if item.max_durability > 1:
            _durability_dict[item] = item.max_durability
    _set_max_durability(_durability_dict)

func _set_max_durability(_dict: Dictionary) -> void:
    for item: Item in _dict.keys():
        item.max_durability = _dict[item] * _config.get("durability_multiplier", 1.0)


func _on_config_changed(new_config: Dictionary) -> void:
    _config = new_config
    _set_max_durability(_durability_dict)
