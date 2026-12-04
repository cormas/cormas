"
I build the string that `CMWorkspace>>installModelFrom:` takes, the address of a git repository followed by a version, from its parts. I only build the string: I download nothing.

## Responsibility:

- I know the protocol, HTTPS unless told otherwise, the host, the owner, the repository and the version.
- I refuse to build an address when one of them is missing.

## Collaborators:

- `IceUrlBuilder`, my superclass, knows the usual hosts and how each protocol writes an address.
- `CMGitAddress` splits what I build.
- `CMWorkspaceError` is what I raise when a part is missing.

## Public API and Key Messages

- `beHttps` and `beSsh` choose the protocol.
- `beGithub`, `beGitLab`, `beBitbucket` and `host: aString` choose the host.
- `owner:`, `repository:` and `version:` give the rest. The owner can be a group with subgroups, such as `'group/subgroup'`. The version is a branch, a tag or a commit.
- `buildUrl` returns the string.

```smalltalk
CMGitUrlBuilder new
	beGithub;
	beSsh;
	owner: 'JoaquinAmeller';
	repository: 'amaea-model';
	version: 'v0.1.0';
	buildUrl ""'git@github.com:JoaquinAmeller/amaea-model.git:v0.1.0'""
```

## Internal Representation

- `owner`, `repository` and `version` are strings, empty until they are given.

"
Class {
	#name : 'CMGitUrlBuilder',
	#superclass : 'IceUrlBuilder',
	#instVars : [
		'owner',
		'repository',
		'version'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'building' }
CMGitUrlBuilder >> buildUrl [
	"Return the address followed by the version. Raise a CMWorkspaceError when a part is missing"

	self checkNothingIsMissing.
	self path: owner , '/' , repository.
	^ self repositoryUrl , ':' , version
]

{ #category : 'private' }
CMGitUrlBuilder >> checkNothingIsMissing [

	{
		('host' -> host).
		('owner' -> owner).
		('repository' -> repository).
		('version' -> version) } do: [ :each |
			each value ifEmpty: [
					CMWorkspaceError signal:
						'The address of a git repository needs its ' , each key ] ]
]

{ #category : 'initialization' }
CMGitUrlBuilder >> initialize [

	super initialize.
	host := ''.
	owner := ''.
	repository := ''.
	version := ''.
	self beHttps
]

{ #category : 'accessing' }
CMGitUrlBuilder >> owner: aString [

	owner := aString
]

{ #category : 'accessing' }
CMGitUrlBuilder >> repository: aString [

	repository := aString withoutSuffix: '.git'
]

{ #category : 'private' }
CMGitUrlBuilder >> repositoryUrl [
	"Return the address as my protocol writes it. The short form of SSH has no place for a port, so use the long one"

	^ ((protocol isKindOf: IceSSHProtocol) and: [ host includes: $: ])
		  ifTrue: [ 'ssh://git@' , host , '/' , path , '.git' ]
		  ifFalse: [ super buildUrl ]
]

{ #category : 'accessing' }
CMGitUrlBuilder >> version: aString [

	version := aString
]
