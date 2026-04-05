extends "res://main/items/held_item/held_explosive/physical_explosive/explosion/explosion.gd"

func explode_blocks() -> void:
    var dont_grief_pocket: bool = get_meta("dont_grief_pocket", true)
    var dont_grief_near_anchors: bool  = get_meta("dont_grief_near_anchors", true)
    var _range: int  = get_meta("anchors_antigrief_range", 100)

    if dont_grief_pocket and Ref.world.current_dimension == LucidBlocksWorld.Dimension.POCKET:
        return
    if dont_grief_near_anchors:
        for pos in Ref.world.respawn_positions:
            if global_position.distance_squared_to(pos) < (_range * _range):
                return
    super.explode_blocks()
