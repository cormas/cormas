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
CMGitAddress class >> fromIncompleteString: aString [
	"Return what aString already says of an address, as while a modeler types it. Split it at its last colon, because git allows none in the name of a branch or a tag, unless that colon belongs to the address of the repository: then the version is empty"

	| string index address |
	string := aString trimBoth.
	index := string lastIndexOf: $:.
	address := self new
		           setUrl: (string first: (index - 1 max: 0))
		           version: (string allButFirst: index).
	^ address hasRepository
		  ifTrue: [ address ]
		  ifFalse: [ self new setUrl: string version: '' ]
]

{ #category : 'instance creation' }
CMGitAddress class >> fromString: aString [
	"Return the address that aString writes. Raise a CMWorkspaceError when it is not the address of a repository followed by a version, as when the version is missing"

	| address |
	address := self fromIncompleteString: aString.
	address isComplete ifFalse: [
			CMWorkspaceError signal: '''' , aString trimBoth
				,
				''' is not the address of a git repository followed by a version. Add a branch, a tag or a commit, as in https://github.com/owner/repository:v1.0.0' ].
	^ address
]

{ #category : 'testing' }
CMGitAddress >> hasRepository [
	"Answer whether my url says where the repository is on its host"

	^ self pathParts isNotEmpty
]

{ #category : 'private' }
CMGitAddress >> hasScheme [

	^ url includesSubstring: '://'
]

{ #category : 'accessing' }
CMGitAddress >> host [
	"Return the host, with its port if it has one, but without the user git that SSH needs"

	^ (self urlWithoutScheme copyUpTo: self hostSeparator)
		  withoutPrefix: 'git@'
]

{ #category : 'private' }
CMGitAddress >> hostSeparator [
	"Return what follows the host: a slash in https://host/owner/repository, a colon in git@host:owner/repository"

	^ self hasScheme
		  ifTrue: [ $/ ]
		  ifFalse: [ $: ]
]

{ #category : 'testing' }
CMGitAddress >> isComplete [

	^ self hasRepository and: [ version isNotEmpty ]
]

{ #category : 'testing' }
CMGitAddress >> isHttps [

	^ url beginsWith: 'https://'
]

{ #category : 'testing' }
CMGitAddress >> isSsh [
	"Answer whether my url is written as ssh://git@host/owner/repository or, shorter, as git@host:owner/repository"

	^ (url beginsWith: 'ssh://') or: [
		  self hasScheme not and: [ url includes: $: ] ]
]

{ #category : 'testing' }
CMGitAddress >> isVersionLikeACommit [
	"Answer whether my version can be the id of a commit, whole or shortened"

	^ (version size between: 4 and: 40) and: [
		  version allSatisfy: [ :each |
			  '0123456789abcdefABCDEF' includes: each ] ]
]

{ #category : 'accessing' }
CMGitAddress >> owner [
	"Return who the repository belongs to on its host, such as 'owner' or 'group/subgroup'"

	^ '/' join: (self pathParts allButLast: (1 min: self pathParts size))
]

{ #category : 'private' }
CMGitAddress >> pathParts [

	^ (self urlWithoutScheme copyAfter: self hostSeparator) findTokens:
		  '/'
]

{ #category : 'accessing' }
CMGitAddress >> repositoryName [
	"Return the last part of the address, without the .git that some hosts add"

	^ self pathParts
		  ifEmpty: [ '' ]
		  ifNotEmpty: [ :parts | parts last withoutSuffix: '.git' ]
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

{ #category : 'private' }
CMGitAddress >> urlWithoutScheme [

	^ self hasScheme
		  ifTrue: [ url allButFirst: (url indexOfSubCollection: '://') + 2 ]
		  ifFalse: [ url ]
]

{ #category : 'accessing' }
CMGitAddress >> version [

	^ version
]
