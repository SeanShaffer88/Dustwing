extends RefCounted
## Original stylized wing profiles shared by the game model and picker.
const IDS: Array[String] = ["luna", "rosy_maple", "hawk_moth"]
const DEFAULT := "luna"
const FORMS := {
	"luna": {
		"name": "Luna", "caption": "Long tails", "body": Color("d2dcaa"),
		"base": Color("a7c68b"), "accent": Color("617b53"),
		"wing": [Vector2(0,-0.12),Vector2(0.31,-0.22),Vector2(0.46,-0.13),Vector2(0.36,0.035),Vector2(0.23,0.13),Vector2(0.23,0.27),Vector2(0.125,0.39),Vector2(0.14,0.22),Vector2(0.03,0.12)],
		"mark": [Vector2(0.18,-0.065),Vector2(0.25,-0.095),Vector2(0.28,-0.04),Vector2(0.22,0.001)],
	},
	"rosy_maple": {
		"name": "Maple", "caption": "Round wings", "body": Color("f9d593"),
		"base": Color("d67c9a"), "accent": Color("f4dda4"),
		"wing": [Vector2(0,-0.12),Vector2(0.22,-0.17),Vector2(0.34,-0.13),Vector2(0.4,-0.045),Vector2(0.40,0.065),Vector2(0.33,0.17),Vector2(0.20,0.20),Vector2(0.03,0.12)],
		"mark": [Vector2(0.04,-0.086),Vector2(0.18,-0.102),Vector2(0.32,-0.055),Vector2(0.31,0.045),Vector2(0.19,0.093),Vector2(0.05,0.06)],
	},
	"hawk_moth": {
		"name": "Hawk", "caption": "Swept wings", "body": Color("bfbeb4"),
		"base": Color("8a9bab"), "accent": Color("e6a15f"),
		"wing": [Vector2(0,-0.155),Vector2(0.28,-0.08),Vector2(0.47,0.1),Vector2(0.27,0.11),Vector2(0.18,0.23),Vector2(0.07,0.18),Vector2(0.035,0.1)],
		"mark": [Vector2(0.075,0.075),Vector2(0.23,0.091),Vector2(0.14,0.172),Vector2(0.083,0.148)],
	},
}

static func normalize(key: Variant) -> String:
	return key if key is String and key in IDS else DEFAULT
