"
I give turns to entities. A turn is the moment when an entity acts: `self askAll: Sheep toDo: #step` gives one turn to each sheep, in random order. An entity that is dead, or does not satisfy the condition, when its turn comes gets no turn.

## Responsibility:

- Give turns to all the entities in random order, to all of them in a given order, or to one of them at random.
- Skip the entities that die before their turn, so a loop can kill entities, including those that still wait for their turn.
- Give no turn to the entities born during the loop: those that get a turn are known when it starts.

## Collaborators:

- `CMModel` and `CMEntity`: they use me. The model can ask a class or a collection. An entity can only ask a collection it has been given, because only the model knows all the entities of a class.
- `TCMRandom`: my users also use it. It draws the random order and the random entity from the generator of the simulation, so a run can be replayed from its seed.
- `Class` and `Collection`: they answer the entities to ask with `entitiesAskedBy:`.

## Public API and Key Messages

- `askAll:toDo:` and `askAll:satisfying:toDo:` give each entity a turn, in random order.
- `askInOrder:toDo:` and `askInOrder:satisfying:toDo:` give each entity a turn, in the order of the collection, or of creation for a class.
- `askOneOf:toDo:` and `askOneOf:satisfying:toDo:` give a turn to one entity picked at random, or to none if there is none to pick.

The action and the condition are blocks with one argument or symbols.

```
self askAll: Sheep toDo: #step.
self askAll: Sheep satisfying: [ :sheep | sheep energy > 10 ] toDo: #reproduce.
self askInOrder: self cells toDo: #growGrass
```

### Implementation Points

`askAll:` and `askInOrder:` check the condition at the turn of each entity, not when the loop starts, because earlier turns may change the answer. `do:` on a collection is plain iteration, not a turn.
"
Trait {
	#name : 'TCMAsking',
	#category : 'Cormas-Core-Traits',
	#package : 'Cormas-Core',
	#tag : 'Traits'
}

{ #category : 'asking' }
TCMAsking >> askAll: aClassOrCollection satisfying: aCondition toDo: aBlock [

	<api>
	<argument: #aClassOrCollection type: #Object description:
	'The entities to ask: a collection or, if the model is asking, an entity class (its subclasses included)'>
	<argument: #aCondition type: #BlockClosure description:
	'Whether an entity gets its turn: a block with one argument or a symbol'>
	<argument: #aBlock type: #BlockClosure description:
	'What each entity does in its turn: a block with one argument or a symbol'>
	<doc:
	'Give a turn, in random order, to each entity that satisfies the condition. The condition is checked when the turn of the entity comes, so it sees what the earlier turns changed. An entity that is dead by then gets no turn.'>
	<example:
	'self askAll: Sheep satisfying: [ :sheep | sheep energy > 10 ] toDo: #reproduce'>
	<seeAlso: #( askAll:toDo: askInOrder:satisfying:toDo:
	   askOneOf:satisfying:toDo: )>
	self
		giveTurnsTo:
		(self shuffled: (aClassOrCollection entitiesAskedBy: self))
		satisfying: aCondition
		toDo: aBlock
]

{ #category : 'asking' }
TCMAsking >> askAll: aClassOrCollection toDo: aBlock [

	<api>
	<argument: #aClassOrCollection type: #Object description:
	'The entities to ask: a collection or, if the model is asking, an entity class (its subclasses included)'>
	<argument: #aBlock type: #BlockClosure description:
	'What each entity does in its turn: a block with one argument or a symbol'>
	<doc:
	'Give each entity a turn, in random order. An entity that is dead when its turn comes gets no turn, and neither do the entities born during the loop.

Only the model can ask a class. An entity can ask a collection it has been given.'>
	<example: 'self askAll: Sheep toDo: #step'>
	<example:
	'self askAll: self cell occupants toDo: [ :each | each flee ]'>
	<seeAlso:
	#( askAll:satisfying:toDo: askInOrder:toDo: askOneOf:toDo: )>
	self
		askAll: aClassOrCollection
		satisfying: [ :each | true ]
		toDo: aBlock
]

{ #category : 'asking' }
TCMAsking >> askInOrder: aClassOrCollection satisfying: aCondition toDo: aBlock [

	<api>
	<argument: #aClassOrCollection type: #Object description:
	'The entities to ask: a collection or, if the model is asking, an entity class (its subclasses included)'>
	<argument: #aCondition type: #BlockClosure description:
	'Whether an entity gets its turn: a block with one argument or a symbol'>
	<argument: #aBlock type: #BlockClosure description:
	'What each entity does in its turn: a block with one argument or a symbol'>
	<doc:
	'Give a turn, in the order of the collection, to each entity that satisfies the condition. The condition is checked when the turn of the entity comes, so it sees what the earlier turns changed. An entity that is dead by then gets no turn.'>
	<example:
	'self askInOrder: self queue satisfying: [ :each | self stock > 0 ] toDo: #buy'>
	<seeAlso:
	#( askInOrder:toDo: askAll:satisfying:toDo: askOneOf:satisfying:toDo: )>
	self
		giveTurnsTo: (aClassOrCollection entitiesAskedBy: self)
		satisfying: aCondition
		toDo: aBlock
]

{ #category : 'asking' }
TCMAsking >> askInOrder: aClassOrCollection toDo: aBlock [

	<api>
	<argument: #aClassOrCollection type: #Object description:
	'The entities to ask: a collection or, if the model is asking, an entity class (its subclasses included)'>
	<argument: #aBlock type: #BlockClosure description:
	'What each entity does in its turn: a block with one argument or a symbol'>
	<doc:
	'Give each entity a turn, in the order of the collection. The entities of a class are in the order of their creation, one subclass after the other. An entity that is dead when its turn comes gets no turn, and neither do the entities born during the loop.

Use it when the order matters. Otherwise prefer askAll:toDo:, which favours nobody.'>
	<example:
	'self askInOrder: (self @@ Farmer sorted: #age descending) toDo: #chooseWater'>
	<seeAlso:
	#( askInOrder:satisfying:toDo: askAll:toDo: askOneOf:toDo: )>
	self
		askInOrder: aClassOrCollection
		satisfying: [ :each | true ]
		toDo: aBlock
]

{ #category : 'asking' }
TCMAsking >> askOneOf: aClassOrCollection satisfying: aCondition toDo: aBlock [

	<api>
	<argument: #aClassOrCollection type: #Object description:
	'The entities to pick from: a collection or, if the model is asking, an entity class (its subclasses included)'>
	<argument: #aCondition type: #BlockClosure description:
	'Whether an entity can be picked: a block with one argument or a symbol'>
	<argument: #aBlock type: #BlockClosure description:
	'What the entity does in its turn: a block with one argument or a symbol'>
	<doc:
	'Give a turn to one entity picked at random among the living ones that satisfy the condition. If there is none, nobody gets a turn.'>
	<example:
	'self askOneOf: self cell occupants satisfying: [ :each | each energy < 5 ] toDo: #die'>
	<seeAlso:
	#( askOneOf:toDo: askAll:satisfying:toDo: askInOrder:satisfying:toDo: )>
	| candidates |
	candidates := (aClassOrCollection entitiesAskedBy: self) select: [
		              :each |
		              self canGiveTurnTo: each satisfying: aCondition ].
	candidates ifEmpty: [ ^ self ].
	aBlock value: (self selectRandomlyFrom: candidates)
]

{ #category : 'asking' }
TCMAsking >> askOneOf: aClassOrCollection toDo: aBlock [

	<api>
	<argument: #aClassOrCollection type: #Object description:
	'The entities to pick from: a collection or, if the model is asking, an entity class (its subclasses included)'>
	<argument: #aBlock type: #BlockClosure description:
	'What the entity does in its turn: a block with one argument or a symbol'>
	<doc:
	'Give a turn to one living entity picked at random. If there is none, nobody gets a turn.'>
	<example: 'self askOneOf: Person toDo: #becomeInfected'>
	<seeAlso: #( askOneOf:satisfying:toDo: askAll:toDo: askInOrder:toDo:
	   selectRandomlyFrom: )>
	self
		askOneOf: aClassOrCollection
		satisfying: [ :each | true ]
		toDo: aBlock
]

{ #category : 'private - asking' }
TCMAsking >> canGiveTurnTo: anEntity satisfying: aCondition [
	"Private, used only by the ask messages. The rule they all share: the dead get no turn, and the condition is never asked about them"

	^ anEntity isDead not and: [ aCondition value: anEntity ]
]

{ #category : 'private - asking' }
TCMAsking >> giveTurnsTo: anArray satisfying: aCondition toDo: aBlock [
	"Private, used only by the ask messages. Whether an entity gets its turn is decided when the turn comes, because the earlier turns may have killed or changed it"

	anArray do: [ :each |
			(self canGiveTurnTo: each satisfying: aCondition) ifTrue: [
				aBlock value: each ] ]
]
