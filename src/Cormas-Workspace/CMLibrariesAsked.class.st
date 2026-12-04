"
I ask whether to download and load the libraries that the baseline of an installed model declares since it was changed, in its folder or in the image.

## Responsibility:

- I carry the model, and the libraries that it now needs.
- I answer `false` in an image without anybody to ask: the code stays as it was.

## Collaborators:

- `CMWorkspace` signals me when it reloads or saves a baseline, and loads the libraries when I answer `true`.
- `CMInstalledModel` is the model I carry.

## Public API and Key Messages

- `CMLibrariesAsked for: anInstalledModel needing: aDictionary` creates the question, and `signal` returns whether to load the libraries.
- `refusal` says what is wrong with the model when they are not loaded.
- `model` and `libraries` return what I carry, for a script that handles me.

```smalltalk
[ CMWorkspace current refresh ]
	on: CMLibrariesAsked
	do: [ :question | question resume: true ]
```

## Internal Representation

- `model` is the `CMInstalledModel` whose baseline changed.
- `libraries` maps the name of each library to its repository.
"
Class {
	#name : 'CMLibrariesAsked',
	#superclass : 'CMInstallationQuestion',
	#instVars : [
		'model',
		'libraries'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'instance creation' }
CMLibrariesAsked class >> for: anInstalledModel needing: aDictionary [

	^ self new
		  setModel: anInstalledModel libraries: aDictionary;
		  yourself
]

{ #category : 'accessing' }
CMLibrariesAsked >> acceptLabel [

	^ 'Download'
]

{ #category : 'exception description' }
CMLibrariesAsked >> answerWithoutModeler [

	^ false
]

{ #category : 'accessing' }
CMLibrariesAsked >> declineLabel [

	^ 'Not now'
]

{ #category : 'accessing' }
CMLibrariesAsked >> libraries [

	^ libraries
]

{ #category : 'accessing' }
CMLibrariesAsked >> messageText [

	^ model baselineName , ' now needs ' , (self describe: libraries)
	  , '. Download and load ' , (libraries size = 1
			   ifTrue: [ 'it?' ]
			   ifFalse: [ 'them?' ])
]

{ #category : 'accessing' }
CMLibrariesAsked >> model [

	^ model
]

{ #category : 'accessing' }
CMLibrariesAsked >> refusal [
	"Return why the model cannot be used as it is in its folder when the answer is no"

	^ model baselineName , ' needs ' , (self describe: libraries)
	  , (libraries size = 1
			   ifTrue: [ ', which is not loaded' ]
			   ifFalse: [ ', which are not loaded' ])
]

{ #category : 'initialization' }
CMLibrariesAsked >> setModel: anInstalledModel libraries: aDictionary [

	model := anInstalledModel.
	libraries := aDictionary
]
