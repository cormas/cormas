Class {
	#name : 'CMSensitivityAnalysisTest',
	#superclass : 'TestCase',
	#instVars : [
		'analysis',
		'simulation',
		'output'
	],
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'private' }
CMSensitivityAnalysisTest >> csvOf: aFile [
	"Return the lines of the CSV aFile, each as an Array of its fields"

	^ aFile contents lines collect: [ :each | (each splitOn: $,) asArray ]
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> jsonOf: anAnalysisFolder [

	^ STONJSON fromString: (anAnalysisFolder / 'analysis.json') contents
]

{ #category : 'running' }
CMSensitivityAnalysisTest >> setUp [

	super setUp.
	simulation := (CMSimulation for: CMMockModel new)
		              activeInitSelector: #init;
		              activeControlSelector: #step;
		              stopAfterStep: 2;
		              yourself.
	analysis := (CMSensitivityAnalysis on: simulation)
		            masterSeed: 42;
		            yourself.
	output := FileSystem memory / 'output'
]

{ #category : 'running' }
CMSensitivityAnalysisTest >> tearDown [

	CMMockCow resetParameters.
	super tearDown
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testAFullFactorialRunsEachCombinationOfValuesForEachReplicate [

	| results |
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		parameter: #initialEnergy of: CMMockCow values: #( 0.5 1 );
		replicates: 2.
	results := self csvOf: (analysis run; exportTo: output) / 'results.csv'.
	self
		assert: (results first first: 5)
		equals: #( 'run' 'replicate' 'seed' 'initialNumberOfCows'
			   'CMMockCow.initialEnergy' ).
	self
		assert: (results allButFirst collect: [ :each |
				 (each at: 4) , ' ' , (each at: 5) ]) asArray
		equals: #( '1 0.5' '1 0.5' '1 1' '1 1' '2 0.5' '2 0.5' '2 1' '2 1' )
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testAParameterTheModelDoesNotHaveIsRefused [

	self
		should: [ analysis parameter: #speed of: CMMockCow values: #( 1 ) ]
		raise: Error
		withExceptionDo: [ :error |
				self
					assert: error messageText
					equals: 'CMMockCow has no parameter speed' ]
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testAReplicateHasTheSameSeedInEveryCombination [

	| results seedsPerReplicate |
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		replicates: 3.
	results := (self csvOf: (analysis run; exportTo: output) / 'results.csv')
		           allButFirst.
	seedsPerReplicate := (results groupedBy: [ :each | each at: 2 ])
		                     collect: [ :rows |
		                     (rows collect: [ :each | each at: 3 ]) asSet ].
	self assert: seedsPerReplicate size equals: 3.
	self assert:
		(seedsPerReplicate allSatisfy: [ :each | each size = 1 ]).
	self
		assert: (results collect: [ :each | each at: 3 ]) asSet size
		equals: 3
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testAnAnalysisInAnotherProcessCanBePausedAndResumed [

	| finished |
	finished := Semaphore new.
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		whenProgressDo: [ :each |
			each numberOfCompletedRuns = 1 ifTrue: [ each pause ] ];
		whenFinishedDo: [ :each | finished signal ].
	analysis runInBackground.
	self
		assert: (finished waitTimeoutMilliseconds: 500)
		description: 'A paused analysis must not finish'.
	self assert: analysis numberOfCompletedRuns equals: 1.
	analysis resume.
	self deny: (finished waitTimeoutMilliseconds: 5000).
	self assert: analysis numberOfCompletedRuns equals: 2
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testEntityResultsHaveTheFinalValuesOfEachInstance [

	| results |
	analysis
		parameter: #initialNumberOfCows
		of: CMMockModel
		values: #( 1 2 ).
	results := self csvOf:
		           (analysis run; exportTo: output) / 'results-CMMockCow.csv'.
	self
		assert: results first
		equals: #( 'run' 'replicate' 'seed' 'initialNumberOfCows'
			   'id' 'label' 'step' 'energy' ).
	self
		assert: (results allButFirst collect: [ :each |
				 (each first: 1) , (each copyFrom: 4 to: 5) , { (each at: 7) } ])
				asArray
		equals:
		#( #( '1' '1' '1' '2' ) #( '2' '2' '1' '2' ) #( '2' '2' '2' '2' ) )
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testOneFactorAtATimeKeepsTheOtherParametersAtTheirValuesInTheSimulation [

	| results |
	simulation cormasModel initialNumberOfCows: 5.
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		parameter: #initialNumberOfGoats of: CMMockModel values: #( 4 );
		beOneFactorAtATime.
	results := self csvOf: (analysis run; exportTo: output) / 'results.csv'.
	self
		assert: (results allButFirst collect: [ :each |
				 (each at: 4) , ' ' , (each at: 5) ]) asArray
		equals: #( '1 3' '2 3' '5 4' )
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testResultsHaveTheFinalValueOfEachModelProbe [

	| results run |
	analysis
		parameter: #initialNumberOfCows
		of: CMMockModel
		values: #( 1 2 ).
	results := self csvOf: (analysis
			            run;
			            exportTo: output) / 'results.csv'.
	self
		assert: results first
		equals: #( 'run' 'replicate' 'seed' 'initialNumberOfCows'
			   'step' 'numberOfAliveCells' 'numberOfDeadCells' ).
	run := analysis newRun.
	run cormasModel initialNumberOfCows: 2.
	run
		randomSeed: (results last at: 3) asNumber;
		initializeSimulation;
		runUntilStopped.
	self
		assert: (results last allButFirst: 4)
		equals:
		(run modelData rows last collect: [ :each | each printString ])
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testRunsTakeTheSettingsOfTheSimulation [

	| folder results |
	simulation
		doNotRecord: CMMockGoat;
		doNotRecord: #numberOfDeadCells of: CMMockModel;
		stopAfterStep: 1.
	folder := analysis run; exportTo: output.
	results := self csvOf: folder / 'results.csv'.
	self
		assert: results first
		equals: #( 'run' 'replicate' 'seed' 'step' 'numberOfAliveCells' ).
	self assert: (results second at: 4) equals: '1'.
	self deny: (folder / 'results-CMMockGoat.csv') exists
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testStoppingKeepsTheResultsOfTheRunsDone [

	| folder finished |
	finished := 0.
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 3 );
		whenProgressDo: [ :each | each stop ];
		whenFinishedDo: [ :each | finished := finished + 1 ].
	folder := analysis
		          run;
		          exportTo: output.
	self assert: (folder / 'results.csv') contents lines size equals: 2.
	self assert: finished equals: 1
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testTheExportHasTheDesignAndTheResults [

	| folder |
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		replicates: 2;
		run.
	folder := analysis exportTo: output.
	self
		assert:
		(folder children collect: [ :each | each basename ]) sorted asArray
		equals:
			#( 'analysis.json' 'results-CMMockCell.csv'
			   'results-CMMockCow.csv' 'results-CMMockGoat.csv'
			   'results.csv' ).
	self assert: (self csvOf: folder / 'results.csv') size equals: 5
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testTheNumberOfRunsDependsOnTheDesign [

	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		parameter: #initialNumberOfGoats of: CMMockModel values: #( 1 2 3 );
		replicates: 2.
	self assert: analysis numberOfRuns equals: 12.
	analysis beOneFactorAtATime.
	self assert: analysis numberOfRuns equals: 10.
	analysis beFullFactorial.
	self assert: analysis numberOfRuns equals: 12
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testTheParametersOfTheSimulationAreKeptAfterTheAnalysis [

	| before |
	CMMockCow initialEnergy: 0.7.
	simulation cormasModel initialNumberOfCows: 5.
	before := simulation cormasModel parameterValues.
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 );
		parameter: #initialEnergy of: CMMockCow values: #( 1 );
		run; exportTo: output.
	self assert: simulation cormasModel parameterValues equals: before.
	self assert: CMMockCow initialEnergy equals: 0.7
]

{ #category : 'tests' }
CMSensitivityAnalysisTest >> testTheSameMasterSeedGivesTheSameResults [

	| first second |
	analysis
		parameter: #initialNumberOfCows of: CMMockModel values: #( 1 2 );
		replicates: 2.
	first := analysis run; exportTo: output / 'first'.
	second := (CMSensitivityAnalysis on: simulation)
		          parameter: #initialNumberOfCows
		          of: CMMockModel
		          values: #( 1 2 );
		          replicates: 2;
		          masterSeed: 42;
		          run; exportTo: output / 'second'.
	#( 'results.csv' 'results-CMMockCow.csv' 'results-CMMockGoat.csv' )
		do: [ :each |
			self
				assert: (second / each) contents
				equals: (first / each) contents ]
]
