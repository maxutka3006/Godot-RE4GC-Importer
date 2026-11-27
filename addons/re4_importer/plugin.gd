@tool
extends EditorPlugin
## Editor side of the RE4 importer: three entries in Project -> Tools that build a Godot scene out
## of a game file, save it as a .tscn under res://imported/<archive>/ and open it, so the room or
## the event can be looked at in the 3D view and played with the Animation panel right away.
##
## Every import first asks what to put into the scene, so the same file can be brought in whole or
## piece by piece:
##
##   * a room  (.das)  -> meshes and/or materials, with the block nodes;
##   * an event (.evd) -> the camera and its cuts;
##   * a model (.drs)  -> the BIN picked out of the list, with or without its textures.

const P := preload("res://re4/RE4BinaryParser.gd")
const SL := preload("res://re4/StageLoader.gd")
const RS := preload("res://re4/Re4Stage.gd")
const EI := preload("res://re4/EvdImporter.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")
const RC := preload("res://re4/Re4Character.gd")
const FM := preload("res://re4/FcvMotion.gd")
const SND := preload("res://re4/Re4Sound.gd")
const EXP := preload("res://re4/Re4Export.gd")

const OUT_DIR := "res://imported"

var _dlg: FileDialog
var _mode := ""

var _opts: AcceptDialog
var _opts_box: VBoxContainer
var _checks := {}
var _spins := {}
var _pick: OptionButton
var _path := ""
var _bins: Array = []
## The option rows in the order they are declared; `compose_options` turns them into two columns.
var _rows: Array = []
var _spin_rows: Array = []


func _enter_tree() -> void:
	_dlg = FileDialog.new()
	_dlg.access = FileDialog.ACCESS_FILESYSTEM
	_dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	# Godot's own browser, not the platform one. Android's AOSP picker goes through SAF: it returns
	# a display name it has rewritten (a tree URI squashed into one), it hands back one file at a
	# time, and the path it prints need not exist — importing then fails on a file the user sees.
	# The built-in dialog walks the filesystem itself and returns exactly the path it shows.
	_dlg.use_native_dialog = false
	_dlg.file_selected.connect(_on_file_selected)
	# a folder entry gets `dir_selected` and never `file_selected`: without this line every menu
	# item that takes a folder closed on nothing at all
	_dlg.dir_selected.connect(_on_dir_selected)
	EditorInterface.get_base_control().add_child(_dlg)

	_opts = AcceptDialog.new()
	_opts.ok_button_text = "Import"
	_opts.confirmed.connect(_on_opts_confirmed)
	_opts_box = VBoxContainer.new()
	_opts_box.add_theme_constant_override("separation", 8)
	_opts.add_child(_opts_box)
	EditorInterface.get_base_control().add_child(_opts)

	add_tool_menu_item("RE4: Import room (.das)…", _pick_room)
	add_tool_menu_item("RE4: Import event (.evd)…", _pick_event)
	add_tool_menu_item("RE4: Import model (.drs / .bin)…", _pick_model)
	# The three below build nothing into a scene: they pull out what the archives hold and that a
	# scene never shows — the sound streams, the interface palettes and the message font.
	add_tool_menu_item("RE4: Import sound (.capdsp / .sbb)…", _pick_sound)
	add_tool_menu_item("RE4: Import sound banks (a folder with .hed)…", _pick_soundbank)
	add_tool_menu_item("RE4: Import door sounds (a folder with doorse.hed)…", _pick_doors)
	add_tool_menu_item("RE4: Import MIDI sample banks (a folder with bio4midi.hed)…", _pick_midi)
	add_tool_menu_item("RE4: Import screen sounds (a folder with .snd)…", _pick_screens)
	add_tool_menu_item("RE4: Import GUI/HUD textures (.das / .dat)…", _pick_textures)
	add_tool_menu_item("RE4: Import GUI textures (ss folder)…", _pick_ss)
	add_tool_menu_item("RE4: Import message font (.fnt)…", _pick_font)
	add_tool_menu_item("RE4: Import TPL textures (.tpl)…", _pick_tpl)
	add_tool_menu_item("RE4: Import bitmap font (.tpl)…", _pick_tpl_font)


func _exit_tree() -> void:
	remove_tool_menu_item("RE4: Import room (.das)…")
	remove_tool_menu_item("RE4: Import event (.evd)…")
	remove_tool_menu_item("RE4: Import model (.drs / .bin)…")
	remove_tool_menu_item("RE4: Import sound (.capdsp / .sbb)…")
	remove_tool_menu_item("RE4: Import sound banks (a folder with .hed)…")
	remove_tool_menu_item("RE4: Import door sounds (a folder with doorse.hed)…")
	remove_tool_menu_item("RE4: Import MIDI sample banks (a folder with bio4midi.hed)…")
	remove_tool_menu_item("RE4: Import screen sounds (a folder with .snd)…")
	remove_tool_menu_item("RE4: Import GUI/HUD textures (.das / .dat)…")
	remove_tool_menu_item("RE4: Import GUI textures (ss folder)…")
	remove_tool_menu_item("RE4: Import message font (.fnt)…")
	remove_tool_menu_item("RE4: Import TPL textures (.tpl)…")
	remove_tool_menu_item("RE4: Import bitmap font (.tpl)…")
	if is_instance_valid(_dlg):
		_dlg.queue_free()
	if is_instance_valid(_opts):
		_opts.queue_free()


func _pick_room() -> void:
	_open_dialog("room", ["*.das ; RE4 room"])


func _pick_event() -> void:
	_open_dialog("event", ["*.evd ; RE4 event"])


func _pick_model() -> void:
	_open_dialog("model", ["*.drs, *.bin ; RE4 model or palette"])


func _pick_sound() -> void:
	# `*.snd` is not here: `ss/Cmn/title.snd` is a `cab6be20` container with its own tables,
	# not a CAPDSP stream, and `Re4Sound.scan` finds nothing in it. The filter offers only
	# what the reader can actually take.
	_open_dialog("tool_sound", ["*.capdsp, *.sbb ; RE4 stream or sound bank"])


func _pick_textures() -> void:
	_open_dialog("tool_textures", ["*.das, *.dat ; RE4 archive with interface textures"])


## The interface set is a tree of folders (`ss/Item`, `ss/Cmn`, `ss/Eng`), one archive per screen,
## so this entry takes the folder itself and the PNGs of all of them come out in one run.
func _pick_ss() -> void:
	_open_dialog("tool_ss", [])


func _pick_font() -> void:
	_open_dialog("tool_font", ["*.fnt ; RE4 message font"])


func _pick_tpl() -> void:
	_open_dialog("tool_tpl", ["*.tpl ; RE4 texture palette"])


func _pick_tpl_font() -> void:
	_open_dialog("tool_tpl_font", ["*.tpl ; RE4 texture palette cut into a bitmap font"])


## A stream bank is an index and a body: `bio4str.hed` holds the header of every stream and
## `bio4bgm.sbb` the samples, so this entry takes the folder that keeps them side by side.
func _pick_soundbank() -> void:
	_open_dialog("tool_soundbank", [])


## `doorse.hed` lists the blocks of `doorse.dat` and the door ids a room's `"DSE"` chunk
## names; the sound sits in those blocks without a CAPDSP header, so it has its own reader.
func _pick_doors() -> void:
	_open_dialog("tool_doors", [])


## `bio4midi` holds the samples the sequencer plays: `WTSAMPLE` records and `WTADPCM`
## coefficient sets, picked by `smp->adpcmIndex`. Neither table carries a stream header.
func _pick_midi() -> void:
	_open_dialog("tool_midi", [])


## A screen `.snd` is one `cab6be20` block: a run of 16-byte records, then the coefficient
## sets, then the samples; the interface set lives in the `ss` tree next to the screen art.
func _pick_screens() -> void:
	_open_dialog("tool_screens", [])


func _open_dialog(mode: String, filters: PackedStringArray) -> void:
	_mode = mode
	# the interface set is picked as a folder, everything else as a file: the mode has to be set
	# before the dialog opens, and reset after, or the next import asks for a directory
	_dlg.file_mode = FileDialog.FILE_MODE_OPEN_DIR if _is_folder_mode(mode) else FileDialog.FILE_MODE_OPEN_FILE
	_dlg.filters = filters
	_dlg.popup_centered_ratio(0.6)


## The entries that take a folder rather than a file. Godot's FileDialog reports a chosen
## directory through `dir_selected` only — `file_selected` never fires in FILE_MODE_OPEN_DIR,
## checked on 4.7.2 — so the two signals get different handlers and each owns half the menu.
const FOLDER_MODES := ["tool_ss", "tool_soundbank", "tool_doors", "tool_midi", "tool_screens"]


func _is_folder_mode(mode: String) -> bool:
	return mode in FOLDER_MODES


func _on_dir_selected(path: String) -> void:
	_path = path
	if _mode.begins_with("tool_") and _is_folder_mode(_mode):
		_run_tool(_mode.trim_prefix("tool_"))


func _on_file_selected(path: String) -> void:
	if _is_folder_mode(_mode):
		return
	_path = path
	if _mode.begins_with("tool_"):
		_run_tool(_mode.trim_prefix("tool_"))
		return
	_ask_options()


# ---------------------------------------------------------------------------------------------
# tools that write files instead of a scene
# ---------------------------------------------------------------------------------------------

## The sound bank, the interface palettes and the message font are not part of any scene the
## importer builds, so they get their own entries: a file goes in, resources come out.
func _run_tool(kind: String) -> void:
	var out_dir := ""
	var res: Dictionary
	match kind:
		"sound":
			# a bank keeps 300+ streams; each one lands next to the others as its own wav, and a
			# single .capdsp stays a single wav
			out_dir = "res://audio/re4/%s" % _path.get_file().get_basename()
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = SND.import_file(_path, out_dir)
		"textures":
			out_dir = "%s/%s_tex" % [OUT_DIR, _path.get_file().get_basename()]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = EXP.export_tpls(_path, out_dir)
		"ss":
			# every archive of the folder, each into its own subfolder; the count comes back so the
			# run reports what it found instead of leaving 600 files silent
			out_dir = "%s/ss_tex" % OUT_DIR
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = EXP.export_dir(_path, out_dir)
		"font":
			out_dir = "res://fonts/re4"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = EXP.export_font(_path, out_dir)
		"tpl":
			# a bare .tpl is one entry: export_tpls falls back to the whole file when it does not
			# parse as a container, so the same call covers it and an archive of them
			out_dir = "%s/%s_tex" % [OUT_DIR, _path.get_file().get_basename()]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = EXP.export_tpls(_path, out_dir)
		"tpl_font":
			# the debug printer's font: 8 x 16 cells over 32 columns, ASCII from 0x20
			out_dir = "res://fonts/re4"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = EXP.export_bitmap_font(_path, out_dir, 8, 16, 0x20)
		"soundbank":
			# the index and the body are one unit: every .hed table goes with the bank whose size
			# holds all of its ARAM addresses, so the folder decides the pairing
			out_dir = "res://audio/re4/bgm"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = SND.import_pair_folder(_path, out_dir)
		"doors":
			# a block chain, not a bank: the header of each block names its own entry table
			out_dir = "res://audio/re4/door"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = load("res://re4/Re4Door.gd").import_folder(_path, out_dir)
		"midi":
			# the sequencer's own samples: a 16-byte WTSAMPLE per record, a 46-byte WTADPCM
			# per coefficient set, and the entry names which set it uses
			out_dir = "res://audio/re4/midi"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = load("res://re4/Re4Midi.gd").import_folder(_path, out_dir)
		"screens":
			# the interface sounds of the `ss` tree: one block per file, no CAPDSP header and no
			# `.hed` index, so the record table is found by the sample rate it starts with
			out_dir = "res://audio/re4/ui"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			res = load("res://re4/Re4Screen.gd").import_folder(_path, out_dir)
		_:
			return
	if not bool(res.get("ok", false)):
		_error("%s: %s" % [_path.get_file(), String(res.get("error", "failed"))])
		return
	match kind:
		"sound":
			print("RE4: %s -> %d stream(s), %.2f s in total, %d Hz %s -> %s" % [
				_path.get_file(), int(res["streams"]), float(res["seconds"]), int(res["rate"]),
				"stereo" if bool(res["stereo"]) else "mono", out_dir])
		"soundbank":
			print("RE4: %s -> %d stream(s), %.2f s in total, %d Hz -> %s [%s]" % [
				_path.get_file(), int(res["streams"]), float(res["seconds"]), int(res["rate"]),
				out_dir, ", ".join(PackedStringArray(res["banks"]))])
		"doors":
			print("RE4: %s -> %d door sound(s), %.2f s in total, %d Hz -> %s [ids %s]" % [
				_path.get_file(), int(res["streams"]), float(res["seconds"]), int(res["rate"]),
				out_dir, ", ".join(PackedStringArray(res["ids"]))])
		"midi":
			print("RE4: %s -> %d sample(s) in %d bank(s), %.2f s in total, %d Hz -> %s" % [
				_path.get_file(), int(res["streams"]), int(res["banks"]),
				float(res["seconds"]), int(res["rate"]), out_dir])
		"textures":
			print("RE4: %s -> %d TPL, %d image(s) in %s (%d entries)" % [_path.get_file(),
				int(res["tpls"]), int(res["images"]), out_dir, int(res["entries"])])
		"ss":
			print("RE4: %s -> %d archive(s), %d TPL, %d image(s) in %s, %d file(s) without a TPL" % [
				_path.get_file(), int(res["archives"]), int(res["tpls"]), int(res["images"]),
				out_dir, int(res["skipped"])])
		"font":
			var atlas: Vector2i = res["atlas"]
			print("RE4: %s -> %d glyph(s), atlas %dx%d, advance %d..%d -> %s" % [
				_path.get_file(), int(res["glyphs"]), atlas.x, atlas.y,
				int(res["advance"].x), int(res["advance"].y), out_dir])
		"tpl":
			print("RE4: %s -> %d TPL, %d image(s) -> %s" % [_path.get_file(),
				int(res["tpls"]), int(res["images"]), out_dir])
		"tpl_font":
			var fatlas: Vector2i = res["atlas"]
			var cell: Vector2i = res["cell"]
			var codes: Vector2i = res["codes"]
			print("RE4: %s -> %d glyph(s) of %dx%d, codes 0x%02X..0x%02X, atlas %dx%d -> %s" % [
				_path.get_file(), int(res["glyphs"]), cell.x, cell.y,
				codes.x, codes.y, fatlas.x, fatlas.y, out_dir])
	EditorInterface.get_resource_filesystem().scan()


# ---------------------------------------------------------------------------------------------
# what to import
# ---------------------------------------------------------------------------------------------

func _ask_options() -> void:
	for c in _opts_box.get_children():
		_opts_box.remove_child(c)
		c.queue_free()
	_checks.clear()
	_spins.clear()
	_bins.clear()
	_rows.clear()
	_spin_rows.clear()
	_pick = null
	_opts.title = "Import %s" % _path.get_file()
	_opts.dialog_text = ""
	var head := Label.new()
	head.text = "What goes into the scene:"
	_opts_box.add_child(head)
	match _mode:
		"room":
			_add_check("meshes", "Meshes", true)
			_add_check("textures", "Textures and materials", true)
			# The debug rooms fill the palette slots of art they omit with a constant, which
			# decodes to a flat black texture (r100 does this for the four slots the forest
			# uses). Drawing that black hides the geometry, so it is reported and drawn neutral
			# unless this is switched off.
			_add_check("empty_grey", "Neutral fill for missing textures", true)
			# r100Init places the truck, its trailer and the two cops with SetObjSmd straight from
			# the archive; they are script objects, not scroll records, so they can be left out
			_add_check("script_models", "Script models (truck, cops)", true)
			# game.cpp: EtcModelDataLoad + EtcModelListSet create the room's etc models — doors,
			# ladders, windows, racks, boxes — from the ETM archive and the ETS placement list.
			_add_check("etc_models", "Etc models (doors, ladders, windows)", true)
			# R100Init builds the room in two states: Room_flg bit 10 says the officers are
			# alive (the cops stand at the truck) or already dead (the truck has moved off the
			# bridge and no cop is created), and pSys->eff_country adds the roadside object.
			# Both start at what the script itself sets on JumpPoint 1: flag clear, country off.
			_add_check("room_flag_10", "Officers already dead (Room_flg bit 10)", false)
			_add_check("eff_country", "Country build (eff_country)", false)
			_add_check("lights", "Room lights (from LIT)", false)
			# Godot can cast shadow maps from the same LIT records; the game itself only shades,
			# so this is an addition, not a port — off unless asked for
			_add_check("light_shadows", "Shadows from room lights (LIT)", false)
			_add_check("fog", "Room fog (from LIT)", false)
			_add_check("etc", "Etc models (doors, windows)", false)
			_add_check("collision", "Collision mesh (SAT)", false)
			# r101 has no .dat block beside the .das, so its ground art is absent from the archive;
			# the walkable floor of the collision is then the only ground the room describes
			_add_check("sat_ground", "Ground from SAT collision", false)
			# -1 takes the art of the room's own widest flat work, so the floor inherits the
			# texture the game puts on floors; >= 0 picks a palette slot by hand
			_add_spin("sat_ground_tex", "  ground palette slot (-1 = auto)", -1, 1, -1, 64)
			_add_spin("sat_ground_tile", "  ground metres per tile", 4, 1, 1, 32)
			# the collision keeps the terrain relief in its slope group right after the floors;
			# without it the ground is one flat plate, which is what r101 showed against the game
			_add_check("sat_ground_slopes", "  ground slopes (terrain relief)", true)
			# the same triangles as a physics body: the room becomes walkable instead of being a
			# picture, and the concave shape keeps the relief without a convex hull on top of it
			_add_check("sat_collision", "  ground as collision (StaticBody3D)", false)
			# r100 stacks block pieces on themselves: the same mesh (RID) covering more than N% of
			# the piece already standing there is dropped. Identity finds nothing, overlap does,
			# but a large overlap can also be a legal joint - hence a knob, not a fixed rule.
			_add_spin("dedupe_overlap", "  drop overlapping pieces (%, -1 = off)", -1, 1, -1, 100)
			# r100 streams five .dat blocks that overlap in space; -1 builds them all
			_add_spin("block", "Block (-1 = all)", -1, 1, -1, 8)
			# block.h: an area needs its own block plus the ones its link record names, and only
			# those stay in memory - this is the set the player really sees at that spot
			_add_spin("block_area", "Block area (-1 = all)", -1, 1, -1, 3)
			# the two SMD tables inside r100's own .das are resource descriptions, not scene
			# instances: the port states they are not drawn as extra room copies, so off by default
			_add_check("room_works", "  room works from the .das SMD", false)
			# r100 keeps two mutually exclusive bridge sets (37/38 or 23/44); -1 draws both
			_add_spin("bridge_variant", " bridge variant (-1 both, 0 = 37/38, 1 = 23/44)", -1, 1, -1, 1)
		"event":
			_add_check("camera", "Camera and cuts", true)
			# the last frame of a cut and the first frame of the next one are neighbours on one
			# track of the "cuts" animation, so Godot interpolates across the seam and at 60 fps
			# that shows 1-2 frames of a pose the game never draws; split, every cut is its own
			# animation counting from 0 s and no span crosses a seam
			_add_check("split_cuts", "One animation per cut (no blend at the seams)", false)
			_add_check("characters", "Characters and motions", true)
			_add_check("morphs", "Face morphs (CPU)", true)
			_add_check("hair", "Hair simulation (CPU)", true)
			# the game's own pull (`Gravity 15` in pl_cloth.cpp). It used to be 0.15, which held a
			# strand clear of Leon's left eye only while the strand roots were pinned to their
			# bones; the roots now follow PenClothMove, and the reduced pull held the fringe short
			# of the forehead instead
			_add_spin("hair_gravity", "Hair gravity (1.0 = game)", 1.0, 0.05, 0.0, 1.0)
			_add_check("coat", "Jacket tails simulation (CPU)", true)
			# off by default: testHolsterSetLeon returns unless pl_costume == 1, and the story
			# cutscenes play Leon in the jacket costume
			_add_check("holster", "Holster strap simulation (CPU)", false)
			_add_check("weapon", "Weapon in hand", true)
			# The event file holds no room, only the name carries it: r100s03 plays in r100. Both
			# are in world units already, so the room goes in at the origin with no offset.
			_add_check("room", "Room from the event name (r100s03 → r100)", true)
			# a cutscene whose room came in without its light records renders almost black: the
			# meshes are lit by the environment alone. The records are in the room's own LIT, the
			# same ones the room import takes behind its own switch, so the event asks for them too
			_add_check("lights", "Room lights (from LIT)", true)
			# Godot casts shadow maps from the same records; the game only shades, so this stays a
			# separate choice and off unless asked for
			_add_check("light_shadows", "Shadows from room lights (LIT)", false)
			# the cut's light environment carries the depth of field (Filter01Trans reads FocusZ /
			# FocusLevel / FocusMode), which becomes the camera's CameraAttributesPractical
			_add_check("filters", "Depth of field (from the cut's LIT)", false)
			_add_check("lit_fallback", "Room LIT when the event's .lit is missing", true)
			# the event's own wav goes in as an Audio Playback Track of the "cuts" animation, its
			# key at 0.0 — the game starts the sound together with the first cut, not separately
			_add_check("sound", "Event sound (wav into the timeline)", true)
			# r120 keeps no fade in the .evd: the room script drives it (FadeSetW in r120.cpp), so
			# the times come from these rows rather than from the file. Black until 4 s and 2 s of
			# ramp is what r120s00 does (frame 120 and 60 frames of fade at 30 fps).
			_add_check("fade_in", "Fade in from black", false)
			_add_spin("fade_in_start", " hold black until (s)", 0.0, 0.1, 0.0, 120.0)
			_add_spin("fade_time", " fade length (s)", 1.0, 0.1, 0.05, 10.0)
			_add_check("fade_out", "Fade out to black", false)
			# the R120 window: TexRenderInit + MirrorDraw2 put a screen-space picture on obm3010f
			# with the driver drawn into it. Switched on for cuts 0, 2 and 6 by r120.cpp:560.
			_add_check("texrender", "Window mirror (TexRender, r120: obm3010f)", false)
			# the cuts do not touch: one frame separates the last key of a shot from the first key of
			# the next, and the timeline glides through it (r120s00: the car flies 117 m between
			# cuts 0 and 1). On, the previous sample is repeated 2 ms before every seam.
			_add_check("hold_cuts", "Hold pose across cut seams", true)
			# the game projects at 4:3 (`camera.cpp:98`) and its fov track is the vertical angle of
			# that frame, so on a 16:9 screen the plain value widens the view sideways; this keeps
			# the height and shrinks the angle to the cinesco band (`cinesco.cpp:78`, rows 56..393
			# of 448 = 16:9), so the picture is the console's own without any black bars
			_add_check("fov_gc", "Console framing (cinesco, fov x 0.752)", false)
			_add_spin("fps", "Frame rate", 29.97, 0.01, 1.0, 120.0)
			_add_spin("unit", "Unit scale (mm to m)", 0.001, 0.001, 0.0, 0.1)
		"model":
			_add_check("textures", "Textures", true)
			# A model is a bag of geometry on its own; the motions the game plays on it live in
			# MOT entries of the archive (the arc tables name them by the entry number: EM3B_MOT_007
			# is entry 7 of em3b) and, in an extracted tree, as loose .mot files beside the .drs
			# (the em/pl00/motion layout t_option.cpp spells out). Playing them needs bones, so the
			# toggle builds the model rigged, with the Parts records as the skeleton.
			_add_check("animations", "Animations (MOT in the archive, .mot files beside it)", true)
			# an archive carries the motions of its whole family (em10.drs: 267 that fit the body), so
			# a scene of every model would repeat that library on each one; the models come in bare
			_add_check("all_models", "Every model in the archive (one scene, no motions)", false)
			if not _fill_model_list():
				return
	var composed := compose_options(_rows, _spin_rows)
	# In the tree first: the form's minimum depends on the editor's theme and interface scale, and a
	# container only reports it once it sits under a control that carries that theme.
	_opts_box.add_child(composed)
	var want := composed.get_combined_minimum_size()
	var vp := EditorInterface.get_base_control().get_viewport_rect().size
	var body := options_size(want, vp)
	# A scrollbar only when the form really is bigger than the viewport allows. Sized to exactly the
	# content, a ScrollContainer still shows its bar — rounding takes a pixel — and a six-row form
	# then looks as if it did not fit when it did.
	if body.y < want.y - 0.5 or body.x < want.x - 0.5:
		_opts_box.remove_child(composed)
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size = Vector2(body)
		scroll.add_child(composed)
		_opts_box.add_child(scroll)
	# The frame around the body — margins, title, button row — is left to the dialog: reset_size asks
	# the AcceptDialog for its own minimum instead of me guessing 56 by 108, which came out short.
	_opts.reset_size()
	var size := _opts.size
	size.x = mini(size.x, maxi(int(vp.x) - 24, 320))
	size.y = mini(size.y, maxi(int(vp.y) - 24, 240))
	_opts.popup_centered(size)


## Two columns instead of one tall stack. Thirteen checkboxes in a single column are about 480 px
## tall before the two number fields, and at 200% interface scale — what an Android editor in
## landscape runs at — that is most of the screen, with the Import button below the edge. Halving
## the rows keeps the dialog close to square and the button reachable. The number fields stay under
## the columns at full width: a labelled spin box cut in half reads worse than two whole rows.
static func compose_options(rows: Array, spin_rows: Array) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var columns: Array = []
	for i in 2:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(col)
		columns.append(col)
	var per := 0 if rows.is_empty() else int(ceil(float(rows.size()) / 2.0))
	for i in rows.size():
		var col: VBoxContainer = columns[0 if (per == 0 or i < per) else 1]
		col.add_child(rows[i])
	box.add_child(cols)
	if not spin_rows.is_empty():
		box.add_child(HSeparator.new())
		for r in spin_rows:
			box.add_child(r)
	return box


## The body size the form asks for: its own minimum, unless the editor viewport is smaller than
## that — then the form is cut to the viewport and the ScrollContainer takes over, so the dialog's
## own frame and its Import button stay on screen. The frame is not counted here: the plugin lets
## the AcceptDialog measure it.
static func options_size(want: Vector2, viewport: Vector2) -> Vector2i:
	return Vector2i(int(roundf(minf(want.x, maxf(viewport.x - 120.0, 400.0)))),
			int(roundf(minf(want.y, maxf(viewport.y - 140.0, 240.0)))))


func _add_check(key: String, text: String, on: bool) -> void:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = on
	_rows.append(cb)
	_checks[key] = cb


## A labelled number field: frame rate and unit scale are the two numbers an import can differ by,
## and a wrong frame rate stretches every cut's timing.
func _add_spin(key: String, text: String, value: float, step: float, lo: float, hi: float) -> void:
	var row := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.custom_minimum_size = Vector2(230, 0)
	row.add_child(lb)
	var sb := SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.step = step
	sb.value = value
	sb.select_all_on_focus = true
	sb.custom_minimum_size = Vector2(150, 0)
	row.add_child(sb)
	_spin_rows.append(row)
	_spins[key] = sb


## One line per BIN of the archive, so a model is picked by hand instead of taking the first one.
func _fill_model_list() -> bool:
	var c: Dictionary = P.open_container(_path)
	if not c.get("ok", false):
		_error("The archive could not be read: %s" % c.get("error", ""))
		return false
	_pick = OptionButton.new()
	for e in c.entries:
		if e.tag != "BIN":
			continue
		var m: Dictionary = MB.parse(e.data)
		if not m.get("ok", false):
			continue
		_bins.append({"index": int(e.index), "data": e.data})
		var pi: int = palette_index(c.entries, _path.get_file().get_basename(), int(e.index))
		_pick.add_item("BIN %d: %s, %d triangles, %s" % [int(e.index), _parts_text(m.parts.size()),
				MB.triangle_count(m), "TPL %d" % pi if pi >= 0 else "no palette"])
	if _bins.is_empty():
		_error("No readable BIN in %s" % _path.get_file())
		return false
	_rows.append(_pick)
	return true


func _parts_text(n: int) -> String:
	return "1 part" if n == 1 else "%d parts" % n


func _on_opts_confirmed() -> void:
	var opts := {}
	for k in _checks:
		opts[k] = _checks[k].button_pressed
	for k in _spins:
		opts[k] = _spins[k].value
	if _pick != null and _pick.selected >= 0 and _pick.selected < _bins.size():
		opts["bin"] = _bins[_pick.selected]
	match _mode:
		"room":
			_import_room(_path, opts)
		"event":
			_import_event(_path, opts)
		"model":
			_import_model(_path, opts)
	_path = ""
	_mode = ""


# ---------------------------------------------------------------------------------------------
# importers
# ---------------------------------------------------------------------------------------------

func _import_room(path: String, opts: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var stage: Dictionary = SL.load_stage(path)
	if not stage.get("ok", false):
		_error("The room could not be read: %s" % stage.get("error", ""))
		return
	var build_opts := {"build_meshes": bool(opts.get("meshes", true)),
			"textures": bool(opts.get("textures", true)),
			"empty_grey": bool(opts.get("empty_grey", true)),
			"script_models": bool(opts.get("script_models", true)),
			"etc_models": bool(opts.get("etc_models", true)),
			"room_flag_10": bool(opts.get("room_flag_10", false)),
			"eff_country": bool(opts.get("eff_country", false)),
			"lights": bool(opts.get("lights", false)), "fog": bool(opts.get("fog", false)),
			"light_shadows": bool(opts.get("light_shadows", false)),
			"etc": bool(opts.get("etc", false)), "collision": bool(opts.get("collision", false)),
			"sat_ground": bool(opts.get("sat_ground", false)),
			"sat_ground_tex": int(opts.get("sat_ground_tex", -1)),
			"sat_ground_tile": int(opts.get("sat_ground_tile", 4)),
			"sat_ground_slopes": bool(opts.get("sat_ground_slopes", true)),
			"sat_collision": bool(opts.get("sat_collision", false)),
			"block": int(opts.get("block", -1)), "block_area": int(opts.get("block_area", -1)),
			"room_works": bool(opts.get("room_works", false)),
			"bridge_variant": int(opts.get("bridge_variant", -1)),
			"hidden_works": str(opts.get("hidden_works", "")),
			"dedupe_overlap": (float(int(opts.get("dedupe_overlap", -1))) / 100.0
					if int(opts.get("dedupe_overlap", -1)) >= 0 else 0.0)}
	var res: Dictionary = RS.build(stage, build_opts)
	if not res.get("ok", false):
		_error("The room could not be built: %s" % res.get("error", ""))
		return
	var root: Node3D = res["root"]
	_own(root, root)
	var out := _save(root, _out_dir(path), "%s_room" % path.get_file().get_basename())
	root.free()
	print("RE4: room %s -> %s (%d ms, %d records, %d placed, %d triangles, %d script models)" % [
			path.get_file(), out, Time.get_ticks_msec() - t0, res.stats.records,
			res.stats.placed, res.stats.triangles, res.stats.script_models])
	_open(out)


func _import_event(path: String, opts: Dictionary) -> void:
	var want_cam := bool(opts.get("camera", true))
	var want_chars := bool(opts.get("characters", true))
	if not want_cam and not want_chars:
		print("RE4: event %s: nothing selected" % path.get_file())
		return
	var t0 := Time.get_ticks_msec()
	var imp = EI.new()
	# the two numbers come straight from the dialog: fps drives every cut's timeline, the unit
	# scale turns the millimetre positions of the packets into metres
	imp.fps = float(opts.get("fps", imp.fps))
	imp.unit_scale = float(opts.get("unit", imp.unit_scale))
	var sub := {"characters": want_chars, "face_morphs": bool(opts.get("morphs", true)),
			"hair": bool(opts.get("hair", true)), "coat": bool(opts.get("coat", true)),
			"filters": bool(opts.get("filters", false)),
			"lit_fallback": bool(opts.get("lit_fallback", true)),
			"sound": bool(opts.get("sound", true)),
			"split_cuts": bool(opts.get("split_cuts", false)),
			# The event section of the dialog has its own rows, and this whitelist never carried
			# them: the fade read false out of a dict that did not mention it, so ticking the box
			# built nothing at all - no CanvasLayer, no track. The mirror and the seam hold were
			# lost the same way, and only looked fine because their defaults happen to be on.
			"fade_in": bool(opts.get("fade_in", false)),
			"fade_in_start": float(opts.get("fade_in_start", 0.0)),
			"fade_time": float(opts.get("fade_time", 1.0)),
			"fade_out": bool(opts.get("fade_out", false)),
			"texrender": bool(opts.get("texrender", false)),
			"texrender_model": String(opts.get("texrender_model", "obm3010f")),
			"texrender_blend": float(opts.get("texrender_blend", 0.4)),
			"texrender_cuts": String(opts.get("texrender_cuts", "")),
			"hold_cuts": bool(opts.get("hold_cuts", true)),
			"fov_gc": bool(opts.get("fov_gc", false)),
			"hair_gravity": float(opts.get("hair_gravity", 1.0)),
			"holster": bool(opts.get("holster", false)),
			"weapon": bool(opts.get("weapon", true)),
			"anchors": _room_anchors(path.get_file().get_basename())}
	var res: Dictionary
	if want_cam:
		res = imp.build_event_scene(path, sub)
	else:
		var cr: Dictionary = imp.build_characters(path, sub)
		if not cr.get("ok", false):
			_error("The characters could not be built: %s" % cr.get("error", ""))
			return
		var wrap := Node3D.new()
		wrap.name = path.get_file().get_basename()
		wrap.add_child(cr.root)
		res = {"ok": true, "root": wrap, "info": {"cuts": 0, "characters": int(cr.get("built", 0))}}
	if not res.get("ok", false):
		_error("The event could not be built: %s" % res.get("error", ""))
		return
	var root: Node3D = null
	for k in res:
		if res[k] is Node3D:
			root = res[k]
			break
	if root == null:
		_error("The event result holds no Node3D node")
		return
	var room := {}
	if bool(opts.get("room", true)):
		room = _attach_room(root, path, opts)
		if room.is_empty():
			_error("event %s: the room was not attached, so the characters stand in empty space" %
					path.get_file())
	var ap := _find_anim(root)
	# split cuts start the scene on the first cut, not on the whole event
	var start_anim := String(res.get("info", {}).get("start_anim", "cuts"))
	if ap != null:
		if bool(opts.get("split_cuts", false)):
			# the chain script the importer puts on the player plays the cuts in order, so an
			# autoplay here would fight it for the first cut
			ap.autoplay = ""
		else:
			ap.autoplay = start_anim
		if ap.has_animation(start_anim):
			ap.current_animation = start_anim
	_own(root, root)
	# The event itself is already named "<room>_cuts" for most rooms, so the suffix is added only
	# when it is missing: a blind append produced r100s03_cuts_cuts.tscn beside the real scene.
	var base: String = path.get_file().get_basename()
	if not base.ends_with("_cuts"):
		base += "_cuts"
	var out := _save(root, _out_dir(path), base)
	root.free()
	var info: Dictionary = res.get("info", {})
	print("RE4: event %s -> %s (%d ms, %d cuts, %d characters of %d models)" % [
			path.get_file(), out, Time.get_ticks_msec() - t0, int(info.get("cuts", 0)),
			int(info.get("characters", 0)), int(info.get("character_models", 0))])
	if not room.is_empty():
		print("  room %s: %d placed, %d triangles from %s" % [
				room.get("room", ""), int(room.get("placed", 0)), int(room.get("triangles", 0)),
				room.get("path", "")])
	for p in info.get("placed", []):
		print("  %s  %s  bones %d, tracks %d, %.2f s, %d textures, %d parts" % [
				p.get("name", ""), p.get("bin", ""), p.get("bones", 0), p.get("tracks", 0),
				p.get("seconds", 0.0), p.get("textures", 0), p.get("parts", 0)])
	for s in info.get("skipped", []):
		print("  skipped: ", s)
	_open(out)


## The anchors live in EvdImporter so the plugin and the probes read one table. Leon's spot for the
## cut is z -33660 with no yaw, and that is what the table holds: called through this very function,
## the import lands him at (-82.90, 0.86, -33.66) with the cut camera 2.93 m off at 2.00 s, and the
## 5 s render built from it matches the game.
func _room_anchors(event_name: String) -> Dictionary:
	return EI.event_anchors(event_name)


## The event file holds no room of its own: the game reads "event/evd/r100s03.evd" while the room
## has already been loaded by the stage (src/st1/r100.cpp), so the only link is the name. The
## leading "rNNN" of the event names the room, and the room lives in a stage folder beside the
## event directory in a normal dump (Evd/ next to St1/).
func _attach_room(root: Node3D, evd_path: String, opts: Dictionary = {}) -> Dictionary:
	var room_name := _room_name(evd_path.get_file())
	if room_name == "":
		_error("event %s: no rNNN in the name, no room added" % evd_path.get_file())
		return {}
	var found := _find_room(evd_path.get_base_dir(), room_name)
	if found == "":
		_error("event %s: room %s.das not found beside %s — the characters stand in empty space" % [
				evd_path.get_file(), room_name, evd_path.get_base_dir()])
		return {}
	var stage: Dictionary = SL.load_stage(found)
	if not stage.get("ok", false):
		_error("room %s could not be read: %s" % [found, stage.get("error", "")])
		return {}
	# the same defaults the room import uses: the debug rooms need the neutral fill, and the
	# script models, lights, fog, etc models and collision are separate choices there
	var build := {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": bool(opts.get("lights", true)),
			"light_shadows": bool(opts.get("light_shadows", false)),
			"fog": bool(opts.get("fog", false)), "etc": false,
			"collision": false, "block": -1}
	var res: Dictionary = RS.build(stage, build)
	if not res.get("ok", false):
		_error("room %s could not be built: %s" % [found, res.get("error", "")])
		return {}
	var rn: Node3D = res["root"]
	rn.name = "Room_%s" % room_name
	root.add_child(rn)
	return {"room": room_name, "path": found, "placed": int(res.stats.placed),
			"triangles": int(res.stats.triangles)}


## "r100s03.evd" -> "r100".
static func _room_name(file: String) -> String:
	var b := file.get_basename()
	var i := b.find("s", 1)
	var head := b if i < 0 else b.substr(0, i)
	if head.length() < 2 or not head.begins_with("r"):
		return ""
	return head


## Looks for <room>.das next to the event, in the St* folders beside it, and a few folders up:
## that covers both re4data/{Evd,St1} and a flat dump where the stage folders sit one level up.
## A dump kept outside the imported folder is named by the project setting
## re4_importer/game_root (Project > Project Settings > re4_importer/game_root, or the same name
## in the dialog), and that folder is searched first.
func _find_room(start: String, room: String) -> String:
	var want := room + ".das"
	var roots: Array = []
	var preset := String(ProjectSettings.get_setting("re4_importer/game_root", ""))
	if preset != "":
		roots.append(preset)
	roots.append(start)
	for base in roots:
		var d := String(base)
		for _i in 4:
			var direct := d.path_join(want)
			if FileAccess.file_exists(direct):
				return direct
			var da := DirAccess.open(d)
			if da != null:
				for sub in da.get_directories():
					if not sub.to_lower().begins_with("st"):
						continue
					var p := d.path_join(sub).path_join(want)
					if FileAccess.file_exists(p):
						return p
			var up := d.get_base_dir()
			if up == d or up.is_empty():
				break
			d = up
	return ""


func _import_model(path: String, opts: Dictionary) -> void:
	var c: Dictionary = P.open_container(path)
	if not c.get("ok", false):
		_error("The archive could not be read: %s" % c.get("error", ""))
		return
	var pick: Dictionary = opts.get("bin", {})
	var bin: PackedByteArray = pick.get("data", PackedByteArray())
	var bin_index: int = int(pick.get("index", -1))
	if bin.is_empty():
		for e in c.entries:
			if e.tag == "BIN":
				bin = e.data
				bin_index = int(e.index)
				break
	if bin.is_empty():
		_error("No BIN in %s" % path.get_file())
		return
	var m: Dictionary = MB.parse(bin)
	if not m.ok:
		_error("The model could not be parsed: %s" % m.error)
		return
	var stem: String = path.get_file().get_basename()
	var tpl: PackedByteArray = palette_data(c.entries, stem, bin_index)
	var texs: Array = []
	if bool(opts.get("textures", true)) and not tpl.is_empty():
		texs = TP.palette_textures(tpl)
	if bool(opts.get("all_models", false)):
		var all: Dictionary = build_all_models(_bins, c.entries, stem, bool(opts.get("textures", true)))
		if not all.get("ok", false):
			_error("No readable BIN in %s" % path.get_file())
			return
		var all_root: Node3D = all["root"]
		_own(all_root, all_root)
		var out_all := _save(all_root, _out_dir(path), "%s_all" % stem)
		all_root.free()
		print("RE4: %d models from %s -> %s (%d triangles, no motions)" % [
				int(all["models"]), path.get_file(), out_all, int(all["triangles"])])
		_open(out_all)
		return
	if bool(opts.get("animations", true)):
		# the skeleton is built one bone per Parts record (Re4Character.build: mesh.heads), and a
		# motion's joints address those bones, so that count is what filters the archive's motions
		var motions: Array = model_motions(path, (m.get("heads", []) as Array).size())
		var r: Dictionary = build_rig(m, texs, motions, "Model_%s" % stem)
		if not r.get("ok", false):
			_error("The rig could not be built: %s" % r.get("error", ""))
			return
		var root: Node3D = r["root"]
		_own(root, root)
		var out := _save(root, _out_dir(path), "%s_bin%d" % [stem, bin_index])
		root.free()
		print("RE4: model %s BIN %d -> %s (%d parts, %d triangles, %d bones, %d animations%s)" % [
				path.get_file(), bin_index, out, m.parts.size(), MB.triangle_count(m),
				int(r["bones"]), int(r["animations"]),
				"" if motions.is_empty() else ", " + String(r["names"])])
		_open(out)
		return
	var mi := MeshInstance3D.new()
	mi.name = "BIN%d" % bin_index
	mi.mesh = MB.to_array_mesh(m, {"textures": texs})
	var plain := Node3D.new()
	plain.name = "Model_%s" % stem
	plain.add_child(mi)
	_own(plain, plain)
	var out2 := _save(plain, _out_dir(path), "%s_bin%d" % [stem, bin_index])
	plain.free()
	print("RE4: model %s BIN %d -> %s (%d parts, %d triangles)" % [
			path.get_file(), bin_index, out2, m.parts.size(), MB.triangle_count(m)])
	_open(out2)


## Every BIN of the archive as one scene. Each model keeps its own materials and is laid out on a
## grid so the archive can be looked over at a glance; the node is named after its record, which is
## the same number the model list shows. Motions are left out on purpose: an archive carries the
## motions of the whole family, and copying a 267-clip library onto every model would give a scene
## the editor cannot open.
static func build_all_models(bins: Array, entries: Array, stem: String, textures: bool = true) -> Dictionary:
	var root := Node3D.new()
	root.name = "All_%s" % stem
	var cols := 6
	var placed := 0
	var tris := 0
	var paired := 0
	for entry in bins:
		var m: Dictionary = MB.parse(entry["data"])
		if not m.get("ok", false):
			continue
		var idx := int(entry["index"])
		var texs: Array = []
		if textures:
			var tpl: PackedByteArray = palette_data(entries, stem, idx)
			if not tpl.is_empty():
				texs = TP.palette_textures(tpl)
				paired += 1
		var mi := MeshInstance3D.new()
		mi.name = "BIN_%d" % idx
		mi.mesh = MB.to_array_mesh(m, {"textures": texs})
		mi.position = Vector3(float(placed % cols) * 2.5, 0.0, float(placed / cols) * 2.5)
		root.add_child(mi)
		placed += 1
		tris += MB.triangle_count(m)
	return {"ok": placed > 0, "root": root, "models": placed, "triangles": tris, "paired": paired}


## The game never picks "the archive's first palette": a model is PL_ARC_PTR(arc, N) and its palette
## is PL_ARC_PTR(arc, M), two record numbers that belong together (include/global.h:23 is the macro).
## For the player those numbers are spelled out in src/game/pl_leon.cpp — (4,5) for the body,
## (0xA,5), (0xD,5) and (0x10,5) for its variants, (8,7), (6,7), (9,7) and (0xB,7) for the heads,
## (0xE,0xF) for one more pair. Their table starts four slots before the first record our reader
## lists, so file entry = game index - 4; with that one shift all thirteen land on a BIN and a TPL,
## and no other shift does. Enemy archives keep no such table (em10's w->mot[] indexes something
## else entirely), but there each palette sits right behind its model: BIN n, TPL n+1.
const ARC_PAIRS := {
	"pl00": {0: 1, 2: 3, 4: 3, 5: 3, 6: 1, 7: 3, 9: 1, 10: 11, 12: 1},
}


## Record number of the palette that belongs to this model, or -1 when the archive gives it none.
static func palette_index(entries: Array, arch: String, bin_index: int) -> int:
	var known: Dictionary = ARC_PAIRS.get(arch, {})
	if known.has(bin_index):
		return int(known[bin_index])
	var tags := {}
	for e in entries:
		tags[int(e.index)] = String(e.tag)
	if String(tags.get(bin_index + 1, "")) == "TPL":
		return bin_index + 1
	var best := -1
	for i in tags.keys():
		if String(tags[i]) == "TPL" and int(i) < bin_index and int(i) > best:
			best = int(i)
	return best


## The palette bytes for this model, by its record number: the whole reason a shared "first TPL"
## painted two props and left the other 118 white.
static func palette_data(entries: Array, arch: String, bin_index: int) -> PackedByteArray:
	var i := palette_index(entries, arch, bin_index)
	if i < 0:
		return PackedByteArray()
	for e in entries:
		if int(e.index) == i:
			return e.data
	return PackedByteArray()


## Every motion the model's own folder offers: MOT entries of the archive and loose .mot files
## beside the .drs and in a `motion` subfolder (a .mot and an event's cut .fcv are the same kind of
## motion file, so both count). An archive keeps no names for them (a .drs holds a
## record table only), so a MOT entry is named after its number the way the arc headers do it
## (EM3B_MOT_007 -> entry 7), and a file after its own name.
static func model_motions(path: String, bones: int = 0) -> Array:
	var out: Array = []
	var c: Dictionary = P.open_container(path)
	if c.get("ok", false):
		for e in c.entries:
			# the container tags a motion "FCV"; tools/arc_names.py in the game repo is what maps that
			# name to MOT (TYPE = {'FCV': 'MOT', ...}), and a .drs keeps no names of its own, so the
			# entry is named after its number the way the arc headers do it (EM10_MOT_01C).
			var tag := String(e.tag)
			if tag != "FCV" and tag != "MOT":
				continue
			_add_motion(out, "mot_%03X" % int(e.index), e.data, bones)
	var dir: String = path.get_base_dir()
	for d in [dir, dir.path_join("motion")]:
		var da := DirAccess.open(d)
		if da == null:
			continue
		for f in da.get_files():
			# a motion is the same structure whether the game calls the file .mot or the event
			# keeps it as a cut motion under event/r100/s03/em1000/em1000_s03_001.fcv
			var e := f.get_extension().to_lower()
			if e != "mot" and e != "fcv":
				continue
			var fh := FileAccess.open(d.path_join(f), FileAccess.READ)
			if fh == null:
				continue
			_add_motion(out, f.get_basename(), fh.get_buffer(fh.get_length()), bones)
			fh.close()
	return out


static func _add_motion(out: Array, nm: String, data: PackedByteArray, bones: int = 0) -> void:
	var fm = FM.parse(data)
	# a camera motion has no parts to drive, and an empty one would give an animation with no tracks
	if fm == null or not fm.ok or fm.is_empty or fm.is_camera:
		return
	# an archive holds the motions of every model of its family (em10.drs: 277 of them, for the whole
	# village set), so a motion naming a part this model does not have cannot drive it and is left out
	if bones > 0:
		for j in fm.joints:
			if int(j.get("parts", 0)) >= bones:
				return
	for mo in out:
		if String(mo["name"]) == nm:
			return
	out.append({"name": nm, "motion": fm})


## The model as a rig: skeleton out of the Parts records, mesh skinned to it, and one Animation per
## motion in a single AnimationPlayer. Animation names are the motions' own, so the first one is
## left as autoplay and the rest are picked in the Animation panel.
static func build_rig(m: Dictionary, texs: Array, motions: Array, char_name: String) -> Dictionary:
	var res := {"ok": false, "error": "", "root": null, "bones": 0, "animations": 0, "names": ""}
	# The fringe and jacket solvers are keyed to Leon's own parts (65..85, 86..109); on a model
	# lifted out of an archive on its own they have nothing to hold, so they stay off here.
	var hair: bool = RC.use_hair
	var coat: bool = RC.use_coat
	var holster: bool = RC.use_holster
	RC.use_hair = false
	RC.use_coat = false
	RC.use_holster = false
	var r: Dictionary = RC.build(m, null, char_name, texs, {"animate": false})
	RC.use_hair = hair
	RC.use_coat = coat
	RC.use_holster = holster
	if not r.get("ok", false):
		res.error = String(r.get("error", ""))
		return res
	var root: Node3D = r["root"]
	var bones: int = int(r["bones"])
	res.bones = bones
	var names: Array = []
	if not motions.is_empty():
		var player := AnimationPlayer.new()
		player.name = "AnimationPlayer"
		root.add_child(player)
		var lib := AnimationLibrary.new()
		for mo in motions:
			var anim: Animation = RC.animation(mo["motion"], String(mo["name"]), bones)
			if anim == null:
				continue
			lib.add_animation(StringName(mo["name"]), anim)
			names.append(String(mo["name"]))
		if not names.is_empty():
			player.add_animation_library(StringName("re4"), lib)
			# no autoplay: an archive is a family (em10.drs holds 277 motions of the whole village set —
			# tools/motion/refs.py lists them per set-up function: Keeper, R222Dragon, Barrel, Gondola),
			# so the first clip is not this model's. Auto-playing one threw the Ganado's arms into
			# spikes in the render; the scene opens on the rest pose and the clips are picked by hand.
	res.animations = names.size()
	res.names = ", ".join(names)
	res.root = root
	res.ok = true
	return res


# ---------------------------------------------------------------------------------------------
# scene plumbing
# ---------------------------------------------------------------------------------------------

## Everything from one archive goes into its own folder: res://imported/pl06/pl06_bin0.tscn.
func _out_dir(path: String) -> String:
	return "%s/%s" % [OUT_DIR, path.get_file().get_basename()]


func _save(root: Node, dir_path: String, file_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var path := "%s/%s.tscn" % [dir_path, file_name]
	var scene := PackedScene.new()
	var err := scene.pack(root)
	if err != OK:
		_error("The scene could not be packed: %d" % err)
		return path
	err = ResourceSaver.save(scene, path)
	if err != OK:
		_error("Could not save %s: %d" % [path, err])
	return path


func _open(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	EditorInterface.open_scene_from_path(path)


## PackedScene only keeps nodes whose owner is the scene root.
func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		_own(c, root)


func _find_anim(node: Node) -> AnimationPlayer:
	for c in node.get_children():
		if c is AnimationPlayer:
			return c
		var hit := _find_anim(c)
		if hit != null:
			return hit
	return null


func _error(text: String) -> void:
	push_error("RE4: %s" % text)
