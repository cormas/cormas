"
I test `CMLink` through a mock model: what can be linked, and what a link knows about its ends.
"
Class {
	#name : 'CMLinkTest',
	#superclass : 'CMTestObject',
	#category : 'Cormas-Tests-Model',
	#package : 'Cormas-Tests',
	#tag : 'Model'
}

{ #category : 'tests - all entities' }
CMLinkTest >> cells: aCollectionOfPoints [

	^ aCollectionOfPoints collect: [ :each |
		  model cellAt: each x at: each y ]
]

{ #category : 'tests - creating' }
CMLinkTest >> newCow [

	^ model newEntity: CMMockCow locatedAt: (model cellAt: 1 at: 1)
]

{ #category : 'tests - all entities' }
CMLinkTest >> road: aCell to: anotherCell [

	^ model newEntity: CMMockRoad from: aCell to: anotherCell
]

{ #category : 'tests - lifecycle' }
CMLinkTest >> roadsOfModel [

	^ model entitiesOfClass: CMMockRoad
]

{ #category : 'tests - all entities' }
CMLinkTest >> testAgentsCellsAndAggregatesCanBeConnectedTogether [

	| cow cell aggregate |
	cow := self newCow.
	cell := model cellAt: 2 at: 2.
	aggregate := model
		             createAggregate: CMMockAggregate
		             from: { (model cellAt: 3 at: 3) }.
	self road: cow to: cell.
	self road: cell to: aggregate.

	self assert: cow allDownstreamEntities asArray equals: {
			cell.
			aggregate }
]

{ #category : 'tests - all entities' }
CMLinkTest >> testAllLinkedEntitiesIgnoresDirection [

	| cells |
	cells := self cells: {
			         (1 @ 1).
			         (1 @ 2).
			         (1 @ 3).
			         (2 @ 3) }.
	self road: cells first to: cells second.
	self road: cells third to: cells second.
	self road: cells third to: cells fourth.

	self
		assert: cells first allDownstreamEntities asArray
		equals: { cells second }.
	self assert: cells first allLinkedEntities asArray equals: {
			cells second.
			cells third.
			cells fourth }
]

{ #category : 'tests - all entities' }
CMLinkTest >> testBranchesThatRejoinGiveEachEntityOnce [

	| cells |
	cells := self cells: {
			         (1 @ 1).
			         (1 @ 2).
			         (2 @ 1).
			         (2 @ 2) }.
	self road: cells first to: cells second.
	self road: cells first to: cells third.
	self road: cells second to: cells fourth.
	self road: cells third to: cells fourth.

	self assert: cells first allDownstreamEntities asArray equals: {
			cells second.
			cells third.
			cells fourth }
]

{ #category : 'tests - creating' }
CMLinkTest >> testCreatedLinkIsRegisteredInTheModel [

	| road |
	road := model
		        newEntity: CMMockRoad
		        from: (model cellAt: 1 at: 1)
		        to: (model cellAt: 1 at: 2).

	self assert: road cormasModel identicalTo: model.
	self
		assert: (model entitiesOfClass: CMMockRoad) asArray
		equals: { road }
]

{ #category : 'tests - creating' }
CMLinkTest >> testCreatedLinkKnowsItsEnds [

	| cellA cellB road |
	cellA := model cellAt: 1 at: 1.
	cellB := model cellAt: 1 at: 2.

	road := model newEntity: CMMockRoad from: cellA to: cellB.

	self assert: road class equals: CMMockRoad.
	self assert: road from identicalTo: cellA.
	self assert: road to identicalTo: cellB
]

{ #category : 'tests - lifecycle' }
CMLinkTest >> testCreatingANewGridRemovesLinksToTheOldCells [

	| agentRoad |
	agentRoad := model
		             newEntity: CMMockRoad
		             from: self newCow
		             to: (model newEntity: CMMockGoat).
	model
		newEntity: CMMockRoad
		from: (model cellAt: 1 at: 1)
		to: (model cellAt: 1 at: 2).

	model
		createGridNumberOfRows: 2
		numberOfColumns: 2
		neighbourhood: 4
		closed: true.

	self assert: self roadsOfModel asArray equals: { agentRoad }
]

{ #category : 'tests - all entities' }
CMLinkTest >> testCycleEndsAndExcludesTheReceiver [

	| cells |
	cells := self cells: {
			         (1 @ 1).
			         (1 @ 2).
			         (1 @ 3) }.
	self road: cells first to: cells second.
	self road: cells second to: cells third.
	self road: cells third to: cells first.

	self assert: cells first allDownstreamEntities asArray equals: {
			cells second.
			cells third }.
	self assert: cells first allUpstreamEntities asArray equals: {
			cells third.
			cells second }.
	self assert: cells first allLinkedEntities size equals: 2
]

{ #category : 'tests - lifecycle' }
CMLinkTest >> testDeadEndKillsAllItsLinksAndNoOthers [

	| cow cellA cellB other |
	cow := self newCow.
	cellA := model cellAt: 2 at: 2.
	cellB := model cellAt: 2 at: 3.
	model newEntity: CMMockRoad from: cow to: cellA.
	model newEntity: CMMockRoad from: cellB to: cow.
	other := model newEntity: CMMockRoad from: cellA to: cellB.

	cow die.

	self assert: self roadsOfModel asArray equals: { other }
]

{ #category : 'tests - all entities' }
CMLinkTest >> testDeadEntityBreaksThePath [

	| cow cellA cellB |
	cow := self newCow.
	cellA := model cellAt: 2 at: 2.
	cellB := model cellAt: 2 at: 3.
	self road: cellA to: cow.
	self road: cow to: cellB.

	cow die.

	self assertEmpty: cellA allDownstreamEntities
]

{ #category : 'tests - direct links' }
CMLinkTest >> testDeadLinkLeavesBothEnds [

	| cellA cellB road |
	cellA := model cellAt: 1 at: 1.
	cellB := model cellAt: 1 at: 2.
	road := model newEntity: CMMockRoad from: cellA to: cellB.

	road die.

	self assertEmpty: cellA links.
	self assertEmpty: cellB links
]

{ #category : 'tests - direct links' }
CMLinkTest >> testDirectedLinkIsOutgoingFromItsStartAndIncomingToItsEnd [

	| cellA cellB road |
	cellA := model cellAt: 1 at: 1.
	cellB := model cellAt: 1 at: 2.

	road := model newEntity: CMMockRoad from: cellA to: cellB.

	self assert: cellA links asArray equals: { road }.
	self assert: cellB links asArray equals: { road }.
	self assert: cellA outgoingLinks asArray equals: { road }.
	self assertEmpty: cellA incomingLinks.
	self assert: cellB incomingLinks asArray equals: { road }.
	self assertEmpty: cellB outgoingLinks
]

{ #category : 'tests - direct links' }
CMLinkTest >> testDirectionIsAskedEachTime [

	| cellA cellB highway |
	cellA := model cellAt: 1 at: 1.
	cellB := model cellAt: 1 at: 2.
	highway := model newEntity: CMMockHighway from: cellA to: cellB.
	self assertEmpty: cellB outgoingLinks.

	highway isOneWay: false.

	self assert: cellB outgoingLinks asArray equals: { highway }.
	self assert: cellA incomingLinks asArray equals: { highway }
]

{ #category : 'tests - all entities' }
CMLinkTest >> testDownstreamFollowsDirectionAllTheWay [

	| cells |
	cells := self cells: {
			         (1 @ 1).
			         (1 @ 2).
			         (1 @ 3).
			         (2 @ 3) }.
	self road: cells first to: cells second.
	self road: cells second to: cells third.
	self road: cells third to: cells fourth.

	self assert: cells first allDownstreamEntities asArray equals: {
			cells second.
			cells third.
			cells fourth }.
	self
		assert: cells third allDownstreamEntities asArray
		equals: { cells fourth }.
	self assertEmpty: cells fourth allDownstreamEntities
]

{ #category : 'tests - creating' }
CMLinkTest >> testEndCanBeOffTheGrid [

	| cow road |
	cow := model newEntity: CMMockCow.

	road := model
		        newEntity: CMMockRoad
		        from: cow
		        to: (model cellAt: 1 at: 1).

	self assert: road from identicalTo: cow
]

{ #category : 'tests - creating' }
CMLinkTest >> testEndCannotBeADeadEntity [

	| cow |
	cow := self newCow.
	cow die.

	self
		should: [
		model newEntity: CMMockRoad from: cow to: (model cellAt: 1 at: 1) ]
		raise: Error.

	self assertEmpty: (model entitiesOfClass: CMMockRoad)
]

{ #category : 'tests - creating' }
CMLinkTest >> testEndCannotBeALink [

	| cellA cellB road |
	cellA := model cellAt: 1 at: 1.
	cellB := model cellAt: 1 at: 2.
	road := model newEntity: CMMockRoad from: cellA to: cellB.

	self
		should: [ model newEntity: CMMockRoad from: road to: cellA ]
		raise: Error.
	self
		should: [ model newEntity: CMMockRoad from: cellA to: road ]
		raise: Error.

	self assert: (model entitiesOfClass: CMMockRoad) size equals: 1
]

{ #category : 'tests - creating' }
CMLinkTest >> testEndCannotBeInAnotherModel [

	| otherModel otherCow |
	otherModel := self newTestModel.
	otherModel initFixed.
	otherCow := otherModel newEntity: CMMockCow.

	self
		should: [
			model
				newEntity: CMMockRoad
				from: (model cellAt: 1 at: 1)
				to: otherCow ]
		raise: Error.
	self
		should: [
			model
				newEntity: CMMockRoad
				from: otherCow
				to: (model cellAt: 1 at: 1) ]
		raise: Error.

	self assertEmpty: (model entitiesOfClass: CMMockRoad)
]

{ #category : 'tests - creating' }
CMLinkTest >> testEndsCannotBeTheSameEntity [

	| cell |
	cell := model cellAt: 1 at: 1.

	self
		should: [ model newEntity: CMMockRoad from: cell to: cell ]
		raise: Error.

	self assertEmpty: (model entitiesOfClass: CMMockRoad)
]

{ #category : 'tests - direct entities' }
CMLinkTest >> testEntitiesAreInTheOrderTheirLinksWereCreated [

	| cell first second third |
	cell := model cellAt: 1 at: 1.
	first := model cellAt: 3 at: 3.
	second := model cellAt: 1 at: 2.
	third := model cellAt: 2 at: 1.

	model newEntity: CMMockRoad from: cell to: first.
	model newEntity: CMMockRoad from: cell to: second.
	model newEntity: CMMockRoad from: cell to: third.

	self assert: cell nextEntities asArray equals: {
			first.
			second.
			third }
]

{ #category : 'tests - direct entities' }
CMLinkTest >> testEntitiesLinkedByFollowOnlyTheGivenClassAndItsSubclasses [

	| cell roadEnd highwayEnd friend |
	cell := model cellAt: 1 at: 1.
	roadEnd := model cellAt: 1 at: 2.
	highwayEnd := model cellAt: 2 at: 1.
	friend := model cellAt: 2 at: 2.
	model newEntity: CMMockRoad from: cell to: roadEnd.
	model newEntity: CMMockHighway from: highwayEnd to: cell.
	model newEntity: CMMockFriendship from: cell to: friend.

	self assert: (cell entitiesLinkedBy: CMMockRoad) asArray equals: {
			roadEnd.
			highwayEnd }.
	self
		assert: (cell entitiesLinkedBy: CMMockHighway) asArray
		equals: { highwayEnd }.
	self
		assert: (cell nextEntitiesLinkedBy: CMMockRoad) asArray
		equals: { roadEnd }.
	self
		assert: (cell previousEntitiesLinkedBy: CMMockRoad) asArray
		equals: { highwayEnd }.
	self
		assert: (cell nextEntitiesLinkedBy: CMMockFriendship) asArray
		equals: { friend }.
	self
		assert: (cell previousEntitiesLinkedBy: CMMockFriendship) asArray
		equals: { friend }
]

{ #category : 'tests - length' }
CMLinkTest >> testLengthBetweenTwoCellsIsTheNumberOfCellsBetweenThem [

	| road |
	road := model
		        newEntity: CMMockRoad
		        from: (model cellAt: 1 at: 1)
		        to: (model cellAt: 1 at: 3).
	self assert: road length equals: 2
]

{ #category : 'tests - length' }
CMLinkTest >> testLengthIsAnErrorWhenAnEndIsNotOnTheGrid [

	| cow cell |
	cow := model newEntity: CMMockCow.
	cell := model cellAt: 1 at: 1.
	self deny: cow isOnGrid.
	{
		(model newEntity: CMMockRoad from: cow to: cell).
		(model newEntity: CMMockRoad from: cell to: cow) } do: [ :each |
			self
				should: [ each length ]
				raise: Error
				withExceptionDo: [ :error |
						self deny: (error isKindOf: MessageNotUnderstood).
						self assert: (error messageText includesSubstring: 'cost:') ] ]
]

{ #category : 'tests - lifecycle' }
CMLinkTest >> testLinkGoesWhenAnEndDies [

	| cow |
	cow := self newCow.
	model newEntity: CMMockRoad from: (model cellAt: 2 at: 2) to: cow.

	cow die.

	self assertEmpty: self roadsOfModel
]

{ #category : 'tests - ends' }
CMLinkTest >> testLinkIsDirectedByDefault [

	| road |
	road := model
		        newEntity: CMMockRoad
		        from: (model cellAt: 1 at: 1)
		        to: (model cellAt: 1 at: 2).

	self assert: road isDirected
]

{ #category : 'tests - lifecycle' }
CMLinkTest >> testLinkSurvivesAnEndLeavingTheGrid [

	| cow road |
	cow := self newCow.
	road := model
		        newEntity: CMMockRoad
		        from: cow
		        to: (model cellAt: 2 at: 2).

	cow leave.

	self assert: self roadsOfModel asArray equals: { road }
]

{ #category : 'tests - direct links' }
CMLinkTest >> testLinksCanDieWhileLoopingOverAQuery [

	| cell |
	cell := model cellAt: 1 at: 1.
	model newEntity: CMMockRoad from: cell to: (model cellAt: 1 at: 2).
	model newEntity: CMMockRoad from: cell to: (model cellAt: 2 at: 1).
	model newEntity: CMMockRoad from: cell to: (model cellAt: 2 at: 2).

	cell links do: [ :each | each die ].

	self assertEmpty: cell links.
	self assertEmpty: (model entitiesOfClass: CMMockRoad)
]

{ #category : 'tests - direct links' }
CMLinkTest >> testLinksOfClassFilterByClassIncludingSubclasses [

	| cell other road highway friendship |
	cell := model cellAt: 1 at: 1.
	other := model cellAt: 1 at: 2.
	road := model newEntity: CMMockRoad from: cell to: other.
	highway := model newEntity: CMMockHighway from: cell to: other.
	friendship := model newEntity: CMMockFriendship from: cell to: other.

	self assert: (cell linksOfClass: CMMockRoad) asArray equals: {
			road.
			highway }.
	self
		assert: (cell linksOfClass: CMMockHighway) asArray
		equals: { highway }.
	self
		assert: (cell linksOfClass: CMMockFriendship) asArray
		equals: { friendship }
]

{ #category : 'tests - model' }
CMLinkTest >> testModelAnswersLinksOfEveryClass [

	| cow goat cell road highway friendship |
	cow := self newCow.
	goat := model newEntity: CMMockGoat.
	cell := model cellAt: 2 at: 2.
	road := model newEntity: CMMockRoad from: cow to: cell.
	highway := model newEntity: CMMockHighway from: goat to: cell.
	friendship := model newEntity: CMMockFriendship from: cow to: goat.

	self assert: model links size equals: 3.
	self assert: (model links includesAll: {
				 road.
				 highway.
				 friendship })
]

{ #category : 'tests - all entities' }
CMLinkTest >> testNearestEntitiesComeFirst [

	| cells |
	cells := self cells: {
			         (1 @ 1).
			         (1 @ 2).
			         (1 @ 3).
			         (2 @ 1).
			         (2 @ 2) }.
	"The first branch is longer, and is created first"
	self road: cells first to: cells second.
	self road: cells second to: cells fifth.
	self road: cells first to: cells third.
	self road: cells third to: cells fourth.

	self assert: cells first allDownstreamEntities asArray equals: {
			cells second.
			cells third.
			cells fifth.
			cells fourth }
]

{ #category : 'tests - ends' }
CMLinkTest >> testOtherEndOfAnswersTheOtherEnd [

	| cellA cellB road |
	cellA := model cellAt: 1 at: 1.
	cellB := model cellAt: 1 at: 2.

	road := model newEntity: CMMockRoad from: cellA to: cellB.

	self assert: (road otherEndOf: cellA) identicalTo: cellB.
	self assert: (road otherEndOf: cellB) identicalTo: cellA
]

{ #category : 'tests - lifecycle' }
CMLinkTest >> testReinitializingEntitiesRemovesLinksToCellsAndAgents [

	| cow |
	cow := self newCow.
	model
		newEntity: CMMockRoad
		from: (model cellAt: 1 at: 1)
		to: (model cellAt: 1 at: 2).
	model newEntity: CMMockRoad from: cow to: (model cellAt: 1 at: 2).

	model initEntities.

	self assertEmpty: self roadsOfModel
]

{ #category : 'tests - all entities' }
CMLinkTest >> testTraversalGoesThroughOffGridEntities [

	| offGrid cellA cellB |
	offGrid := model newEntity: CMMockGoat.
	cellA := model cellAt: 2 at: 2.
	cellB := model cellAt: 2 at: 3.
	self road: cellA to: offGrid.
	self road: offGrid to: cellB.

	self assert: cellA allDownstreamEntities asArray equals: {
			offGrid.
			cellB }
]

{ #category : 'tests - direct links' }
CMLinkTest >> testUndirectedLinkIsBothOutgoingAndIncomingForBothEnds [

	| cow goat friendship |
	cow := self newCow.
	goat := model newEntity: CMMockGoat.

	friendship := model newEntity: CMMockFriendship from: cow to: goat.

	{
		cow.
		goat } do: [ :each |
			self assert: each links asArray equals: { friendship }.
			self assert: each outgoingLinks asArray equals: { friendship }.
			self assert: each incomingLinks asArray equals: { friendship } ]
]

{ #category : 'tests - all entities' }
CMLinkTest >> testUpstreamFollowsDirectionBackwardsAllTheWay [

	| cells |
	cells := self cells: {
			         (1 @ 1).
			         (1 @ 2).
			         (1 @ 3) }.
	self road: cells first to: cells second.
	self road: cells second to: cells third.

	self assert: cells third allUpstreamEntities asArray equals: {
			cells second.
			cells first }.
	self assertEmpty: cells first allUpstreamEntities
]
