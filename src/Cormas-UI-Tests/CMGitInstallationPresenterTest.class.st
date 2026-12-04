"
I test the dialog that installs a model from git: how the URL and the other fields follow each other, and when it can install. I install nothing.
"
Class {
	#name : 'CMGitInstallationPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'dialog'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'running' }
CMGitInstallationPresenterTest >> setUp [

	super setUp.
	dialog := CMGitInstallationPresenter new
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testChangingAPartKeepsTheRestOfAnUnusualUrl [

	dialog urlInput text: 'ssh://alice@host:2222/owner/repo.git:main'.
	dialog versionInput text: 'dev'.
	self
		assert: dialog urlInput text
		equals: 'ssh://alice@host:2222/owner/repo.git:dev'
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testErrorSaysThatATextIsNoUrl [

	self assertEmpty: dialog urlError label.
	dialog urlInput text: 'repo'.
	self
		assert: dialog urlError label
		equals: 'Not the URL of a git repository'.
	dialog urlInput text: 'https://github.com/owner/repo'.
	self assertEmpty: dialog urlError label
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testFieldsWriteTheUrl [

	dialog ownerInput text: 'owner'.
	self assertEmpty: dialog urlInput text.
	dialog repositoryInput text: 'repo'.
	self
		assert: dialog urlInput text
		equals: 'https://github.com/owner/repo'.
	dialog versionInput text: 'main'.
	dialog protocolList selectItem: 'SSH'.
	self
		assert: dialog urlInput text
		equals: 'git@github.com:owner/repo:main'
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testHintFollowsTheProtocolAndTheHost [

	self
		assert: dialog urlInput placeholder
		equals: 'https://github.com/owner/repository.git'.
	dialog protocolList selectItem: 'SSH'.
	self assertEmpty: dialog urlInput text.
	self
		assert: dialog urlInput placeholder
		equals: 'git@github.com:owner/repository.git'.
	dialog hostInput text: 'gitlab.com'.
	self
		assert: dialog urlInput placeholder
		equals: 'git@gitlab.com:owner/repository.git'.
	dialog protocolList selectItem: 'HTTPS'.
	self
		assert: dialog urlInput placeholder
		equals: 'https://gitlab.com/owner/repository.git'
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testInstallGivesTheUrlAndCloses [

	| installed window |
	dialog installDo: [ :url | installed := url ].
	dialog urlInput text: ' https://github.com/owner/repo:main '.
	window := dialog open.
	[
		dialog installButton click.
		self assert: installed equals: 'https://github.com/owner/repo:main'.
		self deny: window isOpen ] ensure: [ window close ]
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testInstallIsDisabledUntilTheUrlIsComplete [

	self deny: dialog installButton isEnabled.
	dialog urlInput text: 'https://github.com/owner'.
	self deny: dialog installButton isEnabled.
	dialog urlInput text: 'https://github.com/owner/repo.git'.
	self assert: dialog installButton isEnabled.
	dialog urlInput text: 'https://github.com/owner/repo.git:main'.
	self assert: dialog installButton isEnabled
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testPastedUrlFillsInTheOtherFields [

	dialog urlInput text: 'git@gitlab.com:group/subgroup/repo.git:v1.0.0'.
	self assert: dialog protocolList selectedItem equals: 'SSH'.
	self assert: dialog hostInput text equals: 'gitlab.com'.
	self assert: dialog ownerInput text equals: 'group/subgroup'.
	self assert: dialog repositoryInput text equals: 'repo.git'.
	self assert: dialog versionInput text equals: 'v1.0.0'.
	self
		assert: dialog urlInput text
		equals: 'git@gitlab.com:group/subgroup/repo.git:v1.0.0'
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testUrlStaysAboveItsPartsWhenItsHintChanges [
	"Changing the hint of a text field on the screen moves it before the others of its box"

	| window top |
	window := dialog open.
	[
		top := dialog urlInput adapter widget top.
		dialog protocolList selectItem: 'SSH'.
		self currentWorld doOneCycle.
		self assert: dialog urlInput adapter widget top equals: top ]
		ensure: [ window close ]
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testUrlWithAnotherProtocolSelectsNone [

	dialog urlInput text: 'file:///models/repo:main'.
	self assert: dialog protocolList selectedItem isNil.
	self assert: dialog urlInput text equals: 'file:///models/repo:main'.
	self assert: dialog installButton isEnabled
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testVersionIsAddedToTheUrlAndRemovedFromIt [

	dialog urlInput text: 'https://github.com/owner/repo.git'.
	dialog versionInput text: 'main'.
	self
		assert: dialog urlInput text
		equals: 'https://github.com/owner/repo.git:main'.
	dialog versionInput text: ''.
	self
		assert: dialog urlInput text
		equals: 'https://github.com/owner/repo.git'.
	self assert: dialog installButton isEnabled
]
