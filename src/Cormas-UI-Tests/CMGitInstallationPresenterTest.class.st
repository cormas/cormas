"
I test the dialog that installs a model from git: how the address and the other fields follow each other, and when it can install. I install nothing.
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
CMGitInstallationPresenterTest >> testAddressWithAnotherProtocolIsKeptAsTyped [

	dialog addressInput text: 'file:///models/repo:main'.
	self assertEmpty: dialog ownerInput text.
	self
		assert: dialog addressInput text
		equals: 'file:///models/repo:main'.
	self assert: dialog installButton isEnabled
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testClearedVersionCannotBeInstalled [

	dialog addressInput text: 'https://github.com/owner/repo:main'.
	dialog versionInput text: ''.
	self deny: dialog installButton isEnabled
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testErrorSaysWhatTheAddressLacks [

	self assertEmpty: dialog addressError label.
	dialog addressInput text: 'https://github.com/owner/repo'.
	self
		assert: dialog addressError label
		equals: 'Add a version: a branch, a tag or a commit'.
	dialog addressInput text: 'repo'.
	self
		assert: dialog addressError label
		equals: 'Not the address of a git repository'.
	dialog addressInput text: ''.
	self assertEmpty: dialog addressError label
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testFieldsWriteTheAddress [

	dialog ownerInput text: 'owner'.
	dialog repositoryInput text: 'repo'.
	self assertEmpty: dialog addressInput text.
	dialog versionInput text: 'main'.
	self
		assert: dialog addressInput text
		equals: 'https://github.com/owner/repo.git:main'.
	dialog protocolList selectItem: 'SSH'.
	self
		assert: dialog addressInput text
		equals: 'git@github.com:owner/repo.git:main'
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testInstallGivesTheAddressAndCloses [

	| installed window |
	dialog installDo: [ :address | installed := address ].
	dialog addressInput text: ' https://github.com/owner/repo:main '.
	window := dialog open.
	[
		dialog installButton click.
		self assert: installed equals: 'https://github.com/owner/repo:main'.
		self deny: window isOpen ] ensure: [ window close ]
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testInstallIsDisabledUntilTheAddressIsComplete [

	self deny: dialog installButton isEnabled.
	dialog addressInput text: 'https://github.com/owner/repo'.
	self deny: dialog installButton isEnabled.
	dialog addressInput text: 'https://github.com/owner/repo:main'.
	self assert: dialog installButton isEnabled
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testPastedAddressFillsInTheOtherFields [

	dialog addressInput text:
		'git@gitlab.com:group/subgroup/repo.git:v1.0.0'.
	self assert: dialog protocolList selectedItem equals: 'SSH'.
	self assert: dialog hostInput text equals: 'gitlab.com'.
	self assert: dialog ownerInput text equals: 'group/subgroup'.
	self assert: dialog repositoryInput text equals: 'repo'.
	self assert: dialog versionInput text equals: 'v1.0.0'.
	self
		assert: dialog addressInput text
		equals: 'git@gitlab.com:group/subgroup/repo.git:v1.0.0'
]

{ #category : 'tests' }
CMGitInstallationPresenterTest >> testVersionCompletesAPastedAddress [

	dialog addressInput text: 'https://github.com/owner/repo'.
	self assert: dialog ownerInput text equals: 'owner'.
	dialog versionInput text: 'main'.
	self
		assert: dialog addressInput text
		equals: 'https://github.com/owner/repo.git:main'.
	self assert: dialog installButton isEnabled
]
