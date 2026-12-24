extends AbstractViewBuilder

class_name FluentButtonBuilder

## 选项编号元数据键。设置后由 EraScreenSystem 收集处理点击与数字键。
const OPTION_META: StringName = &"option_id"

var _text: String = ""
var _option_id: int = -1
var _show_number: bool = true

func text(value:String)->FluentButtonBuilder:
	_text = value
	return self

## 设为可选动作项。[param show_number] 为 [code]true[/code] 时文字前自动带编号前缀。
func option(id:int, show_number:bool = true)->FluentButtonBuilder:
	_option_id = id
	_show_number = show_number
	return self

func align(value:HorizontalAlignment)->FluentButtonBuilder:
	property_setters.append(func(button:Button): button.alignment = value)
	return self

func color(value:Color)->FluentButtonBuilder:
	property_setters.append(func(button:Button): button.add_theme_color_override("font_color", value))
	return self

func pressed(on_pressed:Callable)->FluentButtonBuilder:
	property_setters.append(func(button:Button): button.pressed.connect(on_pressed))
	return self
	
func min_height(height:float)->FluentButtonBuilder:
	property_setters.append(func(button:Button): button.custom_minimum_size.y = height)
	return self
	
func font_size(font_size_value:int)->FluentButtonBuilder:
	property_setters.append(func(button:Button):
		button.add_theme_font_size_override("font_size", font_size_value)
	)
	return self

func build():
	var button := Button.new()
	if _option_id >= 0:
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.set_meta(OPTION_META, _option_id)
		button.text = "[%d] %s" % [_option_id, _text] if _show_number else _text
	else:
		button.text = _text
	return apply_properties(button)
