"
I check how entities of every kind die: one `die` message, after which the model forgets the entity at once.

## Responsibility:

- Check that agents, links, networks and aggregates die with `die`, and that cells cannot.
- Check that a death is immediate: the populations answered by the model no longer contain the dead entity, even inside a loop over them.
- Check what a dying container releases, and what survives it.

## Collaborators:

- `CMMockModel`: the model with a fixed grid that holds the entities.
- `CMMockCow`, `CMMockRoad`, `CMMockStreet` and `CMMockAggregate`: one entity of each kind.

## Public API and Key Messages

- Run me like any test case, for example from the Test Runner.

```
CMDeathTest run: #testDeadAgentIsForgottenAtOnce
```

## Internal Representation

- `model`: inherited from `CMTestObject`, a fresh `CMMockModel` initialised with `initFixed` in `setUp`.
"
Class {
	#name : 'CMDeathTest',
	#superclass : 'CMTestObject',
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'helpers' }
CMDeathTest >> actionsRefusedBy: aDictionaryOfBlocks [
	"Run each block and answer, under the same key, the action named by the CMDeadEntityError it raised, or 'nothing raised'"

	^ aDictionaryOfBlocks collect: [ :each |
			  [
				  each value.
				  'nothing raised' ]
				  on: CMDeadEntityError
				  do: [ :error | error action ] ]
]

{ #category : 'helpers' }
CMDeathTest >> assertDies: anEntity [
	"Kill anEntity and check that it is dead and that its population forgot it at once"

	anEntity die.

	self assert: anEntity isDead.
	self deny:
		((model entitiesOfClass: anEntity class) identityIncludes: anEntity)
]

{ #category : 'helpers' }
CMDeathTest >> newAggregateOn: aCollectionOfCells [

	^ model createAggregate: CMMockAggregate from: aCollectionOfCells
]

{ #category : 'helpers' }
CMDeathTest >> newCow [

	^ model newEntity: CMMockCow locatedAt: (model cellAt: 1 at: 1)
]

{ #category : 'helpers' }
CMDeathTest >> newRoad [

	^ model
		  newEntity: CMMockRoad
		  from: (model cellAt: 1 at: 1)
		  to: (model cellAt: 1 at: 2)
]

{ #category : 'tests - containers' }
CMDeathTest >> testAgentsOnADeadAggregateLeaveTheGridAlive [

	| aggregate cow |
	aggregate := self newAggregateOn: { (model cellAt: 1 at: 1) }.
	cow := model newEntity: CMMockCow locatedAt: aggregate.

	aggregate die.

	self deny: cow isSituated.
	self deny: cow isDead.
	self assert:
		((model entitiesOfClass: CMMockCow) identityIncludes: cow)
]

{ #category : 'tests - dying' }
CMDeathTest >> testCellCannotDie [

	| cell |
	cell := model cellAt: 2 at: 2.

	self
		should: [ cell die ]
		raise: Error
		whoseDescriptionIncludes: 'cannot die'
		description: 'A cell must refuse to die'.
	self deny: cell isDead.
	self assert:
		((model entitiesOfClass: cell class) identityIncludes: cell)
]

{ #category : 'tests - containers' }
CMDeathTest >> testCreatingANewGridReleasesTheOldCells [

	| cow aggregate |
	cow := self newCow.
	aggregate := self newAggregateOn: { (model cellAt: 2 at: 2) }.

	model
		createGridNumberOfRows: 2
		numberOfColumns: 2
		neighbourhood: 4
		closed: true.

	self deny: cow isSituated.
	self deny: cow isDead.
	self assertEmpty: aggregate components
]

{ #category : 'tests - dead entities' }
CMDeathTest >> testDeadAgentCannotEnterACell [

	| cow cell |
	cell := model cellAt: 2 at: 2.
	cow := self newCow.
	cow die.
	self
		assert: (self actionsRefusedBy: (Dictionary new
					  at: #moveTo: put: [ cow moveTo: cell ];
					  at: #enterCell: put: [ cow enterCell: cell ];
					  at: #randomJump put: [ cow randomJump ];
					  yourself))
		equals: (Dictionary new
				 at: #moveTo: put: 'enter a cell';
				 at: #enterCell: put: 'enter a cell';
				 at: #randomJump put: 'enter a cell';
				 yourself).
	self deny: cow isSituated.
	self assertEmpty: (cell occupantsOfClass: CMMockCow)
]

{ #category : 'tests - dying' }
CMDeathTest >> testDeadAgentIsForgottenAtOnce [

	self assertDies: self newCow
]

{ #category : 'tests - containers' }
CMDeathTest >> testDeadAgentLeavesItsCellAndItsLinksDie [

	| cow cell road |
	cow := self newCow.
	cell := cow cell.
	road := model
		        newEntity: CMMockRoad
		        from: cow
		        to: (model cellAt: 2 at: 2).

	cow die.

	self deny: cow isSituated.
	self assertEmpty: (cell occupantsOfClass: CMMockCow).
	self assert: road isDead.
	self assertEmpty: (model entitiesOfClass: CMMockRoad)
]

{ #category : 'tests - containers' }
CMDeathTest >> testDeadAggregateReleasesItsCells [

	| cell aggregate |
	cell := model cellAt: 1 at: 1.
	aggregate := self newAggregateOn: { cell }.

	aggregate die.

	self deny: (cell aggregates includes: aggregate).
	self deny: cell isDead.
	self assert:
		((model entitiesOfClass: cell class) identityIncludes: cell)
]

{ #category : 'tests - dead entities' }
CMDeathTest >> testDeadEntityStaysReadable [

	| cow id aggregate |
	cow := model newEntity: CMMockCow.
	id := cow id.
	aggregate := self newAggregateOn: {
			             (model cellAt: 1 at: 1).
			             (model cellAt: 1 at: 2) }.
	cow die.
	aggregate die.
	self assert: cow id equals: id.
	self assert: cow positionInCell equals: 0.5 @ 0.5.
	self assertEmpty: aggregate theOccupants.
	self assert: aggregate getBorders size equals: 2
]

{ #category : 'tests - containers' }
CMDeathTest >> testDeadLinkLeavesItsEndsAndNetworks [

	| road street |
	road := self newRoad.
	street := model newEntity: CMMockStreet.
	street add: road.

	road die.

	self assertEmpty: (model cellAt: 1 at: 1) links.
	self assertEmpty: (model cellAt: 1 at: 2) links.
	self assertEmpty: street members.
	self deny: street isDead
]

{ #category : 'tests - containers' }
CMDeathTest >> testDeadNetworkReleasesItsMembersAndLeavesItsNetworks [

	| road street city |
	road := self newRoad.
	street := model newEntity: CMMockStreet.
	city := model newEntity: CMMockCity.
	street add: road.
	city add: street.

	street die.

	self assertEmpty: road networks.
	self deny: road isDead.
	self assertEmpty: city members.
	self deny: city isDead
]

{ #category : 'tests - dying' }
CMDeathTest >> testDyingTwiceRaises [

	| cow |
	cow := self newCow.
	cow die.
	self
		should: [ cow die ]
		raise: CMDeadEntityError
		withExceptionDo: [ :error |
			self
				assert: error messageText
				equals: cow printString , ' cannot die' ]
]

{ #category : 'tests - containers' }
CMDeathTest >> testEnclosingAggregateDropsADeadAggregate [

	| inner outer |
	inner := self newAggregateOn: { (model cellAt: 1 at: 1) }.
	outer := self newAggregateOn: { inner }.

	inner die.

	self deny: (outer components includes: inner).
	self deny: outer isDead
]

{ #category : 'tests - dying' }
CMDeathTest >> testEntitiesCanDieWhileLoopingOverTheirPopulation [

	5 timesRepeat: [ self newCow ].

	(model entitiesOfClass: CMMockCow) do: [ :each | each die ].

	self assertEmpty: (model entitiesOfClass: CMMockCow)
]

{ #category : 'tests - containers' }
CMDeathTest >> testMergedAggregateDies [

	| kept merged cell |
	cell := model cellAt: 1 at: 2.
	kept := self newAggregateOn: { (model cellAt: 1 at: 1) }.
	merged := self newAggregateOn: { cell }.

	kept mergeWith: merged.

	self assert: merged isDead.
	self deny:
		((model entitiesOfClass: CMMockAggregate) identityIncludes: merged).
	self assert: (kept components includes: cell).
	self assert: (cell aggregates includes: kept).
	self deny: (cell aggregates includes: merged)
]

{ #category : 'tests - dying' }
CMDeathTest >> testPopulationIsASnapshot [

	| cows size |
	cows := model entitiesOfClass: CMMockCow.
	size := cows size.

	self newCow.

	self assert: cows size equals: size.
	self assert: (model entitiesOfClass: CMMockCow) size equals: size + 1
]
