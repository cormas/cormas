"
I test `CMWorkspace`: creating and opening workspaces, refusing folders that cannot be used, and remembering the workspace of the image.

I work in a memory file system, so I never touch the disk, and I restore the workspace of the image after each test.
"
Class {
	#name : 'CMWorkspaceTest',
	#superclass : 'TestCase',
	#instVars : [
		'fileSystem',
		'previousWorkspace'
	],
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMWorkspaceTest >> installIn: aWorkspace modelNamed: aBaselineName [
	"Record a model as installed without loading any code, which would make the test slow"

	| model |
	model := CMInstalledModel
		         in: aWorkspace
		         baselineName: aBaselineName
		         folder: aWorkspace modelsFolder / aBaselineName.
	(aWorkspace instVarNamed: 'installed') at: aBaselineName put: model.
	^ model
]

{ #category : 'running' }
CMWorkspaceTest >> setUp [

	super setUp.
	fileSystem := FileSystem memory.
	previousWorkspace := CMWorkspace instVarNamed: 'current'
]

{ #category : 'running' }
CMWorkspaceTest >> tearDown [

	CMWorkspace instVarNamed: 'current' put: previousWorkspace.
	super tearDown
]

{ #category : 'tests' }
CMWorkspaceTest >> testAtAFolderWithoutModelsRaisesAnError [

	(fileSystem / 'Documents') ensureCreateDirectory.
	self
		should: [ CMWorkspace at: fileSystem / 'Documents' ]
		raise: CMWorkspaceError
]

{ #category : 'tests' }
CMWorkspaceTest >> testChangeIsRefusedWhileAModelIsNotSaved [

	| research model |
	research := CMWorkspace createAt: fileSystem root / 'Research'.
	model := self installIn: research modelNamed: 'Forest'.
	model
		instVarNamed: 'problem'
		put: 'The folder /Research/Models/Forest is gone'.
	CMWorkspace current: research.
	self
		should: [
				CMWorkspace changeTo:
					(CMWorkspace createAt: fileSystem root / 'Teaching') ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
				self assert:
					(error messageText includesSubstring: 'Forest is not saved') ].
	self assert: CMWorkspace current identicalTo: research.
	self assert: (research isInstalled: 'Forest')
]

{ #category : 'tests' }
CMWorkspaceTest >> testChangeToAnnouncesWhichWorkspaceReplacesThePreviousOne [

	| research teaching replacement |
	research := CMWorkspace createAt: fileSystem root / 'Research'.
	teaching := CMWorkspace createAt: fileSystem root / 'Teaching'.
	CMWorkspace current: research.
	research announcer
		when: CMWorkspaceReplaced
		do: [ :announcement | replacement := announcement workspace ]
		for: self.
	CMWorkspace changeTo: teaching.
	self assert: replacement identicalTo: teaching
]

{ #category : 'tests' }
CMWorkspaceTest >> testChangeToMakesTheWorkspaceCurrent [

	| workspace |
	workspace := CMWorkspace createAt: fileSystem root / 'Research'.
	CMWorkspace current: nil.
	CMWorkspace changeTo: workspace.
	self assert: CMWorkspace current identicalTo: workspace
]

{ #category : 'tests' }
CMWorkspaceTest >> testCreateAtMakesAFolderWithModels [

	| workspace |
	workspace := CMWorkspace createAt: fileSystem / 'Cormas'.
	self assert: (fileSystem / 'Cormas' / 'Models') isDirectory.
	self
		assert: workspace modelsFolder
		equals: fileSystem / 'Cormas' / 'Models'
]

{ #category : 'tests' }
CMWorkspaceTest >> testCurrentWithoutAChoiceRaisesAnError [

	CMWorkspace instVarNamed: 'current' put: nil.
	self should: [ CMWorkspace current ] raise: CMWorkspaceError
]

{ #category : 'tests' }
CMWorkspaceTest >> testInstallingAClassThatIsAlreadyInTheImageRaisesAnError [

	| workspace model |
	workspace := CMWorkspace createAt: fileSystem root / 'Research'.
	model := CMInstalledModel
		         in: workspace
		         baselineName: 'Forest'
		         folder: workspace modelsFolder / 'Forest'.
	(model folder / 'src' / 'Forest-Model') ensureCreateDirectory.
	model folder / 'src' / 'Forest-Model' / 'CMCell.class.st'
		writeStreamDo: [ :stream |
		stream nextPutAll: 'Class { #name : #CMCell }' ].
	self
		should: [
		workspace checkClassesOf: model inPackages: #( 'Forest-Model' ) ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
				self assert: (error messageText includesSubstring:
						 'CMCell is already in this image').
				self assert:
					(error messageText includesSubstring: CMCell package name) ]
]

{ #category : 'tests' }
CMWorkspaceTest >> testNameOfAModelOfTheWorkspaceIsNotFree [

	| workspace woodland |
	workspace := CMWorkspace createAt: fileSystem root / 'Research'.
	woodland := workspace modelsFolder / 'My woods'.
	woodland ensureCreateDirectory.
	woodland / 'cormas.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{ "baseline" : "Woodland" }' ].
	self
		should: [ workspace checkNameIsFree: 'Woodland' ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'Woodland') ]
]

{ #category : 'tests' }
CMWorkspaceTest >> testNewFilesAreNamedAfterTheTimeAndNeverReplaceEachOther [

	| research output first second |
	research := CMWorkspace createAt: fileSystem root / 'Research'.
	output := research modelsFolder / 'Forest' / 'output'.
	output ensureCreateDirectory.
	first := research newFileNamed: 'data' extension: 'csv' in: output.
	first writeStreamDo: [ :stream | stream nextPutAll: '1' ].
	second := research newFileNamed: 'data' extension: 'csv' in: output.
	self deny: second equals: first.
	self deny: second exists.
	self assert: second parent equals: output.
	self assert: (first basename beginsWith: 'data ').
	self assert: (first basename endsWith: '.csv')
]

{ #category : 'tests' }
CMWorkspaceTest >> testRenameOfAnExampleRaisesAnError [

	| workspace model |
	workspace := CMWorkspace createAt: fileSystem root / 'Research'.
	model := self installIn: workspace modelNamed: 'Firefighters'.
	model folder: workspace examplesFolder / 'Firefighters'.
	self
		should: [ workspace rename: 'Firefighters' to: 'MyFirefighters' ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'example') ]
]

{ #category : 'tests' }
CMWorkspaceTest >> testRenameToTheNameOfAnotherModelRaisesAnError [

	| workspace woodland |
	workspace := CMWorkspace createAt: fileSystem root / 'Research'.
	self installIn: workspace modelNamed: 'Forest'.
	woodland := workspace modelsFolder / 'My woods'.
	woodland ensureCreateDirectory.
	woodland / 'cormas.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{ "baseline" : "Woodland" }' ].
	self
		should: [ workspace rename: 'Forest' to: 'Woodland' ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: 'Woodland') ]
]

{ #category : 'tests' }
CMWorkspaceTest >> testSavingAModelWhoseFolderWasRenamedFollowsIt [

	| research model renamed |
	research := CMWorkspace createAt: fileSystem root / 'Research'.
	model := self installIn: research modelNamed: 'Forest'.
	renamed := research modelsFolder / 'Forest renamed'.
	renamed ensureCreateDirectory.
	renamed / 'cormas.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{ "baseline": "Forest" }' ].
	model save: Dictionary new over: #(  ).
	self assert: model folder equals: renamed.
	self assert: model isSaved
]

{ #category : 'tests' }
CMWorkspaceTest >> testWorkspaceIsNotFoundOnceItsFolderIsGone [

	| workspace |
	workspace := CMWorkspace createAt: fileSystem / 'Cormas'.
	self assert: workspace isFound.
	(fileSystem / 'Cormas') deleteAll.
	self deny: workspace isFound
]
