- 文档禁词表
	- xxx = xxx。禁止出现“角色数据写路径 = 组件方法直呼”、“id = 事件”等写法
	- xxx -> xxx。禁止出现“id -> 事件”写法。
- 代码写法规范
	- 在编写变量名的时候，禁止出现无意义的、不专业的词汇。
	- 如果是同种功能的函数、类，最好保持变量和函数命名保持统一格式。
	- 写代码时最好保持和写Python一样的规范。例如：变量命名在函数或者类的最上面，不发生变化的数据最好存为const等。
- Godot的文档注释规范
	- Godot的文档注释使用的是BBCode，而非Markdown。
	- 类文档开头的第一句话类似于Markdown的H1，最好只写一句话保持精简。
	- 类文档开头后需要直接使用"## "保持空白语句。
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
	- 禁止使用一句话后面使用括号解释。如：[method load_into_model] 解析成功后经 [method GameModel.apply_snapshot] 回灌模型（返回值同时带回快照实例，两用），请斟酌用词。
	- 在非必要的情况，禁止使用`;`
	- 函数（方法）最好是保持下面的格式编写。
		1. 第一部分作为解释器该方法的具体说明
		2. 第二部分是作为函数（方法）的参数的具体解释。每个参数都要使用"## "作为分隔。
		3. 第三部分是一个CodeBlock，作为该方法的具体使用ExampleCode。使用了特殊符号。请尽量为每一个函数（方法）添加ExampleCode。
		4. 第四部分是提示语句，颜色为`#98FB98`并且使用提示符号。非必要可以不写。
		5. 第五部分是警告语句，颜色为黄色并且使用警告符号。非必要可以不写。
		6. 第六部分是错误语句，颜色为红色并且使用错误符号。非必要可以不写。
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
