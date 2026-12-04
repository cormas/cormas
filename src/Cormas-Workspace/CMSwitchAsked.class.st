"
I ask whether to install a version of a model instead of the one that is installed from another folder, which is left as it is.

## Responsibility:

- I carry the installed model, and the name of the version to install instead.

## Collaborators:

- `CMWorkspace` signals me, and installs the other version when I answer `true`.
- `CMInstalledModel` is the model I carry.

## Public API and Key Messages

- `CMSwitchAsked signalFor: anInstalledModel to: aVersionName` returns whether to install that version instead.
- `model` and `version` return what I carry, for a script that handles me.

```smalltalk
[ CMWorkspace current installModelFrom: 'https://github.com/owner/repository:v1.0.0' ]
	on: CMSwitchAsked
	do: [ :question | question resume: true ]
```

## Internal Representation

- `model` is the `CMInstalledModel` that is installed now.
- `version` is the name of the branch, tag or commit to install.

"
Class {
	#name : 'CMSwitchAsked',
	#superclass : 'CMInstallationQuestion',
	#instVars : [
		'model',
		'version'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'signaling' }
CMSwitchAsked class >> signalFor: anInstalledModel to: aVersionName [

	^ self new
		  setModel: anInstalledModel version: aVersionName;
		  signal
]

{ #category : 'accessing' }
CMSwitchAsked >> acceptLabel [

	^ 'Install'
]

{ #category : 'accessing' }
CMSwitchAsked >> messageText [

	^ model baselineName , ' is installed from '
	  , (CMModelFolder in: CMWorkspace current at: model folder)
			  pathInWorkspace , '. Install ' , version
	  , ' instead? Your folder will not be changed.'
]

{ #category : 'accessing' }
CMSwitchAsked >> model [

	^ model
]

{ #category : 'initialization' }
CMSwitchAsked >> setModel: anInstalledModel version: aVersionName [

	model := anInstalledModel.
	version := aVersionName
]

{ #category : 'accessing' }
CMSwitchAsked >> version [

	^ version
]
