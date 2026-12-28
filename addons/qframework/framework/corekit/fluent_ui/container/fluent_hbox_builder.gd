class_name FluentHBoxBuilder extends AbstractContainerBuilder

func separation(value:int)->FluentHBoxBuilder:
	property_setters.append(func(box:HBoxContainer): box.add_theme_constant_override("separation", value))
	return self

func build():	
	return apply_properties(build_children(HBoxContainer.new()))
