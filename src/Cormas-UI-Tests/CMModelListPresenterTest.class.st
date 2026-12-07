"
I test the model list on a workspace in memory, without opening its window.
"
Class {
	#name : 'CMModelListPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'workspace',
		'presenter'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'helpers' }
CMModelListPresenterTest >> fixLabelsOf: anEntry [
	"The labels of the actions that fix a problem, leaving out the packages to add, which a model recorded as installed without its code does not have"

	^ self labelsOf: ((CMModelAction fixSelectors collect: [ :each |
			    CMModelAction perform: each ]) select: [ :each |
			   each appliesTo: anEntry ])
]

{ #category : 'helpers' }
CMModelListPresenterTest >> installModelNamed: aBaselineName [
	"Record a model as installed from a folder of Models, without loading any code"

	(workspace instVarNamed: 'installed')
		at: aBaselineName
		put: (CMInstalledModel
				 in: workspace
				 baselineName: aBaselineName
				 folder: workspace modelsFolder / aBaselineName)
]

{ #category : 'helpers' }
CMModelListPresenterTest >> labelsOf: actions [

	^ (actions collect: [ :each | each label ]) asArray
]

{ #category : 'helpers' }
CMModelListPresenterTest >> press: aPoint [
	"Press the mouse button there and release it, through the hand, as Morphic decides what gets the events"

	| hand |
	hand := self currentWorld activeHand.
	#( mouseDown 4 mouseUp 0 ) pairsDo: [ :type :buttons |
			hand handleEvent: (MouseButtonEvent new
					 setType: type
					 position: aPoint
					 which: 4
					 buttons: buttons
					 hand: hand
					 stamp: Time millisecondClockValue) ]
]

{ #category : 'running' }
CMModelListPresenterTest >> setUp [

	super setUp.
	workspace := CMWorkspace createAt: FileSystem memory / 'Cormas'.
	(workspace modelsFolder / 'Forest') ensureCreateDirectory.
	workspace modelsFolder / 'Forest' / 'cormas.json' writeStreamDo: [
		:stream | stream nextPutAll: '{ "baseline": "Forest" }' ].
	presenter := CMModelListPresenter on: workspace
]

{ #category : 'tests' }
CMModelListPresenterTest >> testActionsOfAModelThatIsNotInstalled [

	| entry |
	entry := presenter myModels items first.
	self assert: entry state equals: 'Not installed'.
	self
		assert: (self labelsOf: (CMModelAction mainFor: entry))
		equals: #( 'Install' ).
	self
		assert: (self labelsOf: (CMModelAction secondaryFor: entry))
		equals: #( 'Export…' 'Open folder' 'Delete…' ).
	self assert: (CMModelAction fixesFor: entry) isEmpty
]

{ #category : 'tests' }
CMModelListPresenterTest >> testExampleCannotBeRenamedNorExported [

	| entry |
	self writeModelNamed: 'Conway' in: workspace location / 'Examples'.
	presenter updateEntries.
	entry := presenter examples items first.
	self
		assert: (self labelsOf: (CMModelAction mainFor: entry))
		equals: #( 'Install' ).
	self
		assert: (self labelsOf: (CMModelAction secondaryFor: entry))
		equals: #( 'Open folder' 'Delete…' )
]

{ #category : 'tests' }
CMModelListPresenterTest >> testInstalledModelIsSelectedWhateverItsFolderIsNamed [
	"A model installed from git is in a folder named after its repository and its version. The preview needs a baseline that is in the image: use the one of Cormas"

	| folder |
	self writeModelNamed: 'Cormas' in: workspace modelsFolder.
	folder := workspace modelsFolder / 'cormas-model v1.0.0'.
	workspace modelsFolder / 'Cormas' renameTo: folder basename.
	(workspace instVarNamed: 'installed')
		at: 'Cormas'
		put:
		(CMInstalledModel
			 in: workspace
			 baselineName: 'Cormas'
			 folder: folder).
	presenter updateEntries.
	presenter selectInstalledModelNamed: 'Cormas'.
	self assert: presenter preview entry folder location equals: folder
]

{ #category : 'tests' }
CMModelListPresenterTest >> testInstalledModelWhoseFolderIsGoneIsListedAndCanBeRestoredOrUninstalled [

	| entry |
	self installModelNamed: 'Lost'.
	workspace refresh.
	presenter updateEntries.
	entry := presenter myModels items detect: [ :each |
		         each name = 'Lost' ].
	self assert: entry state equals: 'Folder missing'.
	self
		assert: (self labelsOf: (CMModelAction mainFor: entry))
		equals: #( 'Simulate' ).
	self
		assert: (self fixLabelsOf: entry)
		equals: #( 'Restore folder' 'Remove from image' )
]

{ #category : 'tests' }
CMModelListPresenterTest >> testModelInSeveralFoldersExplainsToKeepOnlyOne [

	| entry |
	#( 'Lost backup' 'Lost 2025' ) do: [ :each |
			| folder |
			folder := workspace modelsFolder / each.
			folder ensureCreateDirectory.
			folder / 'cormas.json' writeStreamDo: [ :stream |
				stream nextPutAll: '{ "baseline": "Lost" }' ] ].
	self installModelNamed: 'Lost'.
	workspace refresh.
	presenter updateEntries.
	entry := presenter myModels items detect: [ :each |
		         each name = 'Lost' and: [ each state = 'Folder missing' ] ].
	self
		assert: entry note
		equals: 'In several folders: Lost 2025, Lost backup. Keep only one'.
	self
		assert: (self fixLabelsOf: entry)
		equals: #( 'Reload from folder' 'Remove from image' )
]

{ #category : 'tests' }
CMModelListPresenterTest >> testModelsAndExamplesAreListedApart [

	self writeModelNamed: 'Conway' in: workspace location / 'Examples'.
	presenter updateEntries.
	self
		assert:
		(presenter myModels items collect: [ :each | each name ]) asArray
		equals: #( 'Forest' ).
	self
		assert:
		(presenter examples items collect: [ :each | each name ]) asArray
		equals: #( 'Conway' ).
	self
		assert: presenter examples items first state
		equals: 'Downloaded'
]

{ #category : 'tests' }
CMModelListPresenterTest >> testModelsAtRiskComeFirst [

	self installModelNamed: 'Lost'.
	workspace refresh.
	presenter updateEntries.
	self
		assert:
		(presenter myModels items collect: [ :each | each name ]) asArray
		equals: #( 'Lost' 'Forest' )
]

{ #category : 'tests' }
CMModelListPresenterTest >> testSelectingAFolderDeletedOutsideCormasShowsTheFoldersAgain [

	(workspace modelsFolder / 'Forest') ensureDeleteAll.
	presenter myModels selectItem: presenter myModels items first.
	self assert: presenter myModels items isEmpty
]

{ #category : 'tests' }
CMModelListPresenterTest >> testWindowFollowsTheWorkspaceThatReplacesItsOwn [

	| teaching previous |
	teaching := CMWorkspace createAt: FileSystem memory / 'Teaching'.
	previous := CMWorkspace instVarNamed: 'current'.
	[
		CMWorkspace current: workspace.
		CMWorkspace changeTo: teaching.
		self
			assert: (presenter instVarNamed: 'workspace')
			identicalTo: teaching.
		self assert: presenter myModels items isEmpty ] ensure: [
		CMWorkspace instVarNamed: 'current' put: previous ]
]

{ #category : 'helpers' }
CMModelListPresenterTest >> writeModelNamed: aBaselineName in: aFolder [

	(aFolder / aBaselineName) ensureCreateDirectory.
	aFolder / aBaselineName / 'cormas.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{ "baseline": "' , aBaselineName , '" }' ]
]
