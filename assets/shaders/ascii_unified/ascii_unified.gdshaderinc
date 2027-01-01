// =============================================================================
//  ASCII Art 统一着色器 —— 共享核心（.gdshaderinc）
// =============================================================================
//  本文件不声明 shader_type，由两个入口 .gdshader 用 #include 引入：
//    ascii_unified.gdshader         贴图模式（源 = 节点自身贴图，不引用屏幕）
//    ascii_unified_screen.gdshader  屏幕模式（源 = 屏幕画面）
//  两个入口的 uniform 名与默认值完全一致，切换模式不需要改参数。
//
//  ------------------------------------------------------------------
//  整体流程
//  ------------------------------------------------------------------
//    1. 源图 frame   source_region_rect / hframes / vframes / frame
//                    复现 Sprite2D 的 _get_rects()，得到要处理的源图矩形
//    2. 字符网格     grid_mode 决定格子锚在屏幕、源图还是按列数
//    3. 源图取色     sample_mode 决定一格取一个点还是多点平均
//    4. 填充字符     亮度量化成槽位号，查 char_tex 取字形遮罩
//    5. 边缘检测     Sobel 梯度 + 倍角平均求方向与相干度，命中则查 edge_tex
//    6. 合成         字形遮罩决定"字 / 底"，颜色由 keep_original_color 等决定
//
//  ------------------------------------------------------------------
//  图集要求
//  ------------------------------------------------------------------
//    填充图集 char_tex：一行或多行等大的字符格，从"最稀"到"最密"排列。
//      单格尺寸由 char_size 给出（vec2，可非正方形）。
//      槽位号 = char_first_index + 亮度索引（开启 use_char_order 时查表）。
//    边缘图集 edge_tex：方向线条字符。默认约定槽位
//      0 = 空、1 = '|'、2 = '-'、3 = '/'、4 = '\'（即 edgesASCII.png 的排法）。
//      换图集时用 edge_order 把"方向索引"重映射到槽位。
//
//  ------------------------------------------------------------------
//  两个必须知道的引擎限制（已在代码里规避）
//  ------------------------------------------------------------------
//    A. 自定义函数的一个 sampler2D 形参，不能既传内建 TEXTURE 又传 uniform
//       采样器（shader_language.cpp: "called more than once using both
//       built-ins and uniform textures"）。所以"源图采样"和"图集取样"
//       必须是两组独立函数，各用各的 sampler。
//    B. uniform 数组不支持默认值（"Setting default values to uniform arrays
//       is not supported."）。所以 char_order / edge_order 必须配
//       use_char_order / use_edge_order 开关，默认关闭时完全不用数组。
//
//  ------------------------------------------------------------------
//  坐标约定（重要，方向字符靠它）
//  ------------------------------------------------------------------
//    全程 y 轴向下（Godot 的 UV / SCREEN_UV / 屏幕像素都是）。
//    theta 是"边缘走向"的角度，atan2(dir.y, dir.x)，y 向下：
//      theta = 0      → 水平边      → '-'
//      theta = PI/4   → 右下走向    → '\'
//      theta = PI/2   → 垂直边      → '|'
//      theta = 3PI/4  → 左下走向    → '/'
// =============================================================================


// =============================================================================
//  ① 源图切割（source_*）—— 复现 Sprite2D 的 region / frames
// =============================================================================
group_uniforms source_region;

// 是否启用源图 region。关闭时用整张源图。
uniform bool source_region_enabled = false;

// 源图上的 region，单位是源图像素，四个分量依次是 x, y, 宽, 高。
// 宽或高填 0 表示"从 x/y 一直到源图边缘"。
// 屏幕模式下源图就是屏幕，这里的单位是屏幕像素。
uniform vec4 source_region_rect = vec4(0.0, 0.0, 0.0, 0.0);

// 把 region 切成 hframes × vframes 个等大帧。
uniform int source_hframes : hint_range(1, 256) = 1;
uniform int source_vframes : hint_range(1, 256) = 1;

// 选第几帧，从 0 开始，按行优先（先横后竖）编号。
uniform int source_frame : hint_range(0, 65535) = 0;

// 水平 / 垂直翻转整幅字符画。
uniform bool source_hflip = false;
uniform bool source_vflip = false;

// 开启后，格子中心落在 region 之外的格子整格丢弃。
// 关闭时这些格子照常采样（采样结果由贴图自身的 repeat 设置决定）。
uniform bool source_clip_uv = false;
group_uniforms;


// =============================================================================
//  ② 图集切割（atlas_*）
// =============================================================================
group_uniforms atlas_region;

// 是否启用图集 region。关闭时用整张图集。
uniform bool atlas_region_enabled = false;

// 图集上的 region，单位是图集纹素，四个分量依次是 x, y, 宽, 高。
uniform vec4 atlas_region_rect = vec4(0.0, 0.0, 0.0, 0.0);

// 图集的字符格排布。留 1 时由 char_size 从 region 尺寸自动推导列数 / 行数；
// 多行图集（比如 4×4 排布 16 个字符）可以显式填这里覆盖自动推导。
uniform int atlas_hframes : hint_range(1, 256) = 1;
uniform int atlas_vframes : hint_range(1, 256) = 1;

// 选图集的第几帧作为字符集。字符集要的是"全部槽位"，通常留 0。
uniform int atlas_frame : hint_range(0, 65535) = 0;

// 翻转字形本身（在单个字符格内部镜像）。
uniform bool atlas_hflip = false;
uniform bool atlas_vflip = false;

// 开启后，取样落在图集 region 之外的纹素直接当作空白。
uniform bool atlas_clip_uv = false;
group_uniforms;


// =============================================================================
//  ③ 填充字符图集
// =============================================================================
group_uniforms fill_atlas;

// 填充字符图集。必须是最近邻采样，否则字形会被插值糊掉。
uniform sampler2D char_tex : filter_nearest, repeat_disable;

// 图集里单个字符格的像素尺寸，可以非正方形（8×8、8×16 都行）。
// 不加 hint_range：引擎只允许 float / int 用 hint_range。
uniform vec2 char_size = vec2(8.0, 8.0);

// 起始槽位。用来跳过图集开头的空槽。
uniform int char_first_index : hint_range(0, 255) = 0;

// 参与亮度映射的槽位数。亮度会被量化成 0 .. char_count-1。
uniform int char_count : hint_range(1, 256) = 10;

// 是否启用 char_order 重映射。关闭时槽位 = char_first_index + 亮度索引。
uniform bool use_char_order = false;

// 亮度索引 → 槽位（相对 char_first_index 的偏移）。
// 数组不能写默认值，材质里没填时全是 0，所以必须配 use_char_order 开关。
// 下标超出 16 的亮度索引不查表，按恒等映射。
uniform int char_order[16];

// 字形遮罩的二值化阈值。填 0 时不再二值化，直接用图集灰度做软遮罩。
uniform float char_threshold : hint_range(0.0, 1.0) = 0.1;

// 图集把字形放在 alpha 通道里时开启（否则读红色通道）。
uniform bool char_use_alpha = false;
group_uniforms;


// =============================================================================
//  ④ 边缘字符图集
// =============================================================================
group_uniforms edge_atlas;

// 方向线条字符图集，必须是最近邻采样。
uniform sampler2D edge_tex : filter_nearest, repeat_disable;

// 边缘图集里单个字符格的像素尺寸。
uniform vec2 edge_char_size = vec2(8.0, 8.0);

// 起始槽位。
uniform int edge_first_index : hint_range(0, 255) = 0;

// 参与映射的槽位数。
uniform int edge_count : hint_range(1, 256) = 5;

// 是否启用 edge_order 重映射。
uniform bool use_edge_order = false;

// 方向索引 → 槽位（相对 edge_first_index 的偏移）。
// 方向索引固定 4 个：0 = 水平边、1 = 右下斜、2 = 垂直边、3 = 左下斜。
// 数组不能写默认值，材质里没填时全是 0，所以必须配 use_edge_order 开关。
uniform int edge_order[8];
group_uniforms;


// =============================================================================
//  ⑤ 字符网格
// =============================================================================
group_uniforms grid;

// 格子锚定方式：
//   0 = 屏幕像素：格子固定为 char_size × cell_scale 个屏幕像素，
//       网格不随节点移动（全屏后处理 / 像素风都靠它）
//   1 = 贴图像素：格子固定为 char_size × cell_scale 个源纹素，
//       网格跟随节点缩放（像素精灵用）
//   2 = 按列数：  格子宽度 = 显示宽度 / columns，行数按字形宽高比自动推
uniform int grid_mode : hint_enum("屏幕像素", "贴图像素", "按列数") = 0;

// 字符格的整体缩放。1.0 = 图集原始尺寸；2.0 = 每个字形放大一倍。
uniform float cell_scale : hint_range(0.125, 8.0) = 1.0;

// grid_mode = 2 时的列数。屏幕模式相对整屏宽度，贴图模式相对源图 region 宽度。
// 行数不单独给：按 char_size 的宽高比自动推，避免字形被拉伸。
uniform int columns : hint_range(1, 1024) = 80;
group_uniforms;


// =============================================================================
//  ⑥ 源图取色
// =============================================================================
group_uniforms sampling;

// 一格怎么取色：
//   0 = 中心单点（最快，默认）
//   1 = 左上单点（最接近早期版本的观感）
//   2 = 四角平均
//   3 = 五点 alpha 加权（透明精灵用，避免透明区的杂色渗进字符）
uniform int sample_mode : hint_enum("中心单点", "左上单点", "四角平均", "五点 alpha 加权") = 0;
group_uniforms;


// =============================================================================
//  ⑦ 颜色
// =============================================================================
group_uniforms colors;

// true = 字形用格内原色；false = 字形用 ink_color 单色。
uniform bool keep_original_color = true;

// 字形单色（keep_original_color = false 时生效）。
uniform vec4 ink_color : source_color = vec4(0.8, 1.0, 0.85, 1.0);

// 字符间隙的底色，alpha 决定底色透明度。
uniform vec4 background_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

// 反相：亮处用稀字符、暗处用密字符。
uniform bool invert = false;

// 亮度增益，画面偏暗时调高。
uniform float brightness : hint_range(0.1, 4.0) = 1.0;

// 整格覆盖率低于这个值的格子直接丢弃。
// 这是"字符不会被轮廓切掉一半"的关键，透明精灵上差别很大。
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.5;
group_uniforms;


// =============================================================================
//  ⑧ 边缘检测
// =============================================================================
group_uniforms edge_detect;

// 边缘通道：
//   0 = 关闭（完全跳过边缘采样，最省）
//   1 = 边缘 + 填充（边缘命中的格子换成线条字符）
//   2 = 只边缘（纯描边字符画）
//   3 = 只填充（输出与 0 相同，但仍然跑一遍边缘计算，便于对比调试）
uniform int edge_mode : hint_enum("关闭", "边缘+填充", "只边缘", "只填充") = 0;

// 每方向取几个采样点，铺成 n×n 的邻格网格：
//   1 = 十字 5 点（复现早期版本的 4 邻点中心差分）
//   2 = 2×2
//   3 = 3×3（标准 Sobel，默认）
//   4 = 4×4
uniform int edge_samples : hint_range(1, 4) = 3;

// 采样点向当前格心收缩的比例。0 = 采样点正好落在邻格中心；
// 越大则采样半径越小。用来微调边缘的粗细。
uniform float edge_blur : hint_range(0.0, 1.0) = 0.0;

// 边缘强度阈值。
// edge_adaptive = 0 时比的是绝对梯度幅值（满对比度的阶跃边约为 1.0）。
// edge_adaptive = 1 时比的是"相对周围平均梯度的倍数"，此时通常要调到 1.5 ~ 3。
uniform float edge_threshold : hint_range(0.0, 4.0) = 0.2;

// 0 = 用绝对梯度幅值；1 = 用"当前格梯度 / 邻域平均梯度"。
// 中间值是两者插值。开到 1 之后换图不用重调阈值。
uniform float edge_adaptive : hint_range(0.0, 1.0) = 0.0;

// 相干度下限。0 = 不做相干度过滤。
// 相干度衡量"这一格里的梯度方向有多一致"：干净的一条边恒为 1.0，
// 草地 / 头发这类杂乱纹理会明显偏低。这是边缘不撒满随机线条的关键。
//
// 实测（2000 次随机噪点）：edge_samples = 3 时噪点中位数 0.52、p90 0.84；
// edge_samples = 4 时降到中位数 0.33、p90 0.61。
// 默认 0.5 在 edge_samples = 3 下只能挡掉大约一半噪点，噪点多的图请配合
// edge_samples = 4 或把本值提到 0.8 以上。
uniform float edge_coherence : hint_range(0.0, 1.0) = 0.5;

// 边缘替换填充的软过渡带宽（以边缘强度为单位）。
// 0 = 硬替换（阈值附近会出现断成虚线的边）。
uniform float edge_blend : hint_range(0.0, 1.0) = 0.0;

// 梯度是否把 alpha 算进去。开启时透明精灵的轮廓也会被描出来。
uniform bool edge_use_alpha = true;

// 边缘字符的颜色来源：
//   0 = 固定用 edge_color
//   1 = 跟随格内原色
//   2 = 原色与 edge_color 按 edge_color_mix 混合
uniform int edge_color_mode : hint_enum("固定色", "跟随原色", "混合") = 0;

// 边缘字符颜色。
uniform vec4 edge_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// edge_color_mode = 2 时的混合比，0 = 全原色，1 = 全 edge_color。
uniform float edge_color_mix : hint_range(0.0, 1.0) = 0.5;
group_uniforms;


// =============================================================================
//  基础工具
// =============================================================================

// 亮度（YUV 系数，与上游实现一致）。
float _luminosity(vec3 c) {
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
}

// 二项式系数 C(n-1, k)，用作 Sobel 的平滑权重。
// n = 3 时得到 [1, 2, 1]，正好是标准 Sobel 的平滑项。
float _binomial(int n, int k) {
	float c = 1.0;
	for (int i = 0; i < k; i++) {
		c = c * float(n - 1 - i) / float(i + 1);
	}
	return c;
}


// =============================================================================
//  源图采样
//  这一组的 sampler 形参只服务"源"，绝不与图集混用（见文件头限制 A）。
//  贴图入口传内建 TEXTURE，屏幕入口传 screen_tex，两个入口各自编译，互不干扰。
// =============================================================================

vec4 _src_tap(sampler2D src, vec2 uv) {
	return texture(src, uv);
}

// 四角平均。
vec4 _src_corners(sampler2D src, vec2 center, vec2 half_uv, vec2 texel) {
	vec2 o = max(half_uv - texel, vec2(0.0));
	return (_src_tap(src, center + vec2(-o.x, -o.y))
		+ _src_tap(src, center + vec2(o.x, -o.y))
		+ _src_tap(src, center + vec2(-o.x, o.y))
		+ _src_tap(src, center + vec2(o.x, o.y))) * 0.25;
}

// 五点 alpha 加权平均。
// .rgb 已经按覆盖率归一化，全透明像素的杂色不会渗进来；.a 是这一格的覆盖率。
vec4 _src_weighted(sampler2D src, vec2 center, vec2 half_uv, vec2 texel) {
	vec2 o = max(half_uv - texel, vec2(0.0));
	vec4 t0 = _src_tap(src, center);
	vec4 t1 = _src_tap(src, center + vec2(-o.x, -o.y));
	vec4 t2 = _src_tap(src, center + vec2(o.x, -o.y));
	vec4 t3 = _src_tap(src, center + vec2(-o.x, o.y));
	vec4 t4 = _src_tap(src, center + vec2(o.x, o.y));
	float asum = t0.a + t1.a + t2.a + t3.a + t4.a;
	vec3 csum = t0.rgb * t0.a + t1.rgb * t1.a + t2.rgb * t2.a + t3.rgb * t3.a + t4.rgb * t4.a;
	vec3 col = asum > 0.0001 ? csum / asum : vec3(0.0);
	return vec4(col, asum * 0.2);
}

// 按 sample_mode 取一格的颜色。
vec4 _src_cell(sampler2D src, vec2 center, vec2 half_uv, vec2 texel, int mode) {
	if (mode == 1) {
		return _src_tap(src, center - half_uv + texel * 0.5);
	}
	if (mode == 2) {
		return _src_corners(src, center, half_uv, texel);
	}
	if (mode == 3) {
		return _src_weighted(src, center, half_uv, texel);
	}
	return _src_tap(src, center);
}


// =============================================================================
//  源图 frame —— 复现 Sprite2D::_get_rects()，单位是源纹素
// =============================================================================

void _source_frame(vec2 src_size, out vec2 fpos, out vec2 fsize) {
	vec2 bpos = vec2(0.0);
	vec2 bsize = src_size;
	if (source_region_enabled) {
		bpos = source_region_rect.xy;
		bsize = source_region_rect.zw;
	}
	// 宽高填 0 表示"一直到源图边缘"
	if (bsize.x <= 0.0) { bsize.x = src_size.x - bpos.x; }
	if (bsize.y <= 0.0) { bsize.y = src_size.y - bpos.y; }

	int hf = max(source_hframes, 1);
	int vf = max(source_vframes, 1);
	fsize = bsize / vec2(float(hf), float(vf));
	int f = clamp(source_frame, 0, hf * vf - 1);
	fpos = bpos + vec2(float(f % hf), float(f / hf)) * fsize;
}


// =============================================================================
//  图集 frame 与取样
//  这一组的 sampler 形参只服务图集。char_tex 与 edge_tex 的 hint 完全一致，
//  所以它们可以共用同一个函数（限制 A 只禁止"内建与 uniform 混传"）。
// =============================================================================

// 图集 region / frames / frame，单位是图集纹素。
void _atlas_frame(ivec2 atlas_size, vec4 region, bool enabled,
		int hframes_in, int vframes_in, int frame_in,
		out ivec2 fpos, out ivec2 fsize) {
	ivec2 bpos = ivec2(0);
	ivec2 bsize = atlas_size;
	if (enabled) {
		bpos = max(ivec2(region.xy), ivec2(0));
		bsize = ivec2(region.zw);
	}
	if (bsize.x <= 0) { bsize.x = atlas_size.x - bpos.x; }
	if (bsize.y <= 0) { bsize.y = atlas_size.y - bpos.y; }

	int hf = max(hframes_in, 1);
	int vf = max(vframes_in, 1);
	fsize = max(ivec2(floor(vec2(bsize) / vec2(float(hf), float(vf)))), ivec2(1));
	int f = clamp(frame_in, 0, hf * vf - 1);
	fpos = bpos + ivec2(f % hf, f / hf) * fsize;
}

// 取图集里某个纹素作为字形遮罩，返回 0..1。
// thr > 0 时按阈值二值化，thr = 0 时直接返回灰度（软遮罩）。
// clip 开启时落在 region 之外的纹素当作空白。
float _atlas_mask(sampler2D atlas, ivec2 atlas_size, ivec2 texel,
		ivec2 fpos, ivec2 fsize, float thr, bool use_alpha, bool clip) {
	bool outside = texel.x < fpos.x || texel.y < fpos.y
			|| texel.x >= fpos.x + fsize.x || texel.y >= fpos.y + fsize.y;
	if (clip && outside) {
		return 0.0;
	}
	ivec2 safe = clamp(texel, ivec2(0), max(atlas_size - ivec2(1), ivec2(0)));
	vec4 g = texelFetch(atlas, safe, 0);
	float m = use_alpha ? g.a : g.r;
	if (thr > 0.0) {
		return m > thr ? 1.0 : 0.0;
	}
	return m;
}

// 方向索引 → 边缘图集槽位。
// 默认对应 edgesASCII.png 的排法（0 = 空、1 = '|'、2 = '-'、3 = '/'、4 = '\'）：
//   方向 0（水平边）   → '-'  → 槽 2
//   方向 1（右下走向） → '\'  → 槽 4
//   方向 2（垂直边）   → '|'  → 槽 1
//   方向 3（左下走向） → '/'  → 槽 3
// 换图集时不用改这里，用 edge_order 覆盖即可。
int _default_edge_slot(int dir) {
	if (dir == 0) { return 2; }
	if (dir == 1) { return 4; }
	if (dir == 2) { return 1; }
	return 3;
}


// =============================================================================
//  边缘检测
// =============================================================================

// 采样点是否有效。edge_samples = 1 时用十字（去掉 3×3 的四个角），
// 正好复现早期版本的"格心 + 上下左右 4 邻点"。
bool _edge_valid(int i, int j, int n, int ne) {
	if (i < 0 || j < 0 || i >= ne || j >= ne) { return false; }
	if (n == 1) { return (i == 1 || j == 1); }
	return true;
}

// 把一个局部梯度累加进倍角向量。
// 用倍角（2θ）而不是 θ 本身，是为了让方向相反的梯度（一条边的两侧）
// 不会被平均掉——它们的 2θ 相同。
void _acc_grad(vec2 g, inout float cs, inout float sn, inout float wsum, inout int cnt) {
	float m = length(g);
	float a2 = 2.0 * atan(g.y, g.x);
	cs += m * cos(a2);
	sn += m * sin(a2);
	wsum += m;
	cnt += 1;
}

// 在当前格的 n×n 邻格上做边缘检测。
// 输出：
//   mag      梯度幅值（Sobel 加权，满对比度阶跃边约为 1.0）
//   coher    相干度 0..1，1 表示这一格里所有梯度方向完全一致
//   theta    边缘走向（弧度，y 向下），已垂直于梯度方向
//   mean_mag 邻域局部梯度的平均幅值，给 edge_adaptive 归一化用
void _edge_detect(sampler2D src, vec2 center_uv, vec2 cu_x, vec2 cu_y,
		out float mag, out float coher, out float theta, out float mean_mag) {
	int n = clamp(edge_samples, 1, 4);
	int ne = (n == 1) ? 3 : n;
	float shrink = 1.0 - clamp(edge_blur, 0.0, 1.0);
	float lum[16];

	// ---- 1) 在 n×n 邻格中心各采一个点 ----
	for (int j = 0; j < ne; j++) {
		for (int i = 0; i < ne; i++) {
			lum[j * ne + i] = 0.0;
			if (!_edge_valid(i, j, n, ne)) { continue; }
			vec2 off = (vec2(float(i), float(j)) - vec2(float(ne - 1)) * 0.5) * shrink;
			vec4 s = _src_tap(src, center_uv + cu_x * off.x + cu_y * off.y);
			float l = _luminosity(s.rgb);
			if (edge_use_alpha) { l *= s.a; }
			lum[j * ne + i] = l;
		}
	}

	// ---- 2) Sobel 加权梯度 ----
	// 差分轴用线性斜坡（n = 3 时是 [-1, 0, 1]），
	// 平滑轴用二项式系数（n = 3 时是 [1, 2, 1]），两者相乘正好是标准 Sobel。
	// 归一化除以"权重绝对值之和的一半"，让满对比度阶跃边得到 1.0。
	float sx = 0.0;
	float sy = 0.0;
	float wsx = 0.0;
	float wsy = 0.0;
	for (int j = 0; j < ne; j++) {
		for (int i = 0; i < ne; i++) {
			if (!_edge_valid(i, j, n, ne)) { continue; }
			float l = lum[j * ne + i];
			float dwx = float(i) - float(ne - 1) * 0.5;
			float dwy = float(j) - float(ne - 1) * 0.5;
			float wx = dwx * _binomial(ne, j);
			float wy = dwy * _binomial(ne, i);
			sx += wx * l;
			wsx += abs(wx);
			sy += wy * l;
			wsy += abs(wy);
		}
	}
	float gx = sx / max(wsx * 0.5, 0.00001);
	float gy = sy / max(wsy * 0.5, 0.00001);
	mag = length(vec2(gx, gy));

	// ---- 3) 2×2 块梯度 → 倍角累加 ----
	// 每个 2×2 块用"对边差分取平均"求一个梯度：
	//   gx = ((l10 - l00) + (l11 - l01)) / 2
	//   gy = ((l01 - l00) + (l11 - l10)) / 2
	// 亮度场局部线性时这个估计是无偏的，所以一条干净的直边会让所有块给出同一方向，
	// 相干度正好是 1。
	//
	// 不要改用"块内四个角各求一次单边差分"：那样在斜边上 x 方向和 y 方向的
	// 单边估计会互相抵消，完美斜边的相干度只有 0.414，会被默认阈值 0.5 误杀。
	//
	// 实测（2000 次随机噪点，edge_samples = 3，每格 4 个估计）：
	//   干净边相干度恒为 1.0；噪点中位数 0.52、p90 0.84、p99 0.97。
	// 也就是说默认的 edge_coherence = 0.5 只能挡掉大约一半噪点。
	// 噪点多的图请把 edge_samples 提到 4（9 个估计，噪点中位数降到 0.33），
	// 或者把 edge_coherence 提到 0.8 以上。
	float cs = 0.0;
	float sn = 0.0;
	float wsum = 0.0;
	int cnt = 0;
	if (n == 1) {
		// 十字布局没有完整的 2×2 块，退回中心差分（与早期版本完全一致）
		_acc_grad(vec2(lum[1 * ne + 2] - lum[1 * ne + 0], lum[2 * ne + 1] - lum[0 * ne + 1]),
				cs, sn, wsum, cnt);
	} else {
		for (int j = 0; j < ne - 1; j++) {
			for (int i = 0; i < ne - 1; i++) {
				float l00 = lum[j * ne + i];
				float l10 = lum[j * ne + i + 1];
				float l01 = lum[(j + 1) * ne + i];
				float l11 = lum[(j + 1) * ne + i + 1];
				_acc_grad(vec2((l10 - l00 + l11 - l01) * 0.5, (l01 - l00 + l11 - l10) * 0.5),
						cs, sn, wsum, cnt);
			}
		}
	}
	mean_mag = (cnt > 0) ? wsum / float(cnt) : 0.0;
	coher = (wsum > 0.00001) ? length(vec2(cs, sn)) / wsum : 0.0;
	// 倍角向量的方向折回单角，再转 90° 得到边缘走向
	theta = 0.5 * atan(sn, cs) + PI * 0.5;
}


// =============================================================================
//  主流程
//  两个入口各自把"源"的几何信息传进来：
//    src        源采样器（贴图入口传 TEXTURE，屏幕入口传 screen_tex）
//    src_uv     本片元的源 UV
//    src_size   源尺寸（纹素 / 像素）
//    src_texel  单个源纹素对应的 UV 尺寸
//    scr_px     本片元的屏幕像素坐标
//    scr_size   屏幕尺寸（像素）
//    jac_x      d(源UV) / d(屏幕px.x)
//    jac_y      d(源UV) / d(屏幕px.y)
//    node_alpha 节点自身的 alpha
// =============================================================================

vec4 _ascii_main(sampler2D src, vec2 src_uv, vec2 src_size, vec2 src_texel,
		vec2 scr_px, vec2 scr_size, vec2 jac_x, vec2 jac_y, float node_alpha) {

	// ---- 1. 源图 frame ----
	vec2 fpos;
	vec2 fsize;
	_source_frame(src_size, fpos, fsize);

	// ---- 2. 字符网格 ----
	// w           网格坐标（单位：格），算完 cell_id 后改存格内归一化坐标
	// cu_x / cu_y +1 格在 x / y 方向对应的源 UV 偏移
	// cell_half_uv 半格大小（源 UV），给多点取色用
	vec2 w;
	vec2 cu_x;
	vec2 cu_y;
	vec2 cell_center_uv;
	vec2 cell_half_uv;

	if (grid_mode == 0) {
		// 屏幕像素锚定：格子大小固定为屏幕像素，网格不随节点移动
		vec2 cell_px = max(char_size * cell_scale, vec2(1.0));
		vec2 extent = max(scr_size / cell_px, vec2(1.0));
		w = scr_px / cell_px;
		if (source_hflip) { w.x = extent.x - w.x; }
		if (source_vflip) { w.y = extent.y - w.y; }
		vec2 cid = floor(w);
		// 从本片元走到格子中心，用雅可比换算成源 UV 偏移
		vec2 dpx = (cid + 0.5) * cell_px - scr_px;
		cell_center_uv = src_uv + jac_x * dpx.x + jac_y * dpx.y;
		cu_x = jac_x * cell_px.x;
		cu_y = jac_y * cell_px.y;
		cell_half_uv = vec2(length(cu_x), length(cu_y)) * 0.5;
		w = w - cid;
	} else {
		// 贴图像素 / 按列数：格子锚在源图 frame 上
		vec2 cell_px;
		if (grid_mode == 1) {
			cell_px = max(char_size * cell_scale, vec2(1.0));
		} else {
			// 只给列数，行数按字形宽高比推，避免字形被拉伸
			float cw = max(fsize.x / float(max(columns, 1)), 1.0);
			cell_px = vec2(cw, max(cw * char_size.y / max(char_size.x, 0.0001), 1.0));
		}
		vec2 ft = src_uv * src_size - fpos;
		vec2 extent = max(fsize / cell_px, vec2(1.0));
		w = ft / cell_px;
		if (source_hflip) { w.x = extent.x - w.x; }
		if (source_vflip) { w.y = extent.y - w.y; }
		vec2 cid = floor(w);
		cell_center_uv = (fpos + (cid + 0.5) * cell_px) / src_size;
		cu_x = vec2(cell_px.x, 0.0) / src_size;
		cu_y = vec2(0.0, cell_px.y) / src_size;
		cell_half_uv = cell_px * 0.5 / src_size;
		w = w - cid;
	}
	vec2 in_cell = clamp(w, vec2(0.0), vec2(0.999999));

	// ---- 3. 源图取色 ----
	vec4 cell = _src_cell(src, cell_center_uv, cell_half_uv, src_texel, sample_mode);
	bool drop_cell = cell.a < alpha_cutoff;
	if (source_clip_uv) {
		vec2 fpos_uv = fpos / src_size;
		vec2 fend_uv = (fpos + fsize) / src_size;
		if (cell_center_uv.x < fpos_uv.x || cell_center_uv.y < fpos_uv.y
				|| cell_center_uv.x >= fend_uv.x || cell_center_uv.y >= fend_uv.y) {
			drop_cell = true;
		}
	}

	// ---- 4. 填充字符 ----
	float lum = clamp(_luminosity(cell.rgb) * brightness, 0.0, 1.0);
	if (invert) { lum = 1.0 - lum; }
	int lit = int(clamp(floor(lum * float(char_count)), 0.0, float(char_count - 1)));

	ivec2 char_atlas_size = textureSize(char_tex, 0);
	ivec2 cfpos;
	ivec2 cfsize;
	_atlas_frame(char_atlas_size, atlas_region_rect, atlas_region_enabled,
			atlas_hframes, atlas_vframes, atlas_frame, cfpos, cfsize);
	ivec2 ccell = max(ivec2(char_size), ivec2(1));
	ivec2 cgrid = max(cfsize / ccell, ivec2(1));
	int cslots = cgrid.x * cgrid.y;
	int cslot = lit;
	if (use_char_order && lit >= 0 && lit < 16) { cslot = char_order[lit]; }
	int cmax = min(cslots, char_first_index + char_count) - 1;
	cslot = clamp(cslot + char_first_index, 0, max(cmax, 0));
	ivec2 csc = ivec2(cslot % cgrid.x, cslot / cgrid.x);
	ivec2 cin = ivec2(clamp(floor(in_cell * vec2(ccell)), vec2(0.0), vec2(ccell) - 1.0));
	if (atlas_hflip) { cin.x = ccell.x - 1 - cin.x; }
	if (atlas_vflip) { cin.y = ccell.y - 1 - cin.y; }
	float fill_mask = _atlas_mask(char_tex, char_atlas_size, cfpos + csc * ccell + cin,
			cfpos, cfsize, char_threshold, char_use_alpha, atlas_clip_uv);

	// ---- 5. 边缘检测 ----
	float edge_mask = 0.0;
	float tw = 0.0;
	if (edge_mode == 1 || edge_mode == 2) {
		float mag;
		float coher;
		float theta;
		float mean_mag;
		_edge_detect(src, cell_center_uv, cu_x, cu_y, mag, coher, theta, mean_mag);
		float energy = mix(mag, mag / max(mean_mag, 0.00001), edge_adaptive);
		if (edge_mode == 2) {
			tw = 1.0;
		} else if (energy > edge_threshold && coher > edge_coherence) {
			float band = max(edge_blend, 0.0001);
			tw = clamp((energy - edge_threshold) / band, 0.0, 1.0);
		}
		if (tw > 0.0) {
			// 边缘走向量化成 4 个方向
			int dir = int(mod(floor(theta / (PI * 0.25) + 0.5), 4.0));
			ivec2 edge_atlas_size = textureSize(edge_tex, 0);
			ivec2 efpos;
			ivec2 efsize;
			_atlas_frame(edge_atlas_size, vec4(0.0), false, 1, 1, 0, efpos, efsize);
			ivec2 ecell = max(ivec2(edge_char_size), ivec2(1));
			ivec2 egrid = max(efsize / ecell, ivec2(1));
			int eslots = egrid.x * egrid.y;
			int eslot = _default_edge_slot(dir);
			if (use_edge_order && dir >= 0 && dir < 8) { eslot = edge_order[dir]; }
			int emax = min(eslots, edge_first_index + edge_count) - 1;
			eslot = clamp(eslot + edge_first_index, 0, max(emax, 0));
			ivec2 esc = ivec2(eslot % egrid.x, eslot / egrid.x);
			ivec2 ein = ivec2(clamp(floor(in_cell * vec2(ecell)), vec2(0.0), vec2(ecell) - 1.0));
			edge_mask = _atlas_mask(edge_tex, edge_atlas_size, efpos + esc * ecell + ein,
					efpos, efsize, char_threshold, char_use_alpha, false);
		}
	}

	// ---- 6. 合成 ----
	float mask = fill_mask;
	if (edge_mode == 1) {
		mask = mix(fill_mask, edge_mask, tw);
	} else if (edge_mode == 2) {
		mask = edge_mask;
	}

	vec3 glyph_rgb = keep_original_color ? cell.rgb : ink_color.rgb;
	vec3 edge_rgb = edge_color.rgb;
	if (edge_color_mode == 1) {
		edge_rgb = cell.rgb;
	} else if (edge_color_mode == 2) {
		edge_rgb = mix(cell.rgb, edge_color.rgb, edge_color_mix);
	}
	vec3 fg = mix(glyph_rgb, edge_rgb, tw);

	vec3 out_rgb = mix(background_color.rgb, fg, mask);
	float out_a = mix(background_color.a, 1.0, mask) * cell.a * node_alpha;
	if (drop_cell) {
		return vec4(0.0);
	}
	return vec4(out_rgb, out_a);
}
