# EVENT_CODING_RULE.md

该文件的作用是约束Agent和User要时刻牢记：编写GodotEmueraProject的EraEvent事件时，需要注意给GDScript命名的规则、从 QFramework 层取数的规则，以及 Era 的叙事流/链式结构写法。

## 怎么命名？

由于本项目具备较强的自由，没有明确的文件规范。所以最好是自建一套约束命名的规范。那么怎么命名呢？

请注意，如果使用的Godot非Mono版，而是Stable版，在使用GDScript脚本时最好使用和Python一样的蛇形命名法。

统一规范，然后使用文件夹统一管理。

```GDScript
- events
  - event
	- title.gd
	- new_game.gd
	- continue_game.gd
  - custom_event
	- select_talent.gd
	- select_start_new_day.gd
	- diy_custom_event.gd  # 错误的命名
	- type_demo_event.gd   # 错误的命名
  - debug
	- chain_test.gd
	- gate.gd
	- tab_panel_test.gd
```

`.gd` 旁边的 `.gd.uid` 由编辑器生成，随 `.gd` 一起入库；重命名/移动文件时两者要一起动。

## 两套词汇，可以混排

Era 事件里有两套词汇，各司其职：

| 词汇 | 形态 | 例子 |
| --- | --- | --- |
| 叙事流（动词） | 调用即作用，立刻上屏/等待 | `Era.print(...)`、`await Era.input()` |
| 链式结构（名词工厂 + 提交） | 先描述树（spec），再一次性提交 | `await Era.screen(Era.grid(3).child([...]))` |

两条硬规则：

1. `Era.print*` 系列只产「叙事行」，不参与链式树；叙事行永远落在顶层。
2. `Era.text/btn/...` 只产 spec，**必须被提交**（放进 `Era.screen` 或 `Era.show`）才会显示；被容器 `child()` 挂住也算已纳入待提交的树。

叙事流和链式提交可以任意混排，顺序就是调用/提交顺序：

```GDScript
Era.print("先印一行叙事文字")
await Era.screen(Era.rule())                    # 再提交一条链式分割线
Era.print("继续叙事")
await Era.screen(Era.grid(3).child(cells))      # 再提交一个格子
```

## 叙事流（动词，立即作用）

```GDScript
Era.clear()                                            # 清屏（连同未消费的按钮登记一起丢）
Era.print(text, style, align)                           # 追加一行；style: Era.Style.NORMAL/DIM/ACCENT/DANGER
Era.print_button(text, id, align, hide_number)          # 追加按钮行；hide_number=true 时文字不带“[编号] ”前缀
Era.print_rule(char)                                    # 分割线（char 默认 "╍"）
Era.print_gap(count)                                    # 空行
Era.print_map(rows, color_rows, default_color)          # eraTW 风格字符画（数字=真按钮）

await Era.print_wait(text, style, align)                # = print + 等任意键（必须 await）
await Era.input()                                       # 等动作按钮/数字键，返回编号 id（必须 await）
await Era.wait_key()                                    # 等任意键或鼠标左键（必须 await）
```

叙事流命令没有「当前容器」的概念：它们只往屏幕顶层的行流里追加。想要把文字/按钮放进页签、面板、格子、横排里，换链式叶子（`Era.text/btn/toggle/cell`）。

## 事件签名与取数：无参 + 从 QF 层 pull

所有事件统一无参：`func run() -> GDScript:`。数据从 **EraApp**（Architecture Autoload）取，不再有上下文参数：

```GDScript
func run() -> GDScript:
    var game := EraApp.game_model              # QF Model（数据）
    var 女儿 := game.find_character(&"daughter")
    Era.print("第 %d 天" % game.day)
    return null
```

## 状态与数据：GameModel + GameSnapshot

状态真源是 `GameModel`（注册名 `GameModel.NAME`，由 Autoload `EraApp` 注册）；`GameSnapshot` 只是存档 DTO。
**读 Model 可以直接读；写 Model 一律发 Command**：

```GDScript
var game := EraApp.game_model
game.day / game.flags / game.character_book / game.protagonist_id     # 只读
game.player() / game.find_character(&"daughter") / game.current_target # 只读

await EraApp.send_command(SetDayCommand.new(3))
await EraApp.send_command(AddDayCommand.new(1))
await EraApp.send_command(SetFlagCommand.new(&"mood", 3))
await EraApp.send_command(RemoveFlagCommand.new(&"mood"))
await EraApp.send_command(SetTargetCommand.new(谁))
await EraApp.send_command(SetProtagonistCommand.new(&"daughter"))
await EraApp.send_command(SetCharacterBookCommand.new(book))
await EraApp.send_command(SetCharacterNameCommand.new(&"daughter", "阿丽丝"))
await EraApp.send_command(SetCharacterAgeCommand.new(&"daughter", 18))
await EraApp.send_command(SelectTalentsCommand.new(&"daughter", talents))
await EraApp.send_command(ChangeRelationCommand.new(&"daughter", &"player", 10))
await EraApp.send_command(HurtCharacterCommand.new(&"daughter", 10))
await EraApp.send_command(HealCharacterCommand.new(&"daughter", 10))
await EraApp.send_command(SpendStaminaCommand.new(&"daughter", 10))
await EraApp.send_command(SpendEnergyCommand.new(&"daughter", 10))
```

存档用 `SaveGameCommand` / `LoadGameCommand`（快照类型 `GameSnapshot`：day / flags / character_book，JSON schema 不变）。

## 事件：按字段拆的强类型 EasyEvent

GameModel 的写方法各发一个强类型事件，订阅方只标脏：

```GDScript
game.day_changed.register(func(day: int): ...)
game.flags_changed.register(func(payload: Dictionary): ...)
game.day_changed.or_event(game.flags_changed).or_event(game.character_book_changed)\
    .or_event(game.snapshot_applied).or_event(game.target_changed)\
    .or_event(game.protagonist_changed).register(func(): ...)   # 合并订阅
```

事件：`day_changed(int)` / `flags_changed(Dictionary)` / `character_book_changed(CharacterBook)` /
`snapshot_applied(GameSnapshot)` / `target_changed(Character)` / `protagonist_changed(StringName)` /
`character_changed_event(Dictionary 组件字段变更)`。

## 口上与 TARGET：无参 + pull，播放发 PlayKojoCommand

口上函数无参；会话态在 `KojoSystem`（执行期间可读、结束恢复）。内容里播放口上**发 Command**：

```GDScript
var result: Variant = await EraApp.send_command(PlayKojoCommand.new(daughter, &"morning", {}))
```

```GDScript
func _morning() -> Variant:
    var kojo := EraApp.kojo_system
    var game := EraApp.game_model
    var speaker := kojo.current_speaker     # 本次口上的说话人
    var player := game.player()             # 听者（主角）
    Era.print("早上好，%s。" % speaker.name_for(player))
    return null
```

`PlayKojoCommand` 负责 TARGET 联动（口上期间 `current_target == speaker`，结束恢复）；`KojoSystem` 不写 Model。
口上里取临时数据用 `kojo.current_extras`；称呼统一走 `Character.name_for()`（自带 null 回退 "-"）。

## 链式结构（名词工厂 + 提交）

### 叶子（spec）

```GDScript
Era.text(text, style, align)                         # 文字行
Era.btn(text, id, align, hide_number)                # 动作按钮；hide_number=true 时不显示编号前缀
Era.toggle(text, id, selected, disabled)             # 选择项：点击只切换自己，不会让 input() 返回
Era.cell(text, style, align)                         # 纯文字格（不可点、不带编号）
Era.rule(char)                                       # 分割线
Era.gap(count)                                       # 空行（空白行；在容器里按空文字行展开）
Era.map(rows, color_rows, default_color)             # eraTW 风格字符画
Era.text_wait(text, style, align)                    # 等待文字行，见「text_wait」一节
```

### 容器（可嵌套的树）

```GDScript
Era.hbox(separation)                                 # 横排段；只能作为面板/页签的孩子
Era.grid(columns)                                    # 多列格子；可顶层提交，也可作为面板/页签的孩子
Era.panel(x, y, width, height, rows)                 # 单个面板；只能作为 Era.panels() 的孩子
Era.panels()                                         # 面板块；可顶层提交，也可作为页签的孩子
Era.tab(title)                                       # 单个页签；只能作为 Era.tabs() 的孩子
Era.tabs(rows)                                       # 页签块；只能顶层提交；rows=整块占的文字行数
```

嵌套约束一览：

| 孩子 | 允许的父级 |
| --- | --- |
| `Era.hbox` | 面板 / 页签 |
| `Era.grid` | 顶层 / 面板 / 页签 |
| `Era.panel` | 只允许 `Era.panels()` |
| `Era.panels` | 顶层 / 页签 |
| `Era.tab` | 只允许 `Era.tabs()` |
| `Era.tabs` | 只允许顶层 |
| 叶子（text/btn/toggle/cell/rule/gap/map） | 任意容器或顶层 |

放错层级时引擎会 `push_warning` 后跳过该项，不会崩，但内容不会显示。

### child：挂孩子

`child()` 收**单个 builder 或 builder 数组**（数组里的 `null` 跳过）：

```GDScript
Era.panels().child([
	Era.panel(0, 0, 420, 182, 8).child([
		Era.text("左面板"),
	]),
	Era.panel(435, 0, 400, 182, 8).child([
		Era.text("要做什么？", Era.Style.DIM),
		Era.btn("出去走走", 0),
	]),
])
```

### for_each：循环挂孩子

`for_each(data_list, on_each)` 对列表逐项调用 `on_each`，把它的返回值当孩子挂进来（适合从数据表批量生成格子）：

```GDScript
await Era.screen(
	Era.grid(3).for_each(["幼稚", "早熟", "懦弱"], func(label):
		return Era.cell(label)
	)
)
```

### on_build / 句柄

需要节点句柄（接信号、切页签、取选中）时有两条路：

```GDScript
# 路线 A：用提交返回值（screen 返回产物数组，单块提交就取 [0]）
var products: Array = await Era.screen(Era.grid(3).child(cells))
var grid_node = products[0]

# 路线 B：on_build 回调（提交后对顶层产物节点回调；同步/协程提交都适用）
var grid_builder = Era.grid(3).child(cells)   # 注意用 = 而不是 :=（child() 没有静态返回类型，:= 会解析报错）
grid_builder.on_build(func(node): node.toggled.connect(_on_toggled))
await Era.screen(grid_builder)
```

`on_build` 只对**顶层提交出来**的产物节点回调；叶子嵌在容器里时没有独立节点，不会回调。回调在提交后立刻执行，此时节点已进树、信号可接。

### 提交：screen 与 show

```GDScript
# screen：按序提交一组孩子，返回产物数组；是协程，调用必须写 await
await Era.screen([Era.text("行1"), Era.text("行2")])
await Era.screen(Era.tabs(20).child([...]))   # 单块也收
await Era.screen(Era.text_wait("暂停一下"))    # 单块等待行

# show：同步提交单块，返回产物节点（行场景/块节点）；不需要 await
var map_node = Era.show(Era.map(rows, colors))
```

- `await Era.screen(...)` 会按数组顺序提交；遇 `text_wait` 时先上屏该行、等键，再继续后面的孩子，所以 `screen` 可能挂起（不含等待行时 `await` 也完全无害）。
- `Era.show(...)` 是同步的，只提交单块；它不认 `text_wait`（会警告并忽略）。

## text_wait：只能放进 screen

`Era.text_wait` 是「先上屏这一行，再等任意键/鼠标左键」的叶子，是 `print_wait` 的链式孪生。它**只能**放在：

```GDScript
await Era.screen([Era.text("行1"), Era.text_wait("行2，停一下"), Era.text("行3")])
await Era.screen(Era.text_wait("顶层单行等键"))
```

写进容器（页签/面板/格子/横排）或 `Era.show(...)` 里会被警告并忽略——那一行不会上屏。要按顺序夹在链式行之间等待，就把它放进同一个 `screen` 数组。

## spec 泄漏警告

`Era.text/btn/toggle/cell/...` 只是描述，不会自己上屏。如果创建了 spec 却从未提交（漏了 `await Era.screen(...)`、或把它赋给局部变量后没用），它被释放时引擎会推一条警告：

> Era：有 builder spec 从未提交就被丢弃——Era.text/btn/… 只是描述，要用 Era.show/screen 提交

看到这条警告时，检查是不是某条链没被 `screen/show` 提交，或者 `child()` 挂在了一个也没提交的父 builder 上。

## 代码折叠（#region）

链式树按**容器层级**折叠：外层 `#region` 包住一次提交，里层 `#region` 包住每个容器孩子。旧的「成对命令必须成对包 region」规则不再适用。

`#region`/`#endregion` 是注释，不参与缩进与语法，写在括号/数组内部也合法（只影响编辑器折叠）。缩进按树形：外层 marker 与它包住的第一层代码同缩进，每深一层多一个 tab。

```GDScript
func run() -> GDScript:
	#region 页签块：tabs(20)
	await Era.screen(
		Era.tabs(20).child([
			#region 页签：测试
			Era.tab("测试").child([
				Era.text("123"),
			]),
			#endregion 页签：测试
			#region 页签：测试2
			Era.tab("测试2").child([
				#region 信息面板
				Era.panels().child([
					Era.panel(30, 25, 200, 450, 12).child([
						Era.text("信息面板", Era.Style.NORMAL, HORIZONTAL_ALIGNMENT_CENTER),
						#region 角色名字（横排）
						Era.hbox(0).child([
							Era.text("角色名字："),
							Era.btn("寒", 0, HORIZONTAL_ALIGNMENT_LEFT, true),
						]),
						#endregion 角色名字（横排）
					]),
				]),
				#endregion 信息面板
			]),
			#endregion 页签：测试2
		])
	)
	#endregion 页签块：tabs(20)
```

region 名称写清楚「是什么容器/哪个页签」，不要只写 `#region tab`。

## 官方范例：chain_test.gd（逐行注释）

以下为 `scripts/content/events/debug/chain_test.gd` 的带注释版，演示：`screen` 数组、`text_wait` 夹在链式行之间、`panels/panel` 嵌套、按钮叶子、叙事流混排。

> 注：为满足本文档不出现旧命令式容器 API 前缀字样的约束，范例第 5 条展示文字的措辞做了中性化处理；代码结构与仓库内 `chain_test.gd` 完全一致（仅该句文案不同）。

```GDScript
extends EraEvent          # 所有内容事件都继承 EraEvent

func run() -> GDScript:
	# 事件无参；返回 GDScript 表示下一个事件，return 结束接力
	# 使用链式调用完成UI创建
	await Era.screen([                          # screen 是协程：按序提交下面这个数组，必须 await
		Era.text("这是我使用Chain-string方式编写的事件"),
		Era.text("尝试在链式和Era的面向过程写法中，找出一个更好的方法"),
		Era.text("目前Chain-string写法过于繁琐"),
		Era.text("而Era的面向过程写法更加舒服"),
		Era.text("但是旧式容器写法更加的难看"),   # 普通文字叶子，进 screen 数组即被提交
		Era.text_wait("123"),                   # 等待叶子：先上屏这一行，再等任意键，然后继续提交后面的孩子

		Era.panels().child([                    # 面板块作为 screen 的下一个孩子，整体占一行
			Era.panel(25, 30, 400, 200, 10).child([   # 面板 x=25 y=30 w=400 h=200，占 10 行
				Era.text("其实，也没方便到哪。"),
				Era.text("还是Python的Flet库的链式调用更加舒服"),
				Era.text("甚至这种写法还没有Era.print_await()写法"),
			]),
			Era.panel(600, 30, 400, 80, 5).child([    # 第二个面板，坐标/尺寸/行数自己声明
				Era.text("测试"),
				Era.btn("测试按钮", 1),               # 动作按钮：点它会让 Era.input() 返回 1
			]),
		]),
	])

	Era.print("四不留")   # 叙事流动词：screen 提交完后继续往顶层追加一行
	return               # 返回 null/空，事件流程到此结束
```

## 常见错误

1. **裸写 spec 不提交**：`Era.text("x")` 单独一行不会显示；应写进 `await Era.screen([...])` 或作为容器孩子。
2. **忘了 await**：`Era.screen(...)` 是协程，调用点必须 `await`（无等待行时 await 也无害）；4.8 对协程调用点缺 await 会报解析错误。
3. **text_wait 放错位置**：只认 `await Era.screen(...)`；放进容器或 `Era.show` 会被警告忽略。
4. **旧命令式容器 API 已删除**：页签/面板/格子/横排统一走链式名词工厂，不再有配套的收尾命令。
5. **层级放错**：`Era.tabs` 只能顶层、`Era.panel` 只能进 `Era.panels()`、`Era.tab` 只能进 `Era.tabs()`，放错会被警告跳过。
6. **想把叙事按钮塞进容器**：`Era.print_button` 只落顶层；容器里用 `Era.btn`。
7. **`child()` 后面用 `:=` 接变量**：`child()` 没有静态返回类型，`var b := Era.grid(3).child(...)` 会解析报错；改用普通赋值 `var b = ...`。
8. **找旧入口**：`Era.state` / `context` / `EventContext` / `KojoContext` / `Era.target` / `SaveManager` / `CharacterSetup` 都已删除；数据读 `EraApp.game_model` / `EraApp.kojo_system`，写发 `EraApp.send_command(...)`。
9. **直接写 Model 不走 Command**：Controller 改 Model / 角色数据必须发 Command；直接调 `game.set_day(...)`、`character.display_name = ...` 只在 Command 内部与测试 setup 里允许。
10. **给 `run()` / 口上函数加参数**：签名已统一为无参；数据一律从 QF 层 pull。
