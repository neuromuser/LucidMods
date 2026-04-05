extends "res://main/entity/leviathan/leviathan.gd"

func attempt_melt() -> void :
    %MeltRayCast3D.global_position = get_melt_position()
    %MeltRayCast3D.force_raycast_update()
    if %MeltRayCast3D.is_colliding():
        var melt_position: Vector3 = %MeltRayCast3D.get_collision_point() - Vector3(0, 0.5, 0)
        var dont_grief_near_anchors: bool  = get_meta("dont_grief_near_anchors", true)
        var dont_grief_pocket: bool  = get_meta("dont_grief_pocket", true)
        var _range: int  = get_meta("anchors_antigrief_range", 100)
        if dont_grief_pocket and Ref.world.current_dimension == LucidBlocksWorld.Dimension.POCKET:
            return
        if dont_grief_near_anchors:
            for pos in Ref.world.respawn_positions:
                if melt_position.distance_squared_to(pos) < (_range * _range):
                    return
        
        super.attempt_melt()
