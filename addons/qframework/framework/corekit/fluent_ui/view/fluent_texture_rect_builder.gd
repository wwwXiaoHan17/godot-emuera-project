class_name FluentTextureRectBuilder extends AbstractViewBuilder

func texture(texture: Texture2D)->FluentTextureRectBuilder:
	property_setters.append(func(rect: TextureRect): rect.texture = texture)
	return self	

func custom_maximum_size(x: float = -1, y: float = -1):
	property_setters.append(func(rect: TextureRect): rect.custom_maximum_size = Vector2(x, y))
	return self

func custom_minimum_size(x: float = 0, y: float = 0):
	assert(x >= 0 and y >= 0, "custom_minimum_size must >= (0, 0)")
	property_setters.append(func(rect: TextureRect): rect.custom_minimum_size = Vector2(x, y))
	return self

## 只有当父类节点为[Control]时生效
func size(x: float = 0, y: float = 0)->FluentTextureRectBuilder:
	assert(x>=0 and y>=0, "size must >= (0, 0)")
	property_setters.append(func(rect: TextureRect): rect.size = Vector2(x, y))
	return self

## 只有当父类节点为[Control]时生效
func position(x: float = 0, y: float = 0)->FluentTextureRectBuilder:
	property_setters.append(func(rect: TextureRect): rect.position = Vector2(x, y))
	return self

func build():
	return apply_properties(build_children(TextureRect.new()))
