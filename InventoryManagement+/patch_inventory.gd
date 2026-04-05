extends Inventory

func sort() -> void:
    if creative: return
    for i in range(capacity):
        if items[i] == null:
            continue
        var item_data: Item = ItemMap.map(items[i].id)
        if items[i].count >= item_data.stack_size:
            continue
        for j in range(i + 1, capacity):
            if items[j] == null or items[j].id != items[i].id:
                continue
            var transfer: int = min(items[j].count, item_data.stack_size - items[i].count)
            items[i].count += transfer
            items[j].count -= transfer
            set_item(i, items[i])
            if items[j].count <= 0:
                set_item(j, null)
            else:
                set_item(j, items[j])

            _play_transfer_sound(i)
            await get_tree().create_timer(0.05).timeout

            if items[i].count >= item_data.stack_size:
                break

    var filled: Array[ItemState] = []
    for i in range(capacity):
        if items[i] != null:
            filled.append(items[i])
    if filled.is_empty():
        return
    filled.sort_custom(func(a, b): return a.id < b.id)

    var already_sorted := true
    for i in range(filled.size()):
        if items[i] != filled[i]:
            already_sorted = false
            break
    if already_sorted:
        return

    for i in range(filled.size()):
        if items[i] == filled[i]:
            continue

        var found_j := -1
        for j in range(i + 1, capacity):
            if items[j] == filled[i]:
                found_j = j
                break

        if found_j == -1:
            continue

        var temp: ItemState = items[i]
        set_item(i, items[found_j])
        set_item(found_j, temp)

        _play_transfer_sound(i)
        await get_tree().create_timer(0.05).timeout
        
func _is_equal(a: ItemState, b: ItemState) -> bool:
    if a == null and b == null: return true
    if a == null or b == null:  return false
    return a.id == b.id and a.count == b.count

func autostack() -> void:
    if creative: return
    var destination: Inventory = self

    var cache_cube_open: bool = is_instance_valid(InventorySlot.cache_cube_inventory)
    var fusion_open:     bool = Ref.game_menu.inventory_screen == 0 and not Ref.main.creative
    var equipment_open:  bool = Ref.game_menu.inventory_screen == 1

    var tertiary: Inventory = null
    if cache_cube_open:   tertiary = InventorySlot.cache_cube_inventory
    elif fusion_open:     tertiary = Ref.player_fusion_source
    elif equipment_open:  tertiary = Ref.player_equipment

    var source: Inventory = null
    if destination == Ref.player_hotbar or destination == Ref.player_inventory:
        source = tertiary if is_instance_valid(tertiary) \
                          else (Ref.player_inventory if destination == Ref.player_hotbar \
                                                     else Ref.player_hotbar)
    elif is_instance_valid(tertiary) and destination == tertiary:
        source = Ref.player_hotbar
    else:
        return

    if not is_instance_valid(source):
        return

    var wanted_ids: Dictionary = {}
    for i in range(destination.capacity):
        if destination.items[i] != null:
            wanted_ids[destination.items[i].id] = true

    if wanted_ids.is_empty():
        return

    var _try_move := func(src_inv: Inventory, src_idx: int) -> bool:
        var src_state: ItemState = src_inv.items[src_idx]
        if src_state == null or not wanted_ids.has(src_state.id):
            return false
        var src_item: Item = ItemMap.map(src_state.id)
        var moved := false

        for d in range(destination.capacity):
            if src_state.count <= 0:
                break
            var dst_state: ItemState = destination.items[d]
            if dst_state == null or dst_state.id != src_state.id:
                continue
            if dst_state.count >= src_item.stack_size:
                continue
            var transfer: int = min(src_state.count, src_item.stack_size - dst_state.count)
            dst_state.count += transfer
            destination.set_item(d, dst_state)
            src_state.count -= transfer
            moved = true

        if src_state.count > 0:
            for d in range(destination.capacity):
                if destination.items[d] != null:
                    continue
                var dst_slot: InventorySlot = destination.widget.get_child(d)
                if not dst_slot.can_hold(src_item):
                    continue
                destination.set_item(d, src_state.duplicate())
                src_state.count = 0
                moved = true
                break

        if src_state.count <= 0:
            src_inv.set_item(src_idx, null)
        else:
            src_inv.set_item(src_idx, src_state)

        return moved

    var sources: Array = [source]
    if destination == tertiary:
        sources.append(Ref.player_inventory)

    for src_inv in sources:
        if not is_instance_valid(src_inv):
            continue
        for i in range(src_inv.capacity):
            if _try_move.call(src_inv, i):
                _play_transfer_sound(i)
                await get_tree().create_timer(0.05).timeout

func _play_transfer_sound(slot_index: int) -> void:
    if not is_instance_valid(widget):
        return
    var slot_node: Node = widget.get_child(slot_index)
    if slot_node and slot_node.has_method("play_transfer_sound"):
        slot_node.play_transfer_sound()
