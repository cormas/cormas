"
I test the models of `Models` that are at a tag or a commit of their git repository rather than on a branch: how they are named, cloned, registered with Iceberg and copied.

I work on a small git repository in the temporary folder, without any network, and delete it after each test. The rule that makes a folder read-only needs no repository, so `CMModelFolderTest` tests it in memory.
"
Class {
	#name : 'CMReadOnlyVersionTest',
	#superclass : 'CMGitRepositoryTest',
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMReadOnlyVersionTest >> copyOf: anExample [
	"Copy the example as when the modeler accepts to make their own copy, and return the folder of the copy"

	[ workspace copyEditedExample: anExample ]
		on: CMExampleEdited
		do: [ :question | question resume: true ].
	^ CMModelFolder in: workspace at: anExample folder
]

{ #category : 'helpers' }
CMReadOnlyVersionTest >> exampleBehindDev [
	"Return the model of an example cloned at the tag v1.0.0, as a released Cormas downloads it, while the branch dev of its origin has a later commit"

	| origin example |
	origin := self repositoryIn: workspace location / 'origin'.
	git setHead: (git createBranch: 'dev' target: git head force: false).
	origin location / 'later.txt' writeStreamDo: [ :stream |
		stream nextPutAll: 'later' ].
	self commit: { (git revparse: 'HEAD^{commit}') }.
	example := CMModelFolder
		           in: workspace
		           at: workspace examplesFolder / 'Forest'.
	workspace clone: origin location fullName to: example location.
	workspace checkOutTag: 'v1.0.0' in: example.
	^ self installedModelIn: example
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
CMReadOnlyVersionTest >> testCopyOfAnExampleLeavesGitBehind [
	"The copy is for modelers who do not use git: contributing starts from the branch dev instead"

	| copy |
	copy := self copyOf: self exampleBehindDev.
	self assert: copy location parent equals: workspace modelsFolder.
	self deny: copy isGitRepository.
	self deny: copy isReadOnlyVersion
]

{ #category : 'tests' }
CMReadOnlyVersionTest >> testDevelopmentFolderOfAnExampleIsAtTheLatestCommitOfDev [

	| example folder repository |
	example := CMModelFolder
		           in: workspace
		           at: self exampleBehindDev folder.
	folder := workspace developmentFolderOf: example.
	self assert: folder location parent equals: workspace modelsFolder.
	self deny: folder isReadOnlyVersion.
	self assert: (folder location / 'later.txt') exists.
	self
		assert: folder commit
		equals: (git revparse: 'HEAD^{commit}') id hexString.
	repository := IceRepositoryCreator new
		              location: folder location;
		              createRepository.
	self assert: repository branch name equals: 'dev'.
	self assert: repository branch upstream name equals: 'origin/dev'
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
CMReadOnlyVersionTest >> testVersionNameIsTheTagOfTheCommit [

	self detach: forest.
	self assert: forest versionName equals: 'v1.0.0'
]
