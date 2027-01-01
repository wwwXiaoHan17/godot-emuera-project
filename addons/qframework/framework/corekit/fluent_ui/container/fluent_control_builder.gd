class_name FluentControlBuilder extends AbstractViewBuilder

func build():
	return apply_properties(build_children(Control.new()))
