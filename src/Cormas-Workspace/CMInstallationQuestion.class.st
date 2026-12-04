"
I am the abstract superclass of what Cormas asks before it installs a model from git over something that is already in the workspace. I answer whether to go on.

## Responsibility:

- I ask the modeler when nobody handles me. Cancel is the default answer.
- I raise a `CMWorkspaceError` in an image without anybody to ask.

## Collaborators:

- `CMWorkspace` signals my subclasses in `installModelFrom:`, before it changes anything.
- `UIManager` asks the modeler.

## Public API and Key Messages

- `resume: aBoolean` gives the answer when handling me, as a script does.
- My subclasses define `messageText`, the question, and `acceptLabel`, the button to go on.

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
CMInstallationQuestion >> defaultAction [
	"Ask the modeler. Closing the dialog does not go on"

	Smalltalk isInteractiveGraphic ifFalse: [
		^ CMWorkspaceError signal: self messageText ].
	^ (self uiManager
		   confirm: self messageText
		   trueChoice: self acceptLabel
		   falseChoice: 'Cancel'
		   cancelChoice: nil
		   default: false) = true
]
