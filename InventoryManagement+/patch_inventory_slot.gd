extends InventorySlot

static func transfer_scroll(slot: InventorySlot, secondary: bool = false) -> void:
    if slot.item == null or slot.item.count <= 0 or slot.inventory.creative:
        return

    var source_state: ItemState = slot.item
    var source_item: Item = ItemMap.map(slot.item.id)
    var source_inventory: Inventory = slot.inventory
    
    
    
    var is_fusion_res: bool = (source_inventory == Ref.player_fusion_result)

    var destination_inventory: Inventory = null
    var spill_over_inventory: Inventory = null

    var cache_cube_open: bool = is_instance_valid(cache_cube_inventory)
    var fusion_open: bool = Ref.game_menu.inventory_screen == 0 and not Ref.main.creative
    var equipment_open: bool = Ref.game_menu.inventory_screen == 1

    if source_inventory == Ref.player_hotbar or source_inventory == Ref.player_inventory:
        var opposite: Inventory = Ref.player_inventory if source_inventory == Ref.player_hotbar else Ref.player_hotbar
        var tertiary: Inventory = null
        if cache_cube_open: tertiary = cache_cube_inventory
        elif fusion_open: tertiary = Ref.player_fusion_source
        elif equipment_open: tertiary = Ref.player_equipment

        if secondary and is_instance_valid(tertiary):
            destination_inventory = tertiary
            spill_over_inventory = opposite
        else:
            destination_inventory = opposite
            spill_over_inventory = tertiary
    elif is_fusion_res:
        destination_inventory = Ref.player_fusion_source
        spill_over_inventory = Ref.player_inventory
    else:
        destination_inventory = Ref.player_hotbar if secondary else Ref.player_inventory
        spill_over_inventory = Ref.player_inventory if secondary else Ref.player_hotbar

    for current_inv in [destination_inventory, spill_over_inventory]:
        if not is_instance_valid(current_inv):
            continue

        for i in range(current_inv.capacity):
            var other_slot: InventorySlot = current_inv.widget.get_child(i)
            var slot_state: ItemState = other_slot.item

            if not other_slot.can_hold(source_item):
                continue

            if slot_state != null and slot_state.id == source_state.id and slot_state.count < source_item.stack_size:
                var move_amt: int = source_state.count if is_fusion_res else 1
                var space_available: int = source_item.stack_size - slot_state.count
                var actual_move: int = min(move_amt, space_available)

                slot_state.count += actual_move
                current_inv.set_item(i, slot_state)
                
                if not source_inventory.creative:
                    source_state.count -= actual_move
                    if source_state.count <= 0:
                        source_inventory.set_item(slot.index, null)
                    else:
                        source_inventory.set_item(slot.index, source_state)
                
                slot.play_transfer_sound()
                
                if not is_fusion_res or source_state.count <= 0:
                    return

        for i in range(current_inv.capacity):
            var other_slot: InventorySlot = current_inv.widget.get_child(i)
            if other_slot.item == null and other_slot.can_hold(source_item):
                var move_amt: int = source_state.count if is_fusion_res else 1
                var new_state: ItemState = source_state.duplicate()
                new_state.count = move_amt
                current_inv.set_item(i, new_state)

                if not source_inventory.creative:
                    source_state.count -= move_amt
                    if source_state.count <= 0:
                        source_inventory.set_item(slot.index, null)
                    else:
                        source_inventory.set_item(slot.index, source_state)

                slot.play_transfer_sound()
                return

func swap_to_hotbar_slot(target_index: int) -> void:
    var hotbar: Inventory = Ref.player_hotbar
    if not is_instance_valid(hotbar) or target_index >= hotbar.capacity:
        return
    if locked or infinite:
        return
    if not is_instance_valid(self.inventory) or self.index < 0 or self.index >= self.inventory.capacity:
        return

    var target_slot_widget: InventorySlot = hotbar.widget.get_child(target_index)
    if not is_instance_valid(target_slot_widget):
        return
    if target_slot_widget.locked or target_slot_widget.infinite:
        return

    var hovered_item: ItemState = self.item
    var hotbar_item: ItemState = hotbar.items[target_index]
    
    if hovered_item != null:
        if not target_slot_widget.can_hold(ItemMap.map(hovered_item.id)):
            return

    if hotbar_item != null:
        if not self.can_hold(ItemMap.map(hotbar_item.id)):
            return

    hotbar.set_item(target_index, hovered_item)
    if not inventory.creative: self.inventory.set_item(self.index, hotbar_item)

    play_transfer_sound()
    
func _input(event: InputEvent) -> void :
    if locked or not visible or unavailable:
        return
    for i in range(1, 7):
        if event.is_action_pressed("hotbar_" + str(i)) and state == IDLE and hovered_over:
            swap_to_hotbar_slot(i - 1)
            get_viewport().set_input_as_handled()
            break
    
    var is_transferring: bool = Input.is_action_pressed("transfer_stack") or Input.is_action_pressed("transfer_stack_secondary")

    if Input.is_action_pressed("hotbar_next") and hovered_over and state == IDLE and item_widget != null and item_widget.item != null:
        transfer_scroll(self)
    elif Input.is_action_pressed("hotbar_back") and hovered_over and state == IDLE and item_widget != null and item_widget.item != null:
        transfer_scroll(self, true)
    elif event.is_action_pressed("select", false) and not is_transferring and hovered_over and state == IDLE and item_widget != null and item_widget.item != null:
        pick_up(self)
    elif not can_accept and event.is_action_pressed("select", false) and not is_transferring and hovered_over and state == HOLDING_ITEM:
        pick_up(self)
    elif event.is_action_pressed("select", false) and not is_transferring and hovered_over and state == HOLDING_ITEM:
        drop(self)
    elif event.is_action_pressed("collect") and not Input.is_action_pressed("transfer_stack_secondary") and hovered_over and state == IDLE:
        inventory.sort()
    elif event.is_action_pressed("collect") and Input.is_action_pressed("transfer_stack_secondary") and hovered_over and state == IDLE:
        inventory.autostack()
    elif Input.is_action_pressed("half_deposit") and event.is_action_pressed("deposit") and hovered_over and state == HOLDING_ITEM:
        deposit(self, true)
    elif event.is_action_pressed("deposit") and hovered_over and state == HOLDING_ITEM:
        deposit(self)
    elif event.is_action_pressed("collect") and hovered_over and state == HOLDING_ITEM:
        collect(self)

func _on_inventory_opened() -> void :
    set_process(true)
    set_process_input(true)

func _on_inventory_closed() -> void :
    set_process(false)
    set_process_input(false)

func _process(_delta: float) -> void:
    if not is_instance_valid(inventory):
        return
    if hovered_over and state == IDLE and Input.is_action_pressed("select") and item_widget != null and item_widget.item != null:
        if Input.is_action_pressed("transfer_stack_secondary"):
            transfer_stack(self, true)
        elif Input.is_action_pressed("transfer_stack"):
            transfer_stack(self)
