## Constants for the InputMap action names used by the ItemVault demos.
## Bindings are registered in project.godot under [input]. Demos MUST use
## these action names via [code]event.is_action_pressed(NAME)[/code],
## never check raw key/button constants like [code]MOUSE_BUTTON_LEFT[/code].
class_name ItemVaultInputActions
extends RefCounted

const SELECT: StringName = &"inventory_select"
const ALTERNATE: StringName = &"inventory_alternate"

const MOVE_UP: StringName = &"player_move_up"
const MOVE_DOWN: StringName = &"player_move_down"
const MOVE_LEFT: StringName = &"player_move_left"
const MOVE_RIGHT: StringName = &"player_move_right"