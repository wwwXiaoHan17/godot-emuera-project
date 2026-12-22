"""project_map 配置：端口、分层、运行时链路、已知问题。

这里只放「策划内容」——分层口径、链路、现状标注；
文件 / 类 / 依赖 / 清单这些事实由 scanner.py 扫描生成。
改结构不用动这个文件；改口径/链路/现状才动。
"""

PORT = 5178

# 扫描时跳过的目录名（任意层级）
SKIP_DIR_NAMES = {
    ".git", ".godot", ".venv", "__pycache__", "node_modules",
    "~dsh", ".superpowers", ".idea", ".vscode",
}

# 相对项目根跳过的路径（本项目自己）
SKIP_PATHS = {"tools/project_map"}

# 目录树里不展示的生成物后缀
HIDE_SUFFIXES = (".uid", ".import")

# 层：(id, 名称, 路径前缀, 色调, 一句话说明)
# 色调：accent=正常/主色，gray=第三方/历史，amber=迁移中，red=已知断链
LAYERS = [
    ("qf", "第三方 · QFramework", ["addons/qframework/"], "gray",
     "黑盒：只画 6 个基础类（Architecture / Model / System / Command / Utility / EasyEvent）"),
    ("boot", "启动 / 架构", ["scripts/era_app.gd", "game/main.gd", "project.godot"], "accent",
     "Autoload 注册 + 入口场景"),
    ("model", "Model · 状态真源", ["scripts/models/"], "accent",
     "字段 + 强类型 EasyEvent；只经 setter 写"),
    ("system", "System · 规则与调度", ["scripts/systems/"], "accent",
     "只读 Model、不写；口上调度与调试工具各一个"),
    ("command", "Command · 唯一写入口", ["scripts/commands/"], "accent",
     "内容层写 Model 一律发 Command"),
    ("utility", "Utility · 工具", ["scripts/utilities/"], "accent",
     "存档 / 角色装配（装配仍是桩）"),
    ("engine", "引擎内核 · Era 壳", ["scripts/engine/"], "accent",
     "事件流程 / 角色数据 / Era 屏排版"),
    ("content", "内容层 · game/", ["game/"], "accent",
     "三份清单 + 口上库 + 事件 + 角色原型"),
    ("tests", "测试（本地，不入库）", ["tests/"], "gray",
     "39 个 check + 9 个 demo"),
    ("assets", "资源 / 工具 / 文档", ["assets/", "resources/", "scenes/", "tools/", "docs/"], "gray",
     "字体 / 主题 / 构建工具 / 本地设计文档"),
]

# 主视图显示为节点的“关键类”（其余类在目录树与详情里查）
KEY_CLASSES = [
    "EraAppArchitecture", "Era", "EraEvent", "EraKojo",
    "GameModel", "GameSnapshot", "CharacterBook", "Character",
    "CharacterComponent", "RelationComponent", "FlagTableComponent",
    "KojoSystem", "DebugSystem",
    "PlayKojoCommand", "StartNewGameCommand", "SaveGameCommand", "LoadGameCommand",
    "SetKojoVisibleCommand", "SetComponentFieldCommand",
    "SaveUtility", "CharacterUtility",
    "ContentManifestReader", "KojoManifest", "EventManifest", "CharacterManifest",
    "EraScreenPage",
]

# 运行时链路（手写：链路是设计意图，扫描器不猜）
CHAINS = [
    {
        "id": "boot",
        "name": "启动链",
        "note": "从 Autoload 到标题事件：谁负责装配、谁负责接力。",
        "steps": [
            {"label": "project.godot", "path": "project.godot", "note": "Autoload：Era（壳）、EraApp（QF 架构）"},
            {"label": "EraApp.init()", "path": "scripts/era_app.gd", "note": "注册 GameModel / KojoSystem / SaveUtility / CharacterUtility；调试构建再注册 DebugSystem"},
            {"label": "game/main.tscn", "path": "game/main.gd", "note": "入口场景；_ready 应用字体过采样"},
            {"label": "Era.start(title)", "path": "scripts/engine/era.gd", "note": "等壳完成一次排版，然后 _run_flow 接力"},
            {"label": "EraEvent.run()", "path": "game/events/system/title.gd", "note": "画标题；返回 GDScript 接力，return null 停止"},
        ],
    },
    {
        "id": "kojo",
        "name": "口上播放链",
        "note": "内容层唯一入口是 PlayKojoCommand；owner 由库 id 反查角色表。",
        "steps": [
            {"label": "内容脚本", "path": "game/kojos/gril_kojo.gd", "note": "extends EraKojo，_build() 里 register(&\"事件名\", 函数)"},
            {"label": "PlayKojoCommand", "path": "scripts/commands/play_kojo_command.gd", "note": "解析 owner → 播放期间联动 TARGET → 结束恢复"},
            {"label": "KojoSystem.play", "path": "scripts/systems/kojo_system.gd", "note": "can_play 校验 → 发 play_started → await 口上函数"},
            {"label": "owner_of(lib_id)", "path": "scripts/models/game_model.gd", "note": "find_character(库 id)：角色库 → Character；查不到 → 场面库 owner=null"},
            {"label": "EraKojo 事件函数", "path": "scripts/engine/narrative/kojo/era_kojo.gd", "note": "func(owner, params) -> Variant；内部用 Era.show(Era.text(...)) 输出"},
            {"label": "Era 屏", "path": "scripts/engine/ui/era_screen.tscn", "note": "打印 / 按钮 / 等待输入"},
        ],
    },
    {
        "id": "debug",
        "name": "F12 调试链",
        "note": "调试窗口是独立原生 Window；执行前中止当前流程并清屏。",
        "steps": [
            {"label": "F12 按键", "path": "scripts/systems/debug_system.gd", "note": "_unhandled_input → toggle_window（仅调试构建 + 桌面）"},
            {"label": "DebugWindow", "path": "scripts/debug/debug_window.tscn", "note": "四个页签：口上 / 事件 / 数值 / UI"},
            {"label": "四个面板", "path": "scripts/debug/panels/debug_panel_kojo.gd", "note": "只当控制台，输出画在游戏窗口；写值一律发 Command"},
            {"label": "abort_and_clear()", "path": "scripts/systems/debug_system.gd", "note": "Era.abort_flow → 等 2 帧 → 清屏"},
            {"label": "执行", "path": "scripts/debug/panels/debug_panel_state.gd", "note": "EraApp.send_command(...) 或 DebugSystem.start_event(id)"},
        ],
    },
    {
        "id": "save",
        "name": "存档链",
        "note": "Model → 快照 DTO → JSON；读档走 apply_snapshot 并广播整屏刷新。",
        "steps": [
            {"label": "SaveGameCommand", "path": "scripts/commands/save_game_command.gd", "note": "内容层触发存档"},
            {"label": "SaveUtility.save", "path": "scripts/utilities/save_utility.gd", "note": "版本校验 + 字典组装 + 写 user://"},
            {"label": "GameModel.to_snapshot()", "path": "scripts/models/game_model.gd", "note": "day / flags / character_book / kojo_visible"},
            {"label": "GameSnapshot", "path": "scripts/engine/data/game_snapshot.gd", "note": "存档 DTO；JSON schema 只增不改"},
            {"label": "LoadGameCommand", "path": "scripts/commands/load_game_command.gd", "note": "读档 → apply_snapshot → 订阅方整屏刷新"},
        ],
    },
]

# 已知问题（现状标注）。tone：red=断链 / amber=迁移中 / gray=历史遗留 / accent=已完成
KNOWN_ISSUES = [
    {
        "tone": "red",
        "title": "角色装配断链：口上 owner 恒为 null",
        "detail": "角色清单已登记 daughter，但 CharacterUtility.ensure() 只读清单、不 book.add()；"
                  "且 StartNewGameCommand 目前没有调用方（title.gd 不接线）。角色表恒空 → "
                  "KojoSystem.owner_of() 的 find_character() 拿到 null → F12 口上面板“归属”永远显示场面库。",
        "refs": [
            "scripts/utilities/character_utility.gd",
            "scripts/commands/start_new_game_command.gd",
            "scripts/systems/kojo_system.gd",
            "game/characters/character_manifest.gd",
        ],
    },
    {
        "tone": "amber",
        "title": "28 / 39 个旧 check 红（迁移遗留）",
        "detail": "旧测试仍引用已删除的 scripts/content/** 与旧组件类（LifeComponent / TalentListComponent 等），"
                  "属于内容层迁往 game/ 的半成品，不是清单改动的回归；两份清单相关 check 已绿。",
        "refs": ["tests/"],
    },
    {
        "tone": "amber",
        "title": "内容层迁移进行中",
        "detail": "scripts/content/** 已删，内容搬到 game/**；docs/ 里的历史设计文档仍写旧路径（docs/ 不入库，仅本地）。",
        "refs": ["game/", "docs/"],
    },
    {
        "tone": "accent",
        "title": "内容清单已统一（最近一次重构）",
        "detail": "三份清单统一为 KIND / DIR / ENTRIES 三件套 + ContentManifestReader 单一读取入口；"
                  "漏登记校验统一到 DebugSystem.init；旧 LIBRARY_DIR / EVENT_DIR / Mainfest 拼写已清。",
        "refs": [
            "scripts/engine/data/content_manifest_reader.gd",
            "game/kojos/kojo_manifest.gd",
            "game/events/event_manifest.gd",
            "game/characters/character_manifest.gd",
        ],
    },
    {
        "tone": "gray",
        "title": "第三方与生成物",
        "detail": "addons/qframework 未改动（黑盒）；.godot/ 里的类缓存等生成文件已手工同步一次，编辑器下次打开会重写。",
        "refs": ["addons/qframework/", ".godot/"],
    },
]

# 给文件挂状态角标（目录树 / 详情面板）
ISSUE_FILE_TONE = {
    "scripts/utilities/character_utility.gd": "amber",
    "scripts/commands/start_new_game_command.gd": "amber",
    "game/characters/character_manifest.gd": "amber",
}

# 最近一次全量 headless 跑分（手工更新：Godot 4.8-dev7，39 个 check）
CHECK_TOTAL = 39
CHECK_FAILING = [
    "check_ascii_map", "check_char_events", "check_character", "check_character_create",
    "check_component_fixes", "check_content_fixes", "check_day_start", "check_debug_commands",
    "check_debug_event", "check_debug_system", "check_debug_window", "check_easyevent",
    "check_engine_api", "check_era_commands", "check_event_flow", "check_fluent_pilot",
    "check_grid", "check_kojo", "check_kojo_api", "check_kojo_buttons", "check_mixed_grid",
    "check_panels", "check_relations", "check_save_utility", "check_tabs", "check_tabs_input",
    "check_talent_select", "check_title",
]
CHECK_FAILING_REASON = "全部引用已删除的 scripts/content/** 或旧组件类；与本轮清单重构无关"
CHECK_RUN_AT = "2026-11-23 00:20 (Godot 4.8-dev7 headless)"

# 页面字体（直接用游戏内置字体，Flask 提供 /font 路由）
FONT_PATH = "assets/fonts/GEMono-SC.ttf"
