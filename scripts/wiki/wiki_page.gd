class_name WikiPage
extends Resource
## A page that is written by hand, for things that cannot describe themselves.

@export var title := "Page"
@export_multiline var text := ""
## What the picture shows. Can be empty.
@export var scene: PackedScene
