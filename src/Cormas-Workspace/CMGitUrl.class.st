"
I represent a Git URL, followed by a version or not: where to get a version of a model with git. I am read from a string or built from my parts, and I write the string that `CMWorkspace>>installModelFrom:` takes.

## Responsibility:

- I know the protocol, the host, the owner, the repository and the version, which is a branch, a tag or a commit. I do not know which of the three: only a clone of the repository does. Without a version, I mean the default branch of the repository.
- I write a URL that I read as it was, because some servers accept no other: with or without `.git`, with another user than `git`, in the short or the long form of SSH.
- I know which parts are missing, and refuse to write a URL without them.

## Collaborators:

- `CMWorkspace` clones my `repositoryUrl` and checks out my `version`, if I have one, in `installModelFrom:`.
- `CMGitInstallationPresenter` shows my parts in its fields and changes them.
- `CMWorkspaceError` is what I raise when I am not complete.

## Public API and Key Messages

- `CMGitUrl fromString: aString` reads a complete URL, and `fromIncompleteString:` what is already typed of one.
- `beHttps`, the default, and `beSsh` choose the protocol.
- `beGithub`, `beGitLab`, `beBitbucket` and `host: aString` choose the host.
- `owner:`, `repository:` and `version:` give the rest. The owner can be a group with subgroups, such as `'group/subgroup'`.
- `buildUrl` returns the whole string, and `repositoryUrl` the part without the version, which git clones.

```smalltalk
CMGitUrl new
	beGithub;
	beSsh;
	owner: 'JoaquinAmeller';
	repository: 'amaea-model';
	version: 'v0.1.0';
	buildUrl ""'git@github.com:JoaquinAmeller/amaea-model:v0.1.0'""
```

## Internal Representation

- `scheme` is what comes before `://`, such as `'https'`, or an empty string for the short form of SSH, `git@host:owner/repository`.
- `user` comes before the `@`: `'git'` for SSH, and usually an empty string for HTTPS.
- `host` includes the port, if there is one.
- `owner`, `repository` and `version` are strings, empty until they are given.

"
Class {
	#name : 'CMGitUrl',
	#superclass : 'Object',
	#instVars : [
		'scheme',
		'user',
		'host',
		'owner',
		'repository',
		'version'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'instance creation' }
CMGitUrl class >> fromIncompleteString: aString [
	"Return what aString already says of a URL, as while a modeler types it. Split it at its last colon, because git allows none in the name of a branch or a tag, unless that colon belongs to the URL of the repository: then the version is empty"

	| string index url |
	string := aString trimBoth.
	index := string lastIndexOf: $:.
	url := self new readRepositoryUrl: (string first: (index - 1 max: 0)).
	url repository ifEmpty: [ ^ self new readRepositoryUrl: string ].
	^ url
		  version: (string allButFirst: index);
		  yourself
]

{ #category : 'instance creation' }
CMGitUrl class >> fromString: aString [
	"Return the URL that aString writes, with or without a version. Raise a CMWorkspaceError when it is not the URL of a repository, or when it ends with the colon that announces a version"

	| string url |
	string := aString trimBoth.
	url := self fromIncompleteString: string.
	(url isComplete and: [ string last ~= $: ]) ifFalse: [
			CMWorkspaceError signal: '''' , string
				,
				''' is not the URL of a git repository, such as https://github.com/owner/repository.git, or https://github.com/owner/repository.git:v1.0.0 for a branch, a tag or a commit' ].
	^ url
]

{ #category : 'configuring' }
CMGitUrl >> beBitbucket [

	host := 'bitbucket.org'
]

{ #category : 'configuring' }
CMGitUrl >> beGitLab [

	host := 'gitlab.com'
]

{ #category : 'configuring' }
CMGitUrl >> beGithub [

	host := 'github.com'
]

{ #category : 'configuring' }
CMGitUrl >> beHttps [

	scheme := 'https'.
	user := ''
]

{ #category : 'configuring' }
CMGitUrl >> beSsh [
	"Use the short form, git@host:owner/repository"

	scheme := ''.
	user := 'git'
]

{ #category : 'writing' }
CMGitUrl >> buildUrl [
	"Return the URL of the repository, followed by a colon and the version if I have one. Raise a CMWorkspaceError when a part is missing"

	self isComplete ifFalse: [
			CMWorkspaceError signal:
				'A Git URL needs its ' , (' and its ' join: self missingParts) ].
	^ version
		  ifEmpty: [ self repositoryUrl ]
		  ifNotEmpty: [ self repositoryUrl , ':' , version ]
]

{ #category : 'accessing' }
CMGitUrl >> host [

	^ host
]

{ #category : 'accessing' }
CMGitUrl >> host: aString [

	host := aString
]

{ #category : 'initialization' }
CMGitUrl >> initialize [

	super initialize.
	self beHttps.
	host := ''.
	owner := ''.
	repository := ''.
	version := ''
]

{ #category : 'testing' }
CMGitUrl >> isComplete [

	^ self missingParts isEmpty
]

{ #category : 'testing' }
CMGitUrl >> isHttps [

	^ scheme = 'https'
]

{ #category : 'testing' }
CMGitUrl >> isSsh [

	^ scheme isEmpty or: [ scheme = 'ssh' ]
]

{ #category : 'testing' }
CMGitUrl >> isVersionLikeACommit [
	"Answer whether my version can be the id of a commit, whole or shortened"

	^ (version size between: 4 and: 40) and: [
		  version allSatisfy: [ :each |
			  '0123456789abcdefABCDEF' includes: each ] ]
]

{ #category : 'testing' }
CMGitUrl >> missingParts [
	"Return the names of the parts I need and do not have. A file has no host, only the usual hosts are known to have owners, and the version is optional"

	| parts |
	parts := OrderedCollection new.
	(host isEmpty and: [ scheme ~= 'file' ]) ifTrue: [ parts add: 'host' ].
	(owner isEmpty and: [
		 #( 'github.com' 'gitlab.com' 'bitbucket.org' ) includes: host ])
		ifTrue: [ parts add: 'owner' ].
	repository ifEmpty: [ parts add: 'repository' ].
	^ parts
]

{ #category : 'accessing' }
CMGitUrl >> owner [

	^ owner
]

{ #category : 'accessing' }
CMGitUrl >> owner: aString [

	owner := aString
]

{ #category : 'reading' }
CMGitUrl >> readLocation: aString [
	"Take the user and the host from git@host"

	| index |
	index := aString lastIndexOf: $@.
	user := aString first: (index - 1 max: 0).
	host := aString allButFirst: index
]

{ #category : 'reading' }
CMGitUrl >> readPath: aString [
	"Take the owner and the repository from owner/repository, where the owner can have slashes. The owner of /repository, at the root of a server, is the slash itself"

	| path index |
	path := aString trimRight: [ :each | each = $/ ].
	index := path lastIndexOf: $/.
	owner := path first: (index = 1
			          ifTrue: [ 1 ]
			          ifFalse: [ index - 1 max: 0 ]).
	repository := path allButFirst: index
]

{ #category : 'reading' }
CMGitUrl >> readRepositoryUrl: aString [
	"Take my parts, except the version, from https://host/owner/repository or from git@host:owner/repository. Those that aString does not say are empty"

	| index rest separator |
	index := aString indexOfSubCollection: '://'.
	scheme := aString first: (index - 1 max: 0).
	rest := index = 0
		        ifTrue: [ aString ]
		        ifFalse: [ aString allButFirst: index + 2 ].
	separator := index = 0
		             ifTrue: [ $: ]
		             ifFalse: [ $/ ].
	self readLocation: (rest copyUpTo: separator).
	self readPath: (rest copyAfter: separator)
]

{ #category : 'accessing' }
CMGitUrl >> repository [

	^ repository
]

{ #category : 'accessing' }
CMGitUrl >> repository: aString [

	repository := aString
]

{ #category : 'accessing' }
CMGitUrl >> repositoryName [
	"Return the name of the repository without the .git that some hosts add, to name its folder"

	^ repository withoutSuffix: '.git'
]

{ #category : 'writing' }
CMGitUrl >> repositoryUrl [
	"Return the URL that git clones, without the version. The short form of SSH has no place for a port, so use the long one then"

	| location path |
	location := user ifEmpty: [ host ] ifNotEmpty: [ user , '@' , host ].
	path := (owner isEmpty or: [ owner last = $/ ])
		        ifTrue: [ owner , repository ]
		        ifFalse: [ owner , '/' , repository ].
	scheme ifNotEmpty: [ ^ scheme , '://' , location , '/' , path ].
	^ (host includes: $:)
		  ifTrue: [ 'ssh://' , location , '/' , path ]
		  ifFalse: [ location , ':' , path ]
]

{ #category : 'accessing' }
CMGitUrl >> version [

	^ version
]

{ #category : 'accessing' }
CMGitUrl >> version: aString [

	version := aString
]
