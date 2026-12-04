"
I am the dialog that asks which model to install from git. The modeler pastes the URL of a repository, or fills in its parts.

## Responsibility:

- I keep the URL and its parts the same: pasting a URL fills in the parts, and changing a part writes the URL again.
- I say in red next to the URL what it lacks, and allow installing only a complete one.
- I give the URL to whoever opened me. I stay open when the installation fails, so that the modeler can correct it.

## Collaborators:

- `CMGitUrl` is what I show. It reads the URL that is typed, and writes it when a part changes.
- `CMModelListPresenter` opens me and installs the model.

## Public API and Key Messages

- `installDo: aBlock` evaluates aBlock with the URL, a string, when the modeler installs it. A `CMWorkspaceError` raised there is shown to the modeler.
- `openModal` opens me.

```smalltalk
CMGitInstallationPresenter new
	installDo: [ :url | CMWorkspace current installModelFrom: url ];
	openModal
```

## Internal Representation

- `url` is the `CMGitUrl` that my fields show.
- `isFilling` is true while I change some fields to follow another, so that they do not change it in turn.
- `installBlock` is evaluated with the URL.

"
Class {
	#name : 'CMGitInstallationPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'url',
		'urlInput',
		'urlError',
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
CMGitInstallationPresenter >> changePart: aBlock [
	"Change a part of the URL and write it again, or empty it while a part is missing"

	isFilling ifTrue: [ ^ self ].
	aBlock value.
	self fill: [
			urlInput text: (url isComplete
					 ifTrue: [ url buildUrl ]
					 ifFalse: [ '' ]) ]
]

{ #category : 'initialization' }
CMGitInstallationPresenter >> connectPresenters [

	urlInput whenTextChangedDo: [ self urlChanged ].
	protocolList whenSelectedItemChangedDo: [ :protocol |
			self changePart: [
					protocol = 'SSH'
						ifTrue: [ url beSsh ]
						ifFalse: [ url beHttps ] ] ].
	hostInput whenTextChangedDo: [ :text |
		self changePart: [ url host: text trimBoth ] ].
	ownerInput whenTextChangedDo: [ :text |
		self changePart: [ url owner: text trimBoth ] ].
	repositoryInput whenTextChangedDo: [ :text |
		self changePart: [ url repository: text trimBoth ] ].
	versionInput whenTextChangedDo: [ :text |
		self changePart: [ url version: text trimBoth ] ].
	installButton action: [ self install ].
	cancelButton action: [ self window close ]
]

{ #category : 'layout' }
CMGitInstallationPresenter >> defaultLayout [
	"The URL is alone in its box, because Pharo moves a text field before the others of its box when its hint changes"

	^ SpBoxLayout newTopToBottom
		  spacing: 8;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 10;
				   add: 'URL' expand: false;
				   add: (SpBoxLayout newLeftToRight
						    hAlignEnd;
						    add: urlError expand: false;
						    yourself);
				   yourself)
		  expand: false;
		  add: (SpBoxLayout newTopToBottom
				   add: urlInput expand: false;
				   yourself)
		  expand: false;
		  add: (SpGridLayout new
				   beColumnNotHomogeneous;
				   column: 2 expand: true;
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

{ #category : 'private' }
CMGitInstallationPresenter >> emptyUrl [
	"Return what the dialog starts from: most models are on GitHub"

	^ CMGitUrl new
		  beGithub;
		  yourself
]

{ #category : 'updating' }
CMGitInstallationPresenter >> fill: aBlock [
	"Change some fields to follow the one that changed, without them changing it in turn"

	isFilling := true.
	aBlock ensure: [ isFilling := false ].
	self updateUrlLines
]

{ #category : 'private' }
CMGitInstallationPresenter >> hint [
	"Return a URL with the protocol and the host that are chosen"

	^ url copy
		  owner: 'owner';
		  repository: 'repository.git';
		  repositoryUrl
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
	url := self emptyUrl.
	urlInput := self newTextInput.
	urlError := self newLabel addStyle: 'headerError'.
	protocolList := self newDropList
		                items: #( 'HTTPS' 'SSH' );
		                yourself.
	hostInput := self newTextInput text: url host.
	ownerInput := self newTextInput placeholder: 'owner'.
	repositoryInput := self newTextInput placeholder: 'repository'.
	versionInput := self newTextInput placeholder:
		                'Branch, tag or commit (optional)'.
	installButton := self newButton
		                 label: 'Install';
		                 icon: (self iconNamed: #smallLoadProject);
		                 addStyle: 'large';
		                 yourself.
	cancelButton := self newButton
		                label: 'Cancel';
		                yourself.
	self updateUrlLines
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
	"Have the model installed, then close. Stay open when this fails, so that the modeler can correct the URL"

	[ installBlock value: url buildUrl ]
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
	"Evaluate aBlock with the URL when the modeler installs it"

	installBlock := aBlock
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> ownerInput [

	^ ownerInput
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
CMGitInstallationPresenter >> updateUrlLines [
	"Show a URL like the one being written as a hint, allow installing only a complete one, and say when what is typed is none"

	urlInput placeholder: self hint.
	installButton enabled: url isComplete.
	urlError label: ((urlInput text isEmpty or: [ url isComplete ])
			 ifTrue: [ '' ]
			 ifFalse: [ 'Not the URL of a git repository' ])
]

{ #category : 'updating' }
CMGitInstallationPresenter >> urlChanged [
	"Read the URL that is typed and show its parts. A text without a colon is no URL yet"

	isFilling ifTrue: [ ^ self ].
	url := (urlInput text includes: $:)
		       ifTrue: [ CMGitUrl fromIncompleteString: urlInput text ]
		       ifFalse: [ self emptyUrl ].
	self fill: [
			protocolList selectIndex: (url isHttps
					 ifTrue: [ 1 ]
					 ifFalse: [
							 url isSsh
								 ifTrue: [ 2 ]
								 ifFalse: [ 0 ] ]).
			hostInput text: url host.
			ownerInput text: url owner.
			repositoryInput text: url repository.
			versionInput text: url version ]
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> urlError [

	^ urlError
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> urlInput [

	^ urlInput
]

{ #category : 'accessing' }
CMGitInstallationPresenter >> versionInput [

	^ versionInput
]
