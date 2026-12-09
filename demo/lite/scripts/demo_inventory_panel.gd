extends PanelContainer
## Refreshes the authored 4x2 slot grid. The eight Slot panels, their Icon and
## Count children, the header, and the theme all live in main.tscn; this script
## only copies the container's stacks into them.

@onready var _slots: Array[Node] = [
	$Margin/VBox/Grid/Slot0,
	$Margin/VBox/Grid/Slot1,
	$Margin/VBox/Grid/Slot2,
	$Margin/VBox/Grid/Slot3,
	$Margin/VBox/Grid/Slot4,
	$Margin/VBox/Grid/Slot5,
	$Margin/VBox/Grid/Slot6,
	$Margin/VBox/Grid/Slot7,
]


func show_container(container: ItemContainer) -> void:
	for index in _slots.size():
		var slot: ContainerSlot = container.slot_at(index)
		var stack: ItemStack = slot.stack if slot != null else null
		var icon: TextureRect = _slots[index].get_node("Icon")
		var count: Label = _slots[index].get_node("Count")
		if stack == null or stack.item == null:
			icon.texture = null
			count.text = ""
			continue
		icon.texture = stack.item.icon
		count.text = str(stack.quantity)