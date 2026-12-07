"
I check the context menu of the entities shown in a Bloc element.

## Responsibility:

- Check which items the menu of an agent and of a cell offers.
- Check that choosing an item acts on the entity and updates the view.

## Collaborators: 

- `CMBlElement`: builds the menu.
- `SpMenuPresenter`: the menu, whose items I run without opening it.
"
Class {
	#name : 'CMBlContextMenuTest',
	#superclass : 'CMBlTestCase',
	#category : 'Cormas-Bloc-Spec-Tests',
	#package : 'Cormas-Bloc-Spec-Tests'
}

{ #category : 'private' }
CMBlContextMenuTest >> aggregateOf: someEntities [

	^ model createAggregate: CMMockAggregate from: someEntities
]

{ #category : 'private' }
CMBlContextMenuTest >> itemNamed: aString in: aMenu [

	^ (self itemsOf: aMenu) detect: [ :each | each name = aString ]
]

{ #category : 'private' }
CMBlContextMenuTest >> itemsOf: aMenu [

	^ aMenu menuGroups flatCollect: [ :each | each menuItems ]
]

{ #category : 'private' }
CMBlContextMenuTest >> menuOf: anEntity [

	^ (CMBlSpaceElement for: model) contextMenuFor: anEntity
]

{ #category : 'private' }
CMBlContextMenuTest >> menuOfCellAt1x1 [

	^ (CMBlSpaceElement for: model) contextMenuFor:
		  (model cellAt: 1 at: 1)
]

{ #category : 'private' }
CMBlContextMenuTest >> nameOfAggregate: anAggregate [

	^ 'CMMockAggregate ' , anAggregate id printString
]

{ #category : 'private' }
CMBlContextMenuTest >> nameOfNetwork: aNetwork [

	^ aNetwork class name , ' ' , aNetwork id printString
]

{ #category : 'private' }
CMBlContextMenuTest >> namesIn: aMenu [

	^ (self itemsOf: aMenu) collect: [ :each | each name ]
]

{ #category : 'private' }
CMBlContextMenuTest >> newRoad [

	^ model
		  newEntity: CMMockRoad
		  from: (model cellAt: 2 at: 2)
		  to: (model cellAt: 2 at: 3)
]

{ #category : 'tests' }
CMBlContextMenuTest >> testAgentMenuOffersKillAndItsActions [

	| cow names |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	names := self namesIn:
		         ((CMBlSpaceElement for: model) contextMenuFor: cow).
	self assert: (names includesAll: { 'Inspect'. 'Browse'. 'Kill' }).
	self assert: (names includesAll:
			 (cow actionSelectors collect: [ :each | each asString ]))
]

{ #category : 'tests' }
CMBlContextMenuTest >> testAggregateSubmenuIsTheMenuOfTheAggregate [

	| aggregate submenu names |
	self gridWithNeighbourhood: 4.
	aggregate := self aggregateOf: { (model cellAt: 1 at: 1) }.
	submenu := (self
		            itemNamed: (self nameOfAggregate: aggregate)
		            in: self menuOfCellAt1x1) subMenu.
	names := self namesIn: submenu.
	self assert: submenu title equals: 'CMMockAggregate'.
	self assert: (names includesAll: { 'Inspect'. 'Browse'. 'Kill' })
]

{ #category : 'tests' }
CMBlContextMenuTest >> testCellMenuDoesNotOfferKill [

	| names |
	self gridWithNeighbourhood: 4.
	names := self namesIn: self menuOfCellAt1x1.
	self assert: (names includesAll: { 'Inspect'. 'Browse' }).
	self deny: (names includes: 'Kill')
]

{ #category : 'tests' }
CMBlContextMenuTest >> testCellMenuOffersItsAggregatesInASeparateGroup [

	| aggregate group |
	self gridWithNeighbourhood: 4.
	aggregate := self aggregateOf: { (model cellAt: 1 at: 1) }.

	group := self menuOfCellAt1x1 menuGroups last.

	self
		assert: (group menuItems collect: [ :each | each name ]) asArray
		equals: { (self nameOfAggregate: aggregate) }
]

{ #category : 'tests' }
CMBlContextMenuTest >> testChoosingAnAspectInTheMenuShowsTheClassWithIt [

	| cow element item |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	item := self
		        itemNamed: 'Show CMMockCow as'
		        in: (element contextMenuFor: cow).
	(self itemNamed: 'Energy' in: item subMenu) performMenuActionWith:
		nil.
	self
		assert: (element observer perspective aspectFor: CMMockCow)
		equals: #aspectEnergy:
]

{ #category : 'tests' }
CMBlContextMenuTest >> testChoosingHideInTheMenuHidesTheClassOfTheEntity [

	| cow element |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	self assert: (self hexColorIn: element at: 80 @ 48) equals: 'FF0000'.
	(self itemNamed: 'Hide CMMockCow' in: (element contextMenuFor: cow))
		performMenuActionWith: nil.
	self deny: (element observer perspective isVisible: CMMockCow).
	self deny: (self hexColorIn: element at: 80 @ 48) = 'FF0000'
]

{ #category : 'tests' }
CMBlContextMenuTest >> testChoosingInspectInspectsTheEntityAsTheElementWasTold [

	| cow element inspected |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	element inspectEntitiesWith: [ :entity | inspected := entity ].
	(self itemNamed: 'Inspect' in: (element contextMenuFor: cow))
		performMenuActionWith: nil.
	self assert: inspected identicalTo: cow
]

{ #category : 'tests' }
CMBlContextMenuTest >> testChoosingKillRemovesTheAgentFromTheView [

	| cow element item |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	self assert: (self hexColorIn: element at: 80 @ 48) equals: 'FF0000'.
	item := self itemNamed: 'Kill' in: (element contextMenuFor: cow).
	item performMenuActionWith: nil.
	self assert: cow isDead.
	self assert: (self hexColorIn: element at: 80 @ 48) equals: '000000'
]

{ #category : 'tests' }
CMBlContextMenuTest >> testLinkMenuOffersItsNetworksInASeparateGroup [

	| road street group |
	self gridWithNeighbourhood: 4.
	road := self newRoad.
	street := model newEntity: CMMockStreet.
	street add: road.

	group := (self menuOf: road) menuGroups last.

	self
		assert: (group menuItems collect: [ :each | each name ]) asArray
		equals: { (self nameOfNetwork: street) }
]

{ #category : 'tests' }
CMBlContextMenuTest >> testTheMenuOfAHiddenClassOffersToShowIt [

	| cow element names |
	self gridWithNeighbourhood: 4.
	cow := self newCowOn: (model cellAt: 2 at: 3).
	element := CMBlSpaceElement for: model.
	element observer perspective hide: CMMockCow.
	names := self namesIn: (element contextMenuFor: cow).
	self deny: (names includes: 'Hide CMMockCow').
	(self itemNamed: 'Show CMMockCow' in: (element contextMenuFor: cow))
		performMenuActionWith: nil.
	self assert: (element observer perspective isVisible: CMMockCow)
]
