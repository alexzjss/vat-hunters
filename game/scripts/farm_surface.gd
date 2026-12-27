extends RefCounted

static func set_roughness(material: StandardMaterial3D, source: Texture2D, low: float, high: float) -> void:
	material.roughness = (low + high) * 0.5
	if source == null:
		return
	var channel := material.roughness_texture_channel
	var key := "roughness_%d_%d_%d" % [roundi(low * 100), roundi(high * 100), channel]
	if not source.has_meta(key):
		var image := source.get_image()
		if image == null or image.is_empty():
			return
		if image.is_compressed() and image.decompress() != OK:
			return
		image.clear_mipmaps()
		image.resize(128, 128, Image.INTERPOLATE_BILINEAR)
		var samples := PackedByteArray()
		samples.resize(128 * 128)
		for y in range(128):
			for x in range(128):
				var pixel := image.get_pixel(x, y)
				var value := pixel.g if channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN else pixel.r
				samples[y * 128 + x] = roundi(lerpf(low, high, value) * 255.0)
		var output := Image.create_from_data(128, 128, false, Image.FORMAT_L8, samples)
		output.generate_mipmaps()
		source.set_meta(key, ImageTexture.create_from_image(output))
	material.roughness = 1.0
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness_texture = source.get_meta(key) as Texture2D
