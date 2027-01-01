extends RefCounted

const ORDER := ["very_low", "low", "medium", "high", "ultra"]
const LABELS := {
	"very_low": "Очень низко",
	"low": "Низко",
	"medium": "Средне",
	"high": "Высоко",
	"ultra": "Ультра",
	"auto": "Авто",
}

static var particle_density := 1.0
static var ai_stride := 1
static var shader_quality := "full"
static var render_scale := 1.0
static var active_preset := "medium"


static func normalize(value: String) -> String:
	var key := value.strip_edges().to_lower()
	if key == "auto" or ORDER.has(key):
		return key
	if key == "low":
		return "low"
	if key == "high":
		return "high"
	return "medium"


static func label_for(preset: String) -> String:
	return String(LABELS.get(preset, preset))


static func spec(preset: String) -> Dictionary:
	match normalize(preset):
		"very_low":
			return {
				"render_scale": 0.55,
				"scale_floor": 0.42,
				"shadows": false,
				"shadow_distance": 8.0,
				"shadow_splits": 1,
				"msaa": 0,
				"fxaa": false,
				"glow": false,
				"fog": false,
				"ssao": false,
				"particle_density": 0.22,
				"view_distance": 46.0,
				"lod_threshold": 4.5,
				"mipmap_bias": 1.15,
				"shader_quality": "simple",
				"ai_stride": 3,
				"fps_default": 30,
			}
		"low":
			return {
				"render_scale": 0.70,
				"scale_floor": 0.50,
				"shadows": true,
				"shadow_distance": 16.0,
				"shadow_splits": 1,
				"msaa": 0,
				"fxaa": true,
				"glow": false,
				"fog": false,
				"ssao": false,
				"particle_density": 0.42,
				"view_distance": 58.0,
				"lod_threshold": 3.0,
				"mipmap_bias": 0.7,
				"shader_quality": "simple",
				"ai_stride": 2,
				"fps_default": 60,
			}
		"high":
			return {
				"render_scale": 1.0,
				"scale_floor": 0.75,
				"shadows": true,
				"shadow_distance": 42.0,
				"shadow_splits": 2,
				"msaa": 1,
				"fxaa": true,
				"glow": true,
				"fog": true,
				"ssao": true,
				"particle_density": 1.0,
				"view_distance": 96.0,
				"lod_threshold": 1.0,
				"mipmap_bias": 0.0,
				"shader_quality": "full",
				"ai_stride": 1,
				"fps_default": 60,
			}
		"ultra":
			return {
				"render_scale": 1.0,
				"scale_floor": 0.82,
				"shadows": true,
				"shadow_distance": 64.0,
				"shadow_splits": 4,
				"msaa": 2,
				"fxaa": true,
				"glow": true,
				"fog": true,
				"ssao": true,
				"particle_density": 1.0,
				"view_distance": 120.0,
				"lod_threshold": 0.7,
				"mipmap_bias": -0.15,
				"shader_quality": "full",
				"ai_stride": 1,
				"fps_default": 60,
			}
		_:
			return {
				"render_scale": 0.85,
				"scale_floor": 0.62,
				"shadows": true,
				"shadow_distance": 28.0,
				"shadow_splits": 2,
				"msaa": 0,
				"fxaa": true,
				"glow": true,
				"fog": true,
				"ssao": false,
				"particle_density": 0.72,
				"view_distance": 78.0,
				"lod_threshold": 1.8,
				"mipmap_bias": 0.25,
				"shader_quality": "full",
				"ai_stride": 1,
				"fps_default": 60,
			}


static func remember(preset: String, scale: float) -> void:
	active_preset = normalize(preset)
	if active_preset == "auto":
		active_preset = "medium"
	var data := spec(active_preset)
	particle_density = float(data.particle_density)
	ai_stride = int(data.ai_stride)
	shader_quality = String(data.shader_quality)
	render_scale = scale


static func scaled_count(base: int) -> int:
	return maxi(1, int(round(float(base) * particle_density)))
