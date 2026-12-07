"
A CormasEntityTest is a test class for testing the behavior of CormasEntity
"
Class {
	#name : 'CMEntityTest',
	#superclass : 'TestCase',
	#category : 'Cormas-Tests-Model',
	#package : 'Cormas-Tests',
	#tag : 'Model'
}

{ #category : 'tests - grid' }
CMEntityTest >> newModelWithGrid [

	^ CMMockModel new
		  createGridNumberOfRows: 3
		  numberOfColumns: 3
		  neighbourhood: 4
		  closed: true;
		  yourself
]

{ #category : 'tests - grid' }
CMEntityTest >> testAgentIsOnGridOnlyWhileItHasACell [

	| model cow |
	model := self newModelWithGrid.
	cow := model newEntity: CMMockCow.
	self deny: cow isOnGrid.

	cow moveTo: (model cellAt: 2 at: 2).
	self assert: cow isOnGrid.

	cow leave.
	self deny: cow isOnGrid
]

{ #category : 'tests - grid' }
CMEntityTest >> testAggregateIsOnGridOnlyWhenItHasCells [

	| model aggregate |
	model := self newModelWithGrid.
	aggregate := model newEntity: CMMockAggregate.
	self deny: aggregate isOnGrid.

	aggregate addComponents:
		{ (model cellAt: 2 at: 2) } asOrderedCollection.
	self assert: aggregate isOnGrid
]

{ #category : 'tests - grid' }
CMEntityTest >> testAggregateOfAggregatesIsOnGridOnlyWhenItReachesCells [

	| model inner outer |
	model := self newModelWithGrid.
	inner := model newEntity: CMMockAggregate.
	outer := model createAggregate: CMMockAggregate from: { inner }.
	self deny: outer isOnGrid.

	inner addComponents: { (model cellAt: 2 at: 2) } asOrderedCollection.
	self assert: outer isOnGrid
]

{ #category : 'tests - creation' }
CMEntityTest >> testCalfOfACowInASimulationIsRegisteredInTheModel [

	| model cow calf |
	model := CMMockModel new.
	cow := model newEntity: CMMockCow.
	calf := cow newEntity: CMMockCow.
	self assert:
		((model entitiesOfClass: CMMockCow) identityIncludes: calf).
	self assert: calf id equals: cow id + 1
]

{ #category : 'tests - creation' }
CMEntityTest >> testCalfOfACowInASimulationSharesItsContext [

	| model cow calf |
	model := CMMockModel new.
	cow := model newEntity: CMMockCow.
	calf := cow newEntity: CMMockCow.
	self
		assert: calf simulationContext
		identicalTo: model simulationContext
]

{ #category : 'tests - creation' }
CMEntityTest >> testCalfOfALoneCowSharesItsContextAndHasNoId [

	| cow calf |
	cow := CMMockCow new.
	calf := cow newEntity: CMMockCow.
	self
		assert: calf simulationContext
		identicalTo: cow simulationContext.
	self deny: calf isRegistered
]

{ #category : 'tests - grid' }
CMEntityTest >> testCellIsOnGridOnlyWhenItBelongsToAGrid [

	| model |
	model := self newModelWithGrid.

	self assert: (model cellAt: 2 at: 2) isOnGrid.
	self deny: (model newEntity: CMMockCell) isOnGrid
]

{ #category : 'tests' }
CMEntityTest >> testCormasEntityIsAbstract [
	self assert: CMEntity isAbstract
]

{ #category : 'tests - grid' }
CMEntityTest >> testDeadAgentIsNotOnGrid [

	| model cow |
	model := self newModelWithGrid.
	cow := model newEntity: CMMockCow locatedAt: (model cellAt: 2 at: 2).

	cow die.

	self deny: cow isOnGrid
]

{ #category : 'tests - creation' }
CMEntityTest >> testEntityCanLinkTwoEntitiesOfItsSimulation [

	| model cow road |
	model := CMMockModel new.
	model initFixed.
	cow := model newEntity: CMMockCow.
	road := cow
		        newEntity: CMMockRoad
		        from: (model cellAt: 1 at: 1)
		        to: cow.
	self assert: road from identicalTo: (model cellAt: 1 at: 1).
	self assert:
		((model entitiesOfClass: CMMockRoad) identityIncludes: road)
]

{ #category : 'tests - creation' }
CMEntityTest >> testEntityCreatedByAnEntityCanBePlacedOnACell [

	| model cow cell calf |
	model := CMMockModel new.
	model initFixed.
	cow := model newEntity: CMMockCow.
	cell := model cellAt: 2 at: 2.
	calf := cow newEntity: CMMockCow locatedAt: cell.
	self assert: calf cell identicalTo: cell.
	self assert:
		((model entitiesOfClass: CMMockCow) identityIncludes: calf)
]

{ #category : 'tests - ids' }
CMEntityTest >> testEntityOfAModelIsPrintedWithItsId [

	self
		assert: (CMMockModel new newEntity: CMMockCow) printString
		equals: 'a CMMockCow -id: 1'
]

{ #category : 'tests - grid' }
CMEntityTest >> testEntityWithoutLocationIsNotOnGrid [

	self deny: CMEntity basicNew isOnGrid
]

{ #category : 'tests - creation' }
CMEntityTest >> testLoneEntitiesCanBeLinked [

	| cow calf road |
	cow := CMMockCow new.
	calf := cow newEntity: CMMockCow.
	road := cow newEntity: CMMockRoad from: cow to: calf.
	self assert: road from identicalTo: cow
]

{ #category : 'tests' }
CMEntityTest >> testLoneEntityAnswersRandomNumbers [

	| cow number |
	cow := CMMockCow new.
	number := cow random.
	self assert: (number between: 0 and: 1)
]

{ #category : 'tests - creation' }
CMEntityTest >> testLoneEntityCannotBeLinkedToAnEntityOfASimulation [

	| model cow |
	model := CMMockModel new.
	model initFixed.
	cow := model newEntity: CMMockCow.
	self
		should: [ cow newEntity: CMMockRoad from: cow to: CMMockCow new ]
		raise: Error
		withExceptionDo: [ :error |
				self assert:
					(error messageText includesSubstring:
						 'not in the same simulation') ]
]

{ #category : 'tests - ids' }
CMEntityTest >> testLoneEntityHasNoId [

	self
		should: [ CMMockCow new id ]
		raise: Error
		withExceptionDo: [ :error |
				self
					assert: error messageText
					equals: 'a CMMockCow is not part of a model, so it has no id' ]
]

{ #category : 'tests - ids' }
CMEntityTest >> testLoneEntityIsPrintedWithoutId [

	self assert: CMMockCow new printString equals: 'a CMMockCow'
]

{ #category : 'tests' }
CMEntityTest >> testLoneEntityKeepsTheTimeStepSetInItsContext [

	| cow |
	cow := CMMockCow new.
	cow simulationContext currentTimeStep: 5.
	self assert: cow currentTimeStep equals: 5
]

{ #category : 'tests' }
CMEntityTest >> testLoneEntityStartsAtTimeStepZero [

	self assert: CMMockCow new currentTimeStep equals: 0
]
