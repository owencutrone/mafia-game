class_name RideTalk
extends RefCounted
## Car chatter for ride-along trips (you are the passenger). Lines are ["d"|"y", text]: driver or you.

const CAB := [
	["d", "Twenty years driving, and nobody ever tips the horn."],
	["d", "My ex-wife says I talk too much. She also took the dog."],
	["y", "Eyes on the road."],
	["d", "The road is fine. The road and I have an understanding."],
]
const FRIEND := {
	"tony": [["d", "You eat today, kid?"], ["y", "Nonna's soup."], ["d", "Soup is a plan."], ["d", "Seatbelt. Don't tell your mother I said that."]],
	"paulie": [["d", "My knee says rain."], ["y", "It's sunny."], ["d", "The knee is never wrong. The sky is late."]],
	"donna": [["d", "Count the money. Then count it again."], ["y", "Yes, ma'am."], ["d", "Good. Don't call me ma'am."]],
}

static func lines(driver: String, game: Node) -> Array:
	if driver != "" and FRIEND.has(driver):
		return FRIEND[driver]
	return CAB
