class_name FluentControlBuilder extends AbstractContainerBuilder



func build():
	return apply_properties(build_children(Control.new()))
