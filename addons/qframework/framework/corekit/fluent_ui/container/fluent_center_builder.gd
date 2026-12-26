class_name FluentCenterBuilder extends AbstractViewBuilder

func build():
	return apply_properties(build_children(CenterContainer.new()))
