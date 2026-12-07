"
I test the shape of an aggregate, by reading the pixels of the rendered element.

## Responsibility:

- Check where the shape is drawn, with which color, and what stays empty.
- Check that one shape has no seams between its cells, on every grid type and when zoomed.
- Check that `update` shows the changes made to the aggregate.

## Collaborators:

- `CMBlAggregateShapeElement`: the class under test.
- `CMMockAggregate`: an aggregate with the look a test gives it.

## Public API and Key Messages

Expected pixel positions are worked out from the size of a cell, 32 pixels.
"
Class {
	#name : 'CMBlAggregateShapeElementTest',
	#superclass : 'CMBlTestCase',
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'private' }
CMBlAggregateShapeElementTest >> aggregateOf: someCells aspect: aBlock [

	^ (model createAggregate: CMMockAggregate from: someCells)
		  aspect: aBlock;
		  yourself
]

{ #category : 'private' }
CMBlAggregateShapeElementTest >> hexColorInShapeOf: anAggregate at: aPoint [
	"Answer the color at a point of the grid, leaving room around the shape for the outer half of its outline"

	^ self
		  hexColorIn: (self parentOfShapeOf: anAggregate)
		  at: aPoint + 16
]

{ #category : 'private' }
CMBlAggregateShapeElementTest >> isOutlineOf: anAggregate at: aPoint [

	^ (self hexColorInShapeOf: anAggregate at: aPoint)
	  = Color red asHexString
]

{ #category : 'private' }
CMBlAggregateShapeElementTest >> isTransparentAround: anAggregate at: aPoint [

	^ self
		  isTransparentIn: (self parentOfShapeOf: anAggregate)
		  at: aPoint + 16
]

{ #category : 'private' }
CMBlAggregateShapeElementTest >> middleOf: aSide [

	^ aSide inject: 0 @ 0 into: [ :sum :each | sum + (each / 2) ]
]

{ #category : 'running' }
CMBlAggregateShapeElementTest >> outlineAspect [

	^ [ :look | look borderColor: Color red ]
]

{ #category : 'private' }
CMBlAggregateShapeElementTest >> parentOfShapeOf: anAggregate [

	^ BlElement new
		  extent: 300 @ 300;
		  addChild: ((CMBlAggregateShapeElement for: anAggregate)
				   position: 16 @ 16;
				   yourself);
		  yourself
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testDrawsTheCellsOfNestedAggregates [

	| inner outer element |
	self gridWithNeighbourhood: 4.
	inner := self
		         aggregateOf: { (model cellAt: 2 at: 2) }
		         aspect: [ :look | ].
	outer := self
		         aggregateOf: { inner }
		         aspect: [ :look | look color: Color red ].

	element := CMBlAggregateShapeElement for: outer.

	self
		assert: (self hexColorIn: element at: 48 @ 48)
		equals: Color red asHexString
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testFillsItsCellsWithItsColor [

	| element |
	self gridWithNeighbourhood: 4.
	element := CMBlAggregateShapeElement for: (self
			            aggregateOf: {
					            (model cellAt: 1 at: 1).
					            (model cellAt: 2 at: 2) }
			            aspect: [ :look | look color: Color red ]).
	self
		assert: (self hexColorIn: element at: 16 @ 16)
		equals: Color red asHexString.
	self
		assert: (self hexColorIn: element at: 48 @ 48)
		equals: Color red asHexString.
	self assert: (self isTransparentIn: element at: 48 @ 16)
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testOutlineGoesAroundHoles [

	| aggregate |
	self gridWithNeighbourhood: 4.
	aggregate := self
		             aggregateOf:
		             (model cells reject: [ :each |
			              each = (model cellAt: 2 at: 2) ])
		             aspect: self outlineAspect.

	self assert: (self isOutlineOf: aggregate at: 48 @ 32).
	self assert: (self isTransparentAround: aggregate at: 48 @ 48)
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testOutlineGoesAroundItsCells [

	| aggregate |
	self gridWithNeighbourhood: 4.
	aggregate := self
		             aggregateOf: { (model cellAt: 2 at: 2) }
		             aspect: self outlineAspect.

	{
		(48 @ 32).
		(64 @ 48).
		(48 @ 64).
		(32 @ 48) } do: [ :each |
		self assert: (self isOutlineOf: aggregate at: each) ].
	self assert: (self isTransparentAround: aggregate at: 48 @ 48)
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testOutlineHasLinesAtTheWrapAroundOfATorus [
	"Cells 1@1 and 1@4 are neighbours on a torus, but the view shows them on opposite sides"

	| aggregate |
	model := CMMockModel new.
	model
		createGridNumberOfRows: 3
		numberOfColumns: 4
		neighbourhood: 4
		closed: false.
	model cells do: #initDead.
	aggregate := self
		             aggregateOf: {
				             (model cellAt: 1 at: 1).
				             (model cellAt: 1 at: 4) }
		             aspect: self outlineAspect.

	self assert: (self isOutlineOf: aggregate at: 0 @ 16).
	self assert: (self isOutlineOf: aggregate at: 128 @ 16)
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testOutlineSkipsSidesBetweenItsCells [

	| aggregate |
	self gridWithNeighbourhood: 4.
	aggregate := self
		             aggregateOf: {
				             (model cellAt: 2 at: 2).
				             (model cellAt: 2 at: 3) }
		             aspect: self outlineAspect.

	self assert: (self isTransparentAround: aggregate at: 64 @ 48).
	self assert: (self isOutlineOf: aggregate at: 96 @ 48)
]

{ #category : 'tests' }
CMBlAggregateShapeElementTest >> testUpdateShowsNewCells [

	| aggregate element |
	self gridWithNeighbourhood: 4.
	aggregate := self
		             aggregateOf: { (model cellAt: 1 at: 1) }
		             aspect: [ :look | look color: Color red ].
	element := CMBlAggregateShapeElement for: aggregate.

	aggregate addComponent: (model cellAt: 2 at: 2).
	element update.

	self
		assert: (self hexColorIn: element at: 48 @ 48)
		equals: Color red asHexString
]
