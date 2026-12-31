class_name Wire
extends RefCounted
## Message kinds and the byte layout of commands. Everything read here may come from a stranger,
## so lengths are always checked first.

enum { HELLO, REFUSED, ROSTER, HERO, START, INPUT, FRAMES, CHECK, STATE, LOBBY, PERKS }
## What somebody in the room is doing between two runs.
enum Seat { CHOOSING, READY, REPORT, SMITH }

const COMMAND_BYTES := 9
const AIM_SCALE := 400.0            ## 2.5 mm steps
const NAME_MAX := 14


## Two different builds must not play together: their rules may differ.
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


static func protocol() -> int:
	return hash("swarm " + version()) & 0xFFFF


static func put_command(c: PlayerCommand, seq: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(COMMAND_BYTES)
	var move := c.move.limit_length(1.0)
	b.encode_s8(0, roundi(move.x * 127.0))
	b.encode_s8(1, roundi(move.y * 127.0))
	b.encode_s16(2, clampi(roundi(c.aim.x * AIM_SCALE), -32000, 32000))
	b.encode_s16(4, clampi(roundi(c.aim.y * AIM_SCALE), -32000, 32000))
	b[6] = int(c.auto_aim) | int(c.cast) << 1 | int(c.ultimate) << 2 | (c.pick & 3) << 3 | int(c.gone) << 5 | (c.pick >> 2 & 1) << 6
	b.encode_u16(7, seq & 0xFFFF)
	return b


static func get_command(b: PackedByteArray, at: int) -> PlayerCommand:
	var c := PlayerCommand.new()
	c.move = Vector2(b.decode_s8(at) / 127.0, b.decode_s8(at + 1) / 127.0)
	c.aim = Vector2(b.decode_s16(at + 2) / AIM_SCALE, b.decode_s16(at + 4) / AIM_SCALE)
	var f := b[at + 6]
	c.auto_aim = f & 1 != 0
	c.cast = f & 2 != 0
	c.ultimate = f & 4 != 0
	c.pick = (f >> 3 & 3) | (f >> 6 & 1) << 2
	c.gone = f & 32 != 0
	return c


static func seq_of(b: PackedByteArray, at: int) -> int:
	return b.decode_u16(at + 7)


## Text from a stranger. Broken bytes give nothing at all; the engine would write a line into the log for each of them.
static func read_text(b: PackedByteArray) -> String:
	var i := 0
	while i < b.size():
		var c := b[i]
		var more := 0 if c < 0x80 else (1 if c >= 0xC2 and c < 0xE0 else (2 if c >= 0xE0 and c < 0xF0 else (3 if c >= 0xF0 and c < 0xF5 else -1)))
		if c == 0 or more < 0 or i + more >= b.size():
			return ""
		for k in more:
			if b[i + 1 + k] & 0xC0 != 0x80:
				return ""
		if more == 2 and ((c == 0xE0 and b[i + 1] < 0xA0) or (c == 0xED and b[i + 1] > 0x9F)):
			return ""                    # written too long, or half of a pair
		if more == 3 and ((c == 0xF0 and b[i + 1] < 0x90) or (c == 0xF4 and b[i + 1] > 0x8F)):
			return ""
		i += more + 1
	return b.get_string_from_utf8()


static func clean_name(text: String) -> String:
	var out := ""
	for ch in text.strip_edges():
		if ch.unicode_at(0) >= 32 and out.length() < NAME_MAX:
			out += ch
	return out if out != "" else "Oyuncu"


## Message with a plain value inside. Only used from the host to players.
static func pack(kind: int, value: Variant) -> PackedByteArray:
	var b := PackedByteArray([kind])
	b.append_array(var_to_bytes(value))
	return b


static func unpack(b: PackedByteArray) -> Variant:
	return bytes_to_var(b.slice(1)) if b.size() > 4 else null
