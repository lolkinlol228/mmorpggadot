extends SceneTree
const Renderer = preload("res://art/redesign/production/character_renderer.gd")
const Parts = preload("res://art/redesign/production/atlas_parts.gd")
func _initialize():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var renderer := Renderer.new()
	var out := Image.create(12*48,7*48,false,Image.FORMAT_RGBA8)
	out.fill(Color("#30473b"))
	var races := ["human","elf","dwarf","orc","undead","felin","goblin"]
	var tones := ["light","pale","light","green","ash","mid","lime"]
	for r in 7:
		for sex in 2:
			for d in 3:
				for mode in 2:
					var spec := {"sex":"f" if sex else "m","race":races[r],"tone":tones[r],"color":"brown","style":"short","rarity":2,"gear":"sword"}
					var cell := Image.create(48,48,false,Image.FORMAT_RGBA8)
					for layer in ["hair_back","legs","feet","arms_back","hands_back","torso","weapon","arms_front","hands","head","hair"]:
						spec.layer=layer
						cell.blend_rect(renderer.render(spec,d,21 if mode else 0),Rect2i(0,0,48,48),Vector2i.ZERO)
					Parts.blit(out,cell,Vector2((sex*6+d*2+mode)*48,r*48))
	out.resize(out.get_width()*3,out.get_height()*3,Image.INTERPOLATE_NEAREST)
	out.save_png("D:/Projects/Actual/Player/qa/redesign-all-enemies/characters-review.png")
	quit()
