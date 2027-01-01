@tool
extends RefCounted
## One palette for wool, lining and trim. Zero retains the maker's original
## colors. Saves store the choices by item, poses send only the worn slots.

enum { MEDIUM, SHORT, LONG }
enum { NORMAL, DAMAGED, PRISTINE }
const LENGTHS := ["Medium", "Short", "Long"]
const DAMAGED_THROUGH := 30
const PRISTINE_FROM := 90
const CONDITIONS := ["Normal", "Damaged", "Pristine"]
const DYES := ["Original", "Crimson", "Amber", "Moss", "Teal", "Indigo", "Plum", "Ivory", "Charcoal"]
const COLORS := [
	Color.TRANSPARENT, Color("992e33"), Color("c08333"), Color("536938"),
	Color("227276"), Color("39558d"), Color("773962"), Color("d9cdb0"), Color("33353d"),
]
# Six five-bit fields for fabric, two bits for the cut, then two bits per hand.
# Old poses have zeroes above the cut and render both hands as Normal.
const SHIFTS := {"Hat": 0, "Shirt": 5, "Gloves": 10, "Pants": 15, "Shoes": 20, "Cape": 25}
const LENGTH_SHIFT := 30
const MAIN_SHIFT := 32
const OFF_SHIFT := 34
const CLOTH_MASK := (1 << MAIN_SHIFT) - 1


static func condition(durability: int) -> int:
	if durability <= DAMAGED_THROUGH:
		return DAMAGED
	return PRISTINE if durability >= PRISTINE_FROM else NORMAL


# The hit that passes 30 points gets the old rating. Damaged gear stays usable.
static func adjusted_rating(full: int, grade: int) -> int:
	if grade != DAMAGED:
		return full
	return maxi(0, full - maxi(1, roundi(full * 0.25)))


static func finish(dye: int, durability: int) -> int:
	return dye + DYES.size() * condition(durability)


static func read(packet: int, slot: String) -> int:
	return (packet >> SHIFTS[slot]) & 31


static func grade(packet: int, slot: String) -> int:
	@warning_ignore("integer_division")
	return read(packet, slot) / DYES.size()


static func cut(packet: int) -> int:
	return (packet >> LENGTH_SHIFT) & 3


static func hand_grade(packet: int, off_hand: bool) -> int:
	return (packet >> (OFF_SHIFT if off_hand else MAIN_SHIFT)) & 3


static func with_hand_grade(packet: int, off_hand: bool, grade: int) -> int:
	var shift := OFF_SHIFT if off_hand else MAIN_SHIFT
	return (packet & ~(3 << shift)) | (grade << shift)


static func valid(packet: int) -> bool:
	if packet >> (OFF_SHIFT + 2) != 0 or cut(packet) >= LENGTHS.size():
		return false
	if hand_grade(packet, false) >= CONDITIONS.size() or hand_grade(packet, true) >= CONDITIONS.size():
		return false
	for slot in SHIFTS:
		if read(packet, slot) >= DYES.size() * CONDITIONS.size():
			return false
	return true
