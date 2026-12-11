class_name UiTheme
## Tema da interface: tons de osso e sangue sobre fundo quase preto (terror).
const OSSO := Color(0.86, 0.8, 0.68)
const OSSO_ESCURO := Color(0.55, 0.5, 0.42)
const SANGUE := Color(0.62, 0.08, 0.06)
const FUNDO := Color(0.03, 0.025, 0.025, 0.88)

const BRONZE := Color(0.72, 0.55, 0.3)
const BRONZE_CLARO := Color(0.95, 0.82, 0.55)
const FONTE_TITULO := "res://assets/fontes/Cinzel.ttf"   # Cinzel (SIL OFL), letras de inscrição romana
static var _fontes := {}

## Fonte dos títulos e números do HUD (Cinzel no peso pedido: 400 normal ... 900 bem forte).
static func fonte(peso := 600) -> Font:
	if _fontes.has(peso): return _fontes[peso]
	var f := FontVariation.new(); f.base_font = load(FONTE_TITULO)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
	_fontes[peso] = f
	return f

static func criar() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	t.set_color("font_color", "Label", OSSO)
	for tipo in ["Button", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_color("font_color", tipo, OSSO)
		t.set_color("font_hover_color", tipo, Color(1, 0.92, 0.8))
		t.set_color("font_focus_color", tipo, Color(1, 0.92, 0.8))
		t.set_color("font_pressed_color", tipo, Color(1, 0.6, 0.5))
		t.set_color("font_disabled_color", tipo, Color(0.4, 0.37, 0.33))
	var normal := _caixa(Color(0.08, 0.06, 0.06, 0.75), Color(0.3, 0.25, 0.2, 0.6))
	var hover := _caixa(Color(0.22, 0.05, 0.04, 0.9), SANGUE)
	for tipo in ["Button", "OptionButton"]:
		t.set_stylebox("normal", tipo, normal); t.set_stylebox("hover", tipo, hover)
		t.set_stylebox("focus", tipo, _caixa(Color(0, 0, 0, 0), Color(0.9, 0.3, 0.2), 2))
		t.set_stylebox("pressed", tipo, hover); t.set_stylebox("disabled", tipo, _caixa(Color(0.05, 0.05, 0.05, 0.6), Color(0.15, 0.15, 0.15)))
	t.set_stylebox("panel", "PanelContainer", _caixa(FUNDO, Color(0.35, 0.28, 0.2, 0.8), 2, 6))
	t.set_stylebox("panel", "TabContainer", _caixa(Color(0.04, 0.03, 0.03, 0.6), Color(0.3, 0.25, 0.2, 0.5)))
	t.set_color("font_selected_color", "TabContainer", Color(1, 0.85, 0.7))
	t.set_color("font_unselected_color", "TabContainer", OSSO_ESCURO)
	t.set_color("font_hovered_color", "TabContainer", OSSO)
	t.set_stylebox("tab_selected", "TabContainer", _caixa(Color(0.25, 0.05, 0.04, 0.95), SANGUE))
	t.set_stylebox("tab_unselected", "TabContainer", _caixa(Color(0.06, 0.05, 0.05, 0.8), Color(0.2, 0.17, 0.14)))
	t.set_stylebox("tab_hovered", "TabContainer", _caixa(Color(0.15, 0.05, 0.04, 0.9), Color(0.45, 0.15, 0.1)))
	t.set_stylebox("slider", "HSlider", _caixa(Color(0.15, 0.12, 0.1), Color(0.3, 0.25, 0.2), 1, 3))
	t.set_stylebox("grabber_area", "HSlider", _caixa(SANGUE, SANGUE, 1, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _caixa(Color(0.8, 0.15, 0.1), Color(0.8, 0.15, 0.1), 1, 3))
	return t

static func _caixa(fundo: Color, borda: Color, larg := 1, raio := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo; s.border_color = borda; s.set_border_width_all(larg); s.set_corner_radius_all(raio)
	s.content_margin_left = 14; s.content_margin_right = 14; s.content_margin_top = 6; s.content_margin_bottom = 6
	return s
