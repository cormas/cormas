"
I test what happens to the libraries of a model when it is uninstalled, when another version of it is installed in its place, and when its baseline asks for another version of a library: which are removed or replaced, and which stay.
"
Class {
	#name : 'CMRemovedLibrariesTest',
	#superclass : 'CMLibraryTest',
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMRemovedLibrariesTest >> add: aClassName to: aLibrary [
	"Write one more class into the only package of the library"

	self
		write: 'Class { #name : #' , aClassName
			, ', #superclass : #Object, #category : #' , aLibrary key , ' }'
		to:
		(self folderOf: aLibrary) / aLibrary key
		/ (aClassName , '.class.st')
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> changeBaselineOf: aLibrary replacing: aString with: anotherString [

	| file |
	file := (self folderOf: aLibrary) / ('BaselineOf' , aLibrary key)
	        / ('BaselineOf' , aLibrary key , '.class.st').
	self
		write: (file contents copyReplaceAll: aString with: anotherString)
		to: file
]

{ #category : 'tests - changing' }
CMRemovedLibrariesTest >> changeLibraryOf: aModel from: aLibrary to: anotherLibrary [
	"As git pull does"

	self
		changeBaselineOf:
		aModel baselineName
		-> ('tonel://' , (aModel folder / 'src') fullName)
		replacing: aLibrary value
		with: anotherLibrary value
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> editClassOf: aLibrary [

	(self classNamed: aLibrary key , 'Agent') compile: 'edited'
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> folderOf: aLibrary [

	^ (aLibrary value withoutPrefix: 'tonel://') asFileReference
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> forestNeeding: libraries [
	"Return the installed model"

	^ self install: (self model: 'CMTemporaryForest' needing: libraries)
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> isEdited: aLibrary [

	^ (self classNamed: aLibrary key , 'Agent') includesSelector: #edited
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> isLoaded: aLibrary [
	"Answer whether the library is in the image, from that repository. Its baseline, its package and what Metacello knows must agree"

	| isRegistered isInImage |
	isRegistered := self registeredProjects anySatisfy: [ :each |
		                each first = aLibrary key and: [
			                each second first = aLibrary value ] ].
	isInImage := self packageOrganizer hasPackage:
		             'BaselineOf' , aLibrary key.
	self
		assert: (self packageOrganizer hasPackage: aLibrary key)
		equals: isInImage.
	^ isRegistered and: [ isInImage ]
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> libraryWithTwoPackages [
	"Return v1 of the library Y, whose second package is CMTemporaryY-Old"

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self
		write: 'Package { #name : #''CMTemporaryY-Old'' }'
		to: (self folderOf: y) / 'CMTemporaryY-Old' / 'package.st'.
	self
		changeBaselineOf: y
		replacing: 'spec package: ''CMTemporaryY'''
		with:
		'spec package: ''CMTemporaryY''; package: ''CMTemporaryY-Old'''.
	^ y
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> load: aLibrary [
	"As a script does, without Cormas"

	Metacello new
		baseline: aLibrary key;
		repository: aLibrary value;
		load
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> otherForestNeeding: libraries [
	"Write another version of the model Forest, in its own folder, and return the folder"

	| folder |
	folder := workspace modelsFolder / 'CMTemporaryForest v2'.
	self
		write: '{ "baseline": "CMTemporaryForest" }'
		to: folder / 'cormas.json'.
	self writeProject: 'CMTemporaryForest' in: folder needing: libraries.
	^ CMModelFolder in: workspace at: folder
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> questionsAnswered: aBoolean during: aBlock [
	"Return what the modeler is asked about libraries, and what they are told"

	| messages |
	messages := OrderedCollection new.
	aBlock
		on:
		CMLibraryRemovalAsked , CMLibrariesAsked , ProvideAnswerNotification
		do: [ :notification |
				messages add: notification messageText.
				notification resume: aBoolean ].
	^ messages asArray
]

{ #category : 'tests - changing' }
CMRemovedLibrariesTest >> testAnotherVersionInTheBaselineReplacesTheLibrary [
	"The class of the model inherits from a class of the library, and still does"

	| y1 y2 folder model |
	y1 := self libraryWithTwoPackages.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	self add: 'CMTemporaryYNew' to: y2.
	folder := self model: 'CMTemporaryForest' needing: { y1 }.
	self
		write:
		'Class { #name : #CMTemporaryForestAgent, #superclass : #CMTemporaryYAgent, #category : #CMTemporaryForest }'
		to: folder location / 'src' / 'CMTemporaryForest'
			/ 'CMTemporaryForestAgent.class.st'.
	model := self install: folder.
	self changeLibraryOf: model from: y1 to: y2.
	self
		assert:
			(self questionsAnswered: true during: [ workspace refresh: model ])
				size
		equals: 1.
	self assert: model isSaved.
	self assert: (self isLoaded: y2).
	self assert: (self class environment includesKey: #CMTemporaryYNew).
	self deny: (self packageOrganizer hasPackage: 'CMTemporaryY-Old').
	self assert: model libraries equals: { y2 } asDictionary.
	self
		assert: (self classNamed: 'CMTemporaryForestAgent') superclass
		identicalTo: (self classNamed: 'CMTemporaryYAgent')
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testAnotherVersionOfAModelReplacesItsLibraries [
	"Nothing of v1 stays, and nothing is asked"

	| y1 y2 z |
	y1 := self libraryWithTwoPackages.
	self add: 'CMTemporaryYOld' to: y1.
	z := self library: 'CMTemporaryZ' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2' needing: { z }.
	self forestNeeding: { y1 }.
	self assertEmpty: (self
			 questionsAnswered: false
			 during: [ workspace switchTo: (self otherForestNeeding: { y2 }) ]).
	self assert: (self isLoaded: y2).
	self assert: (self isLoaded: z).
	self deny: (self packageOrganizer hasPackage: 'CMTemporaryY-Old').
	self deny: (self class environment includesKey: #CMTemporaryYOld).
	self
		assert:
		(workspace installedModelNamed: 'CMTemporaryForest') libraries
		equals: {
				y2.
				z } asDictionary
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testEditedLibraryAtTheSameVersionStaysWhenSwitching [

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self forestNeeding: { y }.
	self editClassOf: y.
	workspace switchTo: (self otherForestNeeding: { y }).
	self assert: (self isEdited: y)
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testEditedLibraryIsNotReplaced [

	| y1 |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	self forestNeeding: { y1 }.
	self editClassOf: y1.
	self
		should: [
				workspace switchTo: (self otherForestNeeding:
						 { (self library: 'CMTemporaryY' version: 'v2') }) ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'not committed') ].
	self assert: (self isEdited: y1).
	self
		assert: (workspace installedModelNamed: 'CMTemporaryForest') folder
		equals: workspace modelsFolder / 'CMTemporaryForest'
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testEditedLibraryStaysWithWhatItNeeds [

	| y z w |
	z := self library: 'CMTemporaryZ' version: 'v1'.
	y := self library: 'CMTemporaryY' version: 'v1' needing: { z }.
	w := self library: 'CMTemporaryW' version: 'v1'.
	self forestNeeding: {
			y.
			w }.
	self editClassOf: y.
	self
		assert: (self
				 uninstall: (workspace installedModelNamed: 'CMTemporaryForest')
				 answering: true)
		equals: {
				('CMTemporaryForest was the only model using CMTemporaryW ('
				 , w value , '). Remove it from the image too?').
				'CMTemporaryY stays in the image, because it has changes that are not committed.' }.
	self assert: (self isEdited: y).
	self assert: (self isLoaded: z).
	self deny: (self isLoaded: w)
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testEverythingComesBackWhenSwitchingFails [
	"The libraries are replaced before the package of the model, which has no folder"

	| y1 other packages projects |
	y1 := self libraryWithTwoPackages.
	self add: 'CMTemporaryYOld' to: y1.
	self forestNeeding: { y1 }.
	packages := self temporaryPackages.
	projects := self registeredProjects.
	other := self otherForestNeeding:
		         { (self library: 'CMTemporaryY' version: 'v2') }.
	(other location / 'src' / 'CMTemporaryForest') deleteAll.
	self should: [ workspace switchTo: other ] raise: CMWorkspaceError.
	self assert: self temporaryPackages equals: packages.
	self assert: self registeredProjects equals: projects.
	self assert: (self class environment includesKey: #CMTemporaryYOld).
	self
		assert:
		(workspace installedModelNamed: 'CMTemporaryForest') libraries
		equals: { y1 } asDictionary
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibrariesOfAnUninstalledModelAreRemovedWhenTheModelerAccepts [

	| y z projects |
	z := self library: 'CMTemporaryZ' version: 'v1'.
	y := self library: 'CMTemporaryY' version: 'v1' needing: { z }.
	projects := self registeredProjects.
	self
		assert:
		(self uninstall: (self forestNeeding: { y }) answering: true)
		equals:
			{ ('CMTemporaryForest was the only model using CMTemporaryY ('
			 , y value , ') and CMTemporaryZ (' , z value
			 , '). Remove them from the image too?') }.
	self assertEmpty: self temporaryPackages.
	self assert: self registeredProjects equals: projects
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibrariesOfAnUninstalledModelStayWhenTheModelerDeclines [
	"They are offered again with the next model that uses them"

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self uninstall: (self forestNeeding: { y }) answering: false.
	self assert: (self isLoaded: y).
	self
		assert:
		(self uninstall: (self forestNeeding: { y }) answering: true) size
		equals: 1.
	self assertEmpty: self temporaryPackages
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testLibrariesThatAnotherVersionDoesNotNeedAreRemoved [

	| y z |
	y := self library: 'CMTemporaryY' version: 'v1'.
	z := self library: 'CMTemporaryZ' version: 'v1'.
	self forestNeeding: {
			y.
			z }.
	self assertEmpty: (self
			 questionsAnswered: false
			 during: [ workspace switchTo: (self otherForestNeeding: { z }) ]).
	self deny: (self isLoaded: y).
	self assert: (self isLoaded: z)
]

{ #category : 'tests - changing' }
CMRemovedLibrariesTest >> testLibraryComesBackWhenItsOtherVersionCannotBeLoaded [

	| y1 y2 model |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	self
		changeBaselineOf: y2
		replacing: 'spec package: ''CMTemporaryY'''
		with:
		'spec package: ''CMTemporaryY''; package: ''CMTemporaryY-Missing'''.
	model := self forestNeeding: { y1 }.
	self changeLibraryOf: model from: y1 to: y2.
	self questionsAnswered: true during: [ workspace refresh: model ].
	self deny: model isSaved.
	self assert: (self isLoaded: y1).
	self assert: model libraries equals: { y1 } asDictionary
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibraryThatAnotherModelUsesIsNotOffered [

	| y z |
	y := self library: 'CMTemporaryY' version: 'v1'.
	z := self library: 'CMTemporaryZ' version: 'v1'.
	self install: (self model: 'CMTemporaryFire' needing: { y }).
	self
		uninstall: (self forestNeeding: {
					 y.
					 z })
		answering: true.
	self assert: (self isLoaded: y).
	self deny: (self isLoaded: z).
	self
		uninstall: (workspace installedModelNamed: 'CMTemporaryFire')
		answering: true.
	self assertEmpty: self temporaryPackages
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testLibraryThatAnotherModelUsesIsNotReplaced [

	| y1 |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	self install: (self model: 'CMTemporaryFire' needing: { y1 }).
	self forestNeeding: { y1 }.
	self
		should: [
				workspace switchTo: (self otherForestNeeding:
						 { (self library: 'CMTemporaryY' version: 'v2') }) ]
		raise: CMWorkspaceError.
	self assert: (self isLoaded: y1)
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibraryThatAnotherProjectNeedsIsNotOffered [
	"Y and what it needs stay, because W was loaded by a script"

	| y |
	y := self
		     library: 'CMTemporaryY'
		     version: 'v1'
		     needing: { (self library: 'CMTemporaryZ' version: 'v1') }.
	self forestNeeding: { y }.
	self load:
		(self library: 'CMTemporaryW' version: 'v1' needing: { y }).
	self assertEmpty: (self
			 uninstall: (workspace installedModelNamed: 'CMTemporaryForest')
			 answering: true).
	self assert: (self isLoaded: y).
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryZ')
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibraryThatWasInTheImageBeforeIsNotOffered [

	| y |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self load: y.
	self assertEmpty:
		(self uninstall: (self forestNeeding: { y }) answering: true).
	self assert: (self isLoaded: y)
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibraryWhoseBaselineWasRemovedByHandIsNotOffered [

	self forestNeeding: { (self library: 'CMTemporaryY' version: 'v1') }.
	(self packageOrganizer packageNamed: 'BaselineOfCMTemporaryY')
		removeFromSystem.
	self assertEmpty: (self
			 uninstall: (workspace installedModelNamed: 'CMTemporaryForest')
			 answering: true)
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibraryWithAPackageRemovedByHandIsReplaced [

	| y2 |
	self forestNeeding: { self libraryWithTwoPackages }.
	(self packageOrganizer packageNamed: 'CMTemporaryY-Old')
		removeFromSystem.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	workspace switchTo: (self otherForestNeeding: { y2 }).
	self assert: (self isLoaded: y2)
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testLibraryWithoutPackagesIsRemoved [
	"W only gathers other libraries"

	| w |
	w := self
		     library: 'CMTemporaryW'
		     version: 'v1'
		     needing: { (self library: 'CMTemporaryY' version: 'v1') }.
	self
		changeBaselineOf: w
		replacing: 'spec package: ''CMTemporaryW'''
		with: ''.
	self uninstall: (self forestNeeding: { w }) answering: true.
	self assertEmpty: self temporaryPackages
]

{ #category : 'tests - switching' }
CMRemovedLibrariesTest >> testModelThatNeedsTwoVersionsDoesNotReplaceTheLibrary [

	| y1 y2 |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	self forestNeeding: { y1 }.
	self
		should: [
				workspace switchTo: (self otherForestNeeding: {
							 y2.
							 (self library: 'CMTemporaryW' version: 'v1' needing: { y1 }) }) ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'two versions') ].
	self assert: (self isLoaded: y1)
]

{ #category : 'tests - uninstalling' }
CMRemovedLibrariesTest >> testPackagesLoadedForAnotherModelAreRemovedToo [
	"Forest loads one package of Y, then Fire loads both"

	| y forest |
	y := self libraryWithTwoPackages.
	forest := self model: 'CMTemporaryForest' needing: { y }.
	self
		changeBaselineOf: 'CMTemporaryForest'
			-> ('tonel://' , (forest location / 'src') fullName)
		replacing: y value printString
		with: y value printString , '; loads: #(''CMTemporaryY'')'.
	self install: forest.
	self deny: (self packageOrganizer hasPackage: 'CMTemporaryY-Old').
	self install: (self model: 'CMTemporaryFire' needing: { y }).
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryY-Old').
	self questionsAnswered: true during: [
			workspace
				uninstall: 'CMTemporaryForest';
				uninstall: 'CMTemporaryFire' ].
	self assertEmpty: self temporaryPackages
]

{ #category : 'helpers' }
CMRemovedLibrariesTest >> uninstall: aModel answering: aBoolean [

	^ self
		  questionsAnswered: aBoolean
		  during: [ workspace uninstall: aModel baselineName ]
]
