"""project_map 配置：端口、分层、运行时链路、现状标注。"""

PORT = 5178

SKIP_DIR_NAMES = {
    ".git", ".godot", ".venv", "__pycache__", "node_modules",
    "~dsh", ".superpowers", ".idea", ".vscode",
}

SKIP_PATHS = {"tools/project_map"}
HIDE_SUFFIXES = (".uid", ".import")

LAYERS = [
    ("qf", "第三方 · QFramework", ["addons/qframework/"], "gray",
     "Architecture / Model / System / Command / Utility / EasyEvent 与 FluentUI"),
    ("boot", "启动 / 架构", ["scripts/era_app.gd", "scripts/game/main.gd", "project.godot"], "accent",
     "唯一 Autoload EraApp，统一注册并驱动 Command 流程"),
    ("command", "Command · 事件命令", ["scripts/commands/"], "accent",
     "继承 AbstractEventCommand，在 execute() 中用 FluentUI 拼界面并等待输入"),
    ("model", "Model · 状态真源", ["scripts/models/"], "accent",
     "day / flags / character_table / current_target 与 EasyEvent"),
    ("system", "System · 屏幕与输入", ["scripts/systems/"], "accent",
     "ScreenSystem：文字流容器、FluentUI 上屏、按钮与数字键输入、等键"),
    ("utility", "Utility · 工具", ["scripts/utilities/"], "accent",
     "SaveUtility 直接读写 GameModel；CharacterUtility 按名册装配角色表"),
    ("engine", "引擎基础数据类型", ["scripts/engine/"], "accent",
     "Character / CharacterTable / CharacterComponent / 关系组件、Palette"),
    ("content", "游戏内容层", ["scripts/game/"], "accent",
     "角色组件与口上、角色原型与名册、main.tscn 入口"),
    ("tests", "测试", ["tests/"], "gray",
     "7 个 headless check 场景"),
    ("assets", "资源 / 工具 / 文档", ["assets/", "tools/", "docs/"], "gray",
     "字体 / 主题 / 构建工具 / 本地文档"),
]

KEY_CLASSES = [
    "GameModel", "ScreenSystem", "CharacterTable", "Character",
    "CharacterComponent", "RelationComponent", "HealthComponent", "CharacterFlagComponent",
    "AbstractEventCommand", "AbstractKojoComponent", "TitleCommand", "FirstGameCommand",
    "SaveUtility", "CharacterUtility", "FluentUI",
]

CHAINS = [
    {
        "id": "boot",
        "name": "启动与流程链",
        "note": "Autoload EraApp 装配并启动命令流程，命令返回下一个命令实例表示接力。",
        "steps": [
            {"label": "project.godot", "path": "project.godot", "note": "Autoload 仅保留 EraApp，主场景 scripts/game/main.tscn"},
            {"label": "EraApp.init()", "path": "scripts/era_app.gd", "note": "注册 SaveUtility / CharacterUtility / GameModel / ScreenSystem"},
            {"label": "main.gd", "path": "scripts/game/main.gd", "note": "装配角色表并调用 EraApp.run_flow(TitleCommand.new())"},
            {"label": "TitleCommand.execute()", "path": "scripts/commands/title_command.gd", "note": "FluentUI 画标题，await screen.wait_input() 后返回 FirstGameCommand"},
            {"label": "FirstGameCommand.execute()", "path": "scripts/commands/first_game_command.gd", "note": "演示口上调用、存档与返回标题"},
        ],
    },
    {
        "id": "ui",
        "name": "FluentUI 上屏与输入链",
        "note": "内容侧直接拼 FluentUI builder，由 ScreenSystem 负责挂入文字流和收集本轮按钮。",
        "steps": [
            {"label": "FluentUI", "path": "addons/qframework/framework/corekit/fluent_ui/fluent_ui.gd", "note": "label / button.option / grid / vbox / hbox / panel / check_box / h_separator"},
            {"label": "ScreenSystem.append()", "path": "scripts/systems/screen_system.gd", "note": "builder.build() 后追加到 Rows，超过 MAX_ROWS 裁掉最旧行"},
            {"label": "ScreenSystem.wait_input()", "path": "scripts/systems/screen_system.gd", "note": "扫描 option_id 元数据按钮，点击或数字键 0-9 返回编号并失效本轮按钮"},
            {"label": "ScreenSystem.wait_key()", "path": "scripts/systems/screen_system.gd", "note": "等待任意按键或鼠标左键"},
        ],
    },
    {
        "id": "save",
        "name": "存档链",
        "note": "SaveUtility 直接读写 GameModel，组件用 to_fields / apply_fields 做纯数据转换。",
        "steps": [
            {"label": "save_game(slot)", "path": "scripts/utilities/save_utility.gd", "note": "序列化 day / flags / protagonist_id / characters 与组件 fields"},
            {"label": "to_fields()", "path": "scripts/engine/character/character_component.gd", "note": "导出纯数据字段，含对象的容器跳过；RelationComponent 单独展开条目"},
            {"label": "load_game(slot)", "path": "scripts/utilities/save_utility.gd", "note": "校验 JSON 与版本后重建 CharacterTable 并回灌 GameModel"},
        ],
    },
]

KNOWN_ISSUES = []

ISSUE_FILE_TONE = {}

CHECK_TOTAL = 7
CHECK_FAILING = []
CHECK_FAILING_REASON = ""
CHECK_RUN_AT = "2026-12-23 (Godot 4.8 headless, 7/7 CHECK OK)"

FONT_PATH = "assets/fonts/GEMono-SC.ttf"
