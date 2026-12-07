"
I check zooming, panning and exporting the space, by reading pixels.

## Responsibility:

- Check that the space fits its parent, and follows it until the user navigates.
- Check that zooming and panning work through their messages and through mouse events.
- Check that a saved picture shows the whole space, whatever the zoom.

## Collaborators: 

- `CMBlSpaceElement`: the element under test, in a parent element without a space.

### Implementation Points

The grid of `gridWithNeighbourhood:` has 3 rows and 4 columns, so at zoom 1 it measures 128 by 96 pixels. In my 256 by 256 parent it fits at zoom 2, 32 pixels below the top.
"
Class {
	#name : 'CMBlNavigationTest',
	#superclass : 'CMBlTestCase',
	#instVars : [
		'viewport',
		'element'
	],
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'private' }
CMBlNavigationTest >> assertFitted [

	self assert: (self colorAt: 4 @ 26) equals: 'FFFFFF'.
	self assert: (self colorAt: 110 @ 40) equals: '000000'
]

{ #category : 'private' }
CMBlNavigationTest >> assertZoomedIn [
	"Zooming around the center brings the top of the grid to a part of the viewport that was empty"

	self assert: (self colorAt: 4 @ 26) equals: '000000'
]

{ #category : 'private' }
CMBlNavigationTest >> click: aButton [

	aButton dispatchEvent: BlClickEvent new
]

{ #category : 'private' }
CMBlNavigationTest >> colorAt: aPoint [

	viewport forceLayout.
	^ (viewport aeAsForm colorAt: aPoint) asHexString
]

{ #category : 'private' }
CMBlNavigationTest >> keyDown: aKeyboardKey modifiers: aKeyModifiers [

	viewport dispatchEvent: (BlKeyDownEvent new
			 key: aKeyboardKey;
			 modifiers: aKeyModifiers;
			 yourself)
]

{ #category : 'private' }
CMBlNavigationTest >> noModifiers [

	^ BlKeyModifiers
		  shift: false
		  ctrl: false
		  alt: false
		  cmd: false
]

{ #category : 'private' }
CMBlNavigationTest >> openGridWithCow [

	self gridWithNeighbourhood: 4.
	self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	viewport := CMBlSpaceViewport on: element.
	viewport
		extent: 256 @ 256;
		background: Color white.
	viewport forceLayout
]

{ #category : 'private' }
CMBlNavigationTest >> press: aCharacter [

	self type: aCharacter asString modifiers: self noModifiers
]

{ #category : 'private' }
CMBlNavigationTest >> pressArrow: aKeyboardKey [

	self keyDown: aKeyboardKey modifiers: self noModifiers
]

{ #category : 'private' }
CMBlNavigationTest >> pressWithPrimaryModifier: aKeyboardKey [

	self keyDown: aKeyboardKey modifiers: self primaryModifier
]

{ #category : 'private' }
CMBlNavigationTest >> primaryModifier [
	"Answer Cmd on macOS and Ctrl elsewhere"

	| isMac |
	isMac := OSPlatform current isMacOS.
	^ BlKeyModifiers
		  shift: false
		  ctrl: isMac not
		  alt: false
		  cmd: isMac
]

{ #category : 'tests' }
CMBlNavigationTest >> testArrowRightMovesTheViewRight [

	self openGridWithCow.
	self assert: (self colorAt: 135 @ 128) equals: '000000'.
	self pressArrow: KeyboardKey right.
	self assert: (self colorAt: 135 @ 128) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlNavigationTest >> testDragPans [

	self openGridWithCow.
	viewport dispatchEvent: (BlDragStartEvent new
			 position: 100 @ 100;
			 yourself).
	viewport dispatchEvent: (BlDragEvent new
			 position: 110 @ 130;
			 yourself).

	self assert: (self colorAt: 170 @ 158) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlNavigationTest >> testFollowsItsParentWhenResized [

	self openGridWithCow.

	viewport extent: 192 @ 192.

	self assert: (self colorAt: 120 @ 96) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlNavigationTest >> testMouseWheelZoomsAroundTheMouse [
	"The top of the grid moves up, into a part of the parent that was empty"

	self openGridWithCow.
	self assert: (self colorAt: 4 @ 26) equals: 'FFFFFF'.

	viewport dispatchEvent: (BlMouseWheelEvent new
			 position: 160 @ 128;
			 vector: (BlVector x: 0 y: 1);
			 yourself).

	self assert: (self colorAt: 160 @ 128) equals: 'FF0000'.
	self assert: (self colorAt: 4 @ 26) equals: '000000'
]

{ #category : 'tests' }
CMBlNavigationTest >> testPrimaryModifierWithEqualsZoomsIn [

	self openGridWithCow.
	self pressWithPrimaryModifier: KeyboardKey equal.
	self assertZoomedIn
]

{ #category : 'tests' }
CMBlNavigationTest >> testPrimaryModifierWithZeroZoomsToFit [

	self openGridWithCow.
	self press: $i.
	self pressWithPrimaryModifier: KeyboardKey zero.
	self assertFitted
]

{ #category : 'tests' }
CMBlNavigationTest >> testSavedPictureShowsTheWholeSpaceAtAnyZoom [

	| file form |
	self openGridWithCow.
	element zoomBy: 5 at: 0 @ 0.
	file := FileSystem memory / 'space.png'.

	element saveToPngFile: file.

	form := file binaryReadStreamDo: [ :stream |
		        PNGReadWriter formFromStream: stream ].
	self assert: form extent equals: 2000 @ 1500.
	self assert: (form colorAt: 1250 @ 750) asHexString equals: 'FF0000'.
	self assert: (form colorAt: 1900 @ 1400) asHexString equals: '000000'
]

{ #category : 'tests' }
CMBlNavigationTest >> testUpdateKeepsTheZoom [
	"At this zoom the cow is large enough to reach a point it did not reach when the space fitted"

	self openGridWithCow.
	self assert: (self colorAt: 180 @ 128) equals: '000000'.
	element zoomBy: 2 at: 160 @ 128.

	element update.

	self assert: (self colorAt: 180 @ 128) equals: 'FF0000'
]

{ #category : 'tests' }
CMBlNavigationTest >> testZoomToFitUndoesNavigationAndFollowsAgain [

	self openGridWithCow.
	element
		zoomBy: 3 at: 0 @ 0;
		panBy: 50 @ 50.

	element zoomToFit.
	self assert: (self colorAt: 160 @ 128) equals: 'FF0000'.

	viewport extent: 192 @ 192.
	self assert: (self colorAt: 120 @ 96) equals: 'FF0000'
]

{ #category : 'private' }
CMBlNavigationTest >> type: aString modifiers: aKeyModifiers [

	viewport dispatchEvent: (BlTextInputEvent new
			 text: aString;
			 modifiers: aKeyModifiers;
			 yourself)
]
