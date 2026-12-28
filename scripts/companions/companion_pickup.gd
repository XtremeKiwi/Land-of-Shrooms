class_name CompanionPickup
extends UpgradePickup
## A companion waiting for a leader.


func get_collection(body: Node3D) -> CollectionComponent:
	return Component.find(body, CompanionHolderComponent)
