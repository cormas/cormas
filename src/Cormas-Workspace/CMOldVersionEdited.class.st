"
I am signaled when a change to an installed read-only version of a model is about to be saved. A read-only version is a folder of `Models` that is at a tag or a commit of its git repository rather than on a branch, such as `Forest v1.0.0`, which Cormas cloned from the modeler's working folder: it must stay exactly as it was committed, so its changes are never saved into it.

## Responsibility:

- I carry the installed version whose code changed.
- I ask the modeler, when nobody handles me: go back to the working version, make a new model from the read-only version, which a second question explains before making it, or stay on it. Without a working folder to go back to, I say to switch to a branch.
- Otherwise I have the change undone once the current change is over: going back installs the working version in place of the read-only one and shows what was being changed in the browser where it was changed; staying refreshes the workspace.

## Collaborators:

- `CMWorkspace` signals me before saving, and copies the version into a new model when I answer `true`.
- `UIManager` asks the modeler and runs the undo later.

## Public API and Key Messages

- `CMOldVersionEdited signalFor: anInstalledModel` returns `true` to make a new model, `false` to save nothing.
- `resume: aBoolean` gives the answer when handling me, as tests do instead of asking.

```smalltalk
[ CMWorkspace current saveClassNamed: 'FFModel' inPackageNamed: 'Firefighters-Model' ]
	on: CMOldVersionEdited
	do: [ :question | question resume: false ]
```

## Internal Representation

- `model` is the `CMInstalledModel` of the version.
- `change` is the code change announcement, set by `CMWorkspace` when it is known.
"
Class {
	#name : 'CMOldVersionEdited',
	#superclass : 'Exception',
	#instVars : [
		'model',
		'change'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'signaling' }
CMOldVersionEdited class >> signalFor: anInstalledModel [

	^ self new
		  model: anInstalledModel;
		  signal
]

{ #category : 'private' }
CMOldVersionEdited >> askAbout: aVersionName [
	"Ask when there is no working folder to go back to. Return #newModel or #stay"

	^ (self uiManager
		   confirm: self messageText
		   trueChoice: 'Make a new model from ' , aVersionName , '…'
		   falseChoice: 'Stay on ' , aVersionName , ' (read-only)') = true
		  ifTrue: [ #newModel ]
		  ifFalse: [ #stay ]
]

{ #category : 'private' }
CMOldVersionEdited >> askAboutGoingBackFrom: aVersionName [
	"Ask when the version was cloned from a working folder. Return #goBack, #newModel or #stay"

	| answer |
	answer := self uiManager
		          confirm: self messageText
		          trueChoice:
		          'Go back to my working version of ' , model baselineName
		          falseChoice: 'Make a new model from ' , aVersionName , '…'
		          cancelChoice: 'Stay on ' , aVersionName , ' (read-only)'
		          default: true.
	answer ifNil: [ ^ #stay ].
	^ answer
		  ifTrue: [ #goBack ]
		  ifFalse: [ #newModel ]
]

{ #category : 'accessing' }
CMOldVersionEdited >> browseChangeIn: aBrowser [
	"Show the method or class that was being changed, as it is now in the image: in aBrowser, which showed it, or in a new browser when aBrowser is nil"

	| behavior selector target |
	change ifNil: [ ^ self ].
	behavior := Smalltalk globals
		            at: change classAffected instanceSide name
		            ifAbsent: [ ^ self ].
	change classAffected isClassSide ifTrue: [
		behavior := behavior class ].
	selector := (change isKindOf: MethodAnnouncement)
		            ifTrue: [ change method selector ]
		            ifFalse: [ nil ].
	target := (selector notNil and: [
		           behavior includesSelector: selector ])
		          ifTrue: [ behavior >> selector ]
		          ifFalse: [ nil ].
	aBrowser ifNil: [ ^ (target ifNil: [ behavior ]) browse ].
	target
		ifNil: [ aBrowser selectClass: behavior ]
		ifNotNil: [ aBrowser selectMethod: target ]
]

{ #category : 'accessing' }
CMOldVersionEdited >> browserShowingChange [
	"Return the frontmost System Browser that shows the class being changed, or nil when none does"

	| windows |
	change ifNil: [ ^ nil ].
	windows := self currentWorld submorphs.
	^ (Smalltalk tools browser allInstances select: [ :each |
			   (windows includes: each containingWindow) and: [
				   each isClassSelected: change classAffected instanceSide ] ])
		  detectMin: [ :each | windows indexOf: each containingWindow ]
]

{ #category : 'accessing' }
CMOldVersionEdited >> change: aCodeChangeAnnouncement [

	change := aCodeChangeAnnouncement
]

{ #category : 'handling' }
CMOldVersionEdited >> defaultAction [
	"Ask the modeler. When they make a new model, answer true. Otherwise, once the current change is over rather than in the middle of a compilation or a refactoring, undo the change: by installing the working version in place of the read-only one and showing what was being changed in the browser where it was changed, or by refreshing the workspace to stay on the read-only version"

	| workingFolder version browser answer |
	workingFolder := self folder workingFolder.
	version := self folder versionName.
	browser := self browserShowingChange.
	[
		answer := workingFolder
			          ifNil: [ self askAbout: version ]
			          ifNotNil: [ self askAboutGoingBackFrom: version ].
		answer = #newModel ] whileTrue: [
			(self uiManager
				 confirm: (self newModelExplanationOf: version)
				 trueChoice: 'Make the new model'
				 falseChoice: 'Cancel') = true ifTrue: [ ^ true ] ].
	self uiManager defer: [
			answer = #goBack
				ifTrue: [
						CMWorkspace current switchTo: workingFolder.
						self browseChangeIn: browser ]
				ifFalse: [ CMWorkspace current refresh ] ].
	^ false
]

{ #category : 'accessing' }
CMOldVersionEdited >> folder [

	^ CMModelFolder in: CMWorkspace current at: model folder
]

{ #category : 'accessing' }
CMOldVersionEdited >> messageText [

	| version |
	version := self folder versionName.
	self folder workingFolder ifNil: [
			^ model baselineName , ' is at ' , version
			  , ', not on a branch. Switch to a branch to change it.' ].
	^ model baselineName , ' ' , version
	  , ' is an old version and cannot be changed.' , String cr
	  , String cr , 'You are looking at ' , model baselineName
	  , ' as it was released in ' , version
	  ,
	  '. A released version must stay exactly as it was, so that anyone who uses it gets the same model.'
	  , String cr , String cr
	  ,
	  'You probably want to go back to your working version. The change you just made is not kept, because it was made in '
	  , version , '.'
]

{ #category : 'accessing' }
CMOldVersionEdited >> model [

	^ model
]

{ #category : 'accessing' }
CMOldVersionEdited >> model: anInstalledModel [

	model := anInstalledModel
]

{ #category : 'accessing' }
CMOldVersionEdited >> newModelExplanationOf: aTag [

	^ 'This makes a new model. It starts from ' , model baselineName
	  , ' ' , aTag
	  ,
	  ' and keeps the change you just made, but it is not a version of '
	  , model baselineName , ': it is separate from '
	  , model baselineName , ' and its history.' , String cr , String cr
	  , 'It goes in Models/' , model folder basename
	  ,
	  ' copy, without git. To keep it and share it, give it its own repository.'
	  , String cr , String cr , 'It keeps the name ' , model baselineName
	  , ', so only one of the two can be installed at a time.'
]
