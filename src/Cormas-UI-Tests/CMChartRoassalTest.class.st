Class {
	#name : 'CMChartRoassalTest',
	#superclass : 'TestCase',
	#instVars : [
		'chart',
		'simulation',
		'model'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'private' }
CMChartRoassalTest >> canvasHiding: aSet [

	^ chart canvasOf: self lines hiding: aSet
]

{ #category : 'private' }
CMChartRoassalTest >> legendEntryNamed: aString in: aCanvas [

	^ aCanvas allChildren detect: [ :each |
			  (each isKindOf: RSComposite) and: [
					  each children anySatisfy: [ :child |
						  (child isKindOf: RSLabel) and: [ child text = aString ] ] ] ]
]

{ #category : 'helpers' }
CMChartRoassalTest >> lineData [

	^ CMSeriesData
		  of: (CMLineSeries new x: #currentTimeStep y: #a)
		  named: 'a'
		  color: Color red
		  steps: #( 12 13 14 )
		  values: {
				  (12 @ 30).
				  (13 @ 40).
				  (14 @ 50) }
]

{ #category : 'private' }
CMChartRoassalTest >> lines [

	^ chart seriesDataOf: model in: simulation
]

{ #category : 'private' }
CMChartRoassalTest >> plotShapesNamed: aString in: aCanvas [
	"The lines drawn for a chart line: the polylines of its color, or transparent ones when it is hidden"

	| color |
	color := (self lines detect: [ :each | each name = aString ]) color.
	^ aCanvas allChildren select: [ :each |
			  (each isKindOf: RSPolyline) and: [
				  each color = color or: [ each color = Color transparent ] ] ]
]

{ #category : 'running' }
CMChartRoassalTest >> setUp [

	super setUp.
	simulation := (CMSimulation for: CMMockModel new)
		              randomSeed: 41;
		              activeInitSelector: #initFixed;
		              activeControlSelector: #step;
		              initializeSimulation;
		              yourself.
	3 timesRepeat: [ simulation runStep ].
	model := simulation cormasModel.
	chart := CMChart new
		         lineX: #currentTimeStep y: #numberOfAliveCells;
		         lineX: #currentTimeStep y: #numberOfDeadCells;
		         yourself
]

{ #category : 'tests' }
CMChartRoassalTest >> testAChosenColorIsUsed [

	chart := CMChart new
		         lineX: #currentTimeStep y: #numberOfAliveCells;
		         add: (CMLineSeries new x: #currentTimeStep y: #numberOfDeadCells;
				          color: Color brown;
				          yourself);
		         yourself.
	self assert: self lines second color equals: Color brown
]

{ #category : 'tests' }
CMChartRoassalTest >> testAFixedYRangeSetsTheYAxis [

	| texts |
	chart yFrom: 20 to: 100.
	texts := self textsOf:
		         (chart canvasOf: { self lineData } hiding: Set new).
	self assert: (texts includes: '100').
	self assert: (texts count: [ :each | each = '0' ]) equals: 1
]

{ #category : 'tests' }
CMChartRoassalTest >> testALineBetweenTwoProbesJoinsTheirValuesInTheOrderOfTheSteps [

	| plot |
	chart := CMChart new
		         lineX: #numberOfAliveCells y: #numberOfDeadCells;
		         yourself.
	plot := (chart plotsOf: self lines) first value.
	self assert: plot xValues asArray equals: #( 11 5 11 5 ).
	self assert: plot yValues asArray equals: #( 5 11 5 11 )
]

{ #category : 'tests' }
CMChartRoassalTest >> testALineOfAMethodThatIsNotAProbeRaisesAnError [

	chart := CMChart new
		         lineX: #currentTimeStep y: #numberOfCows;
		         yourself.
	self should: [ self lines ] raise: Error withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: '#numberOfCows').
			self assert: (error messageText includesSubstring: 'CMMockModel') ]
]

{ #category : 'tests' }
CMChartRoassalTest >> testAProbeThatWasNotRecordedCannotBeDrawn [

	simulation
		doNotRecord: #numberOfDeadCells of: CMMockModel;
		initializeSimulation.
	self
		should: [ self lines ]
		raise: CMRecordingError
		withExceptionDo: [ :error |
				self assert:
					(error messageText includesSubstring: 'numberOfDeadCells') ]
]

{ #category : 'tests' }
CMChartRoassalTest >> testAReferenceLineAtYIsDrawnAcrossTheChartAtItsValue [

	| canvas pointY |
	chart lineAtY: 40 label: 'Target'.
	canvas := chart canvasOf: { self lineData } hiding: Set new.
	pointY := (canvas allChildren detect: [ :each |
		           each isKindOf: RSPolyline ]) controlPoints second y.
	self assert: (canvas allChildren anySatisfy: [ :each |
				 (each isKindOf: RSLine) and: [
						 (each startPoint y closeTo: pointY) and: [
								 (each endPoint y closeTo: pointY) and: [
									 each endPoint x - each startPoint x > 700 ] ] ] ])
]

{ #category : 'tests' }
CMChartRoassalTest >> testClickingALegendEntryHidesItsLine [

	| hidden canvas |
	hidden := Set new.
	canvas := self canvasHiding: hidden.
	(self legendEntryNamed: 'numberOfDeadCells' in: canvas) announce:
		RSMouseClick new.
	self assert: (hidden includes: 'numberOfDeadCells').
	self assert:
		((self plotShapesNamed: 'numberOfDeadCells' in: canvas) allSatisfy: [
			 :each | each color = Color transparent ])
]

{ #category : 'tests' }
CMChartRoassalTest >> testEachLineFollowsItsProbeOverTheRecordedSteps [

	self assert: self lines first steps asArray equals: #( 0 1 2 3 ).
	self assert: self lines first values asArray equals: {
			(0 @ 11).
			(1 @ 5).
			(2 @ 11).
			(3 @ 5) }.
	self
		assert:
		(self lines second values collect: [ :each | each y ]) asArray
		equals: #( 5 11 5 11 )
]

{ #category : 'tests' }
CMChartRoassalTest >> testSeriesOfDifferentKindsAreDrawnTogether [

	| plots |
	chart := CMChart new
		         boxesX: #currentTimeStep y: #energy ofAll: CMMockAnimal;
		         lineX: #currentTimeStep y: #numberOfAliveCells;
		         yourself.
	plots := chart plotsOf: self lines.
	self
		assert: (plots collect: [ :each | each value class ]) asArray
		equals: {
				CMBoxesPlot.
				RSLinePlot }
]

{ #category : 'tests' }
CMChartRoassalTest >> testTheLinesOfAllInstancesOfAClassAreALineForEachInstance [

	| cow |
	chart := CMChart new
		         linesX: #currentTimeStep y: #energy ofAll: CMMockAnimal;
		         yourself.
	cow := (model entitiesOfClass: CMMockCow) first.
	self assert: self lines size equals: 2.
	self
		assert:
		(self lines first values collect: [ :each | each y ]) asArray
		equals: ((simulation dataOf: cow) column: #energy) asArray
]

{ #category : 'tests' }
CMChartRoassalTest >> testTheXAxisEndsAtTheLastStep [
	| canvas |
	canvas := chart
		          canvasOf: { (self lineData) }
		          hiding: Set new.
	self assert: ((self textsOf: canvas) includes: '10').
	self deny: ((self textsOf: canvas) includes: '15')
]

{ #category : 'tests' }
CMChartRoassalTest >> testValuesBeyondAFixedYRangeWidenTheYAxis [

	chart yFrom: 0 to: 1.
	self assert:
		((self textsOf: (chart canvasOf: { self lineData } hiding: Set new))
			 includes: '50')
]

{ #category : 'private' }
CMChartRoassalTest >> textsOf: aCanvas [

	^ (aCanvas allChildren select: [ :each | each isKindOf: RSLabel ])
		  collect: [ :each | each text ]
]
