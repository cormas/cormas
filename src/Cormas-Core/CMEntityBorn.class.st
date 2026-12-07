"
I announce that an entity has just been created with `newEntity:`, by a model or by another entity.

## Responsibility:

- I carry the new entity, which shares the context of its creator.
- I am announced on the announcer of that context, synchronously, just before the entity is initialized, so that its `initialize` already finds it registered.
- I let a model register the entities born in its simulation without the entities knowing the model.

## Collaborators:

- `TCMCreating`: announces me after creating an entity.
- `CMSimulationContext`: its announcer carries me.
- `CMModel`: listens to me, registers the entity in its populations and gives it its id.

## Public API and Key Messages

- `CMEntityBorn entity: anEntity` creates me.
- `entity` answers the new entity.

Example:

```
| context |
context := CMSimulationContext new.
context timeStepAnnouncer
	when: CMEntityBorn
	do: [ :birth | birth entity traceCr ]
	for: self.
```

Outside a model, nobody listens to me, so the entity stays unregistered.
"
Class {
	#name : 'CMEntityBorn',
	#superclass : 'Announcement',
	#instVars : [
		'entity'
	],
	#category : 'Cormas-Core-Kernel',
	#package : 'Cormas-Core',
	#tag : 'Kernel'
}

{ #category : 'instance creation' }
CMEntityBorn class >> entity: anEntity [

	^ self new
		  entity: anEntity;
		  yourself
]

{ #category : 'accessing' }
CMEntityBorn >> entity [

	^ entity
]

{ #category : 'accessing' }
CMEntityBorn >> entity: anEntity [

	entity := anEntity
]
