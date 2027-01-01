# Ascii Shader 2D — 支持 2D 节点的 ASCII 字符渲染 Shader

基于 [AbstractBorderStudio/Ascii_Shader](https://github.com/AbstractBorderStudio/Ascii_Shader)（Godot 4.3，`spatial` 全屏后处理）改造为 **`canvas_item`** 版本，可直接挂在 2D 节点上使用。

## 文件说明

| 文件 | 说明 |
|---|---|
| `ascii_shader_2d.gdshader` | 2D 版 Shader（核心交付物） |
| `Assets/Texture/fillASCII.png` | 字符贴图（80×8，10 个字符 × 8px，来自原仓库 / AcerolaFX） |
| `Assets/Texture/edgesASCII.png` | 边缘检测字符贴图（原仓库预留，当前未使用） |
| `demo_texture_mode.tscn` | 示例：贴图模式（挂在 Sprite2D 上） |
| `demo_screen_mode.tscn` | 示例：全屏模式（挂在 CanvasLayer 内的 ColorRect 上） |
| `project.godot` | 最小工程文件，方便直接打开整个目录运行示例 |

## 原方案为什么不能用于 2D

原 Shader 是 `shader_type spatial`，依赖两处 3D 专属机制：

1. `void vertex()` 里用 `POSITION = vec4(VERTEX.xy, 1.0, 1.0)` 把一个 `MeshInstance3D` 的 Quad 强制画成全屏三角形，绕过投影；
2. 用 `SCREEN_UV` / `FRAGCOORD` / `VIEWPORT_SIZE` 对整个屏幕做像素级下采样。

2D 节点（Sprite2D、TextureRect、ColorRect 等）只接受 `canvas_item` 类型 Shader，所以直接拖上去会报类型不匹配。2D 版本不需要全屏 Quad 技巧，直接在 `fragment()` 中处理即可。

## 两种使用模式

### 模式一：贴图模式（默认，`_use_screen_texture = false`）

把节点**自身贴图**转成 ASCII。适用于 `Sprite2D`、`TextureRect`、`Polygon2D` 等带贴图的节点。

- 一个字符 = 贴图上 `_char_size`（默认 8）个像素，所以字符网格跟随节点的缩放（放大精灵时字符也随之放大，像素风友好）。
- 会保留贴图自身的 Alpha，透明区域不会被填充。

**用法**：把 `ascii_shader_2d.gdshader` 拖到节点的 Material 上，在 Material 面板中把 `_ascii_tex` 设为 `fillASCII.png` 即可。

### 模式二：全屏模式（`_use_screen_texture = true`）

复刻原版效果：把屏幕上已绘制的内容全部 ASCII 化。可以作用于 2D 场景、3D 世界或 UI。

**用法**：
1. 在场景中添加 `CanvasLayer`（层级设得比要处理的内容高）。
2. 在其下添加一个全屏锚点的 `ColorRect`（Anchors Preset → Full Rect）。
3. 给 ColorRect 添加 ShaderMaterial，指定本 Shader，把 `_use_screen_texture` 勾上，`_ascii_tex` 设为 `fillASCII.png`。
4. 如果背景没有被正确采样，在 ColorRect 上面加一个 `BackBufferCopy` 节点，`copy_mode` 设为 **Viewport**（示例场景中已经包含）。

## 参数

| 参数 | 默认 | 说明 |
|---|---|---|
| `_use_screen_texture` | `false` | `false` = 贴图模式；`true` = 全屏后处理模式 |
| `_ascii_tex` | — | 字符贴图，建议使用 `filter_nearest`（Shader 中已声明） |
| `_ascii_edge_tex` | — | 边缘检测贴图，**预留未使用**，仅为兼容原场景文件保留 |
| `_char_size` | `8.0` | 单个字符在贴图中的像素尺寸 |
| `_char_count` | `10.0` | 字符贴图中的字符数量（从暗到亮） |
| `_colorize` | `true` | `true` = 字符使用原图颜色；`false` = 纯黑白 |
| `_bg_color` | 黑色 | 字符以外的背景色（Alpha 可调，设为 0 可透出下层） |
| `_luminosity_boost` | `1.0` | 量化前对亮度做增益，`> 1` 可提亮暗部 |
| `_threshold` | `0.1` | 字符遮罩的二值化阈值（沿用原版） |

## 与原版的差异

- `shader_type spatial` → `shader_type canvas_item`，删除了 `vertex()` 全屏 Quad 代码（2D 不需要）。
- 颜色输出从 `ALBEDO` 改为 `COLOR`，并保留节点自身 Alpha。
- `_get_ascii()` 的 UV 计算做了等价简化，并加上 `+0.5` 的半像素偏移，保证 `filter_nearest` 采样落在纹素中心，避免边界抖动。
- 新增 `_colorize`、`_bg_color`、`_luminosity_boost` 三个参数，方便调节效果。
- 空白格（索引 0）现在输出 `_bg_color` 而非固定黑色，可自定义背景。

## 已知限制

- 贴图模式下，若精灵缩放为非整数倍，字符像素在屏幕上会出现轻微不均匀，建议使用整数倍缩放。
- 原版 Shader 的边缘检测（`_ascii_edge_tex`）尚未实现，本版本同样未实现。
- 本次改造环境没有 Godot，未能实际编译运行验证；Shader 按 Godot 4.x Shading Language 规范编写并做了静态检查，建议在 Godot 4.3+ 中打开 `demo_*.tscn` 确认效果。

> 注：部分内容可能由AI生成
