"
I test what happens when the baseline of an installed model declares other libraries than when it was installed, because its folder changed or because the modeler edited it in the image.

The model Forest is installed without libraries before each test.
"
Class {
	#name : 'CMChangedLibrariesTest',
	#superclass : 'CMLibraryTest',
	#instVars : [
		'model'
	],
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMChangedLibrariesTest >> assertForestStaysWithoutLibrary [
	"The baseline in the image is the one from before, and the model is not saved"

	self assertEmpty: model dependencyNames.
	self assertEmpty: model libraries.
	self deny: model isSaved.
	self deny: (self packageOrganizer hasPackage: 'CMTemporaryY').
	self deny:
		(self packageOrganizer hasPackage: 'BaselineOfCMTemporaryY')
]

{ #category : 'helpers' }
CMChangedLibrariesTest >> changeFolderToNeed: libraries [
	"As git pull does"

	self
		writeProject: 'CMTemporaryForest'
		in: model folder
		needing: libraries
]

{ #category : 'helpers' }
CMChangedLibrariesTest >> editBaselineToNeed: aLibrary [
	"As the modeler does in the browser"

	model baselineClass
		compile: 'baseline: spec
	<baseline>
	spec for: #common do: [
		spec baseline: ' , aLibrary key printString
			, ' with: [ spec repository: ' , aLibrary value printString , ' ].
		spec package: ''CMTemporaryForest'' ]'
		classified: 'baselines'
]

{ #category : 'helpers' }
CMChangedLibrariesTest >> questionsAnswered: aBoolean during: aBlock [
	"Return what the modeler is asked"

	| questions |
	questions := OrderedCollection new.
	aBlock on: CMLibrariesAsked do: [ :question |
			questions add: question messageText.
			question resume: aBoolean ].
	^ questions asArray
]

{ #category : 'helpers' }
CMChangedLibrariesTest >> refreshAnswering: aBoolean [

	^ self
		  questionsAnswered: aBoolean
		  during: [ workspace refresh: model ]
]

{ #category : 'running' }
CMChangedLibrariesTest >> setUp [

	super setUp.
	model := self install:
		         (self model: 'CMTemporaryForest' needing: #(  ))
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testAnotherVersionOfALoadedLibraryIsRefused [

	| y1 y2 |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	self install: (self model: 'CMTemporaryFire' needing: { y1 }).
	self changeFolderToNeed: { y2 }.
	self refreshAnswering: true.
	self assertEmpty: model dependencyNames.
	self assert: (model problem includesSubstring: y2 value).
	self assert: (model problem includesSubstring: 'CMTemporaryFire')
]

{ #category : 'tests - image' }
CMChangedLibrariesTest >> testBaselineEditedInTheImageIsSavedEvenWhenTheModelerDeclines [
	"The edit is in the folder, and the model is not saved any more until the library is loaded"

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self questionsAnswered: false during: [ self editBaselineToNeed: y ].
	self assert: ((model folder / 'src' / 'BaselineOfCMTemporaryForest'
		  / 'BaselineOfCMTemporaryForest.class.st') contents
			 includesSubstring: y value).
	self deny: model isSaved.
	self refreshAnswering: true.
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryY').
	self assert: model isUpToDate
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testLibraryAddedInTheFolderIsLoadedWhenTheModelerAccepts [

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self changeFolderToNeed: { y }.
	self
		assert: (self refreshAnswering: true)
		equals: { ('CMTemporaryForest now needs CMTemporaryY (' , y value
			 , '). Download and load it?') }.
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryY').
	self assert: model libraries equals: { y } asDictionary.
	self assert: model isUpToDate
]

{ #category : 'tests - image' }
CMChangedLibrariesTest >> testLibraryAddedInTheImageIsLoadedWhenTheModelerAccepts [

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self
		assert:
			(self
				 questionsAnswered: true
				 during: [ self editBaselineToNeed: y ]) size
		equals: 1.
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryY').
	self assert: model libraries equals: { y } asDictionary.
	self assert: model isUpToDate
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testLibraryIsLoadedBeforeTheCodeThatUsesIt [

	self changeFolderToNeed:
		{ (self library: 'CMTemporaryY' version: 'v1') }.
	self
		write:
		'Class { #name : #CMTemporaryForestAgent, #superclass : #CMTemporaryYAgent, #category : #CMTemporaryForest }'
		to: model folder / 'src' / 'CMTemporaryForest'
			/ 'CMTemporaryForestAgent.class.st'.
	self refreshAnswering: true.
	self
		assert: (self classNamed: 'CMTemporaryForestAgent') superclass name
		equals: 'CMTemporaryYAgent'
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testLibraryRemovedFromTheBaselineStaysInTheImage [

	self changeFolderToNeed:
		{ (self library: 'CMTemporaryY' version: 'v1') }.
	self refreshAnswering: true.
	self changeFolderToNeed: #(  ).
	self assertEmpty: (self refreshAnswering: false).
	self assertEmpty: model libraries.
	self assert: model isUpToDate.
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryY')
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testModelerIsAskedAgainAfterDeclining [

	self changeFolderToNeed:
		{ (self library: 'CMTemporaryY' version: 'v1') }.
	self refreshAnswering: false.
	self assert: (self refreshAnswering: true) size equals: 1.
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryY').
	self assert: model isUpToDate
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testNothingChangesInTheImageWhenTheLibraryCannotBeLoaded [

	self changeFolderToNeed:
		{ ('CMTemporaryY' -> 'tonel:///cmtemporary/nowhere') }.
	self refreshAnswering: true.
	self assertForestStaysWithoutLibrary
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testNothingChangesInTheImageWhenTheModelerDeclines [

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self changeFolderToNeed: { y }.
	self refreshAnswering: false.
	self assertForestStaysWithoutLibrary.
	self assert: (model problem includesSubstring:
			 'CMTemporaryForest needs CMTemporaryY (' , y value
			 , '), which is not loaded')
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testNothingIsAskedAboutCormas [

	self changeFolderToNeed:
		{ ('Cormas' -> 'github://cormas/cormas:v0.0.0') }.
	self assertEmpty: (self refreshAnswering: false).
	self assertEmpty: model libraries.
	self assert: model isUpToDate
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testNothingIsAskedWhenTheLibrariesDoNotChange [

	self changeFolderToNeed:
		{ (self library: 'CMTemporaryY' version: 'v1') }.
	self refreshAnswering: true.
	model folder / 'src' / 'BaselineOfCMTemporaryForest'
	/ 'BaselineOfCMTemporaryForest.class.st' writeStreamDo: [ :stream |
			stream
				setToEnd;
				cr;
				cr ].
	self deny: model isUpToDate.
	self assertEmpty: (self refreshAnswering: false).
	self assert: model isUpToDate
]

{ #category : 'tests - starting' }
CMChangedLibrariesTest >> testNothingIsLoadedWhileTheImageStarts [
	"Nobody can answer yet: the question is left for later"

	self deny: workspace refreshWithoutAsking.
	self changeFolderToNeed:
		{ (self library: 'CMTemporaryY' version: 'v1') }.
	self assert: workspace refreshWithoutAsking.
	self assertForestStaysWithoutLibrary
]

{ #category : 'tests - folder' }
CMChangedLibrariesTest >> testSeveralLibrariesAreAskedAboutTogether [

	| y z |
	y := self library: 'CMTemporaryY' version: 'v1'.
	z := self library: 'CMTemporaryZ' version: 'v1'.
	self changeFolderToNeed: {
			y.
			z }.
	self
		assert: (self refreshAnswering: true)
		equals: { ('CMTemporaryForest now needs CMTemporaryY (' , y value
			 , ') and CMTemporaryZ (' , z value , '). Download and load them?') }
]
