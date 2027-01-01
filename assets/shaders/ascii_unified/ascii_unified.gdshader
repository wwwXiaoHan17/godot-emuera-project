// =============================================================================
//  ASCII Art 统一着色器 —— 贴图模式入口
// =============================================================================
//  把节点自身的贴图（Sprite2D / TextureRect / Polygon2D …）转成字符画。
//
//  用法：
//    1. 给一个带贴图的 CanvasItem 节点新建 ShaderMaterial，shader 选本文件
//    2. 把字符图集拖到材质参数 char_tex（8×8 图集用 atlas/fill_ascii_8x8.png）
//    3. 想开边缘检测：把 edge_mode 设为 1，并把 atlas/edge_ascii_8x8.png 拖到 edge_tex
//
//  常用预设：
//    像素精灵（字符跟随节点缩放）  grid_mode = 1
//    全屏后处理（字符固定屏幕像素）grid_mode = 0
//    自适应分辨率（只指定列数）    grid_mode = 2 + columns
//    透明精灵不出杂色边            sample_mode = 3
//    透明精灵描出轮廓              edge_mode = 1 + edge_use_alpha = true
//
//  与屏幕模式的区别：
//    本入口不声明 screen_tex，因此不会触发引擎的全屏 backbuffer 拷贝。
//    需要"把整个屏幕转成字符画"时改用 ascii_unified_screen.gdshader。
//    两个入口的参数名与默认值完全一致，换模式不用改参数。
// =============================================================================

shader_type canvas_item;
render_mode unshaded;

#include "ascii_unified.gdshaderinc"

void fragment() {
	// 源 = 节点自身贴图。
	// TEXTURE_PIXEL_SIZE 是"一个纹素占多少 UV"，取倒数就是贴图尺寸（纹素）。
	vec2 src_size = 1.0 / TEXTURE_PIXEL_SIZE;

	// grid_mode = 0 需要"屏幕像素 → 源 UV"的雅可比。
	// 贴图节点上这个映射是仿射的，直接用屏幕导数取即可（旋转 / 缩放都能正确处理）。
	vec2 jac_x = dFdx(UV);
	vec2 jac_y = dFdy(UV);

	COLOR = _ascii_main(
		TEXTURE,                       // 源采样器（内建贴图）
		UV,                            // 本片元的源 UV
		src_size,                      // 源尺寸（纹素）
		TEXTURE_PIXEL_SIZE,            // 单纹素的 UV 尺寸
		SCREEN_UV / SCREEN_PIXEL_SIZE, // 本片元的屏幕像素坐标
		1.0 / SCREEN_PIXEL_SIZE,       // 屏幕尺寸（像素）
		jac_x,
		jac_y,
		COLOR.a                        // 节点自身 alpha（modulate / self_modulate）
	);
}
