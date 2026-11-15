class_name SpendEnergyCommand
extends AbstractCommand
## 消耗精力（角色数据写一律走 Command）。

var character_id: StringName
var amount: int


func _init(id: StringName, value: int) -> void:
	character_id = id
	amount = value


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(character_id) if game != null else null
	if character == null:
		push_warning("SpendEnergyCommand：找不到角色「%s」" % character_id)
		return
	var energy := character.get_component(EnergyComponent) as EnergyComponent
	if energy == null:
		push_warning("SpendEnergyCommand：角色「%s」没有 EnergyComponent" % character_id)
		return
	energy.spend(amount)
