Class {
	#name : 'CMBlImageElementTest',
	#superclass : 'CMBlTestCase',
	#instVars : [
		'directory'
	],
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'running' }
CMBlImageElementTest >> cellWithAspect: aBlock [

	| cell |
	cell := model cellAt: 1 at: 1.
	cell aspect: aBlock.
	^ cell
]

{ #category : 'running' }
CMBlImageElementTest >> setUp [

	super setUp.
	directory := FileSystem memory root.
	(directory / 'images') ensureCreateDirectory.
	CMBlImageTestModel folder: directory.
	model := CMBlImageTestModel new.
	model cellClass: CMBlTestCell.
	model
		createGridNumberOfRows: 2
		numberOfColumns: 2
		neighbourhood: 4
		closed: true
]

{ #category : 'running' }
CMBlImageElementTest >> spaceIn: aParent [

	| space |
	space := CMBlSpaceElement for: model.
	aParent addChild: space.
	aParent forceLayout.
	^ space
]

{ #category : 'running' }
CMBlImageElementTest >> tearDown [

	CMBlImageFolder forgetModel: CMBlImageTestModel.
	CMBlImageTestModel folder: nil.
	super tearDown
]

{ #category : 'tests' }
CMBlImageElementTest >> testACellShowsItsImage [

	| parent |
	self write: Color green named: 'grass'.
	self cellWithAspect: [ :look | look image: 'grass' ].
	parent := BlElement new extent: 64 @ 64.
	self spaceIn: parent.
	self assert: (self hexColorIn: parent at: 16 @ 16) equals: '00FF00'
]

{ #category : 'tests' }
CMBlImageElementTest >> testElementsShowingTheSameImageShareOneBackground [

	| aspect space |
	self write: Color green named: 'grass'.
	aspect := [ :look | look image: 'grass' ].
	(model cellAt: 1 at: 1) aspect: aspect.
	(model cellAt: 1 at: 2) aspect: aspect.
	space := self spaceIn: (BlElement new extent: 64 @ 64).
	self
		assert: (space cellElementAt: 16 @ 16 ifNone: [ nil ]) background
		identicalTo:
		(space cellElementAt: 48 @ 16 ifNone: [ nil ]) background
]

{ #category : 'tests' }
CMBlImageElementTest >> testImagesStaySharpWhenTheViewIsZoomedIn [

	| parent space form |
	self writeStripesNamed: 'stripes' side: 64 stripeWidth: 1.
	model cells do: [ :each |
		each aspect: [ :look | look image: 'stripes' ] ].
	parent := BlElement new extent: 64 @ 64.
	space := self spaceIn: parent.
	space zoomBy: 2 at: 0 @ 0.
	form := self formOf: parent.
	self assert: (form colorAt: 10 @ 10) asHexString equals: 'FF0000'.
	self assert: (form colorAt: 11 @ 10) asHexString equals: '0000FF'
]

{ #category : 'tests' }
CMBlImageElementTest >> testUpdateChangesFromAColorToAnImage [

	| cell parent space |
	self write: Color green named: 'grass'.
	cell := self cellWithAspect: [ :look | look color: Color red ].
	parent := BlElement new extent: 64 @ 64.
	space := self spaceIn: parent.
	self assert: (self hexColorIn: parent at: 16 @ 16) equals: 'FF0000'.
	cell aspect: [ :look | look image: 'grass' ].
	space update.
	self assert: (self hexColorIn: parent at: 16 @ 16) equals: '00FF00'
]

{ #category : 'running' }
CMBlImageElementTest >> write: aColor named: aName [

	| form |
	form := Form extent: 4 @ 4 depth: 32.
	form fillColor: aColor.
	directory / 'images' / (aName , '.png') binaryWriteStreamDo: [
		:stream | PNGReadWriter putForm: form onStream: stream ]
]

{ #category : 'running' }
CMBlImageElementTest >> writeStripesNamed: aName side: aNumber stripeWidth: anotherNumber [
	"A square image of vertical stripes, alternately red and blue"

	| form |
	form := Form extent: aNumber @ aNumber depth: 32.
	0 to: aNumber - 1 by: anotherNumber do: [ :x |
			form
				fill: (x @ 0 extent: anotherNumber @ aNumber)
				fillColor: ((x // anotherNumber) even
						 ifTrue: [ Color red ]
						 ifFalse: [ Color blue ]) ].
	directory / 'images' / (aName , '.png') binaryWriteStreamDo: [
		:stream | PNGReadWriter putForm: form onStream: stream ]
]
