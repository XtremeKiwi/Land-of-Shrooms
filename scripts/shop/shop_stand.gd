class_name ShopStand
extends StaticBody3D
## Shows one thing for sale. The player buys it with the interact key.

signal sold
signal refused

## Where the goods stand, and where they go when bought: in front of the stand.
const DISPLAY_HEIGHT := 0.95
const DELIVERY_DISTANCE := 1.3

var interact_text := ""

var _goods: Node3D = null
var _price := 0

@onready var price_label: Label3D = $PriceLabel


## Puts something on the stand. Works with items and pickups.
func offer(goods: Node3D, goods_name: String, price: int) -> void:
	_goods = goods
	_price = price
	interact_text = "Buy %s (%d gold)" % [goods_name, price]
	price_label.text = "%d gold" % price
	add_child(goods)
	goods.position = Vector3.UP * DISPLAY_HEIGHT
	_set_available(false)
	add_to_group(InteractComponent.GROUP)


func interact(user: Node3D) -> void:
	var wallet: WalletComponent = Component.find(user, WalletComponent)
	if wallet == null or not wallet.spend(_price):
		refused.emit()
		Sounds.play(Sounds.DENIED)
		return
	remove_from_group(InteractComponent.GROUP)
	price_label.text = "Sold"
	_goods.reparent(get_parent())
	_goods.global_position = global_position + global_basis.z * DELIVERY_DISTANCE
	_set_available(true)
	sold.emit()


## Goods on a stand are frozen, so nobody can pick them up without paying.
func _set_available(is_available: bool) -> void:
	_goods.process_mode = Node.PROCESS_MODE_INHERIT if is_available else Node.PROCESS_MODE_DISABLED
	if _goods is Item:
		if is_available:
			_goods.add_to_group(Item.GROUP)
		else:
			_goods.remove_from_group(Item.GROUP)
