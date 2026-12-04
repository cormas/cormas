"
I test the models of `Models` that are at a tag or a commit of their git repository rather than on a branch: how they are named, cloned, registered with Iceberg and copied.

I work on a small git repository in the temporary folder, without any network, and delete it after each test. The rule that makes a folder read-only needs no repository, so `CMModelFolderTest` tests it in memory.
"
Class {
	#name : 'CMReadOnlyVersionTest',
	#superclass : 'TestCase',
	#instVars : [
		'workspace',
		'previousWorkspace',
		'forest',
		'git'
	],
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMReadOnlyVersionTest >> commit: parents [
	"Commit every file of the repository, signed by nobody in particular, so that the git configuration of the computer is not needed"

	| signature index |
	signature := LGitSignature name: 'Cormas' email: 'cormas@example.org'.
	index := git index.
	index
		addAll;
		writeToDisk.
	(LGitCommitBuilder of: git)
		tree: (LGitTree of: git fromId: index writeTreeAndReturnOid);
		message: 'Change Forest';
		parents: parents;
		updateReference: 'HEAD';
		author: signature;
		committer: signature;
		writeCommit
]

{ #category : 'helpers' }
CMReadOnlyVersionTest >> detach: aModelFolder [
	"Leave the branch, as git checkout --detach does"

	| repository |
	repository := LGitRepository on: aModelFolder location.
	repository open.
	repository setHeadDetached: (repository revparse: 'HEAD^{commit}')
]

{ #category : 'helpers' }
CMReadOnlyVersionTest >> installedModelIn: aModelFolder [
	"Return the model without loading any code, which would make the test slow"

	^ CMInstalledModel
		  in: workspace
		  baselineName: 'Forest'
		  folder: aModelFolder location
]

{ #category : 'helpers' }
CMReadOnlyVersionTest >> repositoryIn: aFolder [
	"Make a git repository holding the model Forest, on a branch with one commit, tagged v1.0.0. Return its model folder"

	aFolder ensureCreateDirectory.
	aFolder / 'cormas.json' writeStreamDo: [ :stream |
		stream nextPutAll: '{ "baseline": "Forest" }' ].
	git := LGitRepository on: aFolder.
	git init.
	self commit: #(  ).
	git
		createTag: 'v1.0.0'
		targetId: (git revparse: 'HEAD^{commit}') id
		force: false.
	^ CMModelFolder in: workspace at: aFolder
]

{ #category : 'running' }
CMReadOnlyVersionTest >> setUp [

	super setUp.
	previousWorkspace := CMWorkspace instVarNamed: 'current'.
	workspace := CMWorkspace createAt:
		             FileLocator temp asFileReference
		             / ('cormas-' , UUID new asString).
	CMWorkspace current: workspace.
	forest := self repositoryIn: workspace modelsFolder / 'Forest'
]

{ #category : 'running' }
CMReadOnlyVersionTest >> tearDown [

	CMWorkspace instVarNamed: 'current' put: previousWorkspace.
	workspace folders do: [ :each |
		workspace forgetIcebergRepositoriesAt: each location ].
	workspace location ensureDeleteAll.
	super tearDown
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testChangeToAVersionIsAskedAboutAndNotSaved [

	| model asked |
	self detach: forest.
	model := self installedModelIn: forest.
	asked := false.
	[
		model
			save: (Dictionary with: 'src/Forest.st' -> #[ 1 ])
			over: #( 'src/Forest.st' ) ]
		on: CMOldVersionEdited
		do: [ :question |
				asked := true.
				question resume: false ].
	self assert: asked.
	self deny: model isSaved.
	self deny: (forest location / 'src' / 'Forest.st') exists
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testCodeThatIcebergLoadsIsNotAChangeToAVersion [
	"Iceberg loads the code of a branch into the image before it switches the folder to that branch"

	| model asked repository |
	self detach: forest.
	model := self installedModelIn: forest.
	workspace registerWithIceberg: model.
	repository := (workspace icebergRepositoriesAt: forest location)
		              first.
	asked := false.
	[
		repository workingCopy ignoreNotificationsDuring: [
				model
					save: (Dictionary with: 'src/Forest.st' -> #[ 1 ])
					over: #( 'src/Forest.st' ) ] ]
		on: CMOldVersionEdited
		do: [ :question |
				asked := true.
				question resume: false ].
	self deny: asked.
	self assert: model isSaved.
	self deny: (forest location / 'src' / 'Forest.st') exists
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testCopyOfAnExampleAtACommitCanBeChanged [
	"The examples of a released Cormas are at a commit: their copy would be read-only if it kept their git repository"

	| example model |
	example := self repositoryIn: workspace examplesFolder / 'Forest'.
	self detach: example.
	model := self installedModelIn: example.
	[ workspace copyEditedExample: model ]
		on: CMExampleEdited
		do: [ :question | question resume: true ].
	self assert: model folder parent equals: workspace modelsFolder.
	self deny:
		(CMModelFolder in: workspace at: model folder) isReadOnlyVersion
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testCopyOfAnExampleOnABranchKeepsItsRepository [

	| model |
	model := self installedModelIn:
		         (self repositoryIn: workspace examplesFolder / 'Forest').
	[ workspace copyEditedExample: model ]
		on: CMExampleEdited
		do: [ :question | question resume: true ].
	self assert:
		(CMModelFolder in: workspace at: model folder) isGitRepository
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testFolderOfAVersionIsAReadOnlyCloneNamedAfterIt [

	| version |
	version := workspace folderOfVersion: 'v1.0.0' of: forest.
	self assert: version name equals: 'Forest v1.0.0'.
	self assert: version isReadOnlyVersion.
	self assert: version versionName equals: 'v1.0.0'.
	self deny: forest isReadOnlyVersion
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testFolderOfAVersionIsReused [

	| version |
	version := workspace folderOfVersion: 'v1.0.0' of: forest.
	self
		assert: (workspace folderOfVersion: 'v1.0.0' of: forest) location
		equals: version location
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testFolderOfAVersionSwitchedToABranchIsNotReused [
	"A modeler may switch the clone to a branch to work in it: it is not the version any more"

	| version head |
	version := workspace folderOfVersion: 'v1.0.0' of: forest.
	head := version location / '.git' / 'HEAD'.
	head ensureDelete.
	head writeStreamDo: [ :stream |
		stream nextPutAll: (forest location / '.git' / 'HEAD') contents ].
	self
		deny: (workspace folderOfVersion: 'v1.0.0' of: forest) location
		equals: version location
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testModelThatWasNotClonedFromAnotherFolderHasNoWorkingFolder [

	self detach: forest.
	self assert: forest workingFolder isNil
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testNewModelFromAVersionLeavesItsFolderToIcebergNoMore [

	| model |
	self detach: forest.
	model := self installedModelIn: forest.
	workspace registerWithIceberg: model.
	[ workspace editOldVersion: model ]
		on: CMOldVersionEdited
		do: [ :question | question resume: true ].
	self assert:
		(workspace icebergRepositoriesAt: forest location) isEmpty
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testQuestionWithoutAWorkingFolderSaysToSwitchToABranch [

	self detach: forest.
	self
		assert:
			(CMOldVersionEdited new model: (self installedModelIn: forest))
				messageText
		equals:
		'Forest is at v1.0.0, not on a branch. Switch to a branch to change it.'
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testReadOnlyVersionIsRegisteredWithIceberg [
	"So that the modeler can go back to a branch from Iceberg"

	| version |
	version := workspace folderOfVersion: 'v1.0.0' of: forest.
	workspace registerWithIceberg: (self installedModelIn: version).
	self
		assert: (workspace icebergRepositoriesAt: version location) size
		equals: 1
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testVersionNameIsTheTagOfTheCommit [

	self detach: forest.
	self assert: forest versionName equals: 'v1.0.0'
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testVersionNameWithoutATagIsTheShortCommitId [

	forest location / 'README.md' writeStreamDo: [ :stream |
		stream nextPutAll: 'A forest' ].
	self commit: { (git revparse: 'HEAD^{commit}') }.
	self detach: forest.
	self assert: forest versionName equals: (forest commit first: 7)
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testWorkingFolderOfAVersionIsTheFolderItWasClonedFrom [

	self
		assert:
			(workspace folderOfVersion: 'v1.0.0' of: forest) workingFolder
				location
		equals: forest location
]
