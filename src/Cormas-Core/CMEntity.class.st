"
I represent anything that lives in a model: an agent, a cell, an aggregate, a link or a network. I am the superclass of them all.

To use me, create a subclass of one of my subclasses, such as `CMAgent` or `CMCell`, and let the model create its instances.

## Responsibility:

- Know who I am: my id, numbered within my class and never reused during a run.
- Know whether I am dead, and leave the model at once when I die.
- Give turns to the entities I have been given, such as my neighbours.

## Collaborators:

- `CMModel`: creates me, gives me my id and knows all the living entities.
- `CMDeadEntityError`: signalled when something tries to kill me again or to put me back into the model after my death.
- `TCMAsking`: gives me the `ask...` messages. I can only ask a collection, because only the model knows all the entities of a class.
- `TCMRandom`: gives me random choices drawn from the generator of the simulation.

## Public API and Key Messages

- `CMModel>>newEntity:` creates me.
- `die` ends my life, and `isDead` tells whether it has ended. To change what dying means, override `die` and send `super die` first.
- `askAll:toDo:`, `askInOrder:toDo:` and `askOneOf:toDo:` give turns to the entities of a collection.

```
Sheep >> step

	self move.
	energy <= 0 ifTrue: [ ^ self die ].
	self reproduce
```

## Internal Representation

- `id`: an Integer.
- `isDead`: a Boolean.
- `cormasModel`: the `CMModel` I live in, or nil if I was created on my own.
- `context`: the simulation context, which holds the random generator and the current time step.

### Implementation Points

After my death I stay an ordinary object: whoever kept a reference to me can still read me. My methods still run, so a method that sends `self die` continues after it. Write `^ self die`, or send `die` last.
"
Class {
	#name : 'CMEntity',
	#superclass : 'Object',
	#traits : 'TCMRandom + TCMMath + TCMAsking',
	#classTraits : 'TCMRandom classTrait + TCMMath classTrait + TCMAsking classTrait',
	#instVars : [
		'id',
		'context',
		'cormasModel',
		'isDead'
	],
	#classInstVars : [
		'instanceSideParameters'
	],
	#category : 'Cormas-Core-Entities',
	#package : 'Cormas-Core',
	#tag : 'Entities'
}

{ #category : 'aspects' }
CMEntity class >> aspectSelectors [
	"Answer the selectors of my aspects, the ones I define and the ones I inherit, sorted"

	^ ((Pragma allNamed: #aspect from: self to: CMEntity)
		   collect: [ :each | each method selector ]
		   as: Set) asArray sorted
]

{ #category : 'probes' }
CMEntity class >> chartSelectors [
	"Return the selectors of the methods marked with <chart>, sorted. Each one returns a CMChart drawn from the data of one instance"

	^ self selectorsMarkedWith: #chart
]

{ #category : 'parameters' }
CMEntity class >> classSideParameters [

	^ self parameters select: [ :p | p isClassSide ]
]

{ #category : 'accessing - methods & classes' }
CMEntity class >> genericEntities [
	
	| kernel |
	kernel := self package classes.
	^ self withAllSubclasses select: [ :cl | cl package classes = kernel]
]

{ #category : 'parameters' }
CMEntity class >> instanceSideParameters [
	"Collected once, because each new entity needs them. A new model collects them again (see resetParameters), so that changes to their definitions are taken into account"

	^ instanceSideParameters ifNil: [
			  instanceSideParameters := self parameters select: [ :p |
				                            p isInstanceSide ] ]
]

{ #category : 'testing' }
CMEntity class >> isAbstract [
	"Purpose: to test the existence of subclasses"
	
	^self subclasses notEmpty
]

{ #category : 'testing' }
CMEntity class >> isLocated [

	^ false
]

{ #category : 'testing' }
CMEntity class >> isSpatialClass [
	
	^false
]

{ #category : 'testing' }
CMEntity class >> isSpatialEntityElementClass [
	
	^false
]

{ #category : 'aspects' }
CMEntity class >> lookClass [
	"Answer the class of the looks that describe how my instances appear in a view"

	^ self subclassResponsibility
]

{ #category : 'utilities - classes' }
CMEntity class >> modelClass [
	"Purpose: returns the Class of the current model.
	Return value: <class>
	Example: CMECECRestrained modelClass -> ECEC "

	^ self package classes
		detect: [ :cl | cl superclass = CMModel ]
		ifNone: [ nil ]
]

{ #category : 'aspects' }
CMEntity class >> nameOfAspect: aSelector [
	"Answer the words of aSelector without its aspect prefix and its colon: #aspectClassName: is named 'Class name'"

	| words |
	words := (((aSelector withoutPrefix: 'aspect') withoutSuffix: ':')
		          piecesCutWhere: [ :a :b | b isUppercase ]) collect: [
		         :each | each asLowercase ].
	words at: 1 put: words first capitalized.
	^ ' ' join: words
]

{ #category : 'accessing' }
CMEntity class >> parameters [
	"Collect all parameters of this entity. Those are all parameters defined by its class or any of its superclasses. If parameter of a superclass is redefined by one of its subclasses, keep only the final definition"
		
	| classes parameters |
	classes := self allSuperclassesIncluding: CMEntity.
	classes addFirst: self.
	
	parameters := OrderedCollection new.
	
	classes do: [ :aClass |
		(CMParameter collectAllParametersFrom: aClass) do: [ :parameter |
			(parameters noneSatisfy: [ :existingParameter |
				existingParameter getterSelector = parameter getterSelector ])
				ifTrue: [ parameters add: parameter ] ] ].
		
	^ parameters
]

{ #category : 'probes' }
CMEntity class >> probeSelectors [
	"Return the selectors of the methods marked with <probe>, sorted"

	^ self selectorsMarkedWith: #probe
]

{ #category : 'parameters' }
CMEntity class >> resetParameters [
	"Set my class-side parameters to their default values, and collect my instance-side parameters again, since their definitions may have changed"

	| parameters |
	parameters := self parameters.
	instanceSideParameters := parameters select: [ :p | p isInstanceSide ].
	parameters do: [ :parameter |
		parameter isClassSide ifTrue: [ parameter setDefaultValueFor: self ] ]
]

{ #category : 'probes' }
CMEntity class >> selectorsMarkedWith: aPragmaSelector [

	^ ((Pragma allNamed: aPragmaSelector from: self to: CMEntity)
		   collect: [ :each | each methodSelector ]) asSet
		  asSortedCollection asArray
]

{ #category : 'pragmas' }
CMEntity >> actionSelectors [

	^ (Pragma allNamed: 'action' from: self class to: CMEntity)
		collect: [ :each | each method selector ]
]

{ #category : 'converting' }
CMEntity >> asString [
	" After adding the name of this entity, add its id "

	^ String streamContents: [ : stream |
		stream 
			<< super asString;
			crtab;		
			<< 'id: ';
			<< id asString ]
	
]

{ #category : 'aspects' }
CMEntity >> aspectClassName: look [
	"Give all the entities of a class the same color, and different classes different colors"

	<aspect>
	look colorGroupedBy: self class name
]

{ #category : 'aspects' }
CMEntity >> aspectDefault: look [
	"Leave the look with its defaults. Redefine this aspect in a subclass to change how its instances appear when no other aspect is chosen"

	<aspect>
	
]

{ #category : 'aspects' }
CMEntity >> aspectId: look [
	"Give each entity its own color, chosen by its id"

	<aspect>
	look colorGroupedBy: self id
]

{ #category : 'testing' }
CMEntity >> assertAliveTo: anAction [
	"Signal CMDeadEntityError if I am dead. Sent by the methods that put entities into a relation, such as a cell and its occupants or a network and its members, to every party before any write. anAction completes 'cannot ...' in the error"

	isDead ifTrue: [ CMDeadEntityError signalFor: self action: anAction ]
]

{ #category : 'accessing' }
CMEntity >> classSideParameters [

	^ self class classSideParameters
]

{ #category : 'accessing' }
CMEntity >> cormasModel [
	^ cormasModel
]

{ #category : 'accessing' }
CMEntity >> cormasModel: aCMAbstractModel [
	cormasModel := aCMAbstractModel
]

{ #category : 'accessing' }
CMEntity >> currentTimeStep [

	<api>
	^ self simulationContext currentTimeStep
]

{ #category : 'controlling' }
CMEntity >> die [

	<api>
	<doc:
	'End this entity, inside or outside a model step. Death is immediate: the entity leaves every Cormas structure at once (grid, aggregates, networks, populations). Death ends relations and never kills another entity, except links, which cannot exist without both ends.

The entity stays an ordinary object: it is readable, isDead answers true and it prints (dead). Putting it back on the grid or into a link, network, aggregate or population, or killing it again, signals CMDeadEntityError.

The method that sends die continues after it, and Cormas does not stop what a dead entity does to others, such as giving birth. When an entity ends its own life, write ^ self die, or send die last.

To change what dying means, override die and send super die first.'>
	<example: 'sheep die'>
	<example: 'road die'>
	<example: 'energy <= 0 ifTrue: [ ^ self die ]'>
	<seeAlso: #( isDead leave )>
	self assertAliveTo: 'die'.
	isDead := true
]

{ #category : 'accessing' }
CMEntity >> id [
	"Purpose: integer value, assigned at creation, used to identify the instance"
	
	^id
]

{ #category : 'accessing' }
CMEntity >> id: aNumber [

	id := aNumber
]

{ #category : 'initialization' }
CMEntity >> initialize [

	super initialize.
	isDead := false.
	self initializeEntityId.
	self initializeInstanceSideParameters
]

{ #category : 'initialize-release' }
CMEntity >> initializeEntityId [
	"Private - Set the receiver's identifier: numbered within its model, or its identity hash for an entity created on its own, outside any model"

	self id: (cormasModel
			 ifNil: [ self identityHash ]
			 ifNotNil: [ :model | model newIdFor: self class ])
]

{ #category : 'initialization' }
CMEntity >> initializeInstanceSideParameters [

	self instanceSideParameters do: [ :p | p setDefaultValueFor: self ]
]

{ #category : 'accessing' }
CMEntity >> instanceSideParameters [

	^ self class instanceSideParameters
]

{ #category : 'testing' }
CMEntity >> isDead [

	<api>
	<returnType: #Boolean description: 'Whether the entity has died'>
	<doc:
	'Answer whether this entity has died. Ask it before using a reference kept across steps: the model forgets a dead entity, but your own variables and collections keep it until you change them.'>
	<example: 'prey isDead ifFalse: [ self eat: prey ]'>
	<seeAlso: #( die )>
	^ isDead
]

{ #category : 'testing' }
CMEntity >> isLink [

	^ false
]

{ #category : 'testing' }
CMEntity >> isLinkable [

	<api>
	<returnType: #Boolean description:
	'Whether the entity can be an end of a link'>
	<doc:
	'Answer whether the entity can be an end of a link. Things such as cells, agents and aggregates can. A link cannot, because it is a connection and not a thing.'>
	<example: 'self isLinkable'>
	<seeAlso: #( isOnGrid )>
	^ false
]

{ #category : 'testing' }
CMEntity >> isNetwork [

	^ false
]

{ #category : 'testing' }
CMEntity >> isOnGrid [

	<api>
	<returnType: #Boolean description:
	'Whether the entity currently has a location on the spatial grid'>
	<doc:
	'Answer whether the entity is currently located on the spatial grid. An entity can be on the grid and still be invisible, or be off the grid and still exist in the model.

An agent is on the grid while it has a cell, a cell when it belongs to a grid, and an aggregate when it has at least one cell. Other entities are not on the grid.'>
	<example: 'self isOnGrid'>
	<example: '(self agents select: [ :each | each isOnGrid ]) size'>
	^ false
]

{ #category : 'testing' }
CMEntity >> isSituated [
	
	^false
]

{ #category : 'testing' }
CMEntity >> isSpatialEntity [
	
	^false
]

{ #category : 'testing' }
CMEntity >> isSpatialEntityElement [
	
	^false
]

{ #category : 'testing' }
CMEntity >> isSpatialEntitySet [
	
	^false
]

{ #category : 'accessing' }
CMEntity >> parameters [

	^ self class parameters
]

{ #category : 'printing' }
CMEntity >> printOn: aStream [
	" Private - See superimplementor's comment "

	super printOn: aStream.
	aStream
		space;
		<< $-;
		<< 'id: ';
		<< self id asString.
	isDead ifTrue: [ aStream << ' (dead)' ]
]

{ #category : 'accessing' }
CMEntity >> simulationContext [

	<api>
	^ context ifNil: [ context := CMDefaultContext new ]
]

{ #category : 'accessing' }
CMEntity >> simulationContext: aContext [

	context := aContext 
]
