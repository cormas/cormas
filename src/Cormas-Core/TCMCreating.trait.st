"
I let a model or an entity create entities that share its simulation context.

## Responsibility:

- I create an entity of a given class with the context of my user, and initialize it.
- I announce its birth on the announcer of that context, so that the model of the simulation, if any, registers it and gives it its id.
- I create an entity on a cell, or a link between two entities of the same simulation.

## Collaborators:

- `CMSimulationContext`: my user answers it with `simulationContext`. The new entity shares it.
- `CMEntityBorn`: the announcement of a birth.
- `CMModel` and `CMEntity`: use me. A model listens to the births on its context.

## Public API and Key Messages

- `newEntity:` creates an entity.
- `newEntity:locatedAt:` creates an entity on a cell.
- `newEntity:from:to:` creates a link between two entities.

My user must answer `simulationContext`.

Example, a calf of a cow in a Playground, outside any model:

```
| cow calf |
cow := CMMockCow new.
calf := cow newEntity: CMMockCow.
calf simulationContext == cow simulationContext. """"true""""
```

In a simulation, the calf is also in the population of the model and has an id.
"
Trait {
	#name : 'TCMCreating',
	#category : 'Cormas-Core-Traits',
	#package : 'Cormas-Core',
	#tag : 'Traits'
}

{ #category : 'private' }
TCMCreating >> checkCanLink: anEntity to: anotherEntity [
	"Signal an error unless a link can connect these two entities. It is the only place where an entity is accepted as the end of a link"

	anEntity == anotherEntity ifTrue: [
		self error: 'A link must connect two different entities' ].
	{
		anEntity.
		anotherEntity } do: [ :each |
			each assertAliveTo: 'be linked'.
			each simulationContext == self simulationContext ifFalse: [
					self error: each printString
						, ' cannot be linked because it is not in the same simulation' ].
			each isLinkable ifFalse: [
					self error: each printString
						,
						' cannot be linked because only things such as cells, agents and aggregates can be the ends of a link' ] ]
]

{ #category : 'instance creation' }
TCMCreating >> newEntity: aClass [

	<api>
	<argument: #aClass type: #Class description:
	'The class of the entity to create. Must be a subclass of #CMEntity'>
	<returnType: #CMEntity description:
	'A newly created and initialized entity'>
	<doc: 'Create and answer a new entity of the given class. The new entity shares the simulation context of the receiver. In a simulation, it is also registered in the model and gets its id.

In model and entity code, create entities with this method. `new` is for Playgrounds and tests: an entity created with `new` belongs to no simulation. It is not in the populations of a model, has no id, and has its own random generator, even when it is created during a simulation.

Use this method only for instances of subclasses of #CMEntity. Regular Pharo objects should be created using `new`.'>
	<example: 'farmer := self newEntity: Farmer'>
	<example: 'calf := self newEntity: self class'>
	<example: '(1 to: 100) collect: [ :i | self newEntity: Farmer ]'>
	<seeAlso: #( newEntity:locatedAt: )>
	"The birth is announced before initialize, so that the model has registered the entity, and given it its id, when its initialize runs"
	| entity |
	entity := aClass basicNew
		          simulationContext: self simulationContext;
		          yourself.
	self simulationContext timeStepAnnouncer announce:
		(CMEntityBorn entity: entity).
	^ entity
		  initialize;
		  yourself
]

{ #category : 'instance creation' }
TCMCreating >> newEntity: aLinkClass from: anEntity to: anotherEntity [

	<api>
	<argument: #aLinkClass type: #Class description:
	'The class of the link to create. Must be a subclass of #CMLink'>
	<argument: #anEntity type: #CMEntity description:
	'The entity at the start of the link'>
	<argument: #anotherEntity type: #CMEntity description:
	'The entity at the end of the link'>
	<returnType: #CMLink description:
	'A newly created link connecting the two entities'>
	<doc:
	'Create and answer a new link of the given class between two entities. This is the only way to create a link.

The ends must be things such as cells, agents or aggregates, and cannot be links. They can be off the grid, but they must be alive, be in the same simulation as the receiver and be two different entities. Signal an error otherwise.

The same two entities can be linked several times.'>
	<example: 'road := self newEntity: Road from: cellA to: cellB'>
	<example:
	'self newEntity: Trust from: self to: otherFarmer'>
	<seeAlso: #( newEntity: newEntity:locatedAt: )>
	self checkCanLink: anEntity to: anotherEntity.
	^ (self newEntity: aLinkClass)
		  setFrom: anEntity to: anotherEntity;
		  yourself
]

{ #category : 'instance creation' }
TCMCreating >> newEntity: aClass locatedAt: aCell [

	<api>
	<argument: #aClass type: #Class description:
	'The class of the entity to create. It must be able to move to a cell, as agents do'>
	<argument: #aCell type: #CMCell description:
	'The cell on which the new entity is placed'>
	<returnType: #CMEntity description:
	'The newly created entity, located on the cell'>
	<doc:
	'Create a new instance of the given class, place it on the given cell and answer it.'>
	<example:
	'farmer := self newEntity: Farmer locatedAt: self centralCell'>
	<seeAlso: #( newEntity: )>
	| entity |
	entity := self newEntity: aClass.
	entity moveTo: aCell.
	^ entity
]
