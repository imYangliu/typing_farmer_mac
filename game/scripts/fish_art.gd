class_name FishArt
extends RefCounted
const Art = preload("res://scripts/village_art.gd")
const SHEET = preload("res://assets/storybook/creek-fish.png")

static func texture(index: int) -> AtlasTexture:
	return Art.texture(index, SHEET)

static func picture(index: int, height: int) -> TextureRect:
	return Art.picture(texture(index), height, height)
