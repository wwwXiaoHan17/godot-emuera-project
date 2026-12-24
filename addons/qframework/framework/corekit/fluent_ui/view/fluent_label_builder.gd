extends AbstractViewBuilder

class_name FluentLabelBuilder

func text(value:String)->FluentLabelBuilder:
	property_setters.append(func(label:Label):label.text = value)
	return self

func color(value:Color)->FluentLabelBuilder:
	property_setters.append(func(label:Label):label.add_theme_color_override("font_color", value))
	return self

func align(value:HorizontalAlignment)->FluentLabelBuilder:
	property_setters.append(func(label:Label):label.horizontal_alignment = value)
	return self

func autowrap(mode:TextServer.AutowrapMode)->FluentLabelBuilder:
	property_setters.append(func(label:Label):label.autowrap_mode = mode)
	return self

func font_size(size:int)->FluentLabelBuilder:
	property_setters.append(func(label:Label):
		_make_sure_label_settings(label).font_size = size
	)
	return self
	
func _make_sure_label_settings(label:Label):
	if not label.label_settings:
		label.label_settings = LabelSettings.new()
		
	return label.label_settings
		
func h_aligh_center()->FluentLabelBuilder:
	property_setters.append(func(label:Label):label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER)
	return self
	
func build():
	return apply_properties(Label.new())
