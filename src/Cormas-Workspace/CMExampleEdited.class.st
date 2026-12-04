"
I am signaled when code of an installed example is about to be saved into its folder in `Examples`, which only Cormas changes. I answer whether to copy the example to `Models` and keep editing the copy.

## Responsibility:

- I carry the installed example whose code changed.
- I ask the modeler, when nobody handles me, what to do: create their own copy in `Models`, without git, or check out the latest version in development in `Models`, with git, to contribute to the example.
- Once the current change is over, I install the version in development, or have the workspace refreshed when the modeler cancels, which brings the example back as it is in its folder.

## Collaborators:

- `CMWorkspace` signals me, copies the example when I answer `true`, and gives me the folder of the version in development.
- `CMInstalledModel` is the example I carry.
- `CMModelFolder` is its folder, which knows where the example was cloned from. Without that, there is nothing to contribute to and I only offer the copy.
- `UIManager` asks the modeler and runs the rest later.

## Public API and Key Messages

- `CMExampleEdited signalFor: anInstalledModel` returns `true` to copy the example, `false` otherwise.
- `resume: aBoolean` gives the answer when handling me, as tests do instead of asking.

```smalltalk
[ CMWorkspace current saveClassNamed: 'FFModel' inPackageNamed: 'Firefighters-Model' ]
	on: CMExampleEdited
	do: [ :question | question resume: true ]
```

## Internal Representation

- `model` is the `CMInstalledModel` of the example.

"
Class {
	#name : 'CMExampleEdited',
	#superclass : 'Exception',
	#instVars : [
		'model'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'signaling' }
CMExampleEdited class >> signalFor: anInstalledModel [

	^ self new
		  model: anInstalledModel;
		  signal
]

{ #category : 'private' }
CMExampleEdited >> askAboutCopying [
	"Ask when the example was not cloned, so there is nothing to contribute to. Return #copy or #cancel"

	^ (self uiManager
		   confirm: self messageText
		   trueChoice: 'Create a copy in Models'
		   falseChoice: 'Cancel') = true
		  ifTrue: [ #copy ]
		  ifFalse: [ #cancel ]
]

{ #category : 'private' }
CMExampleEdited >> askAboutCopyingOrContributing [
	"Return #copy, #contribute or #cancel"

	| answer |
	answer := self uiManager
		          confirm:
			          self messageText , String cr , String cr
			          , 'To contribute to ' , model baselineName
			          ,
			          ', check out its latest development version instead, with git. The change you just made is not kept there.'
		          trueChoice: 'Create a copy in Models'
		          falseChoice: 'Check out latest dev in Models'
		          cancelChoice: 'Cancel'
		          default: true.
	answer ifNil: [ ^ #cancel ].
	^ answer
		  ifTrue: [ #copy ]
		  ifFalse: [ #contribute ]
]

{ #category : 'handling' }
CMExampleEdited >> defaultAction [
	"Ask the modeler. When they make a copy, answer true. Otherwise, once the current change is over rather than in the middle of a compilation or a refactoring, install the version in development in place of the example, or refresh the workspace to bring the example back as it is in its folder"

	| answer |
	answer := self folder originUrl
		          ifNil: [ self askAboutCopying ]
		          ifNotNil: [ self askAboutCopyingOrContributing ].
	answer = #copy ifTrue: [ ^ true ].
	self uiManager defer: [
			answer = #contribute
				ifTrue: [ self switchToDevelopment ]
				ifFalse: [ CMWorkspace current refresh ] ].
	^ false
]

{ #category : 'accessing' }
CMExampleEdited >> folder [

	^ CMModelFolder in: CMWorkspace current at: model folder
]

{ #category : 'accessing' }
CMExampleEdited >> messageText [

	^ model baselineName , ' is an example and cannot be changed.'
	  , String cr , String cr
	  ,
	  'You can create your own copy in Models. It keeps the change you just made, and is separate from the example and its git history.'
]

{ #category : 'accessing' }
CMExampleEdited >> model [

	^ model
]

{ #category : 'accessing' }
CMExampleEdited >> model: anInstalledModel [

	model := anInstalledModel
]

{ #category : 'private' }
CMExampleEdited >> switchToDevelopment [
	"Install the version in development in place of the example. When it cannot be downloaded or installed, say why and bring back the example"

	| workspace example |
	workspace := CMWorkspace current.
	example := self folder.
	[
		self uiManager
			informUser: 'Getting the latest dev of ' , model baselineName , '…'
			during: [
			workspace switchTo: (workspace developmentFolderOf: example) ] ]
		on: CMWorkspaceError
		do: [ :error |
				(workspace isInstalled: model baselineName)
					ifTrue: [ workspace refresh ]
					ifFalse: [ workspace install: example ].
				self uiManager alert: error messageText ]
]
