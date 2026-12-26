extends RefCounted

const FONT=preload("res://ui/fusion-pixel-12px-monospaced-zh_hans.ttf")
const TEXTURES={
	"night":preload("res://art/night.png"),
	"wood":preload("res://art/wood.png"),
	"parchment":preload("res://art/parchment.png")
}

static func style(label:Label,skin="night",size=12):
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color("fff2ca" if skin=="night" else "472637"))
	var box=StyleBoxTexture.new()
	box.texture=TEXTURES[skin]
	box.set_texture_margin_all(8)
	box.content_margin_left=12
	box.content_margin_right=12
	box.content_margin_top=8
	box.content_margin_bottom=8
	label.add_theme_stylebox_override("normal",box)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return box
