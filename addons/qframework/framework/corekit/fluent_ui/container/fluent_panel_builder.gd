class_name FluentPanelBuilder extends AbstractViewBuilder

func build():	
	return apply_properties(build_children(PanelContainer.new()))
