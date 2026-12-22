class_name EraImageBuilder extends AbstractEraNodeBuilder
## 图片 builder。
## 
## 由 [code]Era.image[/code] 产出，产物是一个 [TextureRect]。[br]
## 头像、立绘和图标都用它。

var _texture: Texture2D


func _init(texture: Texture2D) -> void:
	_texture = texture


## 造一个图片节点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.image(preload("res://assets/hoshino.png")).max_size(64, 64))
## [/codeblock]
func build():
	var rect := TextureRect.new()
	rect.texture = _texture
	rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_mark_consumed()
	return apply_properties(rect)


## 换一张图。
## 
## [param texture]： 要显示的贴图。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.image(null).texture(preload("res://assets/hoshino.png"))
## [/codeblock]
func texture(texture: Texture2D):
	property_setters.append(func(v: Control): v.texture = texture)
	return self


## 撑开方式，直接用 Godot 的 [enum TextureRect.ExpandMode]。
## 
## [param mode]： 例如 [code]TextureRect.EXPAND_IGNORE_SIZE[/code]。
func expand_mode(mode: int):
	property_setters.append(func(v: Control): v.expand_mode = mode)
	return self


## 拉伸方式，直接用 Godot 的 [enum TextureRect.StretchMode]。
## 
## [param mode]： 例如 [code]TextureRect.STRETCH_KEEP_ASPECT_CENTERED[/code]。
func stretch_mode(mode: int):
	property_setters.append(func(v: Control): v.stretch_mode = mode)
	return self
