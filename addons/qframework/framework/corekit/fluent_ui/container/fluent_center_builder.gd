class_name FluentCenterBuilder extends AbstractContainerBuilder

func build():
	return apply_properties(build_children(CenterContainer.new()))
