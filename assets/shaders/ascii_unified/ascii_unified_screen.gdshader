// =============================================================================
//  ASCII Art 统一着色器 —— 屏幕模式入口
// =============================================================================
//  把屏幕上已经画好的内容转成字符画（等同原版 spatial 全屏后处理的效果）。
//
//  用法：
//    1. 在一个 CanvasLayer 里放一个铺满全屏的 ColorRect（CanvasLayer 的 layer
//       要高于你想转换的内容，否则读不到它们）
//    2. 给 ColorRect 新建 ShaderMaterial，shader 选本文件
//    3. 把字符图集拖到材质参数 char_tex（8×8 图集用 atlas/fill_ascii_8x8.png）
//    4. 想开边缘检测：把 edge_mode 设为 1，并把 atlas/edge_ascii_8x8.png 拖到 edge_tex
//
//  常用预设：
//    字符固定屏幕像素（默认）  grid_mode = 0
//    自适应分辨率（只指定列数）grid_mode = 2 + columns
//    只转换屏幕的某一块        source_region_enabled = true + source_region_rect
//    纯描边字符画              edge_mode = 2
//
//  与贴图模式的区别：
//    本入口声明了 screen_tex，引擎会在编译期标记 uses_screen_texture 并自动做
//    全屏 backbuffer 拷贝——不需要额外的 BackBufferCopy 节点。
//    代价是每帧多一次全屏拷贝，所以"只转节点自身贴图"时请用 ascii_unified.gdshader。
//    两个入口的参数名与默认值完全一致，换模式不用改参数。
//
//  注意：
//    screen_tex 在这里固定用 filter_nearest。所有采样点都落在格子中心，
//    最近邻与线性过滤结果相同，但最近邻更省。
// =============================================================================

shader_type canvas_item;
render_mode unshaded;

#include "ascii_unified.gdshaderinc"

group_uniforms screen_source;

// 屏幕画面。hint_screen_texture 会让引擎自动做 backbuffer 拷贝。
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
group_uniforms;

void fragment() {
	// 源 = 屏幕画面。SCREEN_PIXEL_SIZE 是"一个屏幕像素占多少归一化坐标"。
	vec2 src_size = 1.0 / SCREEN_PIXEL_SIZE;

	// 屏幕模式下"屏幕像素 → 源 UV"就是恒等映射：1 屏幕像素 = SCREEN_PIXEL_SIZE 的 UV。
	vec2 jac_x = vec2(SCREEN_PIXEL_SIZE.x, 0.0);
	vec2 jac_y = vec2(0.0, SCREEN_PIXEL_SIZE.y);

	COLOR = _ascii_main(
		screen_tex,                    // 源采样器（屏幕画面）
		SCREEN_UV,                     // 本片元的源 UV
		src_size,                      // 源尺寸（像素）
		SCREEN_PIXEL_SIZE,             // 单像素的 UV 尺寸
		SCREEN_UV / SCREEN_PIXEL_SIZE, // 本片元的屏幕像素坐标
		src_size,                      // 屏幕尺寸（像素）
		jac_x,
		jac_y,
		COLOR.a                        // 节点自身 alpha
	);
}
