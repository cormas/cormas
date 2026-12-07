Class {
	#name : 'CMAreaSeriesRoassalTest',
	#superclass : 'CMStackedSeriesRoassalTest',
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'tests' }
CMAreaSeriesRoassalTest >> testEachAreaIsStackedOnTheAreasBeforeIt [

	| plots |
	chart
		areaX: #currentTimeStep y: #numberOfAliveCells;
		areaX: #currentTimeStep y: #numberOfDeadCells.
	plots := chart plotsOf: (chart seriesDataOf: model in: simulation).
	self assert: plots first value yValues asArray equals: #( 11 5 11 5 ).
	self
		assert: plots second value yValues asArray
		equals: #( 16 16 16 16 )
]

{ #category : 'tests' }
CMAreaSeriesRoassalTest >> testTheAreasOfAProbeOfNumbersAreAnAreaForEachInstance [

	chart areasX: #currentTimeStep y: #energy ofAll: CMMockAnimal.
	self assert: (chart seriesDataOf: model in: simulation) size equals: 2
]

{ #category : 'tests' }
CMAreaSeriesRoassalTest >> testTheAreasOfAProbeOfStringsCountTheInstancesHavingEachValue [

	| series plots |
	chart areasX: #currentTimeStep y: #state ofAll: CMMockCell.
	series := chart seriesDataOf: model in: simulation.
	self
		assert: (series collect: [ :each | each name ]) asArray
		equals: #( 'alive' 'dead' ).
	plots := chart plotsOf: series.
	self
		assert: plots first value yValues asArray
		equals: (simulation modelData column: #numberOfAliveCells) asArray.
	self
		assert: plots second value yValues asArray
		equals: #( 16 16 16 16 )
]
