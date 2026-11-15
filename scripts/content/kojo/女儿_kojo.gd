extends KojoBook
## 女儿的口上（普通 GDScript 函数）
##
## 和写普通剧情脚本一样：Era.print / if / pick_random；
## 口上函数无参，会话态从 KojoSystem pull，玩家数据从 GameModel pull：
## [codeblock]
## var kojo := EraArchitecture.instance.kojo_system
## var game := EraArchitecture.instance.game_model
## var speaker := kojo.current_speaker
## var player := game.player()
## [/codeblock]
## 称呼统一走 [method Character.name_for]（自带 null 回退）。

func _build() -> void:
	register(&"morning", _morning)
	register(&"after_training", _after_training)
	register(&"act_cute", _act_cute)
	register(&"daily", _daily)
	register(&"caress", _caress)


func _morning() -> Variant:
	var speaker: Character = EraArchitecture.instance.kojo_system.current_speaker
	var player := EraArchitecture.instance.game_model.player()
	var relations := speaker.get_component(RelationComponent) as RelationComponent
	
	Era.print("早上好，%s。" % speaker.name_for(player))
	
	if relations != null and relations.relation_to(&"player") >= 30:
		Era.print("今天也要一起加油哦。")
	
	var random_line: String = ["天气真好。", "要一起出门吗？"].pick_random()
	Era.print(random_line)
	return null


func _after_training() -> Variant:
	var speaker: Character = EraArchitecture.instance.kojo_system.current_speaker
	var player := EraArchitecture.instance.game_model.player()
	var relations := speaker.get_component(RelationComponent) as RelationComponent
	
	Era.print("（%s 把我抱在怀里。）" % speaker.name_for(player))
	
	if relations != null and relations.relation_to(&"player") >= 50:
		Era.print("……嗯，最喜欢你了。")
	else:
		Era.print("……别碰我。")
		
	return null


## 带按钮的口上：打印选项 → await Era.input() → 返回选中的编号。
func _act_cute() -> Variant:
	var speaker: Character = EraArchitecture.instance.kojo_system.current_speaker
	var player := EraArchitecture.instance.game_model.player()
	Era.print("（%s 抬头看着你。）" % speaker.name_for(player))
	Era.print_button("摸摸头", 0)
	Era.print_button("抱抱", 1)
	Era.print_button("算了", 2)
	
	var picked: int = await Era.input()
	match picked:
		0:
			Era.print("……嘿嘿。", Era.Style.ACCENT)
		1:
			Era.print("（紧紧抱住。）", Era.Style.ACCENT)
		2:
			Era.print("……嗯。", Era.Style.DIM)
	return picked


## sync 口上：只打印、不等待（函数里没有 await）。
func _daily() -> Variant:
	var speaker: Character = EraArchitecture.instance.kojo_system.current_speaker
	var player := EraArchitecture.instance.game_model.player()
	Era.print("（%s 今天也很有精神。）" % speaker.name_for(player))
	
	return null


## 主角没绑定（player 为 null）时用不含对方称呼的安全文案；
## 非空分支直接走 name_for（自带 null 回退）。
func _caress() -> Variant:
	var speaker: Character = EraArchitecture.instance.kojo_system.current_speaker
	var player := EraArchitecture.instance.game_model.player()

	if player == null:
		var speaker_name: String = speaker.display_name if speaker != null and speaker.display_name != "" else "女儿"
		await Era.print_wait("%s感受着父亲的手掌抚摸着自己的脑袋。" % speaker_name)
	else:
		await Era.print_wait("{name_1}看着{name_2}，感受着父亲的手掌抚摸着自己的脑袋。".\
				format({"name_1": speaker.name_for(player), "name_2": player.name_for(speaker)}))
	await Era.print_wait("或许，明天就会有吃不完的零食？")
	await Era.print_wait("女儿不禁笑出了声")

	return null
