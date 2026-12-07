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
	#name : 'CMBlCellElementTest',
	#superclass : 'CMBlTestCase',
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'tests' }
CMBlCellElementTest >> testShowsOccupantAtItsPositionInTheCell [

	| cell element |
	self gridWithNeighbourhood: 4.
	cell := model cellAt: 1 at: 1.
	(self newCowOn: cell) positionInCell: 0.25 @ 0.25.

	element := CMBlCellElement for: cell.

	self assert: (self hexColorIn: element at: 8 @ 8) equals: 'FF0000'.
	self assert: (self hexColorIn: element at: 24 @ 24) equals: '000000'
]

{ #category : 'tests' }
CMBlCellElementTest >> testShowsOccupants [

	| cell |
	self gridWithNeighbourhood: 4.
	cell := model cellAt: 1 at: 1.
	self newCowOn: cell.

	self
		assert: (self hexColorIn: (CMBlCellElement for: cell) at: 16 @ 16)
		equals: 'FF0000'.
	self
		assert: (self hexColorIn: (CMBlCellElement for: cell) at: 4 @ 4)
		equals: '000000'
]

{ #category : 'tests' }
CMBlCellElementTest >> testShowsTheColorOfItsLook [

	| cell |
	self gridWithNeighbourhood: 4.
	cell := model cellAt: 1 at: 1.

	self
		assert: (self hexColorIn: (CMBlCellElement for: cell) at: 16 @ 16)
		equals: '000000'.

	cell initAlive.

	self
		assert: (self hexColorIn: (CMBlCellElement for: cell) at: 16 @ 16)
		equals: 'FFFFFF'
]

{ #category : 'tests' }
CMBlCellElementTest >> testUpdateShowsNewState [

	| cell element |
	self gridWithNeighbourhood: 4.
	cell := model cellAt: 1 at: 1.
	element := CMBlCellElement for: cell.

	cell initAlive.
	element update.

	self assert: (self hexColorIn: element at: 16 @ 16) equals: 'FFFFFF'
]

{ #category : 'tests' }
CMBlCellElementTest >> testUpdateShowsOccupantChanges [

	| cell element cow |
	self gridWithNeighbourhood: 4.
	cell := model cellAt: 1 at: 1.
	cow := self newCowOn: cell.
	element := CMBlCellElement for: cell.

	cow leave.
	element update.
	self assert: (self hexColorIn: element at: 16 @ 16) equals: '000000'.

	cow moveTo: cell.
	element update.
	self assert: (self hexColorIn: element at: 16 @ 16) equals: 'FF0000'
]
