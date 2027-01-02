extends RefCounted
## Vector icons stay legible on systems without symbol fonts. Keep native
## button focus, activation, accessible names and tooltips.
static func decorate(control: Button, remove: bool, subject: String) -> void:
	control.text = ""
	control.focus_mode = Control.FOCUS_ALL
	control.tooltip_text = ("Remove " if remove else "Duplicate ")+subject
	control.accessibility_name = control.tooltip_text
	control.mouse_entered.connect(control.queue_redraw)
	control.mouse_exited.connect(control.queue_redraw)
	control.draw.connect(func():
		var ink := Color("fb8881") if remove and control.is_hovered() else Color("c4d6e5")
		if control.disabled: ink.a = 0.4
		var p := control.size.round()*0.5
		if remove:
			control.draw_rect(Rect2(p+Vector2(-5,-4),Vector2(10,11)),ink,false,1.5)
			for y in [-7,-9]:
				var w := 7 if y==-7 else 3
				control.draw_line(p+Vector2(-w,y),p+Vector2(w,y),ink,1.5)
			for x in [-2,2]: control.draw_line(p+Vector2(x,-2),p+Vector2(x,5),ink,1)
		else:
			control.draw_rect(Rect2(p+Vector2(-3,-4),Vector2(10,12)),ink,false,1.5)
			control.draw_polyline(PackedVector2Array([p+Vector2(-6,4),p+Vector2(-7,4),p+Vector2(-7,-8),p+Vector2(3,-8),p+Vector2(3,-7)]),ink,1.5))
