class_name FluentMarginBuilder extends AbstractViewBuilder

func constants(left: int = 0, top: int = 0, right: int = 0, buttom: int = 0)->FluentMarginBuilder:
	property_setters.append(
		func(margin: MarginContainer):
			margin.add_theme_constant_override("margin_left", left)
			margin.add_theme_constant_override("margin_top", top)
			margin.add_theme_constant_override("margin_right", right)
			margin.add_theme_constant_override("margin_buttom", buttom)
	)
	return self

func build():
	return apply_properties(build_children(MarginContainer.new()))
