"
I test the addresses that `CMGitUrlBuilder` builds, and that `CMGitAddress` reads them back.
"
Class {
	#name : 'CMGitUrlBuilderTest',
	#superclass : 'TestCase',
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'tests' }
CMGitUrlBuilderTest >> builder [

	^ CMGitUrlBuilder new
		  beGithub;
		  owner: 'JoaquinAmeller';
		  repository: 'amaea-model';
		  version: 'v0.1.0';
		  yourself
]

{ #category : 'tests' }
CMGitUrlBuilderTest >> testAddressIsReadBack [

	{
		self builder.
		(self builder
			 beSsh;
			 yourself).
		(self builder
			 beSsh;
			 host: 'host:2222';
			 yourself) } do: [ :each |
			| address |
			each owner: 'group/subgroup'.
			address := CMGitAddress fromString: each buildUrl.
			self assert: address owner equals: 'group/subgroup'.
			self assert: address repositoryName equals: 'amaea-model'.
			self assert: address version equals: 'v0.1.0' ]
]

{ #category : 'tests' }
CMGitUrlBuilderTest >> testAddressWithSsh [

	self
		assert: (self builder
				 beSsh;
				 buildUrl)
		equals: 'git@github.com:JoaquinAmeller/amaea-model.git:v0.1.0'
]

{ #category : 'tests' }
CMGitUrlBuilderTest >> testAddressWithSshAndAPort [
	"git@host:2222:owner/repository is no address"

	self
		assert: (self builder
				 beSsh;
				 host: 'host:2222';
				 buildUrl)
		equals: 'ssh://git@host:2222/JoaquinAmeller/amaea-model.git:v0.1.0'
]

{ #category : 'tests' }
CMGitUrlBuilderTest >> testHttpsIsTheDefaultProtocol [

	self
		assert: self builder buildUrl
		equals: 'https://github.com/JoaquinAmeller/amaea-model.git:v0.1.0'
]

{ #category : 'tests' }
CMGitUrlBuilderTest >> testMissingPartRaisesAnError [

	{
		(self builder
			 version: '';
			 yourself).
		(self builder
			 owner: '';
			 yourself).
		(self builder
			 repository: '';
			 yourself).
		(self builder
			 host: '';
			 yourself).
		CMGitUrlBuilder new } do: [ :each |
		self should: [ each buildUrl ] raise: CMWorkspaceError ]
]

{ #category : 'tests' }
CMGitUrlBuilderTest >> testRepositoryCanBeGivenWithItsSuffix [

	self
		assert: (self builder
				 repository: 'amaea-model.git';
				 buildUrl)
		equals: self builder buildUrl
]
