class_name CharacterData
extends Resource
## Vlastnosti a chování jedné postavy. Uložené v content/.

@export var id: StringName
## Jméno zvířete česky, anglicky je v texts/en.po. Ukáže se u něj, když ho kuřátko poprvé potká.
## Kdo ho nemá, zůstane bez jmenovky.
@export var name: String = ""
## Druh česky, na jmenovce je pod jménem. Anglicky je také v texts/en.po.
@export var kind: String = ""
@export var radius: float = 0.4
@export var walk_speed: float = 2.6
@export var hearing: float = 1.0
@export var energy_per_walking_second: float = 0.00467
@export var energy_per_dig: float = 0.02
@export var reactions: Array[ReactionData] = []
