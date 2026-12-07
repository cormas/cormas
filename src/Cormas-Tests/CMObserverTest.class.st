"
I check that an observer fills the look of each entity with the aspect its perspective chooses, so that two views can show the same entities from two points of view.
"
Class {
	#name : 'CMObserverTest',
	#superclass : 'TestCase',
	#instVars : [
		'observer'
	],
	#category : 'Cormas-Tests-Look',
	#package : 'Cormas-Tests',
	#tag : 'Look'
}

{ #category : 'running' }
CMObserverTest >> setUp [

	super setUp.
	observer := CMObserver new
]

{ #category : 'tests' }
CMObserverTest >> testAChoiceAppliesToSubclasses [

	| cow |
	cow := CMMockCow new
		       energy: 10;
		       yourself.
	observer perspective: (CMPerspective new
			 show: CMMockAnimal as: #aspectEnergy:;
			 yourself).
	self assert: (observer lookOf: cow) size equals: 1
]

{ #category : 'tests' }
CMObserverTest >> testAClassListsItsOwnAndInheritedAspects [

	self assert: (CMMockGoat aspectSelectors includesAll:
			 #( #aspectHorns: #aspectEnergy: #aspectDefault: #aspectId: ))
]

{ #category : 'tests' }
CMObserverTest >> testACopyOfAnObserverChoosesAspectsOnItsOwn [

	| copy cell |
	cell := CMMockCell new
		        state: #alive;
		        yourself.
	observer perspective show: CMMockCell as: #aspectState:.
	copy := observer copy.
	copy perspective hide: CMMockCell.
	self assert: (observer lookOf: cell) isVisible.
	self deny: (copy lookOf: cell) isVisible.
	self
		assert: (CMObserver new
				 perspective: observer perspective;
				 copy) perspective name
		equals: observer perspective name
]

{ #category : 'tests' }
CMObserverTest >> testANewObserverShowsTheDefaultAspect [

	self
		assert: (observer lookOf: CMCell new) color
		equals: CMCellLook new color
]

{ #category : 'tests' }
CMObserverTest >> testAPerspectiveChoosesTheAspectOfAClass [

	| cell |
	cell := CMMockCell new
		        state: #alive;
		        yourself.
	observer perspective: (CMPerspective new
			 show: CMMockCell as: #aspectState:;
			 yourself).
	self assert: (observer lookOf: cell) color equals: Color white
]

{ #category : 'tests' }
CMObserverTest >> testAnObserverIsModifiedOnceItsPerspectiveChanges [

	observer perspective:
		(CMMockModel new perspectiveNamed: #perspectiveHiddenCows).
	self deny: observer isModified.
	observer perspective show: CMMockGoat as: #aspectHorns:.
	self assert: observer isModified
]

{ #category : 'tests' }
CMObserverTest >> testChoosingAnAspectThatTheClassDoesNotHaveRaisesAnErrorListingItsAspects [

	| error |
	error := [ CMPerspective new show: CMMockCell as: #aspectState ]
		         on: Error
		         do: [ :each | each ].
	self assert: (error messageText includesSubstring: 'CMMockCell').
	self assert: (error messageText includesSubstring: 'aspectState:')
]

{ #category : 'tests' }
CMObserverTest >> testHidingAClassHidesItsSubclasses [

	observer perspective hide: CMMockAnimal.
	self deny: (observer perspective isVisible: CMMockCow).
	self deny: (observer lookOf: CMMockCow new) isVisible
]

{ #category : 'tests' }
CMObserverTest >> testHidingAndShowingAClassKeepsItsAspect [

	observer perspective
		show: CMMockGoat as: #aspectHorns:;
		hide: CMMockGoat;
		show: CMMockGoat.
	self assert: (observer perspective isVisible: CMMockGoat).
	self
		assert: (observer perspective aspectFor: CMMockGoat)
		equals: #aspectHorns:
]

{ #category : 'tests' }
CMObserverTest >> testResettingAnObserverGoesBackToItsPerspective [

	observer perspective:
		(CMMockModel new perspectiveNamed: #perspectiveHiddenCows).
	observer perspective
		show: CMMockCow;
		show: CMMockGoat as: #aspectHorns:.
	observer reset.
	self deny: observer isModified.
	self deny: (observer perspective isVisible: CMMockCow).
	self
		assert: (observer perspective aspectFor: CMMockGoat)
		equals: #aspectDefault:.
	self assert: observer perspective name equals: 'Hidden cows'
]

{ #category : 'tests' }
CMObserverTest >> testTheLookFollowsTheEntityAtEachRefresh [

	| cell look |
	cell := CMMockCell new
		        state: #dead;
		        yourself.
	observer perspective: (CMPerspective new
			 show: CMMockCell as: #aspectGraves:;
			 yourself).
	self assert: (observer lookOf: cell) hasImage.
	cell state: #alive.
	look := observer lookOf: cell.
	self deny: look hasImage
]

{ #category : 'tests' }
CMObserverTest >> testTheMostSpecificChoiceWins [

	| cow goat |
	cow := CMMockCow new
		       energy: 10;
		       yourself.
	goat := CMMockGoat new
		        energy: 10;
		        yourself.
	observer perspective: (CMPerspective new
			 show: CMMockAnimal as: #aspectEnergy:;
			 show: CMMockGoat as: #aspectHorns:;
			 yourself).
	self assert: (observer lookOf: goat) shape equals: #triangle.
	self
		assert: (observer lookOf: goat) size
		equals: CMAgentLook new size.
	self assert: (observer lookOf: cow) size equals: 1
]

{ #category : 'tests' }
CMObserverTest >> testUndoingAChangeLeavesAnObserverUnmodified [

	observer perspective
		show: CMMockGoat as: #aspectHorns:;
		forget: CMMockGoat.
	self deny: observer isModified
]
