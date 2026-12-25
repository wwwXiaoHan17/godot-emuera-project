@abstract class_name AbstractKojoComponent extends CharacterComponent
## 口上组件基类。
##
## 子类实现具体的口上函数，界面输出统一通过 [method get_screen] 获取屏幕系统。

@abstract func kojo_function_morning()

@abstract func kojo_function_talk()


func get_screen() -> ScreenSystem:
	return EraApp.get_system(ScreenSystem.NAME) as ScreenSystem
