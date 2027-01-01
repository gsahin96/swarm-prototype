class_name Pieces
extends RefCounted
## Cuts a finished game (one exe with the pack inside) into pieces, so that an update only has to fetch those that are
## new: most of the engine, pictures and sounds are the same from one version to the next and are copied from the game
## that is already there. Used by the updater and, for the list that goes out with a release, by tools/make_release.gd.
##
## A piece is [offset, size, md5]. Stretches of zeros are left out. Lists may come from the net: lengths are checked first.

const BLOCK := 65536                ## whatever lies outside the packed files is cut into pieces of this size
const RECORD := 24                  ## offset, size (4 bytes each) and md5 (16)
const JOIN := 32768                 ## two pieces to fetch this close together are fetched in one go
const PART := 4194304               ## and never more than this at once
const MAGIC := 0x43504447           ## "GDPC"


## All pieces of the file, in order. Empty when it cannot be read.
static func of(path: String) -> Array[Array]:
	var out: Array[Array] = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var at := 0
	for one in _packed(f):
		if one[0] >= at:
			_cut(f, at, one[0], out)
			out.append(one)
			at = one[0] + one[1]
	_cut(f, at, f.get_length(), out)
	return out


## Where every file of the pack lies and its md5, which Godot has written there itself. Empty if there is no pack at the
## end or it is of a kind we do not know; then the whole file is cut into blocks.
static func _packed(f: FileAccess) -> Array[Array]:
	var none: Array[Array] = []
	var whole := f.get_length()
	if whole < 200:
		return none
	f.seek(whole - 12)
	var size := f.get_64()
	if f.get_32() != MAGIC or size < 112 or size > whole - 12:
		return none
	var start := whole - 12 - size
	f.seek(start)
	if f.get_32() != MAGIC or not f.get_32() in [3, 4]:
		return none
	f.seek(start + 24)
	var base := start + f.get_64()
	var list := f.get_64()
	if list < 40 or list > size - 4:
		return none
	f.seek(start + list)
	var out: Array[Array] = []
	for n in f.get_32():
		var long := f.get_32()
		if long > 4096 or f.get_position() + long + 36 > whole:
			return none
		f.seek(f.get_position() + long)
		var offset := base + f.get_64()
		var length := f.get_64()
		var md5 := f.get_buffer(16)
		f.get_32()
		if offset < start or length < 0 or offset + length > whole:
			return none
		if length > 0:
			out.append([offset, length, md5.hex_encode()])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


static func _cut(f: FileAccess, from: int, to: int, out: Array[Array]) -> void:
	while from < to:
		f.seek(from)
		var b := f.get_buffer(mini(BLOCK, to - from))
		if b.is_empty():
			return
		if b.count(0) < b.size():
			out.append([from, b.size(), md5_of(b)])
		from += b.size()


static func md5_of(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish().hex_encode()


static func to_bytes(pieces: Array[Array]) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(pieces.size() * 8)
	var out := PackedByteArray()
	for i in pieces.size():
		b.encode_u32(i * 8, pieces[i][0])
		b.encode_u32(i * 8 + 4, pieces[i][1])
		out.append_array(b.slice(i * 8, i * 8 + 8))
		out.append_array((pieces[i][2] as String).hex_decode())
	return out


## Empty when it is not a list for a file of `size` bytes.
static func from_bytes(b: PackedByteArray, size: int) -> Array[Array]:
	var out: Array[Array] = []
	if b.size() % RECORD != 0:
		return out
	var end := 0
	for at in range(0, b.size(), RECORD):
		var offset := b.decode_u32(at)
		var length := b.decode_u32(at + 4)
		if offset < end or length == 0 or offset + length > size:
			return [] as Array[Array]
		out.append([offset, length, b.slice(at + 8, at + RECORD).hex_encode()])
		end = offset + length
	return out


## How to make the file with the pieces `want` next to one with the pieces `have`:
## "copy" = [[where to, where from, size], ...], "fetch" = [[offset, size], ...].
static func plan(want: Array[Array], have: Array[Array]) -> Dictionary:
	var here := {}
	for one in have:
		here["%s %d" % [one[2], one[1]]] = one[0]
	var copy: Array[Array] = []
	var lack: Array[Array] = []
	for one in want:
		var from: int = here.get("%s %d" % [one[2], one[1]], -1)
		if from >= 0:
			copy.append([one[0], from, one[1]])
		elif not lack.is_empty() and one[0] - (lack[-1][0] + lack[-1][1]) <= JOIN:
			lack[-1][1] = one[0] + one[1] - lack[-1][0]
		else:
			lack.append([one[0], one[1]])
	return {"copy": copy, "fetch": parts(lack)}


static func parts(stretches: Array[Array]) -> Array[Array]:
	var out: Array[Array] = []
	for one in stretches:
		var at: int = one[0]
		var end: int = at + one[1]
		while at < end:
			out.append([at, mini(PART, end - at)])
			at += PART
	return out


## Begins the new file: `size` zeros, and on them whatever the old one already has.
static func begin(path: String, size: int, old: String, copy: Array) -> bool:
	var to := FileAccess.open(path, FileAccess.WRITE)
	var from := FileAccess.open(old, FileAccess.READ)
	if to == null or from == null or to.resize(size) != OK:
		return false
	for one: Array in copy:
		from.seek(one[1])
		to.seek(one[0])
		var left: int = one[2]
		while left > 0:
			var b := from.get_buffer(mini(left, PART))
			if b.is_empty() or not to.store_buffer(b):
				return false
			left -= b.size()
	return true
