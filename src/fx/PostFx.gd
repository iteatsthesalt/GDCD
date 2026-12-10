class_name PostFx
extends CanvasLayer
## Screen effects: one shader pass over the finished 3D picture and under the HUD.
## Blows from a side redden that side of the screen, heavy hits fringe the colours, a dodge
## streaks the edges, low health drains the colour, and so on. Everything here obeys two
## settings: "post" (screen effects at all) and "flash" (full-strength flashes or gentle ones).

const FILTERS := ["None", "Film", "Noir", "CRT", "Pixel"]
const SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float chroma = 0.0;
uniform float radial = 0.0;
uniform float barrel = 0.0;
uniform float warp = 0.0;
uniform float glitch = 0.0;
uniform float desat = 0.0;
uniform float vignette = 0.22;
uniform vec4 edge_color : source_color = vec4(0.8, 0.0, 0.0, 0.0);
uniform vec2 edge_dir = vec2(0.0);
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float grain = 0.0;
uniform float lines = 0.0;
uniform float wipe = 0.0;
uniform float pixel = 0.0;
uniform float scan = 0.0;
uniform float blur = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	if (pixel > 0.5) {
		vec2 px = SCREEN_PIXEL_SIZE * pixel;
		uv = (floor(uv / px) + 0.5) * px;
	}
	vec2 c = uv - 0.5;
	float r = length(c);
	if (barrel != 0.0) {
		uv = 0.5 + c * (1.0 + barrel * r * r);
	}
	if (warp > 0.0) {
		vec2 n = texture(noise_tex, uv * 0.7 + vec2(TIME * 0.05, TIME * 0.03)).rg - 0.5;
		uv += n * warp * 0.06;
		uv.x += sin(uv.y * 12.0 + TIME * 1.7) * warp * 0.006;
	}
	if (glitch > 0.0) {
		float row = floor(uv.y * 36.0);
		float j = fract(sin(row * 91.7 + floor(TIME * 24.0) * 13.1) * 43758.5);
		uv.x += (j - 0.5) * glitch * 0.12 * step(0.72, j);
	}
	vec3 col;
	if (radial > 0.0) {
		col = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float k = 1.0 - radial * 0.045 * float(i);
			col += texture(screen, 0.5 + (uv - 0.5) * k).rgb;
		}
		col /= 8.0;
	} else if (blur > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE * blur * 3.0;
		col = (texture(screen, uv).rgb * 2.0 + texture(screen, uv + vec2(px.x, 0.0)).rgb + texture(screen, uv - vec2(px.x, 0.0)).rgb
			+ texture(screen, uv + vec2(0.0, px.y)).rgb + texture(screen, uv - vec2(0.0, px.y)).rgb
			+ texture(screen, uv + px).rgb + texture(screen, uv - px).rgb) / 8.0;
	} else {
		col = texture(screen, uv).rgb;
	}
	if (chroma > 0.0) {
		vec2 off = (uv - 0.5) * chroma * 0.03;
		col.r = mix(col.r, texture(screen, uv + off).r, 0.85);
		col.b = mix(col.b, texture(screen, uv - off).b, 0.85);
	}
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum), desat);
	col = mix(col, col * tint.rgb, tint.a);
	float rim = smoothstep(0.28, 0.75, r);
	if (edge_color.a > 0.0) {
		float n = texture(noise_tex, uv * 1.6 + vec2(0.0, TIME * 0.08)).r;
		float dirk = 1.0;
		if (dot(edge_dir, edge_dir) > 0.001 && r > 0.001) {
			dirk = 0.3 + 0.7 * smoothstep(-0.2, 0.9, dot(c / r, normalize(edge_dir)));
		}
		col = mix(col, edge_color.rgb, clamp(rim * (0.55 + 0.45 * n) * edge_color.a * dirk, 0.0, 0.85));
	}
	if (lines > 0.0) {
		float ang = atan(c.y, c.x);
		float streak = texture(noise_tex, vec2(ang * 3.0, r * 0.4 - TIME * 2.5)).g;
		col += vec3(smoothstep(0.62, 0.9, streak) * smoothstep(0.25, 0.6, r) * lines * 0.6);
	}
	col *= 1.0 - vignette * smoothstep(0.35, 0.85, r);
	if (scan > 0.0) {
		col *= 1.0 - scan * 0.35 * (0.5 + 0.5 * sin(uv.y / SCREEN_PIXEL_SIZE.y * 3.14159));
		col *= 1.0 + scan * 0.1;
	}
	if (grain > 0.0) {
		float g = fract(sin(dot(uv * (1.0 + fract(TIME)), vec2(12.9898, 78.233))) * 43758.5453);
		col += (g - 0.5) * grain * 0.22;
	}
	col = mix(col, flash_color.rgb, flash_color.a);
	if (wipe > 0.0) {
		float n = texture(noise_tex, uv * vec2(1.6, 0.9)).r * 0.6 + texture(noise_tex, uv * 3.7).g * 0.4;
		float e = wipe * 1.25 - n;
		col = mix(col, vec3(1.0, 0.5, 0.12) * 1.6, smoothstep(-0.06, 0.0, e) * (1.0 - smoothstep(0.0, 0.05, e)));
		col = mix(col, vec3(0.02, 0.02, 0.03), smoothstep(0.0, 0.05, e));
	}
	COLOR = vec4(col, 1.0);
}
"""
const PULSED := ["chroma", "radial", "barrel", "warp", "glitch", "desat", "lines", "blur"]

var rect: ColorRect
var mat: ShaderMaterial
var low_health := 0.0            # 0 fine .. 1 at death's door (set every frame by the HUD)
var status_color := Color(0, 0, 0, 0)   # rim from a status on the hero (frost, poison ...); a = strength
var wipe := 0.0
var counts: Dictionary = {}      # how often each effect was asked for (self-test, Effects Lab)
var _pulse: Dictionary = {}      # name -> [peak, length, age]
var _hold: Dictionary = {}       # name -> target
var _now: Dictionary = {}        # name -> smoothed held value
var _flash := Color(1, 1, 1, 0)
var _flash_len := 0.2
var _flash_age := 9.0
var _hurt := 0.0
var _hurt_len := 0.6
var _hurt_age := 9.0
var _hurt_dir := Vector2.ZERO
var _last_usec := 0
var _wipe_tween: Tween
var _beat := 0.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	mat.set_shader_parameter("noise_tex", FxParts.tex("n_cloud"))
	rect.material = mat
	add_child(rect)
	_last_usec = Time.get_ticks_usec()
	apply_settings()


static func enabled() -> bool:
	return bool(Save.settings.get("post", true))


static func full_flashes() -> bool:
	return bool(Save.settings.get("flash", true))


func apply_settings() -> void:
	FxParts.soft_flashes = not full_flashes()
	rect.visible = enabled()


## A short kick of one effect: "chroma", "radial", "barrel", "warp", "glitch", "desat", "lines", "blur".
func pulse(what: String, peak: float, length: float = 0.3) -> void:
	counts[what] = int(counts.get(what, 0)) + 1
	if not PULSED.has(what):
		return
	var cur: Array = _pulse.get(what, [0.0, 0.1, 9.0])
	var left: float = float(cur[0]) * maxf(0.0, 1.0 - float(cur[2]) / float(cur[1]))
	if absf(peak) >= absf(left):
		_pulse[what] = [peak, maxf(length, 0.02), 0.0]


## A value that stays until changed (0 lets go). Eases in and out.
func hold(what: String, value: float) -> void:
	if value <= 0.0:
		_hold.erase(what)
	else:
		_hold[what] = value


## What the human hero's own state holds on the screen (near death, the rim of a status, delirium, a stop in
## time, haste) lets go: its hero died, or the place was left. Only that hero's _feel sets these, every frame.
func calm() -> void:
	low_health = 0.0
	status_color = Color(0, 0, 0, 0)
	for what in ["warp", "desat", "lines"]:
		hold(what, 0.0)


## Let go of an effect at once, without easing out (a flag's picture taken from a menu must not be blurred).
func drop(what: String) -> void:
	_hold.erase(what)
	_pulse.erase(what)
	_now[what] = 0.0
	if mat != null:
		mat.set_shader_parameter(what, 0.0)


func flash(color: Color, strength: float = 0.5, length: float = 0.18) -> void:
	counts["flash"] = int(counts.get("flash", 0)) + 1
	var k := strength
	if not full_flashes():
		k = minf(strength * 0.3, 0.12)        # reduced flashing: a soft lift of brightness, never a white-out
		length = maxf(length, 0.4)
	_flash = Color(color.r, color.g, color.b, clampf(k, 0.0, 0.9))
	_flash_len = maxf(length, 0.02)
	_flash_age = 0.0


## The red rim when the hero is hurt. `screen_dir` points to where the blow came from (zero = all round).
func hurt(strength: float, screen_dir: Vector2 = Vector2.ZERO, length: float = 0.7) -> void:
	counts["hurt"] = int(counts.get("hurt", 0)) + 1
	_hurt = clampf(strength, 0.0, 1.0)
	_hurt_len = length
	_hurt_age = 0.0
	_hurt_dir = screen_dir


## Burn a wipe across the screen (1) or clear it (0).
func wipe_to(value: float, time: float = 0.5) -> void:
	if _wipe_tween and _wipe_tween.is_valid():
		_wipe_tween.kill()
	_wipe_tween = create_tween()
	_wipe_tween.tween_property(self, "wipe", value, maxf(time, 0.01))


func value(what: String) -> float:
	var v := float(_now.get(what, 0.0))
	if _pulse.has(what):
		var p: Array = _pulse[what]
		v += float(p[0]) * pow(maxf(0.0, 1.0 - float(p[2]) / float(p[1])), 1.5)
	return v


func _process(_delta: float) -> void:
	# the screen keeps its own clock: a hit-stop or slow motion must not freeze a flash in place
	var usec := Time.get_ticks_usec()
	var dt := clampf(float(usec - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = usec
	if not rect.visible:
		return
	for what in _pulse.keys():
		var p: Array = _pulse[what]
		p[2] = float(p[2]) + dt
		if float(p[2]) >= float(p[1]):
			_pulse.erase(what)
	for what in PULSED:
		var want := float(_hold.get(what, 0.0))
		var cur := float(_now.get(what, 0.0))
		_now[what] = lerpf(cur, want, clampf(dt * 7.0, 0.0, 1.0))
	_flash_age += dt
	_hurt_age += dt
	_beat += dt * (1.6 + low_health * 1.6)
	var filter: int = clampi(int(Save.settings.get("filter", 0)), 0, FILTERS.size() - 1)
	var chroma := value("chroma")
	var barrel := value("barrel")
	var desat := value("desat") + low_health * 0.5
	var vig := 0.22
	var grain := float(Save.settings.get("grain", 0.0))
	var scan := 0.0
	var pixel := 0.0
	match filter:
		1:
			grain = maxf(grain, 0.5)
			vig = 0.42
			chroma += 0.12
		2:
			desat = 1.0
			grain = maxf(grain, 0.6)
			vig = 0.5
		3:
			scan = 1.0
			barrel += 0.14
			chroma += 0.3
			vig = 0.4
		4:
			pixel = 4.0
	mat.set_shader_parameter("chroma", chroma)
	mat.set_shader_parameter("radial", value("radial"))
	mat.set_shader_parameter("barrel", barrel)
	mat.set_shader_parameter("warp", value("warp"))
	mat.set_shader_parameter("glitch", value("glitch"))
	mat.set_shader_parameter("desat", clampf(desat, 0.0, 1.0))
	mat.set_shader_parameter("lines", value("lines"))
	mat.set_shader_parameter("blur", value("blur"))
	mat.set_shader_parameter("vignette", vig)
	mat.set_shader_parameter("grain", grain)
	mat.set_shader_parameter("scan", scan)
	mat.set_shader_parameter("pixel", pixel)
	mat.set_shader_parameter("wipe", wipe)
	var fa := _flash.a * pow(maxf(0.0, 1.0 - _flash_age / _flash_len), 1.5)
	mat.set_shader_parameter("flash_color", Color(_flash.r, _flash.g, _flash.b, fa))
	# the rim: a fresh blow wins, then a status, then the slow pulse of low health
	var hk := _hurt * pow(maxf(0.0, 1.0 - _hurt_age / _hurt_len), 1.3)
	var beat := 0.55 + 0.45 * pow(maxf(0.0, sin(_beat * TAU)), 3.0)
	var lowk := low_health * 0.75 * beat
	var edge := Color(0.75, 0.02, 0.02, maxf(hk, lowk))
	var dir := _hurt_dir if hk > lowk else Vector2.ZERO
	if status_color.a > edge.a:
		edge = status_color
		dir = Vector2.ZERO
	mat.set_shader_parameter("edge_color", edge)
	mat.set_shader_parameter("edge_dir", dir)
