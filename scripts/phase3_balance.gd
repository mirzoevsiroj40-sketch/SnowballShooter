extends RefCounted

## All Phase 3 round, economy, buy, chat, vote, and kick numbers live here.

const MODE_ROUNDS := "rounds"
const WINS_DEFAULT := 7
const WINS_CHOICES := [5, 7, 10]
const ROUND_TIME := 105.0
const BUY_TIME := 10.0
const ROUND_END_TIME := 5.0
const MAP_VOTE_TIME := 15.0
const KICK_BAN_SECONDS := 300.0

const MONEY_START := 800
const MONEY_KILL := 300
const MONEY_WIN := 3250
const MONEY_LOSS := 1400
const MONEY_LOSS_STEP := 500
const MONEY_LOSS_MAX := 3400
const MONEY_MAX := 16000

const CHAT_MAX_LEN := 100
const CHAT_RATE_COUNT := 4
const CHAT_RATE_WINDOW := 6.0

const SLOW_SECONDS := 2.0
const SLOW_FACTOR := 0.55
const SPLASH_RADIUS := 1.6
const WALL_SECONDS := 8.0
const WALL_SIZE := Vector3(2.4, 1.6, 0.45)
const BOOTS_SPEED := 1.10
const QUICK_COOLDOWN := 0.70
const SPAWN_FREEZE_Z := 5.0

const QUICK_MESSAGES := ["Привет!", "Вперёд!", "Прикройте!", "Спасибо!", "Отлично!"]

const ITEMS := [
	{"id": "vest", "name": "Жилет", "price": 650, "charges": 1, "icon": "Ж", "desc": "Держит одно попадание"},
	{"id": "quick", "name": "Быстрая рука", "price": 1000, "charges": 1, "icon": "Б", "desc": "Бросок быстрее на 30%"},
	{"id": "ice", "name": "Ледяной снежок", "price": 400, "charges": 3, "icon": "Л", "desc": "Замедляет цель на 2 с"},
	{"id": "big", "name": "Большой снежок", "price": 800, "charges": 2, "icon": "С", "desc": "Небольшой радиус удара"},
	{"id": "wall", "name": "Снежная стена", "price": 500, "charges": 1, "icon": "С", "desc": "Временное укрытие"},
	{"id": "boots", "name": "Ботинки", "price": 700, "charges": 1, "icon": "Б", "desc": "Скорость выше на 10%"},
]


static func item(item_id: String) -> Dictionary:
	for row in ITEMS:
		if String(row.id) == item_id:
			return row
	return {}


static func clamp_wins(value: int) -> int:
	if WINS_CHOICES.has(value):
		return value
	return WINS_DEFAULT


static func loss_reward(consecutive_losses: int) -> int:
	var streak := maxi(consecutive_losses, 1)
	return mini(MONEY_LOSS + (streak - 1) * MONEY_LOSS_STEP, MONEY_LOSS_MAX)


static func clamp_money(value: int) -> int:
	return clampi(value, 0, MONEY_MAX)
