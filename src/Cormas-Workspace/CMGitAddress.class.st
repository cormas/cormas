"
I represent where to get a version of a model with git: the address of a repository, on any host, and a branch, a tag or a commit of it.

## Responsibility:

- I split a string such as `https://github.com/owner/repository:v1.0.0` at the colon before the version, whatever other colons the address of the repository has.
- I refuse a string that is not the address of a repository followed by a version.
- I know the name of the repository, which names the folder of the model.

## Collaborators:

- `CMWorkspace` clones my `url` and checks out my `version` in `installModelFrom:`.
- `CMWorkspaceError` is what I raise for a string I refuse.

## Public API and Key Messages

- `CMGitAddress fromString: aString` creates an address.
- `url`, `version` and `repositoryName` are its parts.

```smalltalk
(CMGitAddress fromString: 'git@github.com:JoaquinAmeller/amaea-model:v0.1.0') repositoryName ""'amaea-model'""
```

## Internal Representation

- `url` is the address of the repository, with SSH or HTTPS, as git takes it.
- `version` is the name of a branch or a tag, or the id of a commit. I do not know which one: only a clone of the repository does.

"
Class {
	#name : 'CMGitAddress',
	#superclass : 'Object',
	#instVars : [
		'url',
		'version'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'instance creation' }
CMGitAddress class >> fromString: aString [
	"Split aString at its last colon: git allows none in the name of a branch or a tag. Raise a CMWorkspaceError when what comes before is not the address of a repository, as when the version is missing"

	| address index url version |
	address := aString trimBoth.
	index := address lastIndexOf: $:.
	url := address first: (index - 1 max: 0).
	version := address allButFirst: index.
	(version isEmpty or: [ (self pathOf: url) isEmpty ]) ifTrue: [
			CMWorkspaceError signal: '''' , address
				,
				''' is not the address of a git repository followed by a version. Add a branch, a tag or a commit, as in https://github.com/owner/repository:v1.0.0' ].
	^ self new setUrl: url version: version
]

{ #category : 'instance creation' }
CMGitAddress class >> pathOf: aUrl [
	"Return where the repository is on its host: what follows the first slash in https://host/owner/repository, or the colon in git@host:owner/repository. Return an empty string when there is nothing there"

	| index separator start |
	index := aUrl indexOfSubCollection: '://'.
	separator := index = 0
		             ifTrue: [ $: ]
		             ifFalse: [ $/ ].
	start := aUrl
		         indexOf: separator
		         startingAt: (index = 0
				          ifTrue: [ 1 ]
				          ifFalse: [ index + 3 ])
		         ifAbsent: [ ^ '' ].
	^ (aUrl allButFirst: start) trimRight: [ :each | each = $/ ]
]

{ #category : 'testing' }
CMGitAddress >> isVersionLikeACommit [
	"Answer whether my version can be the id of a commit, whole or shortened"

	^ (version size between: 4 and: 40) and: [
		  version allSatisfy: [ :each |
			  '0123456789abcdefABCDEF' includes: each ] ]
]

{ #category : 'accessing' }
CMGitAddress >> repositoryName [
	"Return the last part of the address, without the .git that some hosts add"

	^ (url findTokens: '/:') last withoutSuffix: '.git'
]

{ #category : 'initialization' }
CMGitAddress >> setUrl: aUrl version: aVersion [

	url := aUrl.
	version := aVersion
]

{ #category : 'accessing' }
CMGitAddress >> url [

	^ url
]

{ #category : 'accessing' }
CMGitAddress >> version [

	^ version
]
