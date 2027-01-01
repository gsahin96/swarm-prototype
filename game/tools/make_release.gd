extends SceneTree
## Writes what the updater needs next to a finished exe: version.json and pieces.bin. All three files belong to a release.
## godot --headless --path . --script res://tools/make_release.gd -- build/SwarmPrototype.exe [version] [old exe]
## With an old exe it also says how much somebody who has that one will fetch.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var exe := args[0]
	var version := args[1] if args.size() > 1 and args[1] != "-" else Wire.version()
	var pieces := Pieces.of(exe)
	var f := FileAccess.open(exe, FileAccess.READ)
	var size := f.get_length()
	for one in pieces:                          # the sums of the packed files come from Godot: believe nothing
		f.seek(one[0])
		if Pieces.md5_of(f.get_buffer(one[1])) != one[2]:
			print("FAIL  a piece at %d is not what the pack says" % one[0])
			quit(1)
			return
	var folder := exe.get_base_dir()
	var list := FileAccess.open(folder.path_join("pieces.bin"), FileAccess.WRITE)
	list.store_buffer(Pieces.to_bytes(pieces))
	list.close()
	var told := {"version": version, "size": size, "sha256": FileAccess.get_sha256(exe)}
	var json := FileAccess.open(folder.path_join("version.json"), FileAccess.WRITE)
	json.store_string(JSON.stringify(told))
	json.close()
	var right: bool = Updater.read_version(FileAccess.get_file_as_bytes(folder.path_join("version.json"))).get("version", "") == version \
			and Pieces.from_bytes(FileAccess.get_file_as_bytes(folder.path_join("pieces.bin")), size).size() == pieces.size()
	print("%s %s, %d bytes, %d pieces" % ["release" if right else "FAIL ", version, size, pieces.size()])
	if args.size() > 2:
		var bytes := 0
		var plan := Pieces.plan(pieces, Pieces.of(args[2]))
		for part: Array in plan["fetch"]:
			bytes += part[1]
		print("from the old one: %d bytes in %d parts" % [bytes, plan["fetch"].size()])
	quit(0 if right else 1)
