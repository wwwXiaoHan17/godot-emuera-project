- 文档禁词表
	- xxx = xxx。禁止出现“角色数据写路径 = 组件方法直呼”、“id = 事件”等写法
	- xxx -> xxx。禁止出现 `id -> 事件` 写法。
- 代码写法规范
	- 在编写变量名的时候，禁止出现无意义的、不专业的词汇。
	- 如果是同种功能的函数、类，最好保持变量和函数命名保持统一格式。
	- 写代码时最好保持和写Python一样的规范。例如：变量命名在函数或者类的最上面，不发生变化的数据最好存为const等。
- QFramework 分层调用纪律
	- 修改 `Model` 的字段时，例如 本项目的`GameModel` 的 `day`、`flags`、`character_table`、`current_target`，必须由 `Command` 发起。场景 `Node` 与 `SaveUtility` 等 Utility 不得直接给这些字段赋值，也不得替 `GameModel` 做回灌。
	- 单纯修改字段与发送对应 `EasyEvent` 的代码写在各自的 `Command` 中。一个 `Command` 需要组合其他修改时，在 `execute()` 里用 `await architecture.send_command(...)` 调用其他 `Command`，不重复写字段赋值。
	- `System` 提供只读查询、不修改 `GameModel` 的离线装配，以及供 `Command` 调用的跨对象规则或演出调度。界面 `Node` 只能直接调用 `System` 的只读查询方法，不能直接调用 `System` 的演出或修改状态的方法。
	- `Command` 的 `execute()` 内部调用 `System` 方法时直接调用即可，不再为纯转发额外包一层 `Command`。只读查询也不需要硬包 `Query`。
- 命名规范
	- 目录分工：框架层放 `scripts/` 下的 `models`、`systems`、`utilities`、`engine`；命令统一放 `scripts/commands`；游戏内容与资源统一放 `scripts/game`。禁止混用顶层 `game` 和 `scripts/game` 两个目录。
	- 类名与文件名：类名使用纯驼峰 `PascalCase`，不夹下划线、不夹编号段、不用下划线做分隔。文件名是类名的 `snake_case`，不加 `_script` 之类的多余后缀。例如类 `AsunaKojoComponent` 对应文件 `asuna_kojo_component.gd`。
	- 抽象类：使用 `Abstract` 前缀，例如 `AbstractEventCommand`、`AbstractKojoComponent`（遵循 QFramework 的命名习惯）。
	- 接口类：使用 `I` 前缀 例如 `IEventModel`、`IDemoSystem`
	- 前缀一致：同一个继承树上的类保持相同的前缀风格。业务领域类不加 `Era` 前缀，例如基类叫 `CharacterComponent`，子类叫 `HealthComponent` 而不是 `EraHealthComponent`。屏幕、调色板同样叫 `ScreenSystem`、`Palette`。
	- 一个概念只用一种拼写：称呼统一写 `call_name`（不写 `callname` 或 `set_callname`）；角色编号统一叫 `id`（类型交给 `StringName` 声明，字段名不带 `_str` 后缀）；字典类字段不滥用 `Table` 词缀（`Table` 只用于角色表这类集合）。
	- 方法动词表，同义动作必须使用同一个动词：
		- 读取与设置成对使用 `get_` 与 `set_`：例如 `get_flag` 与 `set_flag`、`get_relation` 与 `set_relation`、`get_protagonist` 与 `set_protagonist`。
		- 增加与移除成对使用 `add_` 与 `remove_`：例如 `add_component` 与 `remove_component`、`add_relation` 与 `remove_flag`。
		- 集合中按编号查找对象用 `find`：例如 `CharacterTable.find(id)` 与 `CharacterSystem.find(id)`。
		- 判断是否存在用 `has_`：例如 `has_component`。
		- 会挂起等待玩家输入的方法统一用 `wait_` 前缀：例如 `ScreenSystem` 的 `wait_input` 与 `wait_key`；向屏幕追加内容用 `append`，清屏用 `clear`。
		- 不在方法名后面硬拼介词变体：不写 `relation_to`、`callname_for` 这类与 `set_relation`、`get_call_name` 不对仗的名字。
	- 参数与变量命名统一：
		- 同一个参数在不同方法里用同一个名字，例如角色编号参数统一叫 `id`，关系目标编号参数统一叫 `target_id`，组件参数统一叫 `component` 或简写一致。局部变量名表达含义，不写单字母无意义变量。
	- 注释与旧名清理：重命名之后同步更新 `[member]`、`[method]` 、`[param]` 引用、示例代码和错误提示字符串；注释只写当前代码的事实，不记录“原名是什么、这次为什么改名”等改动历史。
- Godot的文档注释规范
	- Godot的文档注释使用的是BBCode，而非Markdown。
	- 类文档开头的第一句话类似于Markdown的H1，最好只写一句话保持精简。
	- 类文档开头后需要直接使用 `## 保持空白语句`。
	- 如果是正常换行请使用BBCode的`[br]`。如果你想表示上下两个分段的内容不是一个部分的，请使用直接为空`"## "`。
		```GDScript
			class DemoClass extend Node
			## 测试类。
			## 
			## 测试语句1[br]
			## 测试语句2[br]
			## 测试语句2[br]
			## 测试语句2
			## 
			## Test 1[br]
			## Test 2[br]
			## Test 3[br]
			## 
			## Demo1[br] 
			## DEmo2

			## 方法（函数）没有类变量的第一句话。
			func demo():
				print("123")
		```
	- 请不要使用`**Demo**`、`- 列表`等Markdown语法，Markdown语法不会渲染。
	- 禁止使用一句话后面使用括号解释。如 `[method load_into_model] 解析成功后经 [method GameModel.apply_snapshot] 回灌模型（返回值同时带回快照实例，两用），请斟酌用词。`
	- 在非必要的情况，禁止使用 `;` 
	- 函数（方法）注释最好是保持下面的格式编写。
		1. 第一部分作为解释器该方法的具体说明
		2. 第二部分是作为函数（方法）的参数的具体解释。每个参数都要使用"## "作为分隔。
		3. 第三部分是一个CodeBlock，作为该方法的具体使用ExampleCode。使用了特殊符号。请尽量为每一个函数（方法）添加ExampleCode。
		4. 第四部分是提示语句，颜色为`#98FB98`并且使用提示符号。非必要可以不写。
		5. 第五部分是警告语句，颜色为黄色并且使用警告符号。非必要可以不写。
		6. 第六部分是错误语句，颜色为红色并且使用错误符号。非必要可以不写。
		7. 如果是简单的函数或者方法，不需要写注释。
			```GDScript
			## 追加一行文字。
			## 
			## [param text]： 支持使用BBCode，使用BBCode时，将生成一份RichTextLabel，否则生成Label。
			## 
			## [param style]： 整行文字颜色，取自调色板。
			## 
			## [param align]： 直接用 Godot 的 [enum HorizontalAlignment]。
			##
			## [color=skyblue]✪ExampleCode：[/color]
			## [codeblock]
			## 你好
			## [/codeblock]
			##
			## [color=#98FB98][i]ⓘNotice：asdasdasdaasdadadasdasd[/i][/color]
			## 
			## [color=yellow][i]⚠︎Warning： asdasdasdasdasdadasdasdasd[/i][/color]
			## 
			## [color=red][i]✗Error: asdasdasdasdasdasdasd[/i][/color]
			func append_text(text: String)
				pass
			```
