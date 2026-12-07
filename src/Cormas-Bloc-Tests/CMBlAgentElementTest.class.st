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
	#name : 'CMBlAgentElementTest',
	#superclass : 'CMBlTestCase',
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'tests' }
CMBlAgentElementTest >> centerOf: anElement [

	^ (self formOf: anElement) extent / 2
]

{ #category : 'tests' }
CMBlAgentElementTest >> elementWithShape: aSymbol [
	"A cell-sized agent, not on any cell, so that its shape fills 32x32 pixels"

	| agent |
	agent := CMMockModel new newEntity: CMBlTestAgent.
	agent aspect: [ :look |
			look
				color: Color red;
				shape: aSymbol;
				size: 1 ].
	^ CMBlAgentElement for: agent
]

{ #category : 'tests' }
CMBlAgentElementTest >> testShowsTheColorOfItsLook [

	| cow |
	cow := CMMockModel new newEntity: CMMockCow.

	self
		assert: (self
				 hexColorIn: (CMBlAgentElement for: cow)
				 at: (self centerOf: (CMBlAgentElement for: cow)))
		equals: 'FF0000'
]

{ #category : 'tests' }
CMBlAgentElementTest >> testUnknownShapeRaisesClearError [

	| message |
	message := [
		           self elementWithShape: #arrowedLine.
		           nil ]
		           on: Error
		           do: [ :error | error messageText ].

	self assert: message isNotNil.
	self assert: (message includesSubstring: 'arrowedLine').
	self assert: (message includesSubstring: 'circle')
]

{ #category : 'tests' }
CMBlAgentElementTest >> testUpdateShowsNewShape [

	| agent element |
	agent := CMMockModel new newEntity: CMBlTestAgent.
	agent aspect: [ :look |
			look
				color: Color red;
				shape: #square;
				size: 1 ].
	element := CMBlAgentElement for: agent.
	agent aspect: [ :look |
			look
				color: Color red;
				shape: #circle;
				size: 1 ].
	element update.
	self assert: (self isTransparentIn: element at: 2 @ 2)
]
