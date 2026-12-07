Class {
	#name : 'CMSimulationInitRandomPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'presenter'
	],
	#category : 'Cormas-UI-Tests-Core',
	#package : 'Cormas-UI-Tests',
	#tag : 'Core'
}

{ #category : 'running' }
CMSimulationInitRandomPresenterTest >> setUp [

	| app |
	super setUp.
	
	app := CMSimulationApplication new.
	app cormasModel: CMMockModel new.
	presenter := app newPresenter: CMSimulationInitRandomPresenter
]

{ #category : 'tests' }
CMSimulationInitRandomPresenterTest >> testAvailableRandomNumberGenerators [

	| generators |
	generators := presenter class availableRandomNumberGenerators.
	
	self assert: generators isNotEmpty.
	self assert: (generators allSatisfy: [ :each | each isClass ]).
	self assertCollection: generators includesAll: { Random . PMFishmanMooreRandomGenerator }
]
