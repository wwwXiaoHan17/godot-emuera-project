class_name FluentTabBuilder extends AbstractViewBuilder

func build():
	return apply_properties(build_children(TabContainer.new()))
