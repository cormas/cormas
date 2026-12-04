"
I am the abstract superclass of the tests that work on git repositories.

I make a workspace in the temporary folder, with small git repositories made without any network, and delete it after each test. `git` is the repository made last.
"
Class {
	#name : 'CMGitRepositoryTest',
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

{ #category : 'testing' }
CMGitRepositoryTest class >> isAbstract [

	^ self name = #CMGitRepositoryTest
]

{ #category : 'helpers' }
CMGitRepositoryTest >> commit: parents [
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
CMGitRepositoryTest >> detach: aModelFolder [
	"Leave the branch, as git checkout --detach does"

	| repository |
	repository := LGitRepository on: aModelFolder location.
	repository open.
	repository setHeadDetached: (repository revparse: 'HEAD^{commit}')
]

{ #category : 'helpers' }
CMGitRepositoryTest >> installedModelIn: aModelFolder [
	"Return the model without loading any code, which would make the test slow"

	^ CMInstalledModel
		  in: workspace
		  baselineName: 'Forest'
		  folder: aModelFolder location
]

{ #category : 'helpers' }
CMGitRepositoryTest >> repositoryIn: aFolder [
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
CMGitRepositoryTest >> setUp [

	super setUp.
	previousWorkspace := CMWorkspace instVarNamed: 'current'.
	workspace := self workspaceClass createAt:
		             FileLocator temp asFileReference
		             / ('cormas-' , UUID new asString).
	CMWorkspace current: workspace.
	forest := self repositoryIn: workspace modelsFolder / 'Forest'
]

{ #category : 'running' }
CMGitRepositoryTest >> tearDown [

	CMWorkspace instVarNamed: 'current' put: previousWorkspace.
	workspace folders do: [ :each |
		workspace forgetIcebergRepositoriesAt: each location ].
	workspace location ensureDeleteAll.
	super tearDown
]

{ #category : 'running' }
CMGitRepositoryTest >> workspaceClass [

	^ CMWorkspace
]
