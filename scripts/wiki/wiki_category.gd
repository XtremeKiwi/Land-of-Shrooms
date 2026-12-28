class_name WikiCategory
extends Resource
## A group of pages in the wiki. To add something to it, add its scene to one of the lists in the
## Inspector. Everything in the loot pools gets a page by itself.

@export var title := "Category"
## Creatures. They tell their own name, description and numbers.
@export var creatures: Array[PackedScene] = []
@export var pools: Array[LootPool] = []
@export var pages: Array[WikiPage] = []
