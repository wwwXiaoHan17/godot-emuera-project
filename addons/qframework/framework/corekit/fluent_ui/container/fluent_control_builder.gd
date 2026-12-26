class_name FluentControlBuilder extends AbstractViewBuilder

func size_flags_vertical(_size_flags_vertical: Control.SizeFlags)->FluentControlBuilder:
	property_setters.append(func(control: Control): control.size_flags_vertical = _size_flags_vertical)
	return self

func size_flags_horizontal(_size_flags_horizontal: Control.SizeFlags)->FluentControlBuilder:
	property_setters.append(func(control: Control): control.size_flags_horizontal = _size_flags_horizontal)
	return self

func custom_maximum_size(custom_maximum_size_x: float = -1, custom_maximum_size_y: float = -1)->FluentControlBuilder:
	property_setters.append(func(control: Control):control.custom_maximum_size = Vector2(custom_maximum_size_x, custom_maximum_size_y))
	return self
	
func build():
	return apply_properties(build_children(Control.new()))
