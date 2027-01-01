/*
		ASCII Shader - 2D (canvas_item) version
		Based on: Daniel Bologna (AbstractBorderStudio) Ascii_Shader
		GIT: https://github.com/AbstractBorderStudio/Ascii_Shader
		Original ENGINE_VERSION: 4.3 (spatial, fullscreen quad)
		This version: Godot 4.x, works on CanvasItem nodes
		(Sprite2D, TextureRect, ColorRect, Polygon2D, ...)

		HOW IT WORKS
		------------
		The original shader is a `spatial` shader that draws a fullscreen
		quad in front of the 3D camera and reads the screen with SCREEN_UV.
		In 2D we don't need the fullscreen-quad hack: a CanvasItem shader
		(`shader_type canvas_item`) can either

		  _use_screen_texture = false  (default)
			  -> "texture mode": convert the node's OWN texture (TEXTURE)
				 into ASCII. Put it on a Sprite2D / TextureRect.
				 One character = _char_size texture pixels, so the ASCII
				 grid follows the sprite scale (pixel-art friendly).

		  _use_screen_texture = true
			  -> "screen mode": exactly like the original post-process.
				 Put it on a full-rect ColorRect inside a CanvasLayer to
				 ASCII-ify everything drawn below it (2D scenes, 3D worlds,
				 UI, ...).

		NOTES
		-----
		* `_ascii_edge_tex` is kept for parameter compatibility with the
		  original scene file but is not used yet (same as upstream).
		* In screen mode, if the background is not picked up, add a
		  BackBufferCopy node (copy_mode = Whole Screen) right above the
		  ColorRect in the same CanvasLayer.
*/

shader_type canvas_item;
render_mode unshaded;

// Set to true to replicate the original fullscreen post-process effect.
uniform bool _use_screen_texture = false;

// Only used in screen mode. In texture mode the node's TEXTURE is used.
uniform sampler2D _screen : hint_screen_texture, repeat_disable;

// 10 characters, 8x8 px each (80x8 texture). res://Assets/Texture/fillASCII.png
uniform sampler2D _ascii_tex : filter_nearest;
// Reserved for a future edge-detection pass (unused, kept for compatibility).
uniform sampler2D _ascii_edge_tex : filter_nearest;

uniform float _char_size = 8.0;   // pixel size of one ascii character in _ascii_tex
uniform float _char_count = 10.0; // number of characters in _ascii_tex (light -> dark)

// --- Options (new in 2D version) -------------------------------------------
uniform bool _colorize = true;    // false = pure black & white ascii
uniform vec4 _bg_color : source_color = vec4(0.0, 0.0, 0.0, 1.0); // color behind the characters
uniform float _luminosity_boost = 1.0; // >1 brightens the input before quantizing
uniform float _threshold = 0.1;   // ascii mask cutoff (from original shader)

// ---------------------------------------------------------------------------
// Helpers (from the original shader)
// ---------------------------------------------------------------------------

float _compute_luminosity(vec3 tex)
{
		// get image luminosity (https://learn.microsoft.com/it-it/windows/win32/medfound/about-yuv-video)
		return 0.2126 * tex.r + 0.7152 * tex.g + 0.0722 * tex.b; // [0, 1]
}

float _quantize(float value, float size)
{
		// value is a [0, 1] range -> integer index in [0, size - 1]
		return clamp(floor(value * size), 0.0, size - 1.0);
}

vec2 _downscale_tex(vec2 uv, vec2 screen_size, float pixel_size)
{
		return vec2(
				floor(uv.x * screen_size.x / pixel_size) / screen_size.x * pixel_size,
				floor(uv.y * screen_size.y / pixel_size) / screen_size.y * pixel_size);
}

vec2 _map_pixel_coord(vec2 fragcoord, float pixel_size)
{
		// clamp pixel coordinate inside a (pixel_size x pixel_size) square
		return vec2(
				float(int(fragcoord.x) % int(pixel_size)),
				float(int(fragcoord.y) % int(pixel_size)));
}

float _get_ascii(float index, vec2 pixel_coord)
{
		// pixel_coord: position (0 .. _char_size-1) inside the character cell
		// index:      which character (0 .. _char_count-1)
		// Sample the ascii texture at that exact texel (+0.5 to land in the texel center)
		vec2 texel = vec2(index * _char_size + pixel_coord.x, pixel_coord.y) + 0.5;
		vec2 ascii_uv = texel / vec2(_char_count * _char_size, _char_size);
		return texture(_ascii_tex, ascii_uv).r;
}

// ---------------------------------------------------------------------------
// Fragment
// ---------------------------------------------------------------------------

void fragment()
{
		vec3 tex;          // color of the current cell
		vec2 pixel_offset; // 0.._char_size-1 inside the cell (screen pixels)
		float ascii;

		if (_use_screen_texture)
		{
				// ---------- SCREEN MODE (original behaviour) ----------
				vec2 uv = SCREEN_UV;

				// make each screen pixel _char_size x _char_size
				// NOTE: VIEWPORT_SIZE is spatial-only; in canvas_item use SCREEN_PIXEL_SIZE (= 1 / screen size)
				vec2 screen_size = vec2(1.0) / SCREEN_PIXEL_SIZE;
				vec2 downscaled_uv = _downscale_tex(uv, screen_size, _char_size);
				tex = texture(_screen, downscaled_uv).rgb;

				// position of this fragment inside its character cell (screen space)
				pixel_offset = _map_pixel_coord(FRAGCOORD.xy, _char_size);
		}
		else
		{
				// ---------- TEXTURE MODE (node's own texture) ----------
				// Work in texture pixels: one character cell = _char_size texels.
				vec2 tex_size = vec2(1.0) / TEXTURE_PIXEL_SIZE;   // texture size in px
				vec2 tex_px   = UV * tex_size;                     // this fragment in texels
				vec2 cell     = floor(tex_px / _char_size);        // cell index
				pixel_offset  = tex_px - cell * _char_size;        // 0.._char_size-1

				// sample the color once per cell (cell center) for a crisp result
				vec2 cell_uv = (cell + 0.5) * _char_size / tex_size;
				tex = texture(TEXTURE, cell_uv).rgb;
		}

		// quantize luminosity to the number of ascii characters
		float lm = _quantize(
						clamp(_compute_luminosity(tex) * _luminosity_boost, 0.0, 1.0),
						_char_count);

		// pick the character pixel from the ascii texture
		ascii = _get_ascii(lm, pixel_offset);

		// clamp the values to a hard mask
		ascii = (ascii > _threshold) ? 1.0 : 0.0;

		// compose: character pixels take the cell color, everything else is _bg_color
		vec3 col = _colorize ? tex : vec3(1.0);
		COLOR = vec4(mix(_bg_color.rgb, col, ascii), _bg_color.a);

		// keep the node's own alpha (e.g. transparent regions of a sprite)
		float src_alpha = _use_screen_texture ? 1.0 : texture(TEXTURE, UV).a;
		COLOR.a *= src_alpha;
}
