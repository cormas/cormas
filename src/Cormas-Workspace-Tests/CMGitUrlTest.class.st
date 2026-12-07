"
I test how a Git URL followed by a version, such as `https://github.com/owner/repository:v1.0.0`, is read from a string, built from its parts and written.
"
Class {
	#name : 'CMGitUrlTest',
	#superclass : 'TestCase',
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'tests' }
CMGitUrlTest >> assert: aString hasHost: aHost owner: anOwner repository: aRepository version: aVersion [

	| url |
	url := CMGitUrl fromString: aString.
	self assert: url host equals: aHost.
	self assert: url owner equals: anOwner.
	self assert: url repository equals: aRepository.
	self assert: url version equals: aVersion
]

{ #category : 'tests' }
CMGitUrlTest >> testMissingPartRaisesAnError [

	{
		(self url owner: '').
		(self url repository: '').
		(self url host: '').
		CMGitUrl new } do: [ :each |
		self should: [ each buildUrl ] raise: CMWorkspaceError ]
]

{ #category : 'tests' }
CMGitUrlTest >> testPartsOfAUrlWithAPort [

	self
		assert: 'ssh://git@host:2222/owner/repo:main'
		hasHost: 'host:2222'
		owner: 'owner'
		repository: 'repo'
		version: 'main'
]

{ #category : 'tests' }
CMGitUrlTest >> testPartsOfAUrlWithHttps [

	self
		assert: 'https://github.com/JoaquinAmeller/amaea-model:v0.1.0'
		hasHost: 'github.com'
		owner: 'JoaquinAmeller'
		repository: 'amaea-model'
		version: 'v0.1.0'
]

{ #category : 'tests' }
CMGitUrlTest >> testPartsOfAUrlWithSsh [

	self
		assert: 'git@github.com:JoaquinAmeller/amaea-model:v0.1.0'
		hasHost: 'github.com'
		owner: 'JoaquinAmeller'
		repository: 'amaea-model'
		version: 'v0.1.0'
]

{ #category : 'tests' }
CMGitUrlTest >> testPartsOfAUrlWithSubgroupsAndABranchWithASlash [

	self
		assert: 'https://host/group/subgroup/repo.git:feature/x'
		hasHost: 'host'
		owner: 'group/subgroup'
		repository: 'repo.git'
		version: 'feature/x'
]

{ #category : 'tests' }
CMGitUrlTest >> testRepositoryUrlIsTheUrlWithoutTheVersion [

	self
		assert:
			(CMGitUrl fromString: 'https://host:8080/owner/repo.git:main')
				repositoryUrl
		equals: 'https://host:8080/owner/repo.git'
]

{ #category : 'tests' }
CMGitUrlTest >> testStringThatIsNoUrlRaisesAnError [
	"A colon announces a version: without one after it, something was forgotten"

	#( 'https://github.com/owner/repo:' 'git@github.com:'
	   'https://github.com' 'repo' '' ) do: [ :each |
		self should: [ CMGitUrl fromString: each ] raise: CMWorkspaceError ]
]

{ #category : 'tests' }
CMGitUrlTest >> testUrlIsWrittenAsItWasRead [

	#( 'https://github.com/owner/repo:main'
	   'https://github.com/owner/repo.git:main'
	   'https://alice:secret@host:8080/group/subgroup/repo:feature/x'
	   'http://host/owner/repo:main' 'git@github.com:owner/repo.git:v1.0.0'
	   'alice@host:repo:main' 'git@host:/srv/git/repo.git:main' 'git@host:/repo:main'
	   'ssh://git@host/owner/repo:main' 'ssh://alice@host:2222/owner/repo:main'
	   'file:///models/forest/repo:main' ) do: [ :each |
		self assert: (CMGitUrl fromString: each) buildUrl equals: each ]
]

{ #category : 'tests' }
CMGitUrlTest >> url [

	^ CMGitUrl new
		  beGithub;
		  owner: 'JoaquinAmeller';
		  repository: 'amaea-model';
		  version: 'v0.1.0';
		  yourself
]
