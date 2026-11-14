extends SceneTree
## Authoring-only: inspect alpha, record masks and anchors; never modify the PNGs.
const STAGES := ["baby", "growing", "evolved"]
const HEADS := [Vector2(128,43),Vector2(128,43),Vector2(131,44),Vector2(130,44),Vector2(140,49),Vector2(140,47),Vector2(146,47),Vector2(146,47),Vector2(128,37),Vector2(135,67),Vector2(128,68),Vector2(146,112),Vector2(127,37),Vector2(127,65),Vector2(130,53),Vector2(146,50),Vector2(126,41),Vector2(129,53),Vector2(130,83),Vector2(130,62),Vector2(130,55),Vector2(128,44),Vector2(125,65),Vector2(130,49)]

func _initialize() -> void:
	var manifest := {"columns":4,"rows":6,"cell":256,"stages":{}}
	for stage in STAGES:
		var image := Image.load_from_file("res://assets/creature/%s.png" % stage)
		if image == null or image.get_size() != Vector2i(1024,1536) or image.get_pixel(0,0).a > 0:
			printerr("FAIL: atlas dimensions or transparency: "+stage)
			quit(1)
			return
		var frames := []
		for index in range(24):
			var tile := image.get_region(Rect2i((index%4)*256,(index/4)*256,256,256))
			var mask := BitMap.new()
			mask.create_from_image_alpha(tile,0.2)
			var points := PackedVector2Array()
			for polygon in mask.opaque_to_polygons(Rect2i(0,0,256,256),2.0):
				points.append_array(polygon)
			if points.size() < 4:
				printerr("FAIL: empty sprite cell")
				quit(1)
				return
			var hull := Geometry2D.convex_hull(points)
			var serialized := []
			for point in hull:
				serialized.append([point.x,point.y])
			var bounds := Rect2(hull[0],Vector2.ZERO)
			for point in hull:
				bounds = bounds.expand(point)
			frames.append({"mask":serialized,"head":[HEADS[index].x,HEADS[index].y],"baseline":maxf(232,bounds.end.y)})
		manifest.stages[stage] = frames
	var file := FileAccess.open("res://assets/creature/manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"\t"))
	print("Atlas audit: PASS (72 nonempty frames, dimensions and transparent alpha)")
	quit()
