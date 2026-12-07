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
