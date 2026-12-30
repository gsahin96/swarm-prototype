class_name PlayerCommand
extends RefCounted
## Everything one player asks for in one tick. In co-op this is what a client sends.

var move := Vector2.ZERO        ## world xz, length 0..1
var aim := Vector2.ZERO         ## world xz point under the cursor
var auto_aim := true            ## missiles pick their own target; the meteor always uses `aim`
var cast := false               ## E
var ultimate := false           ## R
var pick := 0                   ## card chosen while everybody levels up, 1 to 3, 0 = still thinking
var gone := false               ## lost connection; set by the host
