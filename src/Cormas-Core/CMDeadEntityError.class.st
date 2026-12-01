"
I am the error signalled when something tries to put a dead entity back on the grid or into a link, network, aggregate or population, or to kill it again.

A dead entity stays an ordinary object, so a model can still ask a kept reference for its `id` or its last attribute values. Only putting it back into the world is a mistake, and I stop the simulation at the faulty line rather than letting a ghost change the world.

## Responsibility:

- Know which dead entity was used and what was attempted with it.
- Describe the mistake in one line, such as `a Sheep -id: 42 (dead) cannot enter a cell`.
- Be the one error a modeller catches or reads when a dead entity is used.

## Collaborators:

- `CMEntity>>assertAliveTo:` signals me from the few methods that put entities into a relation, such as `CMSpatialEntity>>addOccupant:` or `CMNetwork>>checkCanAdd:`, and from `die`.

## Public API and Key Messages

- `CMDeadEntityError signalFor: anEntity action: aString`, where the action reads after ""cannot"".
- `entity` and `action` answer what was used and what was attempted.

```
sheep die.
[ sheep moveTo: aCell ] on: CMDeadEntityError do: [ :error | error entity ]
```

## Internal Representation

- `entity`: the dead `CMEntity`.
- `action`: a String completing ""cannot"", such as `'enter a cell'`, `'join a network'` or `'die'`.
"
Class {
	#name : 'CMDeadEntityError',
	#superclass : 'Error',
	#instVars : [
		'entity',
		'action'
	],
	#category : 'Cormas-Core-Entities',
	#package : 'Cormas-Core',
	#tag : 'Entities'
}

{ #category : 'signalling' }
CMDeadEntityError class >> signalFor: anEntity action: aString [

	^ self new
		  entity: anEntity action: aString;
		  signal
]

{ #category : 'accessing' }
CMDeadEntityError >> action [

	^ action
]

{ #category : 'accessing' }
CMDeadEntityError >> entity [

	^ entity
]

{ #category : 'accessing' }
CMDeadEntityError >> entity: anEntity action: aString [

	entity := anEntity.
	action := aString
]

{ #category : 'accessing' }
CMDeadEntityError >> messageText [
	"Describe the mistake as the dead entity followed by what it cannot do"

	^ String streamContents: [ :stream |
			  stream
				  print: entity;
				  << ' cannot ';
				  << action ]
]
