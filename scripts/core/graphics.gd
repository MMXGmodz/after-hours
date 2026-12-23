class_name Graphics
extends RefCounted
## Picture quality in four steps (settings "quality": 0 low .. 3 ultra,
## -1 = automatic). Automatic starts on high and steps down by itself when
## the game runs too slowly; the step it lands on is remembered.

const LOW := 0
const MEDIUM := 1
const HIGH := 2
const ULTRA := 3
const SLOW_FPS := 42.0

static var _env: Environment
static var _sun: DirectionalLight3D
static var _slow := 0.0
static var _settle := 0.0
## Tours and tests keep the picture constant.
static var watch_fps := true

static func level() -> int:
	if OS.has_environment("AH_QUALITY"):     # picture tours pick their own
		return clampi(int(OS.get_environment("AH_QUALITY")), LOW, ULTRA)
	var q := int(Game.settings.get("quality", -1))
	return clampi(int(Game.settings.get("quality_auto", HIGH)) if q < 0 else q, LOW, ULTRA)

static func bind(env: Environment, sun: DirectionalLight3D) -> void:
	_env = env
	_sun = sun
	_settle = 0.0
	apply()

static func apply() -> void:
	if DisplayServer.get_name() == "headless" or Game.get_tree() == null:
		return
	var q := level()
	var vp := Game.get_tree().root
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(Game.settings.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)
	var scale := clampf(float(Game.settings.get("render_scale", 1.0)), 0.5, 1.0) * (0.77 if q == LOW else 1.0)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == LOW else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.mesh_lod_threshold = [3.0, 1.5, 1.0, 0.7][q]
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 8192][q], true)
	var soft: int = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q]
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][q], q < ULTRA, 0.5, 2, 40.0, 160.0)
	if _env == null or not is_instance_valid(_sun):
		return
	_env.ssao_enabled = q >= MEDIUM
	_env.ssil_enabled = q >= ULTRA
	_env.ssr_enabled = q >= HIGH
	_env.volumetric_fog_enabled = q >= ULTRA
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == LOW else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_max_distance = [40.0, 70.0, 110.0, 150.0][q]
	_sun.light_angular_distance = 0.0 if q < ULTRA else 0.6

## Called every frame while the world runs; steps automatic quality down
## after a few slow seconds in a row.
static func watch(delta: float) -> void:
	if not watch_fps or int(Game.settings.get("quality", -1)) >= 0 or DisplayServer.get_name() == "headless":
		return
	_settle += delta
	# loading and shader warm-up do not count, nor does a window in the back
	if _settle < 12.0 or not DisplayServer.window_is_focused():
		_slow = 0.0
		return
	_slow = _slow + delta if Engine.get_frames_per_second() < SLOW_FPS else maxf(0.0, _slow - delta * 2.0)
	var q := level()
	if _slow > 5.0 and q > LOW:
		_slow = 0.0
		_settle = 6.0
		Game.settings["quality_auto"] = q - 1
		Game.save_settings()
