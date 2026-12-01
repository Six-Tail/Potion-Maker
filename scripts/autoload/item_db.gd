extends Node
## 아이템/레시피 데이터베이스.
## 아이콘(32x32) 파일이 있으면 icon 경로를, 아직 없으면 emoji 로 대체 표시한다.

const TYPE_MATERIAL := "재료"
const TYPE_POTION := "포션"
const TYPE_MISC := "기타"

const ITEMS := {
	# ---- 재료 ----
	"herb": {"name": "허브 잎", "type": TYPE_MATERIAL, "rarity": 1, "icon": "res://assets/items/herb.png", "emoji": "🌿",
		"desc": "공방 뒤뜰에서 자라는 향긋한 잎. 거의 모든 물약의 기본 재료다.", "source": "뒤뜰 채집"},
	"water": {"name": "맑은 샘물", "type": TYPE_MATERIAL, "rarity": 1, "emoji": "💧",
		"desc": "숲속 샘에서 길어 온 깨끗한 물. 재료의 성질을 부드럽게 섞어 준다.", "source": "숲속 샘"},
	"mushroom": {"name": "빨간 버섯", "type": TYPE_MATERIAL, "rarity": 2, "emoji": "🍄",
		"desc": "그늘진 나무 밑동에서 자란다. 잘못 쓰면 배가 아프다.", "source": "그늘진 숲"},
	"flower": {"name": "달빛 꽃", "type": TYPE_MATERIAL, "rarity": 2, "emoji": "🌸",
		"desc": "달이 뜬 밤에만 피는 꽃. 마음을 차분하게 해 준다.", "source": "언덕 꽃밭"},
	"honey": {"name": "황금 꿀", "type": TYPE_MATERIAL, "rarity": 2, "emoji": "🍯",
		"desc": "들꽃에서 모은 달콤한 꿀. 쓴 맛을 덮어 준다.", "source": "벌집"},
	"ember": {"name": "불씨 가루", "type": TYPE_MATERIAL, "rarity": 3, "emoji": "🔥",
		"desc": "꺼지지 않는 화로에서 긁어 낸 가루. 손이 따뜻해진다.", "source": "공방 화로"},
	"feather": {"name": "바람 깃털", "type": TYPE_MATERIAL, "rarity": 3, "emoji": "🪶",
		"desc": "바람을 타는 새의 깃털. 몸을 가볍게 만든다.", "source": "절벽 둥지"},
	"crystal": {"name": "마력 결정", "type": TYPE_MATERIAL, "rarity": 4, "emoji": "💎",
		"desc": "마력이 굳어 생긴 결정. 물약의 효과를 크게 끌어올린다.", "source": "깊은 동굴"},
	"star": {"name": "별 조각", "type": TYPE_MATERIAL, "rarity": 5, "emoji": "⭐",
		"desc": "밤하늘에서 떨어진 조각. 아주 드물게 발견된다.", "source": "유성우가 내린 밤"},

	# ---- 포션 ----
	"potion_heal": {"name": "치유 물약", "type": TYPE_POTION, "rarity": 1, "emoji": "🧪",
		"desc": "작은 상처를 낫게 하는 기본 물약.", "effect": "체력 소량 회복"},
	"potion_calm": {"name": "평온의 물약", "type": TYPE_POTION, "rarity": 2, "emoji": "🫖",
		"desc": "한 모금이면 마음이 고요해진다.", "effect": "긴장 완화"},
	"potion_sweet": {"name": "꿀단지 물약", "type": TYPE_POTION, "rarity": 2, "emoji": "🍵",
		"desc": "달콤해서 아이들이 좋아하는 물약.", "effect": "기분 좋아짐"},
	"potion_warm": {"name": "온기의 물약", "type": TYPE_POTION, "rarity": 3, "emoji": "♨️",
		"desc": "추운 겨울밤의 필수품.", "effect": "추위 저항"},
	"potion_feather": {"name": "깃털 물약", "type": TYPE_POTION, "rarity": 3, "emoji": "🎈",
		"desc": "잠시 동안 몸이 깃털처럼 가벼워진다.", "effect": "낙하 속도 감소"},
	"potion_mana": {"name": "마나 물약", "type": TYPE_POTION, "rarity": 4, "emoji": "🔮",
		"desc": "고갈된 마력을 되살린다.", "effect": "마력 회복"},
	"potion_star": {"name": "별빛 엘릭서", "type": TYPE_POTION, "rarity": 5, "emoji": "✨",
		"desc": "전설로만 전해지던 물약.", "effect": "???"},
	"potion_mystery": {"name": "수상한 물약", "type": TYPE_POTION, "rarity": 1, "emoji": "🫧",
		"desc": "레시피에 없는 조합으로 만들어진 정체불명의 물약.", "effect": "알 수 없음"},
}

## inputs 는 정렬해서 비교하므로 넣는 순서와 무관하다.
const RECIPES := [
	{"inputs": ["herb", "herb", "water"], "output": "potion_heal", "time": 10.0},
	{"inputs": ["flower", "herb", "water"], "output": "potion_calm", "time": 20.0},
	{"inputs": ["honey", "herb", "flower"], "output": "potion_sweet", "time": 20.0},
	{"inputs": ["ember", "mushroom", "water"], "output": "potion_warm", "time": 30.0},
	{"inputs": ["feather", "feather", "herb"], "output": "potion_feather", "time": 30.0},
	{"inputs": ["crystal", "water", "flower"], "output": "potion_mana", "time": 45.0},
	{"inputs": ["star", "crystal", "honey"], "output": "potion_star", "time": 60.0},
]
const FALLBACK_RECIPE := {"inputs": [], "output": "potion_mystery", "time": 8.0}

const STARTING_INVENTORY := {
	"herb": 12, "water": 8, "mushroom": 4, "flower": 5, "honey": 3,
	"ember": 2, "feather": 3, "crystal": 1, "star": 1,
}

var _icon_cache := {}


func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


func item_name(id: String) -> String:
	return get_item(id).get("name", id)


func ids_of_type(type: String) -> Array[String]:
	var out: Array[String] = []
	for id in ITEMS:
		if ITEMS[id].type == type:
			out.append(id)
	return out


## 아이콘 텍스처. 아직 아트가 없는 아이템은 null (emoji 로 대체 표시).
func icon_of(id: String) -> Texture2D:
	if _icon_cache.has(id):
		return _icon_cache[id]
	var path: String = get_item(id).get("icon", "res://assets/items/%s.png" % id)
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_icon_cache[id] = tex
	return tex


func emoji_of(id: String) -> String:
	return get_item(id).get("emoji", "?")


func rarity_stars(id: String) -> String:
	var r: int = get_item(id).get("rarity", 1)
	return "★".repeat(r) + "☆".repeat(5 - r)


func find_recipe(inputs: Array) -> Dictionary:
	var key := inputs.duplicate()
	key.sort()
	for r in RECIPES:
		var want: Array = r.inputs.duplicate()
		want.sort()
		if want == key:
			return r
	return FALLBACK_RECIPE


func recipes_using(material_id: String) -> Array:
	return RECIPES.filter(func(r): return material_id in r.inputs)


func recipe_for(potion_id: String) -> Dictionary:
	for r in RECIPES:
		if r.output == potion_id:
			return r
	return {}


func describe_inputs(inputs: Array) -> String:
	return " + ".join(inputs.map(func(i): return item_name(i)))
