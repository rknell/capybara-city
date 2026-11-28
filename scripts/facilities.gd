extends RefCounted

const HOME := "Home"
const GROCERY := "Grocery store"
const SCHOOL := "School"
const POLICE := "Police station"
const MAKEUP := "Makeup shop"
const MAKEUP_CHAIR := "Salon chair"
const EXAM_TABLE := "Exam table"
const OUTDOORS := "Outdoor space"
const TYPES := {
	HOME: {"fixtures":["Bed","Fridge"], "furniture":["Table","Chair","Salon chair","Mirror"]},
	GROCERY: {"fixtures":["Grocery shelf","Fridge","Register","Trolley return"], "uniform":6, "role":"Grocer"},
	"Clothes shop": {"finish":["Rose floor","Cream wall"], "fixtures":["Clothes rack","Fitting mirror"], "uniform":7, "role":"Shop assistant",
		"activity":"Try on clothes", "needs":["Boredom","Hygiene"]},
	"Café": {"finish":["Ivory floor","Sage wall"], "fixtures":["Coffee counter","Café table"], "uniform":12, "role":"Barista",
		"activity":"Have a café meal", "needs":["Friendship","Hunger"]},
	"Restaurant": {"finish":["Cocoa floor","Cream wall"], "fixtures":["Range","Dining table"], "uniform":8, "role":"Chef",
		"activity":"Dine at the restaurant", "needs":["Friendship","Hunger"]},
	SCHOOL: {"finish":["Honey floor","Sky wall"], "fixtures":["Teacher desk","Student desk"], "uniform":9, "role":"Teacher",
		"activity":"Attend class", "needs":["Boredom","Friendship"]},
	POLICE: {"finish":["Slate floor","Ivory wall"], "fixtures":["Dispatch desk","Evidence locker"], "uniform":4, "extra":3, "role":"Police officer"},
	"Gym": {"finish":["Lilac floor","Mint wall"], "fixtures":["Weights rack","Exercise mat"], "uniform":10, "role":"Trainer",
		"activity":"Work out", "needs":["Fitness"]},
	"Doctor": {"finish":["Tile floor","Ivory wall"], "fixtures":["Waiting chair",EXAM_TABLE], "uniform":3, "extra":2, "role":"Doctor",
		"activity":"Get a check-up", "needs":["Health"]},
	MAKEUP: {"finish":["Rose floor","Cream wall"], "fixtures":["Mirror",MAKEUP_CHAIR], "uniform":7, "role":"Makeup artist",
		"activity":"Get makeup and skin care", "needs":["Beauty","Skin care"]},
}
const APPLIANCES := ["Coffee counter","Range","Evidence locker","Weights rack"]
const FURNITURE := ["Clothes rack","Fitting mirror","Café table","Dining table","Teacher desk","Student desk",
	"Dispatch desk","Exercise mat","Waiting chair",EXAM_TABLE]
const FIXTURES := APPLIANCES + FURNITURE
const PUPIL_UNIFORM := 11
