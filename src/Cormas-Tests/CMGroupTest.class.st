"
I test `CMGroup`, the answer of the Cormas queries: a snapshot of living entities whose loops skip the members that die before their turn.
"
Class {
	#name : 'CMGroupTest',
	#superclass : 'CMTestObject',
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'helpers' }
CMGroupTest >> newCow [

	^ model newEntity: CMMockCow locatedAt: (model cellAt: 1 at: 1)
]

{ #category : 'tests' }
CMGroupTest >> testAsArrayAndAsOrderedCollectionAreRecords [

	| cows array ordered |
	self newCow.
	cows := model entitiesOfClass: CMMockCow.
	array := cows asArray.
	ordered := cows asOrderedCollection.

	array first die.

	self assert: array size equals: 2.
	self assert: ordered size equals: 2.
	self assert: cows asArray size equals: 1
]

{ #category : 'tests - methods reading groups' }
CMGroupTest >> testCellsInRectangleGoFromTheFirstCellToTheSecond [

	self
		assert: (model spaceModel
				 cellsInRectangleFrom: (model cellAt: 1 at: 2)
				 to: (model cellAt: 2 at: 1)) asArray
		equals: {
				(model cellAt: 1 at: 2).
				(model cellAt: 1 at: 1).
				(model cellAt: 2 at: 2).
				(model cellAt: 2 at: 1) }
]

{ #category : 'tests' }
CMGroupTest >> testCollectAnswersARecord [

	| cows collected |
	self newCow.
	cows := model entitiesOfClass: CMMockCow.
	collected := cows collect: [ :each | each ].

	cows anyOne die.

	self assert: collected size equals: 2
]

{ #category : 'tests - methods reading groups' }
CMGroupTest >> testColocatedEntitiesLeaveOutTheReceiver [

	| cow other |
	cow := self newCow.
	other := self newCow.

	self
		assert: (cow colocatedEntities: #CMMockCow) asArray
		equals: { other }
]

{ #category : 'tests' }
CMGroupTest >> testCopiesWithMoreMembersAreGroups [

	| cows newborn withNewborn concatenated |
	cows := model entitiesOfClass: CMMockCow.
	newborn := self newCow.
	withNewborn := cows copyWith: newborn.
	concatenated := cows , { newborn }.

	newborn die.

	self assert: withNewborn size equals: 1.
	self assert: concatenated size equals: 1
]

{ #category : 'tests - order' }
CMGroupTest >> testFirstAndLastAreLivingMembers [

	| cows |
	3 timesRepeat: [ self newCow ].
	cows := (model entitiesOfClass: CMMockCow) asArray.

	cows first die.
	cows last die.

	self
		assert: (model entitiesOfClass: CMMockCow) first
		identicalTo: cows second.
	self
		assert: (model entitiesOfClass: CMMockCow) last
		identicalTo: cows third
]

{ #category : 'tests' }
CMGroupTest >> testGroupCannotBeChanged [

	| cows newborn |
	cows := model entitiesOfClass: CMMockCow.
	newborn := self newCow.

	self should: [ cows add: newborn ] raise: Error.
	self should: [ cows remove: cows anyOne ] raise: Error.
	self assert: cows size equals: 1
]

{ #category : 'tests' }
CMGroupTest >> testGroupCountsOnlyTheLiving [

	| cows dead |
	self newCow.
	cows := model entitiesOfClass: CMMockCow.
	dead := cows anyOne.

	dead die.

	self assert: cows size equals: 1.
	self deny: (cows includes: dead).
	self deny: cows anyOne isDead.
	cows anyOne die.
	self assert: cows isEmpty
]

{ #category : 'tests - order' }
CMGroupTest >> testGroupEqualsAnArrayOfItsLivingMembers [

	| cows |
	self newCow.
	cows := (model entitiesOfClass: CMMockCow) asArray.

	cows first die.

	self assert: (model entitiesOfClass: CMMockCow) equals: { cows last }
]

{ #category : 'tests - order' }
CMGroupTest >> testIndexCountsOnlyTheLiving [

	| cows group |
	3 timesRepeat: [ self newCow ].
	group := model entitiesOfClass: CMMockCow.
	cows := group asArray.

	(cows at: 2) die.

	self assert: (group at: 2) identicalTo: (cows at: 3).
	self assert: (group indexOf: (cows at: 4)) equals: 3.
	self assert: group allButFirst asArray equals: {
			(cows at: 3).
			(cows at: 4) }
]

{ #category : 'tests - order' }
CMGroupTest >> testIndexedLoopNumbersTheLivingInOrder [

	| cows group indices |
	3 timesRepeat: [ self newCow ].
	group := model entitiesOfClass: CMMockCow.
	cows := group asArray.
	cows first die.
	indices := OrderedCollection new.

	group withIndexDo: [ :each :index | indices add: index -> each ].

	self assert: indices asArray equals: {
			(1 -> (cows at: 2)).
			(2 -> (cows at: 3)).
			(3 -> (cows at: 4)) }
]

{ #category : 'tests' }
CMGroupTest >> testLoopSkipsMembersThatDieBeforeTheirTurn [

	| cows visited |
	3 timesRepeat: [ self newCow ].
	cows := (model entitiesOfClass: CMMockCow) asArray.
	visited := OrderedCollection new.

	(model entitiesOfClass: CMMockCow) do: [ :each |
			visited add: each.
			cows last isDead ifFalse: [ cows last die ] ].

	self assert: visited asArray equals: cows allButLast
]

{ #category : 'tests - methods reading groups' }
CMGroupTest >> testNearestNeighborsLeaveOutTheirCentre [

	| cell nearest |
	cell := model cellAt: 2 at: 2.

	nearest := cell
		           nearestNeighborsVerifying: [ :each | true ]
		           withinRadius: 1.

	self deny: (nearest includes: cell).
	self assert: nearest size equals: cell neighbourhood size
]

{ #category : 'tests' }
CMGroupTest >> testOccupantAndNeighbourQueriesSkipTheDead [

	| cell observer |
	cell := model cellAt: 1 at: 1.
	observer := model
		            newEntity: CMMockCow
		            locatedAt: (model cellAt: 1 at: 2).
	{
		[ cell occupantsOfClass: CMMockCow ].
		[ cell occupantsOfClassNamed: #CMMockCow ].
		[ observer neighboursOfClass: CMMockCow ].
		[ observer neighboursOfClass: CMMockCow verifying: [ :each | true ] ].
		[ observer neighboursOfClass: CMMockCow withinRadius: 1 ].
		[
			observer
				neighboursOfClass: CMMockCow
				verifying: [ :each | true ]
				withinRadius: 1 ].
		[ observer nearestNeighboursOfClass: CMMockCow withinRadius: 1 ].
		[
			observer
				nearestNeighboursOfClass: CMMockCow
				verifying: [ :each | true ]
				withinRadius: 1 ] } do: [ :query |
			| cow answer |
			cow := self newCow.
			answer := query value.
			cow die.
			self deny: (answer includes: cow) ]
]

{ #category : 'tests' }
CMGroupTest >> testPopulationQueriesSkipTheDead [

	{
		[ model entitiesOfClass: CMMockCow ].
		[ model allEntitiesOfClass: CMMockAnimal ].
		[ model @@ CMMockCow ].
		[ model @@? CMMockCow ].
		[ model agents ].
		[ model entities ] } do: [ :query |
			| cow answer |
			cow := self newCow.
			answer := query value.
			cow die.
			self deny: (answer includes: cow) ]
]

{ #category : 'tests - order' }
CMGroupTest >> testReverseLoopSkipsMembersThatDieBeforeTheirTurn [

	| cows visited |
	3 timesRepeat: [ self newCow ].
	cows := (model entitiesOfClass: CMMockCow) asArray.
	visited := OrderedCollection new.

	(model entitiesOfClass: CMMockCow) reverseDo: [ :each |
			visited add: each.
			cows first isDead ifFalse: [ cows first die ] ].

	self assert: visited asArray equals: cows allButFirst reversed
]

{ #category : 'tests' }
CMGroupTest >> testSelectAndRejectAnswerGroups [

	| cows selected rejected |
	self newCow.
	cows := model entitiesOfClass: CMMockCow.
	selected := cows select: [ :each | true ].
	rejected := cows reject: [ :each | false ].

	cows anyOne die.

	self assert: selected size equals: 1.
	self assert: rejected size equals: 1
]

{ #category : 'tests' }
CMGroupTest >> testShuffledGroupIsAGroup [

	| cows shuffled |
	3 timesRepeat: [ self newCow ].
	cows := model entitiesOfClass: CMMockCow.
	shuffled := model @@? CMMockCow.

	cows anyOne die.

	self assert: shuffled size equals: 3.
	self assert: shuffled asSet equals: cows asSet
]

{ #category : 'tests' }
CMGroupTest >> testShuffledGroupSkipsTheDead [

	| cows shuffled |
	3 timesRepeat: [ self newCow ].
	cows := (model entitiesOfClass: CMMockCow) asArray.
	shuffled := model shuffled: model @@ CMMockCow.

	cows first die.

	self assert: shuffled size equals: 3.
	self deny: (shuffled includes: cows first)
]

{ #category : 'tests' }
CMGroupTest >> testSpaceQueriesAnswerGroups [
	"Cells cannot die, so these groups only matter for a uniform answer: select: answers a group, and nothing can be added"

	| cell |
	cell := model cellAt: 2 at: 2.
	{
		model cells.
		cell neighbourhood.
		cell neighbourhoodAndSelf.
		(cell neighbourhoodOfRadius: 1).
		(cell neighbourhoodOfRadius: 1 verifying: [ :each | true ]).
		(cell neighbourhoodOfRadius: 1 withoutAny: CMMockGoat) } do: [
		:answer | self assert: (answer isKindOf: CMGroup) ]
]

{ #category : 'tests - methods reading groups' }
CMGroupTest >> testWalkToMaxOfConstrainedByMovesToTheBestAllowedNeighbour [

	| cow expected |
	cow := self newCow.
	expected := (cow cell neighbourhood select: [ :each | each id < 6 ])
		            detectMax: [ :each | each id ].

	cow walkToMaxOf: #id constrainedBy: [ :each | each id < 6 ].

	self assert: cow cell identicalTo: expected
]
