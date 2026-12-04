"
I ask whether to remove from the image the libraries that only a model used, once it is uninstalled.

## Responsibility:

- I carry the model, and the libraries that nothing else needs.
- I answer `false` in an image without anybody to ask: the libraries stay.

## Collaborators:

- `CMWorkspace` signals me when it uninstalls a model, and removes the libraries when I answer `true`.
- `CMLoadedLibraries` knows which libraries can be removed.

## Public API and Key Messages

- `CMLibraryRemovalAsked signalFor: anInstalledModel libraries: aDictionary` returns whether to remove the libraries.
- `model` and `libraries` return what I carry, for a script that handles me.

```smalltalk
[ CMWorkspace current uninstall: 'AmaeaModel' ]
	on: CMLibraryRemovalAsked
	do: [ :question | question resume: true ]
```

## Internal Representation

- `model` is the `CMInstalledModel` that was uninstalled.
- `libraries` maps the name of each library to its repository.
"
Class {
	#name : 'CMLibraryRemovalAsked',
	#superclass : 'CMInstallationQuestion',
	#instVars : [
		'model',
		'libraries'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'signalling' }
CMLibraryRemovalAsked class >> signalFor: anInstalledModel libraries: aDictionary [

	^ self new
		  setModel: anInstalledModel libraries: aDictionary;
		  signal
]

{ #category : 'accessing' }
CMLibraryRemovalAsked >> acceptLabel [

	^ 'Remove'
]

{ #category : 'exception description' }
CMLibraryRemovalAsked >> answerWithoutModeler [

	^ false
]

{ #category : 'accessing' }
CMLibraryRemovalAsked >> declineLabel [

	^ 'Keep'
]

{ #category : 'accessing' }
CMLibraryRemovalAsked >> libraries [

	^ libraries
]

{ #category : 'accessing' }
CMLibraryRemovalAsked >> messageText [

	^ model baselineName , ' was the only model using '
	  , (self describe: libraries) , '. Remove ' , (libraries size = 1
		   ifTrue: [ 'it' ]
		   ifFalse: [ 'them' ]) , ' from the image too?'
]

{ #category : 'accessing' }
CMLibraryRemovalAsked >> model [

	^ model
]

{ #category : 'initialization' }
CMLibraryRemovalAsked >> setModel: anInstalledModel libraries: aDictionary [

	model := anInstalledModel.
	libraries := aDictionary
]
