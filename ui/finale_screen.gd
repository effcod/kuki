class_name FinaleScreen
extends Control
## Co je při závěru hry přes celou obrazovku: blesk, vyfocená fotka a titulky.
## Hodnoty jen zobrazuje, děj řídí někdo jiný.

## Bílý okraj fotky jako díl její šířky, stejný jako v tools/make_finale.py.
const BORDER := 0.06
const PHOTO_SIZE := 0.74
const TILT := -0.05
const BEHIND_PHOTO := Color(0.06, 0.05, 0.12, 0.6)
const BEHIND_TITLES := Color(0.04, 0.05, 0.16, 0.42)
const INK := Color("4a2a14")
const CREAM := Color("fff3d6")
const GOLD := Color("ffd98a")
## Titulky jsou vpravo, vlevo spí rodina. Místo je díl obrazovky.
const TITLE_AT := Vector2(0.7, 0.23)
const TITLE_SIZE := 0.68
## Titulky mají dvě stránky. Řádky na stránce naskakují po řadě, na konci zmizí spolu.
const PAGE_SECONDS := 9.0
const PAGE_FADES := 0.6
const LINES_FROM: Array[float] = [1.0, 0.2]
const LINE_EVERY := 0.35
const LINE_SECONDS := 0.7
const BIG := 38
const MIDDLE := 30
const SMALL := 26
const NAMES := 58
## Česky větší, pod tím anglicky menší. Autoři a testeři podle CREDITS.md.
## Každý řádek: jak vysoko je na obrazovce, velikost písma, barva a text.
const PAGES: Array[Array] = [
	[
		[0.455, BIG, GOLD, "Autor hry: effcod"],
		[0.5, SMALL, CREAM, "Created by effcod"],
		[0.595, BIG, GOLD, "Hru zkoušeli"],
		[0.64, SMALL, CREAM, "Tested by"],
		[0.73, NAMES, CREAM, TESTERS],
		[0.775, SMALL, CREAM, "Juli, Maja and Sima"],
		[0.85, BIG, GOLD, "Obrázky a kód: umělá inteligence"],
		[0.895, SMALL, CREAM, "Art and code: artificial intelligence"],
	],
	[
		[0.455, BIG, GOLD, "Hudba"],
		[0.5, SMALL, CREAM, "Music"],
		[0.55, MIDDLE, CREAM, "lindseysewell, Komiku"],
		[0.64, BIG, GOLD, "Zvuky"],
		[0.685, SMALL, CREAM, "Sounds"],
		[0.735, MIDDLE, CREAM, "Kenney, Spring Spring, schots,"],
		[0.782, MIDDLE, CREAM, "Joseph Sardin, SpaceJoe"],
		[0.875, BIG, GOLD, "Vytvořeno v Godot Engine"],
		[0.92, SMALL, CREAM, "Made with Godot Engine"],
	],
]
const TESTERS := "Juli, Maja a Sima"
## Srdíčka po stranách jmen testerů: velikost, mezera a jak rychle bijí.
const HEART := 52.0
const HEART_GAP := 22.0
const HEART_BEATS := 3.2

## Ikona srdíčka, stejná jako u ukazatele, každé kuřátko má svou.
var heart: StringName = &"heart"
## Bílý blesk, 0.0 až 1.0.
var flash: float = 0.0
var photo: Texture2D
## Strana vyfoceného čtverce uprostřed jako díl výšky obrazovky.
var photo_side: float = 0.8
## Jak moc je fotka vidět přes ztuhlý obraz a jak moc už z něj odplavala.
var photo_shown: float = 0.0
var photo_shrunk: float = 0.0
## Kolik vteřin běží titulky. Záporné znamená, že nejsou.
var titles: float = -1.0

var _title: Title
var _font := FontVariation.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_font.base_font = load("res://assets/fonts/baloo2.ttf")
	_font.variation_opentype = {
		TextServerManager.get_primary_interface().name_to_tag("weight"): 700
	}


func _process(_delta: float) -> void:
	if titles >= 0.0 and _title == null:
		_title = Title.new()
		_title.scale = Vector2.ONE * TITLE_SIZE
		add_child(_title)
	if _title:
		_title.visible = titles >= 0.0
		_title.position = size * TITLE_AT
	queue_redraw()


func _draw() -> void:
	if photo_shown > 0.0:
		_draw_photo()
	if titles >= 0.0:
		_draw_titles()
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash))


## Fotka se objeví přesně přes to, co je na ní, potom se zmenší a trochu natočí.
func _draw_photo() -> void:
	var shade := Color(BEHIND_PHOTO, BEHIND_PHOTO.a * photo_shrunk)
	draw_rect(Rect2(Vector2.ZERO, size), shade)
	var from := size.y * photo_side / (1.0 - 2.0 * BORDER)
	var wide := lerpf(from, size.y * PHOTO_SIZE, photo_shrunk)
	var area := Vector2(wide, wide * photo.get_height() / photo.get_width())
	draw_set_transform(size / 2.0, TILT * photo_shrunk)
	draw_rect(Rect2(-area / 2.0 + Vector2(6, 10), area), Color(0, 0, 0, 0.35 * photo_shrunk))
	draw_texture_rect(photo, Rect2(-area / 2.0, area), false, Color(1, 1, 1, photo_shown))
	draw_set_transform(Vector2.ZERO)


func _draw_titles() -> void:
	var dark := smoothstep(0.0, 2.0, titles)
	draw_rect(Rect2(Vector2.ZERO, size), Color(BEHIND_TITLES, BEHIND_TITLES.a * dark))
	var page := mini(int(titles / PAGE_SECONDS), PAGES.size() - 1)
	var passed := titles - page * PAGE_SECONDS
	var leaves := 1.0 - smoothstep(PAGE_SECONDS - PAGE_FADES, PAGE_SECONDS, passed)
	for i in PAGES[page].size():
		var from := LINES_FROM[page] + LINE_EVERY * i
		var shown := smoothstep(0.0, LINE_SECONDS, passed - from) * leaves
		if shown > 0.0:
			var line: Array = PAGES[page][i]
			_draw_line(line, shown)


func _draw_line(line: Array, shown: float) -> void:
	var height: float = line[0]
	var font_size: int = line[1]
	var color: Color = line[2]
	var text: String = line[3]
	var at := size * Vector2(TITLE_AT.x, height)
	_write(text, font_size, at, Color(color, shown))
	if text != TESTERS:
		return
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var side := HEART * (1.0 + 0.08 * sin(titles * HEART_BEATS))
	for way: float in [-1.0, 1.0]:
		var middle := at + Vector2(way * (wide / 2.0 + HEART_GAP + HEART / 2.0), -font_size * 0.32)
		Icons.draw(self, heart, middle, side / 2.0, Color(1, 1, 1, shown))


## Nápis vodorovně na střed, tmavý obrys drží čitelnost.
func _write(text: String, font_size: int, at: Vector2, color: Color) -> void:
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var from := at - Vector2(_font.get_string_size(text, left, -1, font_size).x / 2.0, 0)
	var outline := int(font_size / 4.0)
	draw_string_outline(_font, from, text, left, -1, font_size, outline, Color(INK, color.a))
	draw_string(_font, from, text, left, -1, font_size, color)
