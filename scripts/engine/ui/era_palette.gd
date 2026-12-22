class_name EraPalette
extends Resource
## 文字颜色表。
##
## 属于 UI 配色资源。
##
## 引擎里所有“整行文字颜色”都从这里取。
##
## 改颜色只改 [code]scripts/engine/ui/era_palette.tres[/code] 这一个文件。

@export var normal: Color = Color(1, 1, 1, 1)        ## 正文的颜色，默认值为 [code](1,1,1,1)[/code]。
@export var dim: Color = Color(1, 1, 1, 0.55)        ## 变暗的字和提示的颜色，默认值为 [code](1, 1, 1, 0.55)[/code]。
@export var accent: Color = Color(0.45, 0.95, 1.0)   ## 强调的颜色，默认值为 [code](0.45, 0.95, 1.0)[/code]。
@export var danger: Color = Color(0.95, 0.35, 0.35)  ## 危险和警告的颜色，默认值为 [code](0.95, 0.35, 0.35)[/code]。
