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

	inspector closeAllViews.
	windows do: [ :each | each close ].
	super tearDown
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testAnEntityHasATabForItselfForItsDataAndForEachOfItsCharts [

	inspector entity: self cow.
	self assert: self pageTitles equals: #( 'Inspector' 'Data' 'Energy' )
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testAnEntityWithoutProbesHasNoDataTab [

	inspector entity: CMMockCity new.
	self assert: self pageTitles equals: #( 'Inspector' )
]

{ #category : 'tests' }
CMEntityInspectorPresenterTest >> testClosingTheInspectorClosesTheWindowsOfItsCharts [

	| moved |
	inspector entity: self cow.
	self open.
	moved := inspector moveToWindow: inspector charts first.
	windows removeFirst close.
	self deny: moved detachedWindow isOpen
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

	| canvas |
	inspector entity: self cow.
	self open.
	inspector notebook selectPage: inspector notebook pages last.
	canvas := inspector charts first chartView canvas.
	simulation runStep.
	self
		deny: inspector charts first chartView canvas
		identicalTo: canvas
]
