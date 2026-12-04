"
I ask whether to download and load the libraries that the baseline of an installed model declares since it was changed, in its folder or in the image.

## Responsibility:

- I carry the model, and the libraries that it now needs.
- I answer `false` in an image without anybody to ask: the code stays as it was.

## Collaborators:

- `CMWorkspace` signals me when it reloads or saves a baseline, and loads the libraries when I answer `true`.
- `CMInstalledModel` is the model I carry.

## Public API and Key Messages

- `CMLibrariesAsked signalFor: anInstalledModel needing: aDictionary` returns whether to load the libraries.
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

{ #category : 'signalling' }
CMLibrariesAsked class >> describe: aDictionary [
	"Return the libraries in a sentence, each with its repository"

	^ ' and ' join: (aDictionary keys sorted collect: [ :each |
			   each , ' (' , (aDictionary at: each) , ')' ])
]

{ #category : 'signalling' }
CMLibrariesAsked class >> signalFor: anInstalledModel needing: aDictionary [

	^ self new
		  setModel: anInstalledModel libraries: aDictionary;
		  signal
]

{ #category : 'accessing' }
CMLibrariesAsked >> acceptLabel [

	^ 'Download'
]

{ #category : 'accessing' }
CMLibrariesAsked >> declineLabel [

	^ 'Not now'
]

{ #category : 'handling' }
CMLibrariesAsked >> defaultAction [
	"Without anybody to ask, leave the code as it is rather than raise an error"

	Smalltalk isInteractiveGraphic ifFalse: [ ^ false ].
	^ super defaultAction
]

{ #category : 'accessing' }
CMLibrariesAsked >> libraries [

	^ libraries
]

{ #category : 'accessing' }
CMLibrariesAsked >> messageText [

	^ model baselineName , ' now needs '
	  , (self class describe: libraries) , '. Download and load '
	  , (libraries size = 1
			   ifTrue: [ 'it?' ]
			   ifFalse: [ 'them?' ])
]

{ #category : 'accessing' }
CMLibrariesAsked >> model [

	^ model
]

{ #category : 'initialization' }
CMLibrariesAsked >> setModel: anInstalledModel libraries: aDictionary [

	model := anInstalledModel.
	libraries := aDictionary
]
