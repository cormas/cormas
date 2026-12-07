"
I test that `CMBlLinkElement` draws a line between the ends of a link, on every type of grid.
"
Class {
	#name : 'CMBlLinkElementTest',
	#superclass : 'CMBlTestCase',
	#category : 'Cormas-Bloc-Tests',
	#package : 'Cormas-Bloc-Tests'
}

{ #category : 'private' }
CMBlLinkElementTest >> elementOfRoadFrom: anEntity to: anotherEntity [

	^ CMBlLinkElement for:
		  (model newEntity: CMMockRoad from: anEntity to: anotherEntity)
]

{ #category : 'private' }
CMBlLinkElementTest >> parentOf: anElement [

	^ BlElement new
		  extent: 300 @ 300;
		  addChild: anElement;
		  yourself
]

{ #category : 'tests - arrowhead' }
CMBlLinkElementTest >> testDirectedLinkHasAnArrowheadAtItsEnd [

	| parent |
	self gridWithNeighbourhood: 4.
	parent := self parentOf: (self
			           elementOfRoadFrom: (model cellAt: 2 at: 2)
			           to: (model cellAt: 2 at: 3)).

	self deny: (self isTransparentIn: parent at: 74 @ 46).
	self deny: (self isTransparentIn: parent at: 74 @ 50).
	self assert: (self isTransparentIn: parent at: 54 @ 46).
	self assert: (self isTransparentIn: parent at: 84 @ 46)
]

{ #category : 'tests' }
CMBlLinkElementTest >> testDrawsAStraightLineBetweenCellCenters [

	| element parent |
	self gridWithNeighbourhood: 4.

	element := self
		           elementOfRoadFrom: (model cellAt: 2 at: 2)
		           to: (model cellAt: 3 at: 3).
	parent := self parentOf: element.

	self assert: element startPoint equals: 48 @ 48.
	self assert: element endPoint equals: 80 @ 80.
	self deny: (self isTransparentIn: parent at: 64 @ 64).
	self assert: (self isTransparentIn: parent at: 80 @ 48).
	self assert: (self isTransparentIn: parent at: 48 @ 80).
	self assert: (self isTransparentIn: parent at: 96 @ 96)
]

{ #category : 'tests' }
CMBlLinkElementTest >> testDrawsNothingWhileAnEndIsNotOnTheGrid [

	| cow element |
	self gridWithNeighbourhood: 4.
	cow := model newEntity: CMMockCow.

	element := self elementOfRoadFrom: cow to: (model cellAt: 2 at: 2).

	self assert: element startPoint isNil.
	self assert: element endPoint isNil.
	self assert:
		(self isTransparentIn: (self parentOf: element) at: 48 @ 48)
]

{ #category : 'tests' }
CMBlLinkElementTest >> testInvisibleLinkIsNotHit [

	| road element |
	self gridWithNeighbourhood: 4.
	road := model
		        newEntity: CMMockRoad
		        from: (model cellAt: 2 at: 2)
		        to: (model cellAt: 2 at: 3).
	road aspect: [ :look | look beInvisible ].
	element := CMBlLinkElement for: road.
	self parentOf: element.
	self deny: (element containsPoint: 64 @ 48)
]

{ #category : 'tests' }
CMBlLinkElementTest >> testLineEndsAtTheAverageOfTheCellCentersOfAnAggregate [

	| aggregate element |
	self gridWithNeighbourhood: 4.
	aggregate := model createAggregate: CMMockAggregate from: {
			             (model cellAt: 2 at: 2).
			             (model cellAt: 2 at: 3) }.

	element := self
		           elementOfRoadFrom: aggregate
		           to: (model cellAt: 1 at: 1).

	self assert: element startPoint equals: 64 @ 48
]

{ #category : 'tests' }
CMBlLinkElementTest >> testLineEndsAtTheExactPositionOfAnAgent [

	| cow element |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 2).
	cow positionInCell: 0.25 @ 0.75.

	element := self elementOfRoadFrom: cow to: (model cellAt: 3 at: 3).

	self assert: element startPoint equals: 40 @ 56
]

{ #category : 'tests' }
CMBlLinkElementTest >> testRefreshFollowsAnAgentThatMoves [

	| cow element |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 2).
	element := self elementOfRoadFrom: cow to: (model cellAt: 1 at: 1).

	cow moveTo: (model cellAt: 3 at: 3).
	element refresh.

	self assert: element startPoint equals: 80 @ 80
]

{ #category : 'tests - arrowhead' }
CMBlLinkElementTest >> testUndirectedLinkHasNoArrowhead [

	| parent |
	self gridWithNeighbourhood: 4.
	parent := self parentOf: (CMBlLinkElement for: (model
				            newEntity: CMMockFriendship
				            from: (model cellAt: 2 at: 2)
				            to: (model cellAt: 2 at: 3))).

	self deny: (self isTransparentIn: parent at: 64 @ 48).
	self assert: (self isTransparentIn: parent at: 74 @ 46).
	self assert: (self isTransparentIn: parent at: 54 @ 46)
]
