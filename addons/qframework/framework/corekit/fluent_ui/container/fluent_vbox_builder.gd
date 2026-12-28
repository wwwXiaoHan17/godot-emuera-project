extends AbstractContainerBuilder

class_name FluentVBoxBuilder

func separation(value:int)->FluentVBoxBuilder:
	property_setters.append(func(box:VBoxContainer): box.add_theme_constant_override("separation", value))
	return self

func build():	
	return apply_properties(build_children(VBoxContainer.new()))
