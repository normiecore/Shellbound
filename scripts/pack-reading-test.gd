extends SceneTree
## Makes the game data for scripts/read-while-saving.gd.
##   godot --headless --script scripts/pack-reading-test.gd -- FOLDER_OF_THIS_FILE NEW_FILE.pck
## On Linux it can be tried with godot --headless --main-pack ./NEW_FILE.pck, and again with its whole path.

const PROJECT := """config_version=5
[application]
config/name="Reading test"
run/main_scene="res://main.tscn"
"""
const SCENE := """[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://main.gd" id="1"]
[node name="Main" type="Node"]
script = ExtResource("1")
"""


func _init() -> void:
	var said := OS.get_cmdline_user_args()
	var pack := PCKPacker.new()
	var well := pack.pck_start(said[1]) == OK
	well = pack.add_file("res://main.gd", said[0].path_join("read-while-saving.gd")) == OK and well
	well = pack.add_file_from_buffer("res://project.godot", PROJECT.to_utf8_buffer()) == OK and well
	well = pack.add_file_from_buffer("res://main.tscn", SCENE.to_utf8_buffer()) == OK and well
	for i in 40:
		well = pack.add_file_from_buffer("res://%d.tres" % i, "[gd_resource type=\"Resource\" format=3]\n[resource]\n".to_utf8_buffer()) == OK and well
	well = pack.flush() == OK and well
	quit(0 if well else 1)
