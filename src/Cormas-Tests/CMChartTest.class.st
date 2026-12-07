"
I test the rules of `CMChart` and of its series: what a series shows, and which series a chart accepts together.
"
Class {
	#name : 'CMChartTest',
	#superclass : 'TestCase',
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'tests' }
CMChartTest >> testAllTheSeriesOfAChartHaveTheSameProbeOnX [

	| chart |
	chart := CMChart new
		         lineX: #currentTimeStep y: #energy;
		         yourself.
	self should: [ chart pointsX: #age y: #energy ] raise: Error.
	self
		should: [
		chart add: (CMHistogramSeries new x: #energy ofAll: CMMockAnimal) ]
		raise: Error.
	self assert: chart series size equals: 1
]

{ #category : 'tests' }
CMChartTest >> testSeriesOfDifferentKindsCanBeShownTogether [

	| chart |
	chart := CMChart new
		         add:
			         (CMBoxSeries new
				          x: #currentTimeStep
				          y: #energy
				          ofAll: CMMockAnimal);
		         add:
			         (CMLineSeries new
				          x: #currentTimeStep
				          y: #energy
				          ofAll: CMMockAnimal);
		         add: (CMPointSeries new x: #currentTimeStep y: #energy);
		         yourself.
	self assert: chart series size equals: 3
]

{ #category : 'tests' }
CMChartTest >> testShowingOnlyTheShownStepGivesTheChartAStepSlider [

	| chart |
	chart := CMChart new
		         lineX: #age y: #energy;
		         yourself.
	self deny: chart hasSeriesAtShownStep.
	chart add: (CMPointSeries new
			 x: #age y: #energy ofAll: CMMockAnimal;
			 atShownStep;
			 yourself).
	self assert: chart hasSeriesAtShownStep
]

{ #category : 'tests' }
CMChartTest >> testTheSameSeriesCannotBeShownTwice [

	| chart |
	chart := CMChart new
		         lineX: #currentTimeStep y: #energy;
		         linesX: #currentTimeStep y: #energy ofAll: CMMockAnimal;
		         yourself.
	self
		should: [
				chart add: (CMLineSeries new
						 x: #currentTimeStep y: #energy;
						 label: 'Energy';
						 yourself) ]
		raise: Error.
	self
		should: [
		chart linesX: #currentTimeStep y: #energy ofAll: CMMockAnimal ]
		raise: Error.
	chart
		linesX: #currentTimeStep y: #energy ofAll: CMMockGoat;
		pointsX: #currentTimeStep y: #energy.
	self assert: chart series size equals: 4
]
