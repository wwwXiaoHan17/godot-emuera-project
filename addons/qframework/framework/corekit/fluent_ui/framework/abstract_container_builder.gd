@abstract class_name AbstractContainerBuilder extends AbstractViewBuilder

func position(x: float = 0, y: float = 0)->AbstractContainerBuilder:
	property_setters.append(func(container):container.position = Vector2(x, y))
	return self

func size(x: float = 0, y:float = 0)->AbstractContainerBuilder:
	property_setters.append(func(container): container.size = Vector2(x, y))
	return self

func size_flags_vertical(size_flags_vertical: Control.SizeFlags)->AbstractContainerBuilder:
	property_setters.append(func(container): container.size_flags_vertical = size_flags_vertical)
	return self

func size_flags_horizontal(size_flags_horizontal: Control.SizeFlags)->AbstractContainerBuilder:
	property_setters.append(func(container): container.size_flags_horizontal = size_flags_horizontal)
	return self

func size_flags_stretch_ratio(stretch_ratio: float = 1.0):
	property_setters.append(func(container:Control): container.size_flags_stretch_ratio = stretch_ratio)
	return self

func custom_maximum_size(custom_maximum_size_x: float = -1, custom_maximum_size_y: float = -1)->AbstractContainerBuilder:
	property_setters.append(func(container):container.custom_maximum_size = Vector2(custom_maximum_size_x, custom_maximum_size_y))
	return self

func custom_minimum_size(custom_minimum_size_x: float = 0, custom_minimum_size_y: float = 0)->AbstractContainerBuilder:
	assert(custom_minimum_size_x >= 0 and custom_minimum_size_y >= 0, "custom_minimum_size >= (0, 0)")
	property_setters.append(func(container): container.custom_minimum_size = Vector2(custom_minimum_size_x, custom_minimum_size_y))
	return self
