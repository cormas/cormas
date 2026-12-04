"
I am the dialog that asks which model to install from git. The modeler pastes the address of a repository, or fills in its parts.

## Responsibility:

- I keep the address and its parts the same: pasting an address fills in the parts, and changing a part writes the address again.
- I say in red next to the address what it lacks, and allow installing only a complete one.
- I give the address to whoever opened me. I stay open when the installation fails, so that the modeler can correct the address.

## Collaborators:

- `CMGitAddress` splits the address, and `CMGitUrlBuilder` builds it from its parts.
- `CMModelListPresenter` opens me and installs the model.

## Public API and Key Messages

- `installDo: aBlock` evaluates aBlock with the address when the modeler installs it. A `CMWorkspaceError` raised there is shown to the modeler.
- `openModal` opens me.

```smalltalk
CMGitInstallationPresenter new
	installDo: [ :address | CMWorkspace current installModelFrom: address ];
	openModal
```

## Internal Representation

- `addressInput` holds what is installed. The other inputs only help to write it: they stay empty for an address with another protocol than HTTPS and SSH.
- `isFilling` is true while I change some fields to follow another, so that they do not change it in turn.
- `installBlock` is evaluated with the address.

"
Class {
	#name : 'CMGitInstallationPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'addressInput',
		'addressError',
		'protocolList',
		'hostInput',
		'ownerInput',
		'repositoryInput',
		'versionInput',
		'installButton',
		'cancelButton',
		'isFilling',
		'installBlock'
	],
	#category : 'Cormas-UI',
	#package : 'Cormas-UI'
}

{ #category : 'updating' }
CMGitInstallationPresenter >> address [

	^ CMGitAddress fromIncompleteString: addressInput text
]

{ #category : 'updating' }
CMGitInstallationPresenter >> addressChanged [
	"Fill in the parts of the address, or empty them when it has no such parts"

	| address |
	address := self address.
	self fill: [
			(address isHttps or: [ address isSsh ])
				ifTrue: [
						protocolList selectItem: (address isSsh
								 ifTrue: [ 'SSH' ]
								 ifFalse: [ 'HTTPS' ]).
						hostInput text: address host.
						ownerInput text: address owner.
						repositoryInput text: address repositoryName.
						versionInput text: address version ]
				ifFalse: [
						{
							ownerInput.
							repositoryInput.
							versionInput } do: [ :each | each text: '' ] ] ]
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> addressError [

	^ addressError
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> addressInput [

	^ addressInput
]

{ #category : 'updating' }
CMGitInstallationPresenter >> builder [

	| builder |
	builder := CMGitUrlBuilder new
		           host: hostInput text trimBoth;
		           owner: ownerInput text trimBoth;
		           repository: repositoryInput text trimBoth;
		           version: versionInput text trimBoth;
		           yourself.
	protocolList selectedItem = 'SSH' ifTrue: [ builder beSsh ].
	^ builder
]

{ #category : 'initialization' }
CMGitInstallationPresenter >> connectPresenters [

	addressInput whenTextChangedDo: [ self addressChanged ].
	protocolList whenSelectedItemChangedDo: [ self partChanged ].
	{
		hostInput.
		ownerInput.
		repositoryInput.
		versionInput } do: [ :each |
		each whenTextChangedDo: [ self partChanged ] ].
	installButton action: [ self install ].
	cancelButton action: [ self window close ]
]

{ #category : 'layout' }
CMGitInstallationPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 8;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 10;
				   add: 'Address' expand: false;
				   add: (SpBoxLayout newLeftToRight
						    hAlignEnd;
						    add: addressError expand: false;
						    yourself);
				   yourself)
		  expand: false;
		  add: addressInput expand: false;
		  add: (SpGridLayout new
				   beColumnNotHomogeneous;
				   column: 2 expand: true;
				   borderWidth: 0;
				   rowSpacing: 6;
				   columnSpacing: 10;
				   add: 'Protocol' atPoint: 1 @ 1;
				   add: protocolList atPoint: 2 @ 1;
				   add: 'Host' atPoint: 1 @ 2;
				   add: hostInput atPoint: 2 @ 2;
				   add: 'Owner' atPoint: 1 @ 3;
				   add: ownerInput atPoint: 2 @ 3;
				   add: 'Repository' atPoint: 1 @ 4;
				   add: repositoryInput atPoint: 2 @ 4;
				   add: 'Version' atPoint: 1 @ 5;
				   add: versionInput atPoint: 2 @ 5;
				   yourself);
		  add: (SpBoxLayout newLeftToRight
				   spacing: 8;
				   addLast: cancelButton expand: false;
				   addLast: installButton expand: false;
				   yourself)
		  expand: false;
		  yourself
]

{ #category : 'updating' }
CMGitInstallationPresenter >> fill: aBlock [
	"Change some fields to follow the one that changed, without them changing it in turn"

	isFilling ifTrue: [ ^ self ].
	isFilling := true.
	aBlock ensure: [ isFilling := false ].
	self updateInstallButton
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> hostInput [

	^ hostInput
]

{ #category : 'initialization' }
CMGitInstallationPresenter >> initializeDialogWindow: aDialogWindowPresenter [
	"Add no Ok and Cancel buttons: the dialog has its own"

	
]

{ #category : 'initialization' }
CMGitInstallationPresenter >> initializePresenters [

	isFilling := false.
	addressInput := self newTextInput placeholder:
		                'https://github.com/owner/repository:v1.0.0'.
	addressError := self newLabel addStyle: 'headerError'.
	protocolList := self newDropList
		                items: #( 'HTTPS' 'SSH' );
		                yourself.
	hostInput := self newTextInput text: 'github.com'.
	ownerInput := self newTextInput placeholder: 'owner'.
	repositoryInput := self newTextInput placeholder: 'repository'.
	versionInput := self newTextInput placeholder:
		                'Branch, tag or commit'.
	installButton := self newButton
		                 label: 'Install';
		                 icon: (self iconNamed: #smallLoadProject);
		                 addStyle: 'large';
		                 yourself.
	cancelButton := self newButton
		                label: 'Cancel';
		                yourself.
	self updateInstallButton
]

{ #category : 'initialization' }
CMGitInstallationPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Install a model from Git';
		initialExtent: 620 @ 330
]

{ #category : 'actions' }
CMGitInstallationPresenter >> install [
	"Have the model installed, then close. Stay open when this fails, so that the modeler can correct the address"

	[ installBlock value: addressInput text trimBoth ]
		on: CMWorkspaceError
		do: [ :error | ^ UIManager default alert: error messageText ].
	self window close
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> installButton [

	^ installButton
]

{ #category : 'api' }
CMGitInstallationPresenter >> installDo: aBlock [
	"Evaluate aBlock with the address when the modeler installs it"

	installBlock := aBlock
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> ownerInput [

	^ ownerInput
]

{ #category : 'updating' }
CMGitInstallationPresenter >> partChanged [
	"Write the address from its parts, or empty it while one is missing"

	self fill: [
			addressInput text: ([ self builder buildUrl ]
					 on: CMWorkspaceError
					 do: [ '' ]) ]
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> protocolList [

	^ protocolList
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> repositoryInput [

	^ repositoryInput
]

{ #category : 'updating' }
CMGitInstallationPresenter >> updateInstallButton [
	"Allow installing only a complete address, and say what it lacks once something is typed"

	| address |
	address := self address.
	installButton enabled: address isComplete.
	addressError label:
		((addressInput text isEmpty or: [ address isComplete ])
			 ifTrue: [ '' ]
			 ifFalse: [
					 address hasRepository
						 ifTrue: [ 'Add a version: a branch, a tag or a commit' ]
						 ifFalse: [ 'Not the address of a git repository' ] ])
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> versionInput [

	^ versionInput
]
