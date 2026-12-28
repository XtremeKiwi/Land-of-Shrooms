class_name PassivePickup
extends UpgradePickup
## A passive item lying in a room.


func get_collection(body: Node3D) -> CollectionComponent:
	return Component.find(body, PassiveHolderComponent)
