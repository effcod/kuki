class_name ChickData
extends CharacterData
## Kuřátko, za které se hraje. Jak těžká hra je, na něm nezáleží, viz DifficultyData.

## Ikona plného srdíčka.
@export var heart: StringName = &"heart_rainbow"
## S jakou náročností se za něj hrálo, než si ji hráč mohl vybrat. Platí jen pro uložené hry
## do verze 10, které ji v sobě nemají.
@export var old_difficulty: StringName = &"easy"


## S jakou náročností se uložená hra tohohle kuřátka hraje.
func difficulty_in(saved: SaveData) -> StringName:
	return old_difficulty if saved.difficulty.is_empty() else saved.difficulty
