"
I check that Bloc views appear correctly in Spec windows, by reading the pixels shown on screen.

## Responsibility:

- Check what a view's presenter shows when opened, embedded, or used as an inspector tab.
- Check that `update` reaches the screen.
- Close every window I open.

## Collaborators: 

- `CMBlElement`: answers the presenters I open.
- `CMSpacePresenter`: embeds the view in Cormas UI.

### Implementation Points

I open real windows, so I need a running UI process. My tests wait for it if it is blocked.
"
Class {
	#name : 'CMBlPresenterTest',
	#superclass : 'CMBlTestCase',
	#instVars : [
		'window',
		'spacePresenter'
	],
	#category : 'Cormas-Bloc-Spec-Tests',
	#package : 'Cormas-Bloc-Spec-Tests'
}

{ #category : 'private' }
CMBlPresenterTest >> embeddedViewOf: aSpacePresenter [

	^ aSpacePresenter instVarNamed: #diagram
]

{ #category : 'private' }
CMBlPresenterTest >> isShownAtItsRealSize: aSpacePresenter [

	| container form |
	aSpacePresenter space root hasChildren ifFalse: [ ^ false ].
	container := aSpacePresenter space host containerMorph.
	container submorphs ifEmpty: [ ^ false ].
	form := container submorphs first form.
	form ifNil: [ ^ false ].
	^ form extent = container extent rounded and: [
		  aSpacePresenter space root extent rounded
		  = container extent rounded ]
]

{ #category : 'private' }
CMBlPresenterTest >> open: aPresenter [

	window := aPresenter open.
	self showAtARealSize: aPresenter.
	^ aPresenter
]

{ #category : 'private' }
CMBlPresenterTest >> openFocused: aSpaceElement [

	spacePresenter := self open: aSpaceElement asPresenter.
	spacePresenter space settle.
	spacePresenter space root children first requestFocus.
	spacePresenter space settle
]

{ #category : 'private' }
CMBlPresenterTest >> openSimulationPresenter [

	| simulation application presenter |
	simulation := (CMSimulation for: CMMockModel new)
		              activeInitSelector: #initFixed;
		              activeControlSelector: #step;
		              initializeSimulation;
		              yourself.
	model := simulation cormasModel.
	application := CMSimulationApplication new.
	application
		simulation: simulation;
		cormasModel: model.
	presenter := application newPresenter: CMSimulationPresenter.
	window := presenter open.
	^ presenter
]

{ #category : 'helpers' }
CMBlPresenterTest >> openSpacePresenter: application [

	^ self open:
		  (CMSpacePresenter
			   newApplication: application
			   model: CMObserver new)
]

{ #category : 'private' }
CMBlPresenterTest >> runnerOf: aSimulationPresenter [

	^ aSimulationPresenter instVarNamed: #simulationRunner
]

{ #category : 'private' }
CMBlPresenterTest >> screenColorIn: aPresenter at: aPoint [
	"Answer the color shown at the point of the view given in its own coordinates, once it has been drawn"

	| view |
	aPresenter space settle.
	view := aPresenter space root children first.
	(view isKindOf: CMBlSpaceViewport) ifTrue: [
		view := view spaceElement ].
	^ (aPresenter space host containerMorph submorphs first form
		   colorAt: (view localPointToGlobal: aPoint) rounded) asHexString
]

{ #category : 'private' }
CMBlPresenterTest >> sendKeyDown: aKeyboardKey buttons: aNumber [
	"Send a key press the way Morphic delivers it to the morph of a space"

	| event morph |
	morph := spacePresenter space host containerMorph submorphs first.
	event := KeyboardEvent new
		         setType: #keyDown
		         buttons: aNumber
		         position: morph center
		         keyValue: aKeyboardKey value
		         charCode: aKeyboardKey value
		         hand: self currentWorld activeHand
		         stamp: Time millisecondClockValue.
	event key: aKeyboardKey.
	morph keyDown: event.
	spacePresenter space settle.
	spacePresenter space settle
]

{ #category : 'private' }
CMBlPresenterTest >> showAtARealSize: aPresenter [
	"Without a display, as in continuous integration, windows open too small to show what the tests look for"

	window window extent: 800 @ 600.
	self waitUntilShown: aPresenter
]

{ #category : 'private' }
CMBlPresenterTest >> spacePresenterIn: aPresenter [
	"Answer the presenter embedding the Bloc space among those that a test opens"

	(aPresenter isKindOf: SpBlSpaceInMorphPresenter) ifTrue: [
		^ aPresenter ].
	^ self embeddedViewOf: aPresenter
]

{ #category : 'helpers' }
CMBlPresenterTest >> spacePresenterOf: aSimulationPresenter [

	^ (self runnerOf: aSimulationPresenter) views first
]

{ #category : 'running' }
CMBlPresenterTest >> tearDown [

	window ifNotNil: [ window close ].
	super tearDown
]

{ #category : 'tests' }
CMBlPresenterTest >> testAnUpdateFromASimulationFinishesBeforeItReturns [
	"A simulation updates its views from its own process, like this test, and changes the model again as soon as the update returns"

	| application presenter element children |
	self gridWithNeighbourhood: 4.
	application := CMSimulationApplication new.
	application cormasModel: model.
	presenter := self openSpacePresenter: application.
	element := presenter spaceBuilder.
	self waitForTheInterface.
	children := element childrenCount.
	self newCowOn: (model cellAt: 2 at: 3).

	element update.

	self assert: element childrenCount equals: children + 1
]

{ #category : 'tests' }
CMBlPresenterTest >> testArrowKeyPressArrivingFromMorphicPans [

	| before element |
	self gridWithNeighbourhood: 4.
	element := CMBlSpaceElement for: model.
	self openFocused: element.
	before := element localPointToGlobal: 0 @ 0.

	self sendKeyDown: KeyboardKey right buttons: 0.

	self assert: (element localPointToGlobal: 0 @ 0) x < before x
]

{ #category : 'tests' }
CMBlPresenterTest >> testEmbeddedViewFollowsGridChanges [

	| cow application presenter view |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	application := CMSimulationApplication new.
	application cormasModel: model.
	presenter := self openSpacePresenter: application.
	view := self embeddedViewOf: presenter.
	self assert: (self screenColorIn: view at: 80 @ 48) equals: 'FF0000'.

	cow moveTo: (model cellAt: 1 at: 1).
	application announcer announce: CMSpaceGridChanged new.

	self assert: (self screenColorIn: view at: 80 @ 48) equals: '000000'.
	self assert: (self screenColorIn: view at: 16 @ 16) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlPresenterTest >> testOpenSpacePresenterShowsTheModel [

	| presenter |
	self gridWithNeighbourhood: 4.
	self newCowOn: (model cellAt: 2 at: 3).

	window := model openSpacePresenter.
	presenter := window presenter.
	self showAtARealSize: presenter.

	self
		assert: (self screenColorIn: presenter at: 80 @ 48)
		equals: 'FF0000'
]

{ #category : 'tests' }
CMBlPresenterTest >> testReinitializingStopsUpdatingTheOldView [

	| presenter oldView childrenBefore |
	presenter := self openSimulationPresenter.
	(self embeddedViewOf: (self spacePresenterOf: presenter)) space
		settle.
	oldView := (self spacePresenterOf: presenter) spaceBuilder.

	presenter initializeSimulationInit: #initFixed control: #step.
	childrenBefore := oldView children size.
	(model newEntity: CMMockCow) moveTo: (model cellAt: 1 at: 1).
	presenter application announcer announce: CMSpaceGridChanged new.
	(self embeddedViewOf: (self spacePresenterOf: presenter)) space
		settle.

	self assert: oldView children size equals: childrenBefore
]

{ #category : 'tests' }
CMBlPresenterTest >> testSpacePresenterCellClickReachesItsBlock [
	"The command that creates agents listens for clicks on cells this way"

	| application presenter clicked cellElement |
	self gridWithNeighbourhood: 4.
	application := CMSimulationApplication new.
	application cormasModel: model.
	presenter := self openSpacePresenter: application.
	(self embeddedViewOf: presenter) space settle.
	presenter spaceBuilder whenLeftClickOnCellDo: [ :cell |
		clicked := cell ].
	cellElement := presenter spaceBuilder children detect: [ :each |
		               each entity == (model cellAt: 1 at: 3) ].

	cellElement eventSimulator click.
	(self embeddedViewOf: presenter) space settle.

	self assert: clicked equals: (model cellAt: 1 at: 3)
]

{ #category : 'tests' }
CMBlPresenterTest >> testUpdateReachesTheScreen [

	| cow element presenter |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	presenter := self open: element asPresenter.
	self
		assert: (self screenColorIn: presenter at: 80 @ 48)
		equals: 'FF0000'.

	cow moveTo: (model cellAt: 1 at: 1).
	element update.

	self
		assert: (self screenColorIn: presenter at: 80 @ 48)
		equals: '000000'.
	self
		assert: (self screenColorIn: presenter at: 16 @ 16)
		equals: 'FF0000'
]

{ #category : 'tests' }
CMBlPresenterTest >> testViewFitsTheWindowAsSoonAsItOpens [
	"The default size of a window is what the fit has to deal with, so this test does not change it"

	| presenter |
	self gridWithNeighbourhood: 4.
	presenter := (CMBlSpaceElement for: model) asPresenter.
	window := presenter open.
	self waitUntilShown: presenter.

	self
		assert: presenter space root extent rounded
		equals: presenter space extent rounded
]

{ #category : 'private' }
CMBlPresenterTest >> waitForTheInterface [
	"Wait until the interface has run what was deferred so far"

	| done |
	done := Semaphore new.
	UIManager default defer: [ done signal ].
	self deny: (done waitTimeoutMilliseconds: 5000)
]

{ #category : 'private' }
CMBlPresenterTest >> waitUntilShown: aPresenter [
	"A space starts with a default size and gets the real one from its morph some time after the window opens. A space can be settled before that, so this checks the size itself, for at most one second"

	| spacePresenter deadline |
	spacePresenter := self spacePresenterIn: aPresenter.
	deadline := DateAndTime now + 1 second.
	[
		spacePresenter space settle.
		(self isShownAtItsRealSize: spacePresenter) or: [
			DateAndTime now > deadline ] ] whileFalse: [ 20 milliSeconds wait ].
	spacePresenter space settle
]
