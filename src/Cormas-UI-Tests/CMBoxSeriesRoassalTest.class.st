Class {
	#name : 'CMBoxSeriesRoassalTest',
	#superclass : 'TestCase',
	#instVars : [
		'simulation',
		'model',
		'chart'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'running' }
CMBoxSeriesRoassalTest >> setUp [

	super setUp.
	simulation := (CMSimulation for: CMMockModel new)
		              randomSeed: 41;
		              activeInitSelector: #initFixed;
		              activeControlSelector: #step;
		              initializeSimulation;
		              yourself.
	model := simulation cormasModel.
	(model entitiesOfClass: CMMockCow) first energy: 0.2.
	(model entitiesOfClass: CMMockGoat) first energy: 0.8.
	3 timesRepeat: [ simulation runStep ].
	chart := CMChart new
]

{ #category : 'tests' }
CMBoxSeriesRoassalTest >> testABoxSpansTheQuartilesOfItsValues [

	self
		assert: (CMBoxesPlot new fiveNumbersOf: #( 4 1 3 2 ))
		equals: #( 1 1.75 2.5 3.25 4 ).
	self
		assert: (CMBoxesPlot new fiveNumbersOf: #( 7 ))
		equals: #( 7 7 7 7 7 )
]

{ #category : 'tests' }
CMBoxSeriesRoassalTest >> testBoxesOfValuesThatAreNotNumbersCannotBeDrawn [

	chart boxesX: #currentTimeStep y: #state ofAll: CMMockCell.
	self
		should: [ chart seriesDataOf: model in: simulation ]
		raise: Error
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'state') ]
]

{ #category : 'tests' }
CMBoxSeriesRoassalTest >> testTheBoxOfEachStepGathersTheValuesOfAllInstancesAtThatStep [

	| plots |
	chart boxesX: #currentTimeStep y: #energy ofAll: CMMockAnimal.
	plots := chart plotsOf: (chart seriesDataOf: model in: simulation).
	self assert: plots size equals: 1.
	self assert: plots first value xValues asArray equals: #( 0 1 2 3 ).
	self
		assert: (plots first value yValues asArray first: 2)
		equals: #( 0.5 0.5 ).
	self
		assert: (plots first value yValues asArray last: 2)
		equals: #( 0.2 0.8 )
]
