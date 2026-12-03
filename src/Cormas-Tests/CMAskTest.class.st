"
I check how turns are given to entities by the `ask…` messages of `TCMAsking`.

## Responsibility:

- Check the order of the turns: random for `askAll:`, kept for `askInOrder:`, a single one for `askOneOf:`.
- Check that an entity that is dead, or does not satisfy the condition, when its turn comes gets no turn.
- Check who can be asked: the model can ask a class or a collection, an entity only a collection.

## Collaborators:

- `CMMockModel`: the model that asks, with a fixed random seed.
- `CMMockCow` and `CMMockGoat`: the entities that get the turns.

## Public API and Key Messages

- Run me like any test case, for example from the Test Runner.

```
CMAskTest run: #testAskAllGivesTurnsInRandomOrder
```

## Internal Representation

- `cows`: an `Array` of five living cows, in creation order.
- `visited`: the entities that got a turn, in the order of their turns.
"
Class {
	#name : 'CMAskTest',
	#superclass : 'CMTestObject',
	#instVars : [
		'cows',
		'visited'
	],
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'helpers' }
CMAskTest >> resetRandomSeed [

	model simulationContext randomSeed: 42
]

{ #category : 'running' }
CMAskTest >> setUp [

	super setUp.
	model := self newTestModel.
	model initEmpty.
	cows := ((1 to: 5) collect: [ :i | model newEntity: CMMockCow ])
		        asArray.
	visited := OrderedCollection new.
	self resetRandomSeed
]

{ #category : 'tests - who can be asked' }
CMAskTest >> testASetCanBeAsked [

	model askAll: cows asSet toDo: [ :each | visited add: each ].

	self assert: visited size equals: 5.
	self assert: visited asSet equals: cows asSet
]

{ #category : 'tests - conditions' }
CMAskTest >> testAskAllChecksTheConditionAtEachTurn [

	model
		askAll: cows
		satisfying: [ :each | visited size < 2 ]
		toDo: [ :each | visited add: each ].

	self assert: visited size equals: 2
]

{ #category : 'tests - order' }
CMAskTest >> testAskAllGivesTurnsInRandomOrder [

	| expected |
	expected := (model shuffled: cows) asArray.
	self resetRandomSeed.

	model askAll: CMMockCow toDo: [ :each | visited add: each ].

	self deny: expected equals: cows.
	self assert: visited asArray equals: expected
]

{ #category : 'tests - turns' }
CMAskTest >> testAskAllSkipsEntitiesThatDieBeforeTheirTurn [

	model askAll: cows toDo: [ :each |
			visited add: each.
			(cows copyWithout: each) do: #die ].

	self assert: visited size equals: 1
]

{ #category : 'tests - conditions' }
CMAskTest >> testAskInOrderChecksTheConditionAtEachTurn [

	model
		askInOrder: cows
		satisfying: [ :each | visited size < 2 ]
		toDo: [ :each | visited add: each ].

	self assert: visited asArray equals: (cows first: 2)
]

{ #category : 'tests - order' }
CMAskTest >> testAskInOrderKeepsTheOrderOfTheCollection [

	model askInOrder: cows reversed toDo: [ :each | visited add: each ].

	self assert: visited asArray equals: cows reversed
]

{ #category : 'tests - order' }
CMAskTest >> testAskInOrderOfAClassFollowsTheCreationOrder [

	model askInOrder: CMMockCow toDo: [ :each | visited add: each ].

	self assert: visited asArray equals: cows
]

{ #category : 'tests - turns' }
CMAskTest >> testAskInOrderSkipsEntitiesThatDieBeforeTheirTurn [

	model askInOrder: cows toDo: [ :each |
			visited add: each.
			each == cows first ifTrue: [ cows second die ] ].

	self assert: visited asArray equals: {
			cows first.
			cows third.
			cows fourth.
			cows fifth }
]

{ #category : 'tests - conditions' }
CMAskTest >> testAskOneOfGivesNoTurnWhenNobodySatisfiesTheCondition [

	model
		askOneOf: cows
		satisfying: [ :each | false ]
		toDo: [ :each | visited add: each ].

	self assertEmpty: visited
]

{ #category : 'tests - order' }
CMAskTest >> testAskOneOfGivesOneTurnAtRandom [

	| expected |
	expected := (1 to: 10) collect: [ :i |
		            model selectRandomlyFrom: cows ].
	self resetRandomSeed.

	10 timesRepeat: [
		model askOneOf: CMMockCow toDo: [ :each | visited add: each ] ].

	self assert: visited asArray equals: expected asArray
]

{ #category : 'tests - turns' }
CMAskTest >> testAskOneOfNeverPicksTheDead [

	(cows first: 4) do: #die.

	10 timesRepeat: [
		model askOneOf: cows toDo: [ :each | visited add: each ] ].

	self assert: visited size equals: 10.
	self assert: visited asSet equals: { cows last } asSet
]

{ #category : 'tests - conditions' }
CMAskTest >> testAskOneOfPicksAmongThoseSatisfyingTheCondition [

	10 timesRepeat: [
			model
				askOneOf: cows
				satisfying: [ :each | each == cows third ]
				toDo: [ :each | visited add: each ] ].

	self assert: visited size equals: 10.
	self assert: visited asSet equals: { cows third } asSet
]

{ #category : 'tests - who can be asked' }
CMAskTest >> testAskingAClassAlsoAsksItsSubclasses [

	| goat |
	goat := model newEntity: CMMockGoat.

	model askAll: CMMockAnimal toDo: [ :each | visited add: each ].

	self assert: visited size equals: 6.
	self assert: (visited includes: goat)
]

{ #category : 'tests - cellular automata' }
CMAskTest >> testAsynchronousStepUpdatesEachCellOnceInRandomOrder [

	| statesBefore nextNumber |
	model cells do: [ :each | each initDead ].
	self resetRandomSeed.
	model shuffled: model cells.
	nextNumber := model random.
	self resetRandomSeed.

	model stepAsynchronously.

	self assert: (model cells allSatisfy: [ :each | each isAliveCell ]).
	self assert: model random equals: nextNumber
]

{ #category : 'tests - turns' }
CMAskTest >> testCollectionCanChangeWhileItsEntitiesGetTurns [

	| herd |
	herd := cows asOrderedCollection.

	model askInOrder: herd toDo: [ :each |
			visited add: each.
			herd remove: each ].

	self assert: visited asArray equals: cows
]

{ #category : 'tests - conditions' }
CMAskTest >> testConditionIsNotCheckedForTheDead [

	cows first die.

	model
		askInOrder: cows
		satisfying: [ :each |
				visited add: each.
				true ]
		toDo: [ :each |  ].

	self assert: visited asArray equals: cows allButFirst
]

{ #category : 'tests - turns' }
CMAskTest >> testEntitiesBornDuringTheLoopGetNoTurn [

	model askInOrder: CMMockCow toDo: [ :each |
			visited add: each.
			model newEntity: CMMockCow ].

	self assert: visited asArray equals: cows
]

{ #category : 'tests - who can be asked' }
CMAskTest >> testEntityAsksACollectionWithTheGeneratorOfItsSimulation [

	| expected |
	expected := (model shuffled: cows) asArray.
	self resetRandomSeed.

	cows first askAll: cows toDo: [ :each | visited add: each ].

	self assert: visited asArray equals: expected
]

{ #category : 'tests - who can be asked' }
CMAskTest >> testEntityCannotAskAClass [

	self
		should: [
		cows first askAll: CMMockCow toDo: [ :each | visited add: each ] ]
		raise: MessageNotUnderstood
		whoseDescriptionIncludes: 'allEntitiesOfClass:'
		description: 'Only the model knows all the entities of a class'.
	self assertEmpty: visited
]

{ #category : 'tests - conditions' }
CMAskTest >> testSymbolsWorkAsConditionAndAction [

	cows second moveTo: model cells first.

	model askAll: CMMockCow satisfying: #isOnGrid toDo: #die.

	self
		assert: (cows select: [ :each | each isDead ])
		equals: { cows second }
]

{ #category : 'tests - cellular automata' }
CMAskTest >> testSynchronousStepDrawsNoRandomNumbers [

	| nextNumber |
	model cells do: [ :each | each initDead ].
	self resetRandomSeed.
	nextNumber := model random.
	self resetRandomSeed.

	model stepSynchronously.

	self assert: (model cells allSatisfy: [ :each | each isAliveCell ]).
	self assert: model random equals: nextNumber
]
