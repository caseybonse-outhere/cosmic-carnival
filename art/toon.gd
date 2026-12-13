class_name Toon
extends RefCounted
## Cel-shaded (toon) materials, cached by color. Every gray-box shape uses these,
## so the final low-poly art can swap in later without changing the look's rules.

static var _cache: Dictionary = {}


static func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.85
	_cache[key] = m
	return m


static func glow(color: Color, energy: float = 1.5) -> StandardMaterial3D:
	var key := "glow" + color.to_html() + str(energy)
	if _cache.has(key):
		return _cache[key]
	var m := mat(color).duplicate()
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_cache[key] = m
	return m
