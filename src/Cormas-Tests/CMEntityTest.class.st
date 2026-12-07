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

{ #category : 'tests' }
CMEntityTest >> testLoneEntityKeepsTheTimeStepSetInItsContext [

	| cow |
	cow := CMMockCow new.
	cow simulationContext currentTimeStep: 5.
	self assert: cow currentTimeStep equals: 5
]
