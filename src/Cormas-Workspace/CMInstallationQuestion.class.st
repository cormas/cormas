"
I am the abstract superclass of what Cormas asks before it installs a model from git over something that is already in the workspace, downloads the libraries that an installed model newly needs, or removes those that an uninstalled model used. I answer whether to go on.

## Responsibility:

- I ask the modeler when nobody handles me. Changing nothing is the default answer.
- I raise a `CMWorkspaceError` in an image without anybody to ask, unless a subclass answers `false` instead.

## Collaborators:

- `CMWorkspace` signals my subclasses before it changes anything.
- `UIManager` asks the modeler.

## Public API and Key Messages

- `resume: aBoolean` gives the answer when handling me, as a script does.
- My subclasses define `messageText`, the question, and `acceptLabel`, the button to go on. `declineLabel` is the other button, Cancel by default. They define `answerWithoutModeler` when an image without anybody to ask can go on.

```smalltalk
[ CMWorkspace current installModelFrom: 'https://github.com/owner/repository:main' ]
	on: CMInstallationQuestion
	do: [ :question | question resume: true ]
```

"
Class {
	#name : 'CMInstallationQuestion',
	#superclass : 'Exception',
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'accessing' }
CMInstallationQuestion >> acceptLabel [
	"Return the label of the button to go on"

	^ self subclassResponsibility
]

{ #category : 'exception description' }
CMInstallationQuestion >> answerWithoutModeler [
	"An image without anybody to ask cannot go on. My subclasses answer false when changing nothing is fine"

	^ CMWorkspaceError signal: self messageText
]

{ #category : 'accessing' }
CMInstallationQuestion >> declineLabel [
	"Return the label of the button to change nothing"

	^ 'Cancel'
]

{ #category : 'exception description' }
CMInstallationQuestion >> defaultAction [
	"Ask the modeler. Closing the dialog does not go on"

	Smalltalk isInteractiveGraphic ifFalse: [
		^ self answerWithoutModeler ].
	^ (self uiManager
		   confirm: self messageText
		   trueChoice: self acceptLabel
		   falseChoice: self declineLabel
		   cancelChoice: nil
		   default: false) = true
]

{ #category : 'private' }
CMInstallationQuestion >> describe: libraries [
	"Return the libraries in a sentence, each with its repository"

	^ ' and ' join: (libraries keys sorted collect: [ :each |
			   each , ' (' , (libraries at: each) , ')' ])
]
