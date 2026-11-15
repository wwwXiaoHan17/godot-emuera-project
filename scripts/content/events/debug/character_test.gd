extends EraEvent


const MAID_PROTO = preload("uid://68sawbeajo03")
const DAUGHTER_PROTO = preload("uid://ssgh4v2btjub")
const FATHER_PROTO = preload("uid://3gexeyefi7mj")

func run(context: EventContext) -> GDScript:
	print(context)
	var game := context.model(GameModel.NAME) as GameModel
	

	#Era.set_character_book(CharacterSetup.ensure(game.character_book))
	
	# 由于Godot的直接“=”其实是浅Copy。
	var character_book: CharacterBook = game.character_book if game.character_book != null else CharacterBook.new()

	
	if character_book.find(&"maid") == null:
		character_book.add(MAID_PROTO.spawn(&"maid"))
	
	Era.set_character_book(character_book)

	
	
	
	var character = game.character_book.find(&"maid")
	var life = character.get_component(LifeComponent) as LifeComponent
	
	while true:
		Era.print_button("减少10生命值", 0)
		Era.print_button("增加10生命值", 1)
		
		
		match await Era.input():
			0:
				life.hurt(10)
			1:
				life.heal(10)
		Era.print(character.callname + "的生命值为：" + str(life.value))
		if life.value > 50:
			Era.print(character.callname + "非常健康")
		elif life.value <= 50 and life.value > 0:
			Era.print(character.callname + "不太非常健康哦")
		elif life.value <= 0:
			Era.print(character.callname + "死亡")
			break
	return
		
