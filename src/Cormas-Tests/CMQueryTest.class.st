"
I check what the queries of Cormas answer: a new `Array` of the entities living at the moment of asking.

## Responsibility:

- Check that every query (populations, occupants, neighbourhoods, neighbours, links, networks and `create:…`) answers a new `Array`.
- Check that the dead are not in an answer, and that an answer does not change when entities die or are born afterwards.
- Check which entities some of the space queries answer, and in which order.

## Collaborators:

- `CMMockModel`: the model with a fixed grid that is asked.
- `CMMockCow`, `CMMockRoad` and `CMMockStreet`: an agent, a link and a network to find.

## Public API and Key Messages

- Run me like any test case, for example from the Test Runner.

```
CMQueryTest run: #testEveryQueryAnswersANewArray
```

## Internal Representation

- `cell`: the cell in the middle of the grid, at one end of `road`.
- `cow`: an agent on `cell`.
- `road` and `street`: a link and the network it belongs to.
"
Class {
	#name : 'CMQueryTest',
	#superclass : 'CMTestObject',
	#instVars : [
		'cell',
		'cow',
		'road',
		'street'
	],
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'helpers' }
CMQueryTest >> creationQueries [

	^ {
		  (#create:entitiesOfClass:
		   -> [ model create: 2 entitiesOfClass: CMMockCow ]).
		  (#create:randomlyLocatedEntitiesOfClass:
		   -> [ model create: 2 randomlyLocatedEntitiesOfClass: CMMockCow ]).
		  (#create:randomlyLocatedAloneEntitiesOfClass:
		   -> [
		   model create: 1 randomlyLocatedAloneEntitiesOfClass: CMMockCow ]).
		  (#addChainOf:through: -> [
			   street addChainOf: CMMockRoad through: {
					   (model cellAt: 1 at: 1).
					   (model cellAt: 1 at: 2) } ]) }
]

{ #category : 'helpers' }
CMQueryTest >> linkAndNetworkQueries [

	| otherEnd |
	otherEnd := road otherEndOf: cell.
	^ {
		  (#'model links' -> [ model links ]).
		  (#links -> [ cell links ]).
		  (#linksOfClass: -> [ cell linksOfClass: CMMockRoad ]).
		  (#linksIn: -> [ cell linksIn: street ]).
		  (#outgoingLinks -> [ cell outgoingLinks ]).
		  (#incomingLinks -> [ otherEnd incomingLinks ]).
		  (#linkedEntities -> [ cell linkedEntities ]).
		  (#nextEntities -> [ cell nextEntities ]).
		  (#allLinks -> [ cell allLinks ]).
		  (#allLinkedEntities -> [ cell allLinkedEntities ]).
		  (#allDownstreamLinks -> [ cell allDownstreamLinks ]).
		  (#wayTo:in:
		   -> [ cell wayTo: otherEnd in: street cost: [ :each | 1 ] ]).
		  (#'wayTo:in: without a way'
		   -> [
		   cell
			   wayTo: (model cellAt: 1 at: 1)
			   in: street
			   cost: [ :each | 1 ] ]).
		  (#'networks of a link' -> [ road networks ]).
		  (#'networks of a network' -> [ street networks ]).
		  (#'networks of a link outside networks' -> [
			   (model
				    newEntity: CMMockRoad
				    from: cell
				    to: (model cellAt: 1 at: 2)) networks ]).
		  (#allNetworks -> [ road allNetworks ]).
		  (#networksOfClass: -> [ road networksOfClass: CMMockStreet ]).
		  (#'network members' -> [ street members ]).
		  (#'network links' -> [ street links ]).
		  (#'network entities' -> [ street entities ]).
		  (#terminals -> [ street terminals ]).
		  (#sources -> [ street sources ]).
		  (#sinks -> [ street sinks ]) }
]

{ #category : 'helpers' }
CMQueryTest >> occupantQueries [
	"The queries that find an agent on cell, asked by the cell or by another agent nearby"

	| observer colocated |
	observer := model
		            newEntity: CMMockGoat
		            locatedAt: (model cellAt: 2 at: 3).
	colocated := model newEntity: CMMockGoat locatedAt: cell.
	^ {
		  (#allOccupants -> [ cell allOccupants ]).
		  (#occupantsOfClass: -> [ cell occupantsOfClass: CMMockCow ]).
		  (#occupantsOfClassNamed:
		   -> [ cell occupantsOfClassNamed: #CMMockCow ]).
		  (#colocatedEntities:
		   -> [ colocated colocatedEntities: #CMMockCow ]).
		  (#neighboursOfClass: -> [ observer neighboursOfClass: CMMockCow ]).
		  (#neighboursOfClass:verifying:
		   -> [
		   observer neighboursOfClass: CMMockCow verifying: [ :each | true ] ]).
		  (#neighboursOfClass:withinRadius:
		   -> [ observer neighboursOfClass: CMMockCow withinRadius: 1 ]).
		  (#neighboursOfClass:verifying:withinRadius: -> [
			   observer
				   neighboursOfClass: CMMockCow
				   verifying: [ :each | true ]
				   withinRadius: 1 ]).
		  (#nearestNeighboursOfClass:withinRadius:
		   -> [
		   observer nearestNeighboursOfClass: CMMockCow withinRadius: 1 ]).
		  (#nearestNeighboursOfClass:verifying:withinRadius: -> [
			   observer
				   nearestNeighboursOfClass: CMMockCow
				   verifying: [ :each | true ]
				   withinRadius: 1 ]) }
]

{ #category : 'helpers' }
CMQueryTest >> populationQueries [

	^ {
		  (#entitiesOfClass: -> [ model entitiesOfClass: CMMockCow ]).
		  (#allEntitiesOfClass:
		   -> [ model allEntitiesOfClass: CMMockAnimal ]).
		  (#'@@' -> [ model @@ CMMockCow ]).
		  (#agents -> [ model agents ]).
		  (#entities -> [ model entities ]) }
]

{ #category : 'running' }
CMQueryTest >> setUp [

	super setUp.
	model := self newTestModel.
	model initFixed.
	cell := model cellAt: 2 at: 2.
	cow := model newEntity: CMMockCow locatedAt: cell.
	road := model
		        newEntity: CMMockRoad
		        from: cell
		        to: (model cellAt: 2 at: 3).
	street := model newEntity: CMMockStreet.
	street add: road
]

{ #category : 'helpers' }
CMQueryTest >> spaceQueries [

	^ {
		  (#cells -> [ model cells ]).
		  (#neighbourhood -> [ cell neighbourhood ]).
		  (#neighbourhoodAndSelf -> [ cell neighbourhoodAndSelf ]).
		  (#neighbourhoodOfRadius: -> [ cell neighbourhoodOfRadius: 1 ]).
		  (#neighbourhoodOfRadius:verifying:
		   -> [ cell neighbourhoodOfRadius: 1 verifying: [ :each | true ] ]).
		  (#neighbourhoodOfRadius:withoutAny:
		   -> [ cell neighbourhoodOfRadius: 1 withoutAny: CMMockGoat ]).
		  (#nearestNeighborsVerifying:withinRadius:
		   -> [
		   cell nearestNeighborsVerifying: [ :each | true ] withinRadius: 1 ]).
		  (#nearestNeighborsWithMaxOf:withinRadius:
		   -> [ cell nearestNeighborsWithMaxOf: #id withinRadius: 1 ]).
		  (#nearestNeighborsWithoutAny:withinRadius:
		   -> [ cell nearestNeighborsWithoutAny: CMMockGoat withinRadius: 1 ]).
		  (#nearestEmptyNeighborsWithinRadius:
		   -> [ cell nearestEmptyNeighborsWithinRadius: 1 ]).
		  (#selectCellsOfLine: -> [ model selectCellsOfLine: 1 ]).
		  (#selectCellsOfColumn: -> [ model selectCellsOfColumn: 1 ]).
		  (#selectCellsInRectangleOriginCell:cornerCell: -> [
			   model
				   selectCellsInRectangleOriginCell: (model cellAt: 1 at: 1)
				   cornerCell: cell ]).
		  (#pickRandomCells: -> [ model pickRandomCells: 2 ]).
		  (#pickRandomEntities:ofClass:
		   -> [ model pickRandomEntities: 1 ofClass: CMMockCow ]) }
]

{ #category : 'tests - answers' }
CMQueryTest >> testAnswerDoesNotChangeWhenEntitiesDieOrAreBorn [

	self populationQueries , self occupantQueries do: [ :each |
			| newborn answer before |
			newborn := model newEntity: CMMockCow locatedAt: cell.
			answer := each value value.
			before := answer asOrderedCollection.
			newborn die.
			model newEntity: CMMockCow locatedAt: cell.
			self assert: answer asOrderedCollection equals: before ]
]

{ #category : 'tests - space' }
CMQueryTest >> testCellsInRectangleGoFromTheFirstCellToTheSecond [

	self
		assert: (model spaceModel
				 cellsInRectangleFrom: (model cellAt: 1 at: 2)
				 to: (model cellAt: 2 at: 1))
		equals: {
				(model cellAt: 1 at: 2).
				(model cellAt: 1 at: 1).
				(model cellAt: 2 at: 2).
				(model cellAt: 2 at: 1) }
]

{ #category : 'tests - answers' }
CMQueryTest >> testChangingAnAnswerDoesNotChangeTheModel [

	self populationQueries , self occupantQueries , self spaceQueries
	, self linkAndNetworkQueries do: [ :each |
			| answer size |
			answer := each value value.
			size := answer size.
			1 to: size do: [ :i | answer at: i put: nil ].
			self deny: (each value value includes: nil) ]
]

{ #category : 'tests - space' }
CMQueryTest >> testColocatedEntitiesLeaveOutTheReceiver [

	| other |
	other := model newEntity: CMMockCow locatedAt: cell.

	self assert: (cow colocatedEntities: #CMMockCow) equals: { other }
]

{ #category : 'tests - answers' }
CMQueryTest >> testEveryQueryAnswersANewArray [

	| wrong |
	wrong := self populationQueries , self occupantQueries
	         , self spaceQueries , self linkAndNetworkQueries
	         , self creationQueries reject: [ :each |
			         | answer |
			         answer := each value value.
			         answer class == Array and: [ answer ~~ each value value ] ].

	self assertEmpty: (wrong collect: [ :each | each key ])
]

{ #category : 'tests - space' }
CMQueryTest >> testNearestNeighborsLeaveOutTheirCentre [

	| nearest |
	nearest := cell
		           nearestNeighborsVerifying: [ :each | true ]
		           withinRadius: 1.

	self deny: (nearest includes: cell).
	self assert: nearest size equals: cell neighbourhood size
]

{ #category : 'tests - answers' }
CMQueryTest >> testPopulationAndOccupantQueriesAnswerOnlyTheLiving [

	self populationQueries , self occupantQueries do: [ :each |
			| newborn |
			newborn := model newEntity: CMMockCow locatedAt: cell.
			self assert: (each value value includes: newborn).
			newborn die.
			self deny: (each value value includes: newborn) ]
]

{ #category : 'tests - space' }
CMQueryTest >> testWalkToMaxOfConstrainedByMovesToTheBestAllowedNeighbour [

	| expected |
	expected := (cell neighbourhood select: [ :each | each id < 6 ])
		            detectMax: [ :each | each id ].

	cow walkToMaxOf: #id constrainedBy: [ :each | each id < 6 ].

	self assert: cow cell identicalTo: expected
]
