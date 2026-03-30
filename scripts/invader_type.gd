extends Resource
class_name InvaderType

@export var type_name: String = "basic"
@export var max_health: int = 1
@export var color_tint: Color = Color.GREEN
@export var shoot_cooldown: float = 0.5


static func create_basic() -> InvaderType:
	var type = InvaderType.new()
	type.type_name = "basic"
	type.max_health = 1
	type.shoot_cooldown = 0.5
	return type

static func create_type2() -> InvaderType:
	var type = InvaderType.new()
	type.type_name = "type2"
	type.max_health = 3  # More health than basic
	type.shoot_cooldown = 0.85
	return type
	
static func create_type3() -> InvaderType:
	var type = InvaderType.new()
	type.type_name = "type3"
	type.max_health = 2  # More health than basic
	type.shoot_cooldown = 0.3
	return type
