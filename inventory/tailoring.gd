@tool
extends RefCounted
## One palette for wool, lining and trim. Zero retains the maker's original
## colors. Saves store the choices by item, poses send only the worn slots.

enum { MEDIUM, SHORT, LONG }
enum { NORMAL, DAMAGED, PRISTINE }
const LENGTHS := ["Medium", "Short", "Long"]
const CONDITIONS := ["Normal", "Damaged", "Pristine"]
const DYES := ["Original", "Crimson", "Amber", "Moss", "Teal", "Indigo", "Plum", "Ivory", "Charcoal"]
const COLORS := [
	Color.TRANSPARENT, Color("992e33"), Color("c08333"), Color("536938"),
	Color("227276"), Color("39558d"), Color("773962"), Color("d9cdb0"), Color("33353d"),
]
# Six five-bit fields (9 finishes x 3 conditions), then two bits for the cut and one for headgear visibility.
const SHIFTS := {"Hat": 0, "Shirt": 5, "Gloves": 10, "Pants": 15, "Shoes": 20, "Cape": 25}
const LENGTH_SHIFT := 30
const HIDE_HELMET := 1 << 32


static func condition(durability: int) -> int:
	if durability <= 30:
		return DAMAGED
	return PRISTINE if durability >= 90 else NORMAL


static func finish(dye: int, durability: int) -> int:
	return dye + DYES.size() * condition(durability)


static func read(packet: int, slot: String) -> int:
	return (packet >> SHIFTS[slot]) & 31


static func grade(packet: int, slot: String) -> int:
	@warning_ignore("integer_division")
	return read(packet, slot) / DYES.size()


static func cut(packet: int) -> int:
	return (packet >> LENGTH_SHIFT) & 3


static func valid(packet: int) -> bool:
	if packet < 0 or packet >> 33 or cut(packet) >= LENGTHS.size():
		return false
	for slot in SHIFTS:
		if read(packet, slot) >= DYES.size() * CONDITIONS.size():
			return false
	return true
