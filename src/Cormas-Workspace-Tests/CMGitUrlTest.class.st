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
CMGitUrlTest >> testHttpsIsTheDefaultProtocol [

	self
		assert: self url buildUrl
		equals: 'https://github.com/JoaquinAmeller/amaea-model:v0.1.0'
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
CMGitUrlTest >> testOnlyTheUsualHostsNeedAnOwner [

	self
		should: [ CMGitUrl fromString: 'https://github.com/repo:main' ]
		raise: CMWorkspaceError.
	self assertEmpty:
		(CMGitUrl fromString: 'https://host/repo:main') owner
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
CMGitUrlTest >> testProtocolOfAUrl [

	self assert:
		(CMGitUrl fromString: 'https://host/owner/repo:main') isHttps.
	self assert: (CMGitUrl fromString: 'git@host:owner/repo:main') isSsh.
	self assert:
		(CMGitUrl fromString: 'ssh://git@host/owner/repo:main') isSsh.
	self deny: (CMGitUrl fromString: 'file:///owner/repo:main') isHttps.
	self deny: (CMGitUrl fromString: 'file:///owner/repo:main') isSsh
]

{ #category : 'tests' }
CMGitUrlTest >> testRepositoryNameHasNoSuffix [

	self
		assert:
		(CMGitUrl fromString: 'git@host:owner/repo.git:main') repositoryName
		equals: 'repo'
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
CMGitUrlTest >> testSpacesAroundAUrlAreIgnored [

	self
		assert:
		(CMGitUrl fromString: ' git@host:repo:main ' , String lf) buildUrl
		equals: 'git@host:repo:main'
]

{ #category : 'tests' }
CMGitUrlTest >> testStringThatIsNoUrlRaisesAnError [
	"A colon announces a version: without one after it, something was forgotten"

	#( 'https://github.com/owner/repo:' 'git@github.com:'
	   'https://github.com' 'repo' '' ) do: [ :each |
		self should: [ CMGitUrl fromString: each ] raise: CMWorkspaceError ]
]

{ #category : 'tests' }
CMGitUrlTest >> testUrlBuiltWithSsh [

	self
		assert: (self url
				 beSsh;
				 buildUrl)
		equals: 'git@github.com:JoaquinAmeller/amaea-model:v0.1.0'
]

{ #category : 'tests' }
CMGitUrlTest >> testUrlBuiltWithSshAndAPort [
	"git@host:2222:owner/repository is no URL: the short form has no place for a port"

	self
		assert: (self url
				 beSsh;
				 host: 'host:2222';
				 buildUrl)
		equals: 'ssh://git@host:2222/JoaquinAmeller/amaea-model:v0.1.0'
]

{ #category : 'tests' }
CMGitUrlTest >> testUrlBuiltWithoutAVersion [

	self
		assert: (self url
				 version: '';
				 buildUrl)
		equals: 'https://github.com/JoaquinAmeller/amaea-model'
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
CMGitUrlTest >> testVersionIsOptional [

	#( 'https://github.com/owner/repo.git'
	   'https://host:8080/owner/repo' 'git@github.com:owner/repo.git'
	   'ssh://git@host:2222/owner/repo' ) do: [ :each |
			| url |
			url := CMGitUrl fromString: each.
			self assertEmpty: url version.
			self assert: url owner equals: 'owner'.
			self assert: url buildUrl equals: each ]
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
