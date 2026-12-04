"
I ask whether to replace a folder of `Models` with the version of the same model that was just downloaded from git.

## Responsibility:

- I carry the folder that would be replaced.
- I explain that it is backed up first.

## Collaborators:

- `CMWorkspace` signals me, and replaces the folder when I answer `true`.
- `CMModelFolder` is the folder I carry.

## Public API and Key Messages

- `CMReplacementAsked signalFor: aModelFolder` returns whether to replace it.
- `folder` returns that folder, for a script that handles me.

```smalltalk
[ CMWorkspace current installModelFrom: 'https://github.com/owner/repository:main' ]
	on: CMReplacementAsked
	do: [ :question | question resume: true ]
```

## Internal Representation

- `folder` is the `CMModelFolder` that would be replaced.

"
Class {
	#name : 'CMReplacementAsked',
	#superclass : 'CMInstallationQuestion',
	#instVars : [
		'folder'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'signaling' }
CMReplacementAsked class >> signalFor: aModelFolder [

	^ self new
		  setFolder: aModelFolder;
		  signal
]

{ #category : 'accessing' }
CMReplacementAsked >> acceptLabel [

	^ 'Replace'
]

{ #category : 'accessing' }
CMReplacementAsked >> folder [

	^ folder
]

{ #category : 'accessing' }
CMReplacementAsked >> messageText [

	^ folder baselineName , ' is already in your workspace, in '
	  , folder pathInWorkspace
	  ,
	  '. Replace it with the version from Git? The current folder will be backed up first.'
]

{ #category : 'initialization' }
CMReplacementAsked >> setFolder: aModelFolder [

	folder := aModelFolder
]
