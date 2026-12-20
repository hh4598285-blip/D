extends Node

# שער כניסה: מפתח הכניסה נשמר רק כ-hash (SHA-256), לא כטקסט.
# לשינוי המפתח, הרץ בטרמינל:
#   python3 -c "import hashlib;print(hashlib.sha256('המפתח_החדש'.encode()).hexdigest())"
# והדבק את התוצאה בשורה הבאה.
const ACCESS_KEY_SHA256 = "c82ce55c5fe270f9349c5254c647d77b75370b2b085d2865a4e48653f6d21a06"
const GAME_SCENE := "res://scenes/World.tscn"

var _input: LineEdit
var _status: Label

func _ready() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var bg := ColorRect.new()
    bg.color = Color(0.008, 0.006, 0.025)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(bg)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(center)

    var box := VBoxContainer.new()
    box.custom_minimum_size = Vector2(360, 0)
    center.add_child(box)

    var title := Label.new()
    title.text = "CYBER RUSH"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(title)

    _input = LineEdit.new()
    _input.placeholder_text = "מפתח כניסה"
    _input.secret = true
    _input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    _input.text_submitted.connect(func(_text: String) -> void: _try_login())
    box.add_child(_input)

    var button := Button.new()
    button.text = "כניסה"
    button.pressed.connect(_try_login)
    box.add_child(button)

    _status = Label.new()
    _status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    box.add_child(_status)

    _input.grab_focus()

func _try_login() -> void:
    if _input.text.strip_edges().sha256_text() == ACCESS_KEY_SHA256:
        get_tree().change_scene_to_file(GAME_SCENE)
    else:
        _status.text = "מפתח שגוי"
        _input.clear()
        _input.grab_focus()
