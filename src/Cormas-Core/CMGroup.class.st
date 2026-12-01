"
I am a group of entities, the answer of every Cormas query such as `entitiesOfClass:`, `@@`, `cells`, `occupantsOfClass:` or `neighbourhood`.

## Responsibility:

- I am an ordered snapshot of the entities living when I was created: entities born afterwards are not in me.
- I only show my living members: a loop over me skips a member that dies before its turn, and `size`, `first`, `last`, `at:`, `includes:` and `isEmpty` count only the living.
- I cannot be changed: `add:`, `remove:` and `at:put:` raise.

## Collaborators: 

- `CMModel` and the spatial entities create me as the answer of their queries.
- `CMEntity` tells me whether it is dead (`isDead`).

## Public API and Key Messages

- `do:`, `reverseDo:`, `withIndexDo:` and every enumeration built on them (`detect:`, `inject:into:`, `sum:`, `count:`…) see only the living.
- `first`, `last`, `at:`, `allButFirst`, `indexOf:`… read the members living now, in order.
- `select:`, `reject:`, `shuffledBy:`, `,` and `copyWith:` answer groups, and so does the model's `shuffled:` (`self shuffled: self @@ Sheep`).
- `collect:` answers an `Array`.
- `asArray` and `asOrderedCollection` answer the members living now, as a record that keeps them after they die.
- Create me with `CMGroup withAll: aCollectionOfEntities`.

Entities can die while a loop goes over me:

```
(self @@? Sheep) do: [ :sheep | sheep eatOrBeEaten ]
```

A sheep eaten earlier in the loop does not get its turn, and `(self @@ Sheep) first` is the first living sheep. Keep a dead entity with `asArray`:

```
| corpses |
corpses := (self @@ Sheep) asArray.
```

## Internal Representation

- `members`: an `Array` of the entities living when I was created, in their order. Dead ones stay in it until I am asked for a position or a size, which drops them.

### Implementation Points

- Indexing is slower than in an `Array`: `at:`, `size`, `first` and `last` first check every member for death, so each costs time proportional to my size. A loop such as `1 to: group size do: [ :i | (group at: i) … ]` therefore costs the square of my size: over the 10 000 cells of a 100 x 100 grid, one `at:` takes about 0.06 ms, so such a loop takes about 0.6 s, against less than 1 ms for `do:`. Use `do:`, `withIndexDo:` or `reverseDo:`, which go through me once, or take `asArray` first and index the array.
- Loops capture my members when they start, so dropping the dead during a loop does not disturb it.
"
Class {
	#name : 'CMGroup',
	#superclass : 'SequenceableCollection',
	#instVars : [
		'members'
	],
	#category : 'Cormas-Core-Kernel',
	#package : 'Cormas-Core',
	#tag : 'Kernel'
}

{ #category : 'instance creation' }
CMGroup class >> new [

	^ self withAll: #(  )
]

{ #category : 'instance creation' }
CMGroup class >> withAll: aCollection [
	"Answer a group of the living entities of aCollection, in its order"

	^ self basicNew setMembers:
		  (aCollection reject: [ :each | each isDead ]) asArray
]

{ #category : 'copying' }
CMGroup >> , aCollection [
	"Answer a group of my living members followed by the living entities of aCollection"

	^ self class withAll: members , aCollection asArray
]

{ #category : 'converting' }
CMGroup >> asArray [

	^ self livingMembers copy
]

{ #category : 'accessing' }
CMGroup >> at: anIndex [

	^ self livingMembers at: anIndex
]

{ #category : 'accessing' }
CMGroup >> at: anIndex put: anObject [

	^ self shouldNotImplement
]

{ #category : 'enumerating' }
CMGroup >> collect: aBlock [

	^ Array streamContents: [ :stream |
		  self do: [ :each | stream nextPut: (aBlock value: each) ] ]
]

{ #category : 'copying' }
CMGroup >> copyFrom: start to: stop [

	^ self livingMembers copyFrom: start to: stop
]

{ #category : 'copying' }
CMGroup >> copyWith: anEntity [
	"Answer a group of my living members followed by anEntity, if it lives"

	^ self class withAll: (members copyWith: anEntity)
]

{ #category : 'enumerating' }
CMGroup >> do: aBlock [
	"Evaluate aBlock with each member still living at its turn"

	members do: [ :each | each isDead ifFalse: [ aBlock value: each ] ]
]

{ #category : 'private' }
CMGroup >> livingMembers [
	"Drop my members that died, and answer the others in their order"

	(members anySatisfy: [ :each | each isDead ]) ifTrue: [
		members := members reject: [ :each | each isDead ] ].
	^ members
]

{ #category : 'enumerating' }
CMGroup >> reject: aBlock [

	^ self select: [ :each | (aBlock value: each) not ]
]

{ #category : 'enumerating' }
CMGroup >> reverseDo: aBlock [
	"Evaluate aBlock with each member still living at its turn, from the last"

	members reverseDo: [ :each |
		each isDead ifFalse: [ aBlock value: each ] ]
]

{ #category : 'enumerating' }
CMGroup >> select: aBlock [

	^ self class withAll: (members select: [ :each |
			   each isDead not and: [ aBlock value: each ] ])
]

{ #category : 'private' }
CMGroup >> setMembers: anArray [

	members := anArray
]

{ #category : 'enumerating' }
CMGroup >> shuffledBy: aRandomGenerator [
	"Answer a group of my living members in a random order drawn from aRandomGenerator"

	^ self class withAll: (self asArray shuffledBy: aRandomGenerator)
]

{ #category : 'accessing' }
CMGroup >> size [

	^ self livingMembers size
]

{ #category : 'sorting' }
CMGroup >> sorted: aSortBlock [
	"Answer an Array of my living members sorted by aSortBlock"

	^ self asArray sort: aSortBlock
]

{ #category : 'private' }
CMGroup >> species [
	"Answer the class of the ordinary collections that collect: and the other inherited enumerations build"

	^ Array
]
