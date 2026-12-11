class_name BarraChefe
extends Control
## Barra de vida dos chefes (topo da tela). Desenhada por código no mesmo estilo do HUD: moldura de bronze dupla,
## degradê, "rastro" do dano que desce devagar, marcas a cada 10% e pontas em losango.

var max_value := 100.0
var value := 100.0:
	set(v):
		value = v
		queue_redraw()
var cor := Color(0.62, 0.1, 0.08)
var _rastro := 1.0

func _init(c := Color(0.62, 0.1, 0.08)) -> void:
	cor = c
	custom_minimum_size = Vector2(520, 16)
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	var f := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	_rastro = f if f > _rastro else move_toward(_rastro, f, dt * 0.3)
	if visible: queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2(6, 2), Vector2(size.x - 12, size.y - 4))
	var f := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	var fora := r.grow(3.0)
	draw_rect(fora.grow(1.0), Color(0, 0, 0, 0.6))
	draw_rect(fora, Color(0.06, 0.045, 0.035, 0.94))
	draw_rect(r, Color(0.08, 0.025, 0.02, 0.96))
	if _rastro > f:
		draw_rect(Rect2(r.position + Vector2(r.size.x * f, 0), Vector2(r.size.x * (_rastro - f), r.size.y)), Color(0.95, 0.5, 0.3, 0.42))
	if f > 0.0:
		var w := r.size.x * f
		var alta := cor.lightened(0.22); var escura := cor.darkened(0.45)
		draw_polygon(PackedVector2Array([r.position, r.position + Vector2(w, 0), r.position + Vector2(w, r.size.y), r.position + Vector2(0, r.size.y)]),
			PackedColorArray([alta, alta, escura, escura]))
		draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(w, r.size.y * 0.3)), Color(1, 1, 1, 0.14))
		draw_line(r.position + Vector2(w, 0), r.position + Vector2(w, r.size.y), Color(1, 0.95, 0.85, 0.6), 1.0)
	for i in range(1, 10):
		var x := r.position.x + r.size.x * i / 10.0
		draw_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - 2), Color(0, 0, 0, 0.3), 1.0)
	draw_rect(fora, UiTheme.BRONZE.darkened(0.1), false, 1.0)
	draw_rect(r.grow(0.5), Color(0, 0, 0, 0.7), false, 1.0)
	for x in [fora.position.x, fora.end.x]:
		var c := Vector2(x, fora.get_center().y)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), UiTheme.BRONZE)

## Estilo do nome do chefe (Cinzel, bronze claro, contorno).
static func estilizar_nome(l: Label) -> void:
	l.add_theme_font_override("font", UiTheme.fonte(700))
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", UiTheme.BRONZE_CLARO)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95)); l.add_theme_constant_override("outline_size", 7)
