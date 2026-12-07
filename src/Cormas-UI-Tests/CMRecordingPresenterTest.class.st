Class {
	#name : 'CMRecordingPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'presenter',
		'simulation'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'running' }
CMRecordingPresenterTest >> cow [

	^ (simulation cormasModel entitiesOfClass: CMMockCow) first
]

{ #category : 'running' }
CMRecordingPresenterTest >> initializeWithSettings [

	presenter applyTo: simulation.
	simulation initializeSimulation
]

{ #category : 'running' }
CMRecordingPresenterTest >> setUp [

	super setUp.
	presenter := CMRecordingPresenter new.
	presenter modelClass: CMMockModel.
	simulation := (CMSimulation for: CMMockModel new)
		              randomSeed: 41;
		              activeInitSelector: #initFixed;
		              activeControlSelector: #step;
		              yourself
]

{ #category : 'tests' }
CMRecordingPresenterTest >> testAProbeThatIsNotRecordedIsSwitchedOffInTheSimulation [

	presenter doNotRecord: #numberOfDeadCells of: CMMockModel.
	self deny: (presenter isRecorded: #numberOfDeadCells of: CMMockModel).
	self initializeWithSettings.
	self
		assert: simulation probes asArray
		equals: #( #numberOfAliveCells )
]

{ #category : 'tests' }
CMRecordingPresenterTest >> testEverythingIsRecordedByDefault [

	self initializeWithSettings.
	self assert: simulation probes size equals: 2.
	self
		assert: (simulation dataOf: self cow) columnNames asArray
		equals: #( #energy )
]

{ #category : 'tests' }
CMRecordingPresenterTest >> testOnlyTheLastStepIsRecordedWhenChosen [

	presenter lastStepOnlyCheckBox state: true.
	simulation stopAfterStep: 3.
	self initializeWithSettings.
	3 timesRepeat: [ simulation runStep ].
	self assert: simulation modelData steps asArray equals: #( 3 )
]

{ #category : 'tests' }
CMRecordingPresenterTest >> testTheEntityProbesCanBeSwitchedOffTogether [

	presenter doNotRecordEntityProbes.
	self assert:
		(presenter isRecorded: #numberOfAliveCells of: CMMockModel).
	self deny: (presenter isRecorded: #energy of: CMMockAnimal).
	self deny: (presenter isRecorded: #state of: CMMockCell)
]

{ #category : 'tests' }
CMRecordingPresenterTest >> testTheRecordingIntervalIsApplied [

	presenter intervalInput number: 3.
	self initializeWithSettings.
	6 timesRepeat: [ simulation runStep ].
	self assert: simulation modelData steps asArray equals: #( 0 3 6 )
]
