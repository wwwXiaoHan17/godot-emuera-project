class_name TitleEvent extends AbstractEraEvent

## 标题屏。
##
## 由旧的 [code]scenes/event_tscn/start.tscn[/code] 改写而来，现在使用命令流。[br]
## 分割线、点阵字、三个居中按钮，全部通过链式 builder 输出。
##
## 第一版只验证“命令能搭出旧画面 + 点/按数字能返回编号”，[br]
## 具体跳到哪个事件尚未接入。

## 点阵字的颜色，沿用旧 start.tscn 里的深红。
const ART_COLOR := "#c02f45"


## 旧的 start.tscn 里的 6 行点阵字，原样保留。
const ART_LINES := [
	"███████╗██████╗  █████╗        ██████╗  █████╗ ██╗   ██╗ ██████╗ ██╗  ██╗████████╗███████╗██████╗",
	" ██╔════╝██╔══██╗██╔══██╗       ██╔══██╗██╔══██╗██║   ██║██╔════╝ ██║  ██║╚══██╔══╝██╔════╝██╔══██╗",
	" █████╗  ██████╔╝███████║       ██║  ██║███████║██║   ██║██║  ███╗███████║   ██║   █████╗  ██████╔╝",
	" ██╔══╝  ██╔══██╗██╔══██║       ██║  ██║██╔══██║██║   ██║██║   ██║██╔══██║   ██║   ██╔══╝  ██╔══██╗",
	" ███████╗██║  ██║██║  ██║       ██████╔╝██║  ██║╚██████╔╝╚██████╔╝██║  ██║   ██║   ███████╗██║  ██║",
	" ╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝       ╚═════╝ ╚═╝  ╚═╝ ╚═════╝  ╚═════╝ ╚═╝  ╚═╝   ╚═╝   ╚══════╝╚═╝  ╚═╝",
]

## 分割线用的符号，旧 start.tscn 用的是 ■。
const RULE_CHAR := "■"
const ERA_CHARACTER_ROSTER = preload("res://game/characters/era_character_roster.tres")


## 标题屏事件入口。
##
## 由 [Era.start] 调用，负责画标题并等待按钮。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## # 由 Era.start 调用，不需要手动调用。
## Era.start(TitleEvent)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 返回值只能是下一个事件的类或 [code]null[/code]。[/i][/color]
func run() -> GDScript:
	Era.clear()
	Era.show(Era.gap(5))
	Era.show(Era.rule())
	Era.show(Era.gap(2))
	for line in ART_LINES:
		Era.show(Era.text("[color=%s]%s[/color]" % [ART_COLOR, line], Era.Style.NORMAL, HORIZONTAL_ALIGNMENT_CENTER))
	Era.show(Era.gap())
	
	Era.show(Era.btn("⬡ START          ", 0, HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, true))
	Era.show(Era.btn("⬡ CONTINUE       ", 1, HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, true))
	Era.show(Era.btn("⬡ ABOUT THIS GAME", 2, HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, true))
	Era.show(Era.btn("⬡ TEST           ", 3, HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER, true))
	
	
	Era.show(Era.rule())
	
	match await Era.input():
		0:
			return FirstGameEvent
		1:
			Era.show(Era.text("你选择了选项1"))
			return TitleEvent
		2:
			Era.show(Era.text("你选载了选项2"))
			return TitleEvent
		3:
			return null
			
	return null
