"
I test how an address such as `https://github.com/owner/repository:v1.0.0` is split into the address of the repository and the version.
"
Class {
	#name : 'CMGitAddressTest',
	#superclass : 'TestCase',
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMGitAddressTest >> assertAddress: aString hasUrl: aUrl version: aVersion repositoryName: aName [

	| address |
	address := CMGitAddress fromString: aString.
	self assert: address url equals: aUrl.
	self assert: address version equals: aVersion.
	self assert: address repositoryName equals: aName
]

{ #category : 'tests' }
CMGitAddressTest >> testAddressWithAPort [

	self
		assertAddress: 'ssh://git@host:2222/owner/repo:main'
		hasUrl: 'ssh://git@host:2222/owner/repo'
		version: 'main'
		repositoryName: 'repo'
]

{ #category : 'tests' }
CMGitAddressTest >> testAddressWithHttps [

	self
		assertAddress:
		'https://github.com/JoaquinAmeller/amaea-model:v0.1.0'
		hasUrl: 'https://github.com/JoaquinAmeller/amaea-model'
		version: 'v0.1.0'
		repositoryName: 'amaea-model'
]

{ #category : 'tests' }
CMGitAddressTest >> testAddressWithSsh [

	self
		assertAddress: 'git@github.com:JoaquinAmeller/amaea-model:v0.1.0'
		hasUrl: 'git@github.com:JoaquinAmeller/amaea-model'
		version: 'v0.1.0'
		repositoryName: 'amaea-model'
]

{ #category : 'tests' }
CMGitAddressTest >> testAddressWithSubgroupsAndABranchWithASlash [

	self
		assertAddress: 'https://host/group/subgroup/repo.git:feature/x'
		hasUrl: 'https://host/group/subgroup/repo.git'
		version: 'feature/x'
		repositoryName: 'repo'
]

{ #category : 'tests' }
CMGitAddressTest >> testAddressWithoutAVersionRaisesAnError [

	#( 'https://github.com/owner/repo' 'https://host:8080/owner/repo'
	   'git@github.com:owner/repo' 'ssh://git@host:2222/owner/repo'
	   'https://github.com/owner/repo:' 'repo' '' ) do: [ :each |
		self
			should: [ CMGitAddress fromString: each ]
			raise: CMWorkspaceError ]
]

{ #category : 'tests' }
CMGitAddressTest >> testSpacesAroundAnAddressAreIgnored [

	self
		assertAddress: ' git@host:repo:main ' , String lf
		hasUrl: 'git@host:repo'
		version: 'main'
		repositoryName: 'repo'
]
