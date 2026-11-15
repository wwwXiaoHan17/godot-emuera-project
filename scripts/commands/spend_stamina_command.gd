class_name SpendStaminaCommand
extends AbstractCommand
## 消耗体力（角色数据写一律走 Command）。

var character_id: StringName
var amount: int


func _init(id: StringName, value: int) -> void:
	character_id = id
	amount = value


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(character_id) if game != null else null
	if character == null:
		push_warning("SpendStaminaCommand：找不到角色「%s」" % character_id)
		return
	var stamina := character.get_component(StaminaComponent) as StaminaComponent
	if stamina == null:
		push_warning("SpendStaminaCommand：角色「%s」没有 StaminaComponent" % character_id)
		return
	stamina.spend(amount)
