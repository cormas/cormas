Class {
	#name : 'CMEntityInspectorPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'simulation',
		'inspector',
		'windows'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'private' }
CMEntityInspectorPresenterTest >> cow [

	^ (simulation cormasModel entitiesOfClass: CMMockCow) first
]

{ #category : 'private' }
CMEntityInspectorPresenterTest >> goat [

	^ (simulation cormasModel entitiesOfClass: CMMockGoat) first
]

{ #category : 'private' }
CMEntityInspectorPresenterTest >> open [

	windows add: inspector open
]

{ #category : 'private' }
CMEntityInspectorPresenterTest >> pageTitles [

	^ (inspector notebook pages collect: [ :each | each title ]) asArray
]

{ #category : 'running' }
CMEntityInspectorPresenterTest >> setUp [

	| application |
	super setUp.
	simulation := (CMSimulation for: CMMockModel new)
		              randomSeed: 41;
		              activeInitSelector: #initFixed;
		              activeControlSelector: #step;
		              initializeSimulation;
		              yourself.
	3 timesRepeat: [ simulation runStep ].
	application := CMSimulationApplication new.
	application simulation: simulation.
	application cormasModel: simulation cormasModel.
	inspector := application newPresenter: CMEntityInspectorPresenter.
	windows := OrderedCollection new
]

{ #category : 'running' }
CMEntityInspectorPresenterTest >> tearDown [

	inspector closeChartsInWindows.
	windows do: [ :each | each close ].
	super tearDown
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testAnEntityHasATabForItselfForItsDataAndForAllItsCharts [

	inspector entity: self goat.
	self assert: self pageTitles equals: #( 'Inspector' 'Data' 'Charts' ).
	self
		assertCollection: inspector chartsPresenter offeredTitles
		hasSameElements: (CMMockGoat chartSelectors collect: [ :each |
				 (self goat perform: each) title ])
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testAnEntityWithoutProbesHasNoDataTab [

	inspector entity: CMMockCity new.
	self assert: self pageTitles equals: #( 'Inspector' )
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testClosingTheInspectorClosesTheWindowsOfItsCharts [

	| duplicate |
	inspector entity: self cow.
	self open.
	duplicate := inspector duplicateCharts: inspector chartsPresenter.
	windows removeFirst close.
	self deny: duplicate window isOpen
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testClosingTheInspectorStopsFollowingTheSimulation [

	| announcer |
	inspector entity: self cow.
	self open.
	windows removeFirst close.
	announcer := simulation simulationContext timeStepAnnouncer.
	self deny: (announcer hasSubscriber: inspector).
	self deny: (announcer hasSubscriber: inspector dataPresenter)
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testTheChartsAreDrawnAgainAfterAStep [

	| chart canvas |
	inspector entity: self cow.
	self open.
	inspector notebook selectPage: inspector notebook pages last.
	chart := inspector chartsPresenter shownChart.
	canvas := chart chartView canvas.
	simulation runStep.
	self deny: chart chartView canvas identicalTo: canvas
]
