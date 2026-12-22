# project_map · 项目结构图

本地只读扫描器 + Flask 页面，用一张可交互的图回答三个问题：

1. **我这个类在 QF 的哪一层、它在哪**（分层视图）
2. **改这个类会牵连谁**（依赖线 + 反向引用）
3. **现在哪些是设计、哪些是坑**（绿 / 黄 / 红 / 灰 现状标注）

## 启动

~~~powershell
tools/project_map/start.ps1
~~~

首次运行会自动建 `.venv`（Python 3.14）并装 Flask（走本地 7897 代理）；之后直接起服务并打开
http://127.0.0.1:5178 。端口可换：`start.ps1 -Port 5199`。

只想起服务、不自动开浏览器：`start.ps1 -NoBrowser`。

## 四个页签

| 页签 | 内容 | 交互 |
|---|---|---|
| 01 分层 | QF 层 + 目录骨架 + 关键类 | 点类看依赖线（实线 preload / 虚线类名引用）、点目录看文件 |
| 02 目录树 | 全量文件（.uid/.import 已隐去） | 折叠、行数/修改时间、点文件看源码预览 |
| 03 运行时链路 | 启动 / 口上播放 / F12 调试 / 存档 | 点步骤看文件与详情 |
| 04 内容清单 | 三份清单 → ContentManifestReader → 消费方 | 点条目/消费方看文件 |

快捷键：`/` 搜索、`T` 切深色/浅色、`R` 重新扫描、`Esc` 关抽屉。

深链（可收藏）：`?theme=light`、`?select=GameModel#layers`、`?q=manifest`、`?file=scripts/systems/kojo_system.gd#tree`。

## 数据从哪来

- **事实**（文件、类、继承、行数、修改时间、preload 依赖、类名引用、清单条目、消费方）→ `scanner.py` 实时扫描，每次加载重扫（3 秒缓存）。
- **策划内容**（分层口径、四条链路、已知问题、check 通过率）→ `config.py` 手写。改结构不用动 config；改“口径/现状”才动。

## 文件

~~~text
tools/project_map/
├─ app.py           # Flask 路由：/ /api/data /api/rescan /raw/<file> /font/<name>
├─ scanner.py       # 只读扫描 → dict
├─ config.py        # 端口 / 分层 / 链路 / 已知问题 / check 通过率
├─ templates/index.html
├─ static/style.css # 深色终端风（Era 配色）+ 浅色切换
├─ static/app.js
└─ start.ps1        # 一键启动
~~~

## 说明

- 页面字体直接用游戏内置 `assets/fonts/GEMono-SC.ttf`（Flask `/font` 路由提供），和 Era 屏同款。
- 全程只读项目文件；唯一的写操作是 `/api/rescan` 的内存缓存刷新。
- `CHECK_FAILING` / `CHECK_RUN_AT` 是全量 headless 跑分后手工更新的一项（跑完 `tests/check_*.tscn` 记得同步）。
