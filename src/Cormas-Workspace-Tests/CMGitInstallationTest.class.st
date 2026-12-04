"
I test `CMWorkspace>>installModelFrom:`: which version it checks out, where the model goes, what it asks and what it leaves when it fails.

The repository is in the temporary folder and its address is a `file://` one, so I use no network. `CMWorkspaceMock` installs the models without loading them.
"
Class {
	#name : 'CMGitInstallationTest',
	#superclass : 'CMGitRepositoryTest',
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMGitInstallationTest >> assertInstalling: aVersion failsWith: aText [
	"The error says aText and nothing is left in Models"

	self
		should: [ self install: aVersion ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
		self assert: (error messageText includesSubstring: aText) ].
	self assertEmpty: self modelFolders
]

{ #category : 'helpers' }
CMGitInstallationTest >> install: aVersion [

	workspace installModelFrom:
		'file://' , forest location fullName , ':' , aVersion
]

{ #category : 'helpers' }
CMGitInstallationTest >> install: aVersion answering: aBoolean [
	"Return the questions asked"

	| questions |
	questions := OrderedCollection new.
	[ self install: aVersion ]
		on: CMInstallationQuestion
		do: [ :each |
				questions add: each.
				each resume: aBoolean ].
	^ questions
]

{ #category : 'helpers' }
CMGitInstallationTest >> installWithoutAVersionAnswering: aBoolean [
	"Return the questions asked"

	| questions |
	questions := OrderedCollection new.
	[ workspace installModelFrom: 'file://' , forest location fullName ]
		on: CMInstallationQuestion
		do: [ :each |
				questions add: each.
				each resume: aBoolean ].
	^ questions
]

{ #category : 'helpers' }
CMGitInstallationTest >> installedFolder [

	^ CMModelFolder
		  in: workspace
		  at: (workspace installedModelNamed: 'Forest') folder
]

{ #category : 'helpers' }
CMGitInstallationTest >> modelFolders [
	"Return the names of everything in Models, hidden folders included"

	^ (workspace modelsFolder children collect: [ :each | each basename ])
		  sorted
]

{ #category : 'running' }
CMGitInstallationTest >> setUp [
	"The repository has the tag v1.0.0, then a later commit on its branch dev. Nothing is in Models"

	super setUp.
	forest location deleteAll.
	forest := self repositoryIn: workspace location / 'forest-model'.
	git setHead: (git createBranch: 'dev' target: git head force: false).
	forest location / 'later.txt' writeStreamDo: [ :stream |
		stream nextPutAll: 'later' ].
	self commit: { (git revparse: 'HEAD^{commit}') }
]

{ #category : 'tests - versions' }
CMGitInstallationTest >> testABranchIsInstalledInAFolderNamedAfterTheRepository [

	self install: 'dev'.
	self assert: self modelFolders equals: #( 'forest-model' ).
	self assert: (self installedFolder isOnBranch: 'dev').
	self assert: (self installedFolder location / 'later.txt') exists
]

{ #category : 'tests - versions' }
CMGitInstallationTest >> testACommitIsInstalledReadOnlyInAFolderNamedAfterItsShortId [

	| commit |
	commit := forest commit.
	self install: commit.
	self
		assert: self modelFolders
		equals: { ('forest-model ' , (commit first: 7)) }.
	self assert: self installedFolder commit equals: commit
]

{ #category : 'tests - failures' }
CMGitInstallationTest >> testAFailedInstallationLeavesTheWorkspaceAsItWas [

	self install: 'dev'.
	workspace failToInstall: 'forest-model v1.0.0'.
	self
		should: [ self install: 'v1.0.0' answering: true ]
		raise: CMWorkspaceError.
	self assert: self modelFolders equals: #( 'forest-model' ).
	self assert: self installedFolder name equals: 'forest-model'
]

{ #category : 'tests - failures' }
CMGitInstallationTest >> testAFailureAfterReplacingNamesTheBackup [

	self install: 'dev'.
	workspace failToInstall: 'forest-model'.
	self
		should: [ self install: 'dev' answering: true ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
				self assert: (error messageText includesSubstring:
						 workspace backupsFolder files first fullName) ]
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testAModelThatIsRefusedOnceDownloadedChangesNothing [
	"The model list warns about the Cormas a model was made with once it is downloaded, before anything changes"

	| refused |
	workspace
		installModelFrom: 'file://' , forest location fullName , ':dev'
		if: [ :folder |
				refused := folder baselineName.
				false ].
	self assert: refused equals: 'Forest'.
	self assertEmpty: self modelFolders.
	self deny: (workspace isInstalled: 'Forest')
]

{ #category : 'tests - failures' }
CMGitInstallationTest >> testARepositoryThatCannotBeClonedRaisesAnError [

	forest location deleteAll.
	self assertInstalling: 'dev' failsWith: 'forest-model'
]

{ #category : 'tests - failures' }
CMGitInstallationTest >> testARepositoryWithoutAModelRaisesAnError [

	(forest location / 'cormas.json') delete.
	self commit: { (git revparse: 'HEAD^{commit}') }.
	self assertInstalling: 'dev' failsWith: 'cormas.json'
]

{ #category : 'tests - versions' }
CMGitInstallationTest >> testAShortCommitIdIsAVersion [

	self install: (forest commit first: 7).
	self assert: self installedFolder commit equals: forest commit
]

{ #category : 'tests - versions' }
CMGitInstallationTest >> testATagIsInstalledReadOnlyInItsOwnFolder [

	self install: 'v1.0.0'.
	self assert: self modelFolders equals: #( 'forest-model v1.0.0' ).
	self assert: self installedFolder isReadOnlyVersion.
	self deny: (self installedFolder location / 'later.txt') exists
]

{ #category : 'tests - versions' }
CMGitInstallationTest >> testATagWithASlashMakesOneFolder [

	git
		createTag: 'release/1.0'
		targetId: (git revparse: 'HEAD^{commit}') id
		force: false.
	self install: 'release/1.0'.
	self
		assert: self modelFolders
		equals: #( 'forest-model release-1.0' )
]

{ #category : 'tests - failures' }
CMGitInstallationTest >> testAVersionThatIsBothABranchAndATagRaisesAnError [

	git
		createTag: 'dev'
		targetId: (git revparse: 'HEAD^{commit}') id
		force: false.
	self assertInstalling: 'dev' failsWith: 'both a branch and a tag'
]

{ #category : 'tests - failures' }
CMGitInstallationTest >> testAnUnknownVersionRaisesAnError [

	#( 'v9' 'HEAD' 'v1.0.0~0' 'abcdef0' ) do: [ :each |
		self assertInstalling: each failsWith: each ]
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testInstallingAnotherVersionKeepsTheFolderOfTheInstalledOne [

	| questions |
	self install: 'dev'.
	questions := self install: 'v1.0.0' answering: true.
	self assert: questions size equals: 1.
	self
		assert: questions first messageText
		equals:
		'Forest is installed from Models/forest-model. Install v1.0.0 instead? Your folder will not be changed.'.
	self
		assert: self modelFolders
		equals: #( 'forest-model' 'forest-model v1.0.0' ).
	self assert: self installedFolder name equals: 'forest-model v1.0.0'
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testQuestionNamesTheDefaultBranch [

	| questions |
	self install: 'v1.0.0'.
	questions := self installWithoutAVersionAnswering: false.
	self
		assert: questions first messageText
		equals:
		'Forest is installed from Models/forest-model v1.0.0. Install dev instead? Your folder will not be changed.'
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testRefusingAnotherVersionChangesNothing [

	self install: 'dev'.
	self install: 'v1.0.0' answering: false.
	self assert: self modelFolders equals: #( 'forest-model' ).
	self assert: self installedFolder name equals: 'forest-model'
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testRefusingToReplaceChangesNothing [

	self install: 'dev'.
	(self installedFolder location / 'mine.txt') ensureCreateFile.
	self install: 'dev' answering: false.
	self assert: self modelFolders equals: #( 'forest-model' ).
	self assert: (self installedFolder location / 'mine.txt') exists.
	self deny: workspace backupsFolder exists
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testReplacingAFolderWhileAnotherVersionIsInstalledAsksBoth [

	self install: 'dev'.
	self install: 'v1.0.0' answering: true.
	self assert: (self install: 'dev' answering: true) size equals: 2.
	self
		assert: self modelFolders
		equals: #( 'forest-model' 'forest-model v1.0.0' ).
	self assert: self installedFolder name equals: 'forest-model'
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testReplacingTheWorkingFolderBacksItUp [

	| questions |
	self install: 'dev'.
	(self installedFolder location / 'mine.txt') ensureCreateFile.
	questions := self install: 'dev' answering: true.
	self assert: questions size equals: 1.
	self
		assert: questions first messageText
		equals:
		'Forest is already in your workspace, in Models/forest-model. Replace it with the version from Git? The current folder will be backed up first.'.
	self assert: self modelFolders equals: #( 'forest-model' ).
	self deny: (self installedFolder location / 'mine.txt') exists.
	self assert: workspace backupsFolder files size equals: 1
]

{ #category : 'tests - questions' }
CMGitInstallationTest >> testSeveralFoldersThatCouldBeReplacedRaiseAnError [

	self install: 'dev'.
	self installedFolder location copyAllTo:
		workspace modelsFolder / 'my forest'.
	self
		should: [ self install: 'dev' ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
				self assert:
					(error messageText includesSubstring: 'Models/forest-model').
				self assert:
					(error messageText includesSubstring: 'Models/my forest') ].
	self
		assert: self modelFolders
		equals: #( 'forest-model' 'my forest' )
]

{ #category : 'tests - versions' }
CMGitInstallationTest >> testWithoutAVersionTheDefaultBranchIsInstalled [
	"The default branch of the repository is dev, the one it is on"

	self installWithoutAVersionAnswering: true.
	self assert: self modelFolders equals: #( 'forest-model' ).
	self assert: (self installedFolder isOnBranch: 'dev').
	self deny: self installedFolder isReadOnlyVersion
]

{ #category : 'running' }
CMGitInstallationTest >> workspaceClass [

	^ CMWorkspaceMock
]
