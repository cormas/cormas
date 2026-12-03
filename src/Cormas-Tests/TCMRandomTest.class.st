Class {
	#name : 'TCMRandomTest',
	#superclass : 'TestCase',
	#instVars : [
		'cormasModel'
	],
	#category : 'Cormas-Tests',
	#package : 'Cormas-Tests'
}

{ #category : 'running' }
TCMRandomTest >> setUp [

	super setUp.
	
	cormasModel := CMMockModel new.
	cormasModel simulationContext randomSeed: 42.
]

{ #category : 'tests' }
TCMRandomTest >> testEntitySelectsRandomlyFromEmptyCollectionRaisesAnError [

	| entity |
	entity := cormasModel newEntity: CMMockCow.

	self should: [ entity selectRandomlyFrom: #(  ) ] raise: Error.
	self should: [ entity selectRandomlyFrom: Set new ] raise: Error
]

{ #category : 'tests' }
TCMRandomTest >> testEntitySelectsRandomlyFromSize [

	| collection entity |
	collection := #( apple banana avocado cherry strawberry ).
	entity := cormasModel newEntity: CMMockCow.

	self
		assert: (entity selectRandomlyFrom: collection size: 3)
		equals: #( cherry strawberry apple )
]

{ #category : 'tests' }
TCMRandomTest >> testEntityUsesTheGeneratorOfItsSimulationContext [

	| entity fromEntity fromModel |
	entity := cormasModel newEntity: CMMockCow.

	fromEntity := entity random.
	cormasModel simulationContext randomSeed: 42.
	fromModel := cormasModel random.

	self assert: fromEntity equals: fromModel
]

{ #category : 'tests' }
TCMRandomTest >> testRandom [

	| expected actual |
	
	expected := #(
		0.5302191304649315
		0.46180749473246163
		0.13668158051403312
		0.01818519179624747
		0.20550016556191267).
		
	actual:= (1 to: 5) collect: [ :i | cormasModel random ].

	self assert: expected closeTo: actual precision: 0.00000000001
]

{ #category : 'tests' }
TCMRandomTest >> testRandomBetweenAnd [

	| expected actual |
	
	expected := #(
		153.02191304649315
		146.18074947324618
		113.66815805140331
		101.81851917962474
		120.55001655619127).
		
	actual := (1 to: 5) collect: [ :i | cormasModel randomBetween: 100 and: 200 ].

	self assert: expected closeTo: actual precision: 0.00000000001
]

{ #category : 'tests' }
TCMRandomTest >> testSelectRandomlyFrom [

	| collection |
	collection := #(apple banana avocado cherry strawberry).
	
	self assert: (cormasModel selectRandomlyFrom: collection) equals: #avocado
]

{ #category : 'tests' }
TCMRandomTest >> testSelectRandomlyFromEmptyCollectionRaisesAnError [

	self should: [ cormasModel selectRandomlyFrom: #(  ) ] raise: Error
]

{ #category : 'tests' }
TCMRandomTest >> testSelectRandomlyFromSize [

	| collection |
	collection := #( apple banana avocado cherry strawberry ).

	self
		assert: (cormasModel selectRandomlyFrom: collection size: 3)
		equals: #( cherry strawberry apple )
]

{ #category : 'tests' }
TCMRandomTest >> testSelectRandomlyFromSizeAnswersAnArrayForAnyCollection [

	#( 0 2 9 ) do: [ :size |
		| selected |
		selected := cormasModel selectRandomlyFrom: (1 to: 5) asSet size: size.
		self assert: selected class equals: Array.
		self assert: selected size equals: (size min: 5) ]
]

{ #category : 'tests' }
TCMRandomTest >> testShuffled [

	| expected actual |
	expected := #( 4 5 1 2 3 ).
	actual := cormasModel shuffled: #( 1 2 3 4 5 ).

	self assert: actual equals: expected
]

{ #category : 'tests' }
TCMRandomTest >> testShuffledAnswersAnArrayForAnyCollection [

	{
		(1 to: 5).
		(1 to: 5) asOrderedCollection.
		(1 to: 5) asSet } do: [ :each |
		| shuffled |
		shuffled := cormasModel shuffled: each.
		self assert: shuffled class equals: Array.
		self assert: shuffled sorted equals: #( 1 2 3 4 5 ) ]
]
