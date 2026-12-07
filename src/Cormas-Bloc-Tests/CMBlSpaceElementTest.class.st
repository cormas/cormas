"
I test what the element named after me draws, by reading the pixels of the rendered element.

## Responsibility:

- Check colors, shapes, sizes and positions as they appear on screen.
- Check that `update` shows the changes made to the model.

## Collaborators:

- `CMBlTestCase`: builds the grid and reads the pixels.

## Public API and Key Messages

Expected pixel positions are worked out from the size of a cell, 32 pixels, and the geometry of each grid.
"
Class {
	#name : 'CMBlSpaceElementTest',
	#superclass : 'CMBlTestCase',
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'private' }
CMBlSpaceElementTest >> aggregateOf: someCells aspect: aBlock [

	^ (model createAggregate: CMMockAggregate from: someCells)
		  aspect: aBlock;
		  yourself
]

{ #category : 'private' }
CMBlSpaceElementTest >> assertCell2x3OfGrid: aNeighbourhood hasCenter: aCenter andCell2x2HasCenter: anotherCenter [
	"Paint only cell (row 2, column 3) white, and check where it appears on screen"

	| element |
	self gridWithNeighbourhood: aNeighbourhood.
	(model cellAt: 2 at: 3) initAlive.

	element := CMBlSpaceElement for: model.

	self assert: (self hexColorIn: element at: aCenter) equals: 'FFFFFF'.
	self
		assert: (self hexColorIn: element at: anotherCenter)
		equals: '000000'
]

{ #category : 'running' }
CMBlSpaceElementTest >> roadFrom: anEntity to: anotherEntity color: aColor [
	"A road thick enough to look at, 8 pixels wide"

	^ (model newEntity: CMMockRoad from: anEntity to: anotherEntity)
		  aspect: [ :look |
				  look
					  color: aColor;
					  thickness: 0.25 ];
		  yourself
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testAgentsAppearOnTheirCell [

	self gridWithNeighbourhood: 4.
	self newCowOn: (model cellAt: 2 at: 3).

	self
		assert: (self hexColorIn: (CMBlSpaceElement for: model) at: 80 @ 48)
		equals: 'FF0000'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testAgentsWithoutACellAreNotShown [

	| element |
	self gridWithNeighbourhood: 4.
	model newEntity: CMMockCow.

	element := CMBlSpaceElement for: model.

	self assert: (self hexColorIn: element at: 16 @ 16) equals: '000000'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testAggregateOfAggregatesIsDrawn [

	| inner element |
	self gridWithNeighbourhood: 4.
	inner := self
		         aggregateOf: { (model cellAt: 2 at: 2) }
		         aspect: [ :look | ].
	self aggregateOf: { inner } aspect: [ :look | look color: Color blue ].

	element := CMBlSpaceElement for: model.

	self assert: (self hexColorIn: element at: 48 @ 48) equals: '0000FF'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testCellPositionsInGridOf4Neighbours [

	self
		assertCell2x3OfGrid: 4
		hasCenter: 80 @ 48
		andCell2x2HasCenter: 48 @ 48
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testExtentFitsTheGrid [

	self gridWithNeighbourhood: 4.

	self
		assert: (self formOf: (CMBlSpaceElement for: model)) extent
		equals: 128 @ 96
]

{ #category : 'tests - links' }
CMBlSpaceElementTest >> testLinkIsDrawnOnTopOfAggregates [

	| element |
	self gridWithNeighbourhood: 4.
	self aggregateOf: model cells aspect: [ :look | look color: Color green ].
	self
		roadFrom: (model cellAt: 2 at: 2)
		to: (model cellAt: 2 at: 3)
		color: Color blue.

	element := CMBlSpaceElement for: model.

	self assert: (self hexColorIn: element at: 52 @ 48) equals: '0000FF'.
	self
		assert: (self hexColorIn: element at: 16 @ 16)
		equals: Color green asHexString
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testNetworkHighlightsItsLinks [

	| street element |
	self gridWithNeighbourhood: 4.
	street := model newEntity: CMMockStreet.
	street add: (self
			 roadFrom: (model cellAt: 2 at: 2)
			 to: (model cellAt: 2 at: 3)
			 color: Color blue).
	street aspect: [ :look |
			look
				color: Color red;
				thickness: 0.5 ].
	element := CMBlSpaceElement for: model.
	self assert: (self hexColorIn: element at: 52 @ 48) equals: 'FF0000'.
	self assert: (self hexColorIn: element at: 52 @ 42) equals: 'FF0000'
]

{ #category : 'tests - links' }
CMBlSpaceElementTest >> testUpdateDoesNotDrawALinkTwice [
	"A second copy of a translucent line would make it stronger"

	| element blue |
	self gridWithNeighbourhood: 4.
	self
		roadFrom: (model cellAt: 2 at: 2)
		to: (model cellAt: 2 at: 3)
		color: (Color blue alpha: 0.5).
	element := CMBlSpaceElement for: model.

	element update.
	blue := ((self formOf: element) colorAt: 52 @ 48) blue.

	self assert: (blue closeTo: 0.5 precision: 0.02)
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateFollowsAMerge [

	| kept merged element |
	self gridWithNeighbourhood: 4.
	kept := self
		        aggregateOf: { (model cellAt: 1 at: 1) }
		        aspect: [ :look | look color: Color blue ].
	merged := self
		          aggregateOf: { (model cellAt: 2 at: 2) }
		          aspect: [ :look | look color: Color green ].
	element := CMBlSpaceElement for: model.

	kept mergeWith: merged.
	element update.

	self assert: (self hexColorIn: element at: 48 @ 48) equals: '0000FF'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateFollowsANewGrid [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.

	model
		createGridNumberOfRows: 1
		numberOfColumns: 2
		neighbourhood: 4
		closed: true.
	model cells do: #initAlive.
	element update.

	self assert: (self formOf: element) extent equals: 64 @ 32.
	self assert: (self hexColorIn: element at: 48 @ 16) equals: 'FFFFFF'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateFollowsTheAspectChosenForACellClass [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.
	element observer perspective hide: CMMockCell.
	element update.
	self assert: (self isTransparentIn: element at: 80 @ 48)
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateKeepsAgentsOnTopOfAggregates [

	| element |
	self gridWithNeighbourhood: 4.
	self newCowOn: (model cellAt: 2 at: 3).
	self aggregateOf: model cells aspect: [ :look | look color: Color blue ].
	element := CMBlSpaceElement for: model.

	element update.

	self assert: (self hexColorIn: element at: 80 @ 48) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateRemovesDeadAgent [

	| element cow |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.

	cow die.
	element update.

	self assert: (self hexColorIn: element at: 80 @ 48) equals: '000000'
]

{ #category : 'tests - links' }
CMBlSpaceElementTest >> testUpdateRemovesDeadLink [

	| road element |
	self gridWithNeighbourhood: 4.
	road := self
		        roadFrom: (model cellAt: 2 at: 2)
		        to: (model cellAt: 2 at: 3)
		        color: Color blue.
	element := CMBlSpaceElement for: model.

	road die.
	element update.

	self assert: (self hexColorIn: element at: 52 @ 48) equals: '000000'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateRemovesReleasedAggregates [

	| element |
	self gridWithNeighbourhood: 4.
	self
		aggregateOf: { (model cellAt: 2 at: 2) }
		aspect: [ :look | look color: Color blue ].
	element := CMBlSpaceElement for: model.

	model releaseAggregateType: CMMockAggregate.
	element update.

	self
		assert: ((self formOf: element) colorAt: 48 @ 48)
		equals: Color black
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateShowsMovedAgent [

	| element cow |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 1 at: 1).
	element := CMBlSpaceElement for: model.

	cow moveTo: (model cellAt: 2 at: 3).
	element update.

	self assert: (self hexColorIn: element at: 16 @ 16) equals: '000000'.
	self assert: (self hexColorIn: element at: 80 @ 48) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateShowsNewAgent [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.

	self newCowOn: (model cellAt: 2 at: 3).
	element update.

	self assert: (self hexColorIn: element at: 80 @ 48) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateShowsNewAggregate [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.

	self
		aggregateOf: { (model cellAt: 2 at: 2) }
		aspect: [ :look | look color: Color blue ].
	element update.

	self assert: (self hexColorIn: element at: 48 @ 48) equals: '0000FF'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateShowsNewCellState [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.

	(model cellAt: 2 at: 3) initAlive.
	element update.

	self assert: (self hexColorIn: element at: 80 @ 48) equals: 'FFFFFF'
]

{ #category : 'tests - links' }
CMBlSpaceElementTest >> testUpdateShowsNewLink [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.

	self
		roadFrom: (model cellAt: 2 at: 2)
		to: (model cellAt: 2 at: 3)
		color: Color blue.
	element update.

	self assert: (self hexColorIn: element at: 52 @ 48) equals: '0000FF'
]

{ #category : 'tests' }
CMBlSpaceElementTest >> testUpdateWhileAttachedToASpaceRunsInThatSpace [
	"Elements in a space may only change from the process of that space. A simulation calls update from another process"

	| element space |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.
	space := BlSpace new
		         host: BlHeadlessHost default;
		         yourself.
	space root addChild: element.
	[
		space
			show;
			settle.
		(model cellAt: 2 at: 3) initAlive.

		element update.
		space settle.

		self
			assert: (element aeAsForm colorAt:
					 (element localPointToGlobal: 80 @ 48) rounded) asHexString
			equals: 'FFFFFF' ] ensure: [
			space
				close;
				settle ]
]
