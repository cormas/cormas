"
I represent the world of a simulation: the grid and all the entities that live on it or outside it. I create the entities, and I decide who acts at each step.

To use me, create a subclass of me with its own init, control and probe methods.

## Responsibility:

- Create the grid and the entities.
- Know all the living entities, and answer them by class.
- Give turns to the entities at each step.

## Collaborators:

- `CMEntity`: the entities I create. A dead one is in none of my answers.
- `CMSpaceModel`: the grid of cells.
- `CMSimulation`: initialises me, runs my steps and records my probes.
- `TCMAsking`: gives me the `ask...` messages. I can ask a class as well as a collection.
- `TCMRandom`: gives me random choices drawn from the generator of the simulation.

## Public API and Key Messages

- `newEntity:`, `newEntity:locatedAt:` and `newEntity:from:to:` create entities.
- `@@` answers the living entities of a class and its subclasses, and `entitiesOfClass:` those of the class only.
- `entities`, `cells`, `agents` and `links` answer the living entities of each kind.
- `askAll:toDo:`, `askInOrder:toDo:` and `askOneOf:toDo:` give turns to entities.
- Methods with the pragma `<init>` prepare a simulation, those with `<control>` run a step, and those with `<probe>` measure something at each step.

```
SheepModel >> step

	<control>
	self askAll: Sheep toDo: #step.
	self askAll: Wolf toDo: #step
```

## Internal Representation

- `entities`: a Dictionary from each entity class to its population.
- `entityIds`: the last id given in each class.
- `spaceModel`: the `CMSpaceModel`.
- `cellClass` and `agentClasses`: the classes of my cells and of my agents.
- `areAgentsCenteredInCells`: whether agents are drawn at the centre of their cell or scattered in it.
- `context`: the simulation context, which holds the random generator and the current time step.

### Implementation Points

Every answer is a new `Array` of the entities living at that moment. It does not change when entities die or are born afterwards, so entities can be killed while looping over it.
"
Class {
	#name : 'CMModel',
	#superclass : 'Object',
	#traits : 'TCMRandom + TCMAsking',
	#classTraits : 'TCMRandom classTrait + TCMAsking classTrait',
	#instVars : [
		'context',
		'spaceModel',
		'entities',
		'cellClass',
		'agentClasses',
		'areAgentsCenteredInCells',
		'entityIds'
	],
	#classInstVars : [
		'cellClass',
		'agentClasses'
	],
	#category : 'Cormas-Core-Kernel',
	#package : 'Cormas-Core',
	#tag : 'Kernel'
}

{ #category : 'model - metadata' }
CMModel class >> aboutThisModel [
	" Answer a <String> which is the main description of the receiver's purpose "
	
	^ 'Edit this file to document your model using [Microdown](https://github.com/pillar-markup/Microdown) - Pharo''s dialect of [Markdown](https://en.wikipedia.org/wiki/Markdown).'
	

]

{ #category : 'managing classes' }
CMModel class >> allEntityClasses [

	^ self package classes asOrderedCollection
		select: [ :aClass | aClass inheritsFrom: CMEntity ]
]

{ #category : 'accessing' }
CMModel class >> allParameters [
	"Collect parameters from all classes defined by this model"
	
	| classes |
	classes := self allEntityClasses asOrderedCollection.
	classes add: self.

	^ classes flatCollect: [ :aClass |
		CMParameter collectAllParametersFrom: aClass ].
]

{ #category : 'available methods' }
CMModel class >> availableBooleanSelectors [

	^ (Pragma allNamed: #boolean in: self) collect: [ :each | each methodSelector ]
]

{ #category : 'available methods' }
CMModel class >> availableControlSelectors [

	^ (Pragma allNamed: #control in: self) collect: [ :each | each methodSelector ]
]

{ #category : 'available methods' }
CMModel class >> availableInitSelectors [

	^ (Pragma allNamed: #init in: self) collect: [ :each | each methodSelector ]
]

{ #category : 'baselines' }
CMModel class >> baseline [
	"Identify the baseline of this model"
	
	| baselines relevantBaselines |
	baselines := BaselineOf allSubclasses select: [ :e | e allPackageNames includes: self package name ].
	
	baselines size = 1 ifTrue: [ ^ baselines first ].
	baselines ifEmpty: [ self error: 'This model does not belong to any baseline' ].
	
	"If more than one baseline is found, select the one that ends with the name of model class"
	relevantBaselines := baselines select: [ :each | each name endsWith: self name ].
	relevantBaselines size = 1 ifTrue: [ ^ relevantBaselines first ].
	
	"Otherwise, select the baseline that ends with a word 'Model'"
	relevantBaselines := baselines select: [ :each | each name endsWith: 'Model' ].
	relevantBaselines size = 1 ifTrue: [ ^ relevantBaselines first ].
	
	self error: 'Multiple baselines include this model and the relevant one could not be identified'.
]

{ #category : 'probes and charts' }
CMModel class >> chartSelectors [
	"Return the selectors of the methods marked with <chart>, sorted. Each one returns a CMChart"

	^ self selectorsMarkedWith: #chart
]

{ #category : 'accessing' }
CMModel class >> classSideParameters [
	
	^ self parameters select: [ :p | p isClassSide ]
]

{ #category : 'versions' }
CMModel class >> codeVersion [
	"Return the git state of my folder under git: its commit, the tag of that commit and whether it has uncommitted changes. Return nothing when I was not installed from the workspace or my folder has no git"

	^ CMWorkspace current codeVersionOf: self
]

{ #category : 'as yet unclassified' }
CMModel class >> copyMethod: aSelector into: aClass [

	aClass class
		addSelector: aSelector
		withMethod: (aClass compiler compile: (self class lookupSelector: aSelector) sourceCode)
]

{ #category : 'as yet unclassified' }
CMModel class >> deleteModel [

	self projectPackages do: [ :package | package removeFromSystem ]
]

{ #category : 'as yet unclassified' }
CMModel class >> documentationUrl [ 
	"Override this method to provide a link to model's documentation page"
	^ nil
]

{ #category : 'repository - detecting' }
CMModel class >> githubOwnerAndRepositoryName [
	"Detect the github owner and repository name. Signal an exception if:
		1. Model has no Iceberg repository
		2. Model has no GitHub remotes
		3. Model has multiple GitHub remotes with different owners or repository names"
		
	| repo githubRemotes ownerName repositoryName |
	
	repo := self iceRepositoryIfNotFound: [ 
		self error: 'Project has no Iceberg repository' ].

	githubRemotes := repo remotes select: [ :each | each host = 'github.com' ].
	githubRemotes ifEmpty: [ self error: 'Project has no GitHub remote' ].

	ownerName := githubRemotes anyOne owner.
	repositoryName := githubRemotes anyOne projectName.
	
	(githubRemotes allSatisfy: [ :each |
		(each owner = ownerName) and: [ each projectName = repositoryName ] ])
		ifFalse: [ self error: 'Project has several different GitHub remotes' ].
		
	^ ownerName -> repositoryName 
]

{ #category : 'repository - detecting' }
CMModel class >> githubUrl [

	| ownerAndRepo ownerName repositoryName |
	
	ownerAndRepo := self githubOwnerAndRepositoryName.
	ownerName := ownerAndRepo key.
	repositoryName := ownerAndRepo value.

	^ String streamContents: [ :stream |
		stream
			<< 'https://github.com/'
			<< ownerName
			<< '/'
			<< repositoryName ]
]

{ #category : 'repository - detecting' }
CMModel class >> hasGithubUrl [

	[ self githubUrl ] onErrorDo: [ ^ false ].
	^ true
]

{ #category : 'repository - detecting' }
CMModel class >> hasIceRepository [

	^ self
		iceRepositoryIfFound: [ true ]
		ifNotFound: [ false ]
]

{ #category : 'repository - detecting' }
CMModel class >> iceRepository [

	^ self iceRepositoryIfNotFound: [ self error: 'Repository not found' ]
]

{ #category : 'repository - detecting' }
CMModel class >> iceRepositoryIfFound: aFoundBlock ifNotFound: aNotFoundBlock [

	| ancestors repo |
	ancestors := self package mcWorkingCopy ancestors.
	
	ancestors ifEmpty: [ ^ aNotFoundBlock value ].
	
	repo := ancestors first package workingCopy repository.
	^ aFoundBlock value: repo
]

{ #category : 'repository - detecting' }
CMModel class >> iceRepositoryIfNotFound: aNotFoundBlock [

	^ self
		iceRepositoryIfFound: [ :repo | repo ]
		ifNotFound: aNotFoundBlock 
]

{ #category : 'accessing' }
CMModel class >> instanceSideParameters [
	
	^ self parameters select: [ :p | p isInstanceSide ]
]

{ #category : 'testing' }
CMModel class >> isCormasModelClass [

	^ true
]

{ #category : 'as yet unclassified' }
CMModel class >> modelFileExtension [
	"Cormas Model eXchange"
	^ 'cmx'
]

{ #category : 'as yet unclassified' }
CMModel class >> modelsInThisImage [

	^ (CMModel allSubclasses reject: #isDeprecated) copyWithout: CMMockModel
]

{ #category : 'accessing' }
CMModel class >> parameters [
	"Parameters defined by this model"
	^ CMParameter collectAllParametersFrom: self
]

{ #category : 'accessing' }
CMModel class >> pragmas [ 
"self pragmas "

| cormasPackages cormasClasses cormasMethods allPragmas pragmaSelectors |
cormasPackages := CMModel allSubclasses collect: #package.
cormasPackages := cormasPackages copyWithout: 'Cormas-Core' asPackage.
	
cormasClasses := cormasPackages flatCollect: #definedClasses.
cormasMethods := cormasClasses flatCollect: #methods.

allPragmas := cormasMethods flatCollect: #pragmas.
pragmaSelectors := (allPragmas collect: #selector) asSet.
^pragmaSelectors
]

{ #category : 'accessing' }
CMModel class >> pragmasOfClass: aClass [
" self pragmasOfClass: FFFirefightersModel "


| cormasPackages cormasClasses cormasMethods allPragmas pragmaSelectors dictionary |
cormasPackages := {
	"'Cormas-Core' asPackage ."
	aClass package
}.

cormasClasses := cormasPackages flatCollect: #definedClasses.
cormasMethods := cormasClasses flatCollect: #methods.

allPragmas := cormasMethods flatCollect: #pragmas.
pragmaSelectors := (allPragmas collect: #selector) asSet asSortedCollection: [ :a :b | a < b ] .
dictionary := Dictionary new.
pragmaSelectors do: [ : p | dictionary at: p put: (allPragmas detect: [ :c | c selector = p ]) ].
^dictionary
"^allPragmas asSet"
]

{ #category : 'probes and charts' }
CMModel class >> probeSelectors [
	"Return the selectors of the methods marked with <probe>, sorted"

	^ self selectorsMarkedWith: #probe
]

{ #category : 'as yet unclassified' }
CMModel class >> projectPackages [

	| baseline |
	baseline := [ self baseline ] onErrorDo: [ ^ self projectPackagesIfNoBaseline ].
	
	^ self projectPackagesFromBaseline: baseline
]

{ #category : 'as yet unclassified' }
CMModel class >> projectPackagesFromBaseline: aBaselineClass [

	^ (aBaselineClass allPackageNames collect: [ :each | each asPackage ])
		copyWithFirst: aBaselineClass package
]

{ #category : 'as yet unclassified' }
CMModel class >> projectPackagesIfNoBaseline [
	"Try to identify project packages if no baseline was found"
	| packages testPackage |
	packages := OrderedCollection with: self package.
	
	testPackage := (self package name, '-Tests') asPackageIfAbsent: [ ^ packages ].
	
	packages add: testPackage.
	^ packages 
]

{ #category : 'model - metadata' }
CMModel class >> screenshot [
	"Override this method to provide a Form with a screenshot of model's spatial grid. Alternitavely, you can simply override the screenshotContents method to provide an image as string in Base 64 encoding"
	<script: 'self screenshot inspect'>
	^ Form fromBinaryStream: self screenshotContents base64Decoded asByteArray readStream
]

{ #category : 'model - metadata' }
CMModel class >> screenshotContents [
	"Screenshot of model's spatial grid provided as a string in Base 64 encoding. This method provides a placeholder. You can override it to provide an actual screenshot"
	^ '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q5VtyAEppazb4DAAE8NiMbz99tvf+va3V6sVAExTKaXUabr/ve85f/7CYrE4OTl++/KVy5cv6xHnDHdcvPiTn/7s0qVLjz780Gazxax1XWZaLw++//0fPvvcL++4eHEqEzPcOj3uuu6xRx89c7hmwHEc33j99SvvvHN4cFiZEdKF8+e//NW/vevOu957373jbtS0YV4iWAzdt7/zvXEcV8vl8fFpodL3fU55nCZEXC1XfT9wJUI8e/7cyy+/9tOf/fwTT318s1HWRgzLvvvWt7+73e4OD9ZjmRh4u91evHjxwvlzAFBrvXHj6M233552u4ODVan1josXf/ijn9xz910PPvjBzWajc0KWElamxdC//PJrhWrf9beOb8kD5MxcS6lUl4sFQqqVck7nzp797vd/eNedl86ePTNNRU/bQSSixWK4evXql778tWExpJRKKSml45PT5WLxwQ+8b70+QMRbt2699vobpycnB+tVrbUf+tx3f/Olr6xXq/vfe+92txNcec977lmv1v3QX79xtNlsuwwIWGs9c3hw56U7SqkpKV+bdlMne2y5Q7XQDQCy6iVDQiK2h/nFBYx5qPMkZzpeTwsehg4iaOkZW6blm+8ZPlhmZfzMvFOf4UX0OU8EMo6i/q3eqnNPzvYYbCc/lllCdEfnxkaM/QHYVJKtkLW0RXqjjxMyeiZukIMNmm0SAZ1TYsM332u1rdACx3IwCTMSoMxVF3muEDU1E9T23AgDTDE0EZsyBCJrKWcOD59+6uPf/t4PD9arjFwIgTl16aA/YOa3L195/Y03u767eP783Xff/Z577rpw4ULOwziOxESVuBMqKrQJoEJC/OGPftJ1OeeOSs2522w2D9x/3xOPP354eKAb8jHvxt2rr77205/9vBKlnIjrubNnv//DH91516XlYuFz30n3n0ZAuH7jaBgGZtqNUy0lpURAxycn41hElDmlaSrf+f4Phn5IiEQwjuOFC+f+8Pd//447LoLWulMp5e3Ll7/97e+WUnFICHDxwsWf/uyZBx64L2WbSmLoh+HKlas/f/YXF86fk72cbh0fv/+B+7/w+T85f/4c2OT8uNs+8+xzX/vbv1uvVpK/LBbDN/7um/+Hf/a/Nx36w6WajDHjZrsd+v7WrVsf+OAHHnnowXNnzvRDP47T1WvXfvnCrzebzcF6JdOFh4cHv3j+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'
]

{ #category : 'probes and charts' }
CMModel class >> selectorsMarkedWith: aPragmaSelector [

	^ ((Pragma allNamed: aPragmaSelector from: self to: CMModel)
		   collect: [ :each | each methodSelector ]) asSet
		  asSortedCollection asArray
]

{ #category : 'operations' }
CMModel >> @@ aClass [

	<api>
	<argument: #aClass type: #Class description:
	'The entity class to retrieve'>
	<returnType: #Array description:
	'All living entities that are instances of the specified class and its subclasses'>
	<doc:
	'Answer a new array with all living entities of the given class and its subclasses.
This method is a convenient shortcut for `#allEntitiesOfClass:` and can be used to write concise model code.'>
	<example: 'self @@ Farmer'>
	<example: '(self @@ Farmer) size'>
	<example: 'self askAll: Farmer toDo: #step'>
	<seeAlso:
	#( askAll:toDo: allEntitiesOfClass: entitiesOfClass: entities agents cells )>
	^ self allEntitiesOfClass: aClass
]

{ #category : 'referencing entities' }
CMModel >> addEntityToCollection: anEntity [
	"adds anEntity to the collection owned by the model"

	anEntity assertAliveTo: 'be registered'.
	(self populationOf: anEntity class) add: anEntity
]

{ #category : 'accessing' }
CMModel >> agentClasses [

	^ agentClasses
]

{ #category : 'accessing' }
CMModel >> agentClasses: aCollection [

	agentClasses := aCollection
]

{ #category : 'accessing - entities' }
CMModel >> agents [

	<api>
	<returnType: #Array description: 'All agents in the model'>
	<doc:
	'Answer a new array with all agents currently living in the model. Use this method when you need to iterate over all agents regardless of their class.'>
	<example: 'self agents size'>
	<example: 'self askAll: self agents toDo: #step'>
	<seeAlso: #( askAll:toDo: cells entitiesOfClass: #'@@' )>
	^ (self agentClasses flatCollect: [ :eachClass |
		   self entitiesOfClass: eachClass ]) asArray
]

{ #category : 'accessing - entities' }
CMModel >> allEntitiesOfClass: aClass [

	<api>
	<argument: #aClass type: #Class description:
	'The entity class whose instances should be retrieved'>
	<returnType: #Array description:
	'All living entities that are instances of the specified class or any of its subclasses'>
	<doc:
	'Answer a new array with all living entities that are instances of the given class or any of its subclasses.

Unlike #entitiesOfClass:, which only returns direct instances of the specified class, this method traverses the class hierarchy and collects instances of all subclasses as well. This is particularly useful when working with abstract entity classes.

For example, if Forager has two subclasses, RestrainedForager and UnrestrainedForager, then `self allEntitiesOfClass: Forager` will return instances of both subclasses.'>
	<example: 'self allEntitiesOfClass: Forager'>
	<seeAlso: #( askAll:toDo: entitiesOfClass: #'@@' entities agents cells )>
	^ (aClass withAllSubclasses flatCollect: [ :eachClass |
		   self entitiesOfClass: eachClass ]) asArray
]

{ #category : 'accessing' }
CMModel >> allParameters [

	^ self class allParameters
]

{ #category : 'accessing - entities' }
CMModel >> cellAt: index [
	<api>
	<argument: #index type: #Integer description: 'The position of the cell in the grid enumeration'>
	<returnType: #CMCell description: 'The cell at the specified index'>
	<doc: 'Answer the cell located at the given index in the grid.

This method accesses cells using a single linear index rather than row and column coordinates. The exact ordering depends on the spatial grid implementation.

Use #cellAt:at: when you know the row and column coordinates of a cell. Use #cellAtId: when you need to retrieve a cell by its unique identifier.'>
	<example: 'self cellAt: 1'>
	<example: 'self cellAt: 100'>
	<seeAlso: #(cellAt:at: cellAtId:)>
	
	^ self spaceModel cellAt: index
]

{ #category : 'accessing - entities' }
CMModel >> cellAt: aRowIndex at: aColumnIndex [ 
	<api>
	<argument: #aRowIndex type: #Integer description: 'Row index of a cell'>
	<argument: #aColumnIndex type: #Integer description: 'Column index of a cell'>
	<returnType: #CMCell description: 'The cell located at the specified coordinates'>
	<doc: 'Answer the spatial cell located at the given row and column indices.
The first argument specifies the row and the second argument specifies the column. Indices start at 1.'>
	<example: 'self cellAt: 10 at: 15'>
	<seeAlso: #(cellAt: cellAtId:)>
	
	^ self spaceModel cellAt: aRowIndex at: aColumnIndex
]

{ #category : 'accessing - entities' }
CMModel >> cellAtId: id [
	<api>
	<argument: #id type: #Integer description: 'The unique identifier of the cell'>
	<returnType: #CMCell description: 'The cell with the specified identifier'>
	<doc: 'Answer the cell with the given identifier.

Cell identifiers are stable identifiers assigned to cells when they are created. This method is useful when cell references have been stored, exchanged, or serialized using their identifiers.

Use #cellAt:at: to retrieve a cell by its row and column coordinates. Use #cellAt: to retrieve a cell by its position in the grid enumeration.'>
	<example: 'self cellAtId: 42'>
	<seeAlso: #(cellAt:at: cellAt:)>
	
	^ self spaceModel cellAtId: id
]

{ #category : 'accessing' }
CMModel >> cellClass [

	^ cellClass
]

{ #category : 'accessing' }
CMModel >> cellClass: aClass [

	cellClass := aClass
]

{ #category : 'private - entities' }
CMModel >> cellPopulation [
	"The stored cells in the order of the grid, for the indexed access of the space model. Cells cannot die, so it never holds a dead one"

	^ self populationOf: self cellClass
]

{ #category : 'accessing - entities' }
CMModel >> cells [

	<api>
	<returnType: #Array description: 'All cells in the model'>
	<doc: 'Answer a new array with all cells in the spatial grid.'>
	<example: 'self cells size'>
	<example: 'self askAll: self cells toDo: #step'>
	<example: '(self cells collect: #biomass) sum'>
	<seeAlso: #( askAll:toDo: agents entitiesOfClass: #'@@' )>
	^ self entitiesOfClass: self cellClass
]

{ #category : 'accessing - entities' }
CMModel >> centralCell [
	<api>
	"Purpose: returns the cell located at the center of the spatial grid. Number of lines and number of columns of the spatial grid have to be odd"

	^ self spaceModel centralCell
]

{ #category : 'instance creation - agents & objects' }
CMModel >> checkCanLink: anEntity to: anotherEntity [
	"Signal an error unless a link can connect these two entities. It is the only place where an entity is accepted as the end of a link"

	anEntity == anotherEntity ifTrue: [
		self error: 'A link must connect two different entities' ].
	{
		anEntity.
		anotherEntity } do: [ :each |
			each assertAliveTo: 'be linked'.
			((self entitiesOfClass: each class) identityIncludes: each)
				ifFalse: [
						self error:
							each printString
							, ' cannot be linked because it is not in this model' ].
			each isLinkable ifFalse: [
					self error: each printString
						,
						' cannot be linked because only things such as cells, agents and aggregates can be the ends of a link' ] ]
]

{ #category : 'private' }
CMModel >> choosePositionForAgent: anAgent inCell: aCell [
	"Answer where anAgent stands in aCell, as a fraction of the cell. A scattered agent keeps away from the edges by 0.15 of a cell, so that an agent drawn at the default size stays inside its cell. The margin does not depend on how the agent is drawn, so that a simulation draws the same random numbers with or without a view"

	| config |
	config := self spaceModel neighbourhoodConfiguration.
	^ areAgentsCenteredInCells
		  ifTrue: [ config cellCenterFor: aCell ]
		  ifFalse: [
				  config
					  randomPointInCell: aCell
					  withPadding: 0.15
					  using: self randomNumberGenerator ]
]

{ #category : 'as yet unclassified' }
CMModel >> choosePositionForAgentInCell: aCell [ 

	| config |
	config := self spaceModel neighbourhoodConfiguration.
	
    ^ areAgentsCenteredInCells
        ifTrue:  [ config cellCenterFor: aCell ]
        ifFalse: [ config randomPointInCell: aCell using: self randomNumberGenerator ].
]

{ #category : 'accessing' }
CMModel >> classSideParameters [

	^ self class classSideParameters 
]

{ #category : 'instance creation - agents & objects' }
CMModel >> create: aNumber entitiesOfClass: aClass [
	<api>
	<argument: #aNumber type: #Integer description: 'The number of entities to create'>
	<argument: #aClass type: #Class description: 'The entity class to instantiate'>
	<returnType: #Array description: 'The newly created entities'>
	<doc: 'Create and answer a collection containing the specified number of entities of the given class.

Each entity is created using #newEntity:, which initializes it, registers it in the model, and performs the required Cormas-specific setup.'>
	<example: 'self create: 10 entitiesOfClass: Predator'>
	<seeAlso: #(newEntity: create:randomlyLocatedEntitiesOfClass: create:randomlyLocatedAloneEntitiesOfClass: create:randomlyLocatedEntitiesOfClass:constrainedBy:)>
	
	^ (1 to: aNumber) collect: [ :i | 
		self newEntity: aClass ]
]

{ #category : 'instance creation - agents & objects' }
CMModel >> create: aNumber randomlyLocatedAloneEntitiesOfClass: aClass [
	<api>
	<argument: #aNumber type: #Integer description: 'The number of entities to create'>
	<argument: #aClass type: #Class description: 'The entity class to instantiate'>
	<returnType: #Array description: 'The newly created and located entities'>
	<doc: 'Create and answer a collection containing the specified number of entities of the given class.

Each entity is created using #newEntity: and then placed on a randomly selected cell that contains no occupants. As a result, no two created entities will be located on the same cell.

An error is raised if there are not enough free cells available to place all entities.'>
	<example: 'self create: 10 randomlyLocatedAloneEntitiesOfClass: Predator'>
	<seeAlso: #(newEntity: create:entitiesOfClass: create:randomlyLocatedEntitiesOfClass: create:randomlyLocatedEntitiesOfClass:constrainedBy:)>
	
	^ self
		create: aNumber
		randomlyLocatedEntitiesOfClass: aClass
		constrainedBy: [ :cell | cell hasNoOccupants ]
]

{ #category : 'instance creation - agents & objects' }
CMModel >> create: aNumber randomlyLocatedEntitiesOfClass: aClass [
	<api>
	<argument: #aNumber type: #Integer description: 'The number of entities to create'>
	<argument: #aClass type: #Class description: 'The entity class to instantiate'>
	<returnType: #Array description: 'The newly created and located entities'>
	<doc: 'Create and answer a collection containing the specified number of entities of the given class.

Each entity is created using #newEntity: and then placed on a randomly selected cell of the spatial grid. Multiple entities may be located on the same cell if the model allows it. If you want to make sure that there is never more than one entity per cell, use #create:randomlyLocatedAloneEntitiesOfClass: instead.'>
	<example: 'self create: 10 randomlyLocatedEntitiesOfClass: Predator'>
	<seeAlso: #(newEntity: create:entitiesOfClass: create:randomlyLocatedAloneEntitiesOfClass: create:randomlyLocatedEntitiesOfClass:constrainedBy:)>
	
	| newEntities |
	newEntities := self create: aNumber entitiesOfClass: aClass.
	newEntities do: [ :each | each moveTo: self pickRandomCell ].
	^ newEntities
]

{ #category : 'instance creation - agents & objects' }
CMModel >> create: aNumber randomlyLocatedEntitiesOfClass: aClass constrainedBy: aBlock [
	<api>
	<argument: #aNumber type: #Integer description: 'The number of entities to create'>
	<argument: #aClass type: #Class description: 'The entity class to instantiate'>
	<argument: #aBlock type: #BlockClosure description: 'A predicate evaluated on cells. Only cells for which the block answers true may be selected'>
	<returnType: #Array description: 'The newly created and located entities'>
	<doc: 'Create and answer a collection containing the specified number of entities of the given class.

Each entity is created using #newEntity: and then placed on a randomly selected cell that satisfies the given constraint. The constraint block is evaluated on candidate cells and must answer true for a cell to be eligible.

An error is raised if no cell satisfies the constraint while placing an entity.'>
	<example: 'self create: 10 randomlyLocatedEntitiesOfClass: Predator constrainedBy: [ :cell | cell hasNoOccupants and: [ cell energy > 1 ] ]'>
	<seeAlso: #(newEntity: create:entitiesOfClass: create:randomlyLocatedEntitiesOfClass: create:randomlyLocatedAloneEntitiesOfClass:)>
	
	| newEntities targetCell |
	newEntities := self create: aNumber entitiesOfClass: aClass.
	
	newEntities do: [ :each | 
		(targetCell := self pickRandomCellConstrainedBy: aBlock) 
			ifNil: [ self error: 'No available cell for the constraint. The simulation will stop' ].
			
		each moveTo: targetCell ].
	
	^ newEntities
]

{ #category : 'instance creation - aggregates' }
CMModel >> createAggregate: aggregateClass from: aCollectionOfSpatialEntities [
	<api>
	"Purpose: Creates and returns an instance of aggregateClass composed with a set of cells.
Arguments: 	aCollectionOfSpatialEntities = a collection of base entities (inheriting from <SpatialEntity>) 
	aggregateClass = a Class inheriting from <SpatialEntityAggregate>
Note that this method is not destructive.

Example: self createAggregate: Plot from: (self centalCell recursiveNeighbourhood: 5)"

	| anAggregate |
	anAggregate := self newEntity: aggregateClass.
	anAggregate addComponents:
		aCollectionOfSpatialEntities asOrderedCollection.
	^ anAggregate
]

{ #category : 'instance creation - aggregates' }
CMModel >> createAggregates: aggregateType from: baseEntityType attribute: attributeName [
	<api>
	"Purpose: Create n aggregates that will occupy the whole grid. Each aggregate is composed of baseEntities that have the same value for #attributeName. 
	<baseEntityType> is a Class name inheriting from SpatialEntityElement. 
	<attributeName> is a symbol referring to a baseEntity's attribute name. 
	<aggregateType> is a Class name inheriting from SpatialEntitySet.
Note that this method is not destructive.
Example: self createAggregates: ZoneArea from: Cell attribute: #landCover"

	^ self spaceModel createAggregates: aggregateType from: baseEntityType attribute: attributeName minimumSize: 1
]

{ #category : 'instance creation - aggregates' }
CMModel >> createAggregates: aggregateType from: baseEntityType attribute: attributeName minimumSize: integer [
	<api>
	"Purpose: Create n aggregates that will occupy the whole grid. Each aggregate is composed of baseEntities that have the same value for #attributeName. 
	<baseEntityType> is a Class name inheriting from SpatialEntityElement. 
	<attributeName> is a symbol referring to a baseEntity's attribute name. 
	<aggregateType> is a Class name inheriting from SpatialEntitySet.
Note that this method is not destructive.
Example: self createAggregates: ZoneArea from: Cell attribute: #landCover"

	^ self spaceModel
		  createAggregates: aggregateType
		  from: baseEntityType
		  attribute: attributeName
		  minimumSize: integer
]

{ #category : 'instance creation - aggregates' }
CMModel >> createAggregates: aggregateType from: baseEntityType verifying: aBlock [
	<api>
	"Purpose: Create and return N instances of aggregateType of minimumSize = 1, so it is possible to get aggregates made of only 1 component. The previous aggregates are not removed.
baseEntityType = a subClass of  <SpatialEntity>
aBlock example = [:cell | cell state = #tree]
aggregateType = a subClass of  <SpatialEntitySet> "

	^ self createAggregates: aggregateType from: baseEntityType verifying: aBlock minimumSize: 1
]

{ #category : 'instance creation - aggregates' }
CMModel >> createAggregates: aggregateType from: baseEntityType verifying: aBlock minimumSize: integer [
	<api>
	"Purpose: Create and return N instances of aggregateType of minimumSize. 
baseEntityType = a subClass of  <SpatialEntity>
aBlock is the condition written as a block refering to a test on each of the base entity. 
	example = [:aCell | aCell state = #tree]
aggregateType = a subClass of  <SpatialEntityAggregate>
integer = <integer> must be >= 1
Note that this method is not destructive: The previous aggregates are not removed.
Example: self createAggregates: Forest from: Cell verifying: [:aCell | aCell isTree] minimumSize: 3"

	^ self spaceModel
		  createAggregates: aggregateType
		  from: baseEntityType
		  verifying: aBlock
		  minimumSize: integer
]

{ #category : 'instance creation - aggregates' }
CMModel >> createAggregates: aggregateType horizontalDividers: xRatio verticalDividers: yRatio [
	<api>
	"Purpose: Creates (xRatio x yRatio) rectangular aggregates by dividing the grid by yRatio columns and xRatio lines. The aggregates will  occupy the whole grid. 
	aggregateType = a subClass of  <SpatialEntityAggregate>
Note that this method is not destructive.
Example: self createAggregates: SquareArea horizontalDividers: 5 verticalDividers: 4 
		--> for a spatial grid of 41 * 41, it will create 20 aggregates: 5 along the horizontal direction and 4 along the vertical direction"

	^ self spaceModel
		  createAggregates: aggregateType
		  horizontalDividers: xRatio
		  verticalDividers: yRatio
]

{ #category : 'instance creation - spatial grid' }
CMModel >> createGridNumberOfRows: aNumberOfRows numberOfColumns: aNumberOfColumns neighbourhood: aNumber closed: aBoolean [
	<api>
	"Create a spatial grid made of regular cells (all the cells have the same shape).
	The neighbourhood can be 3, 4, 6 or 8 cells: 3 for triangular cells, 4 or 8 for squared cells, and 6 for hexagonal cells.
	closed set the boundaries of the grid: false means that the grid is torroidal. 
	Ex: self createGridNumberOfRows: 5 numberOfColumns: 10 neighbourhood: 6 closed: false
	 => instanciates a 5 x 10 torroidal grid made of hexagonal cells"

	self spaceModel
		initializeRegularNumberOfRows: aNumberOfRows
		numberOfColumns: aNumberOfColumns
		neighbourhood: aNumber
		closed: aBoolean
]

{ #category : 'instance creation - agents & objects' }
CMModel >> createN: aNumber entity: aClass [

	self
		deprecated: 'Method renamed. Use #create:entitiesOfClass: instead'
		transformWith:
			'`@rec createN: `@arg1 entity: `@arg2' ->
			'`@rec create: `@arg1 entitiesOfClass: `@arg2'.
		
	^ self create: aNumber entitiesOfClass: aClass
]

{ #category : 'instance creation - agents & objects' }
CMModel >> createN: aNumber randomlyLocatedAloneEntities: aClass [
	
	self
		deprecated: 'Method renamed. Use #create:randomlyLocatedAloneEntitiesOfClass: instead'
		transformWith:
			'`@rec createN: `@arg1 randomlyLocatedAloneEntities: `@arg2' -> 
			'`@rec create: `@arg1 randomlyLocatedAloneEntitiesOfClass: `@arg2'.
			
	^ self create: aNumber randomlyLocatedAloneEntitiesOfClass: aClass
]

{ #category : 'instance creation - agents & objects' }
CMModel >> createN: aNumber randomlyLocatedEntities: aClass [
	
	self
		deprecated: 'Method renamed. Use #create:randomlyLocatedEntitiesOfClass: instead'
		transformWith:
			'`@rec createN: `@arg1 randomlyLocatedEntities: `@arg2' ->
			'`@rec create: `@arg1 randomlyLocatedEntitiesOfClass: `@arg2'.
			
	^ self create: aNumber randomlyLocatedEntitiesOfClass: aClass
]

{ #category : 'instance creation - agents & objects' }
CMModel >> createN: aNumber randomlyLocatedEntities: aClass constrainedBy: aBlock [
	
	self
		deprecated: 'Method renamed. Use #create:randomlyLocatedEntitiesOfClass:constrainedBy: instead'
		transformWith:
			'`@rec createN: `@arg1 randomlyLocatedEntities: `@arg2 constrainedBy: `@arg3' ->
			'`@rec create: `@arg1 randomlyLocatedEntitiesOfClass: `@arg2 constrainedBy: `@arg3'.
			
	^ self create: aNumber randomlyLocatedEntitiesOfClass: aClass constrainedBy: aBlock
]

{ #category : 'accessing' }
CMModel >> currentTimeStep [

	<api>
	<doc:
	'Current time step of a simulation. This method can be used to change model behavior depending on the time step. For example, perform some action once every 30 steps.'>
	^ context currentTimeStep
]

{ #category : 'utilities - space metrics' }
CMModel >> distanceFromCell: cell1 toCell: cell2 [
	<api>
	<doc: 'return the distance in number of cells (also known as Manhattan distance)'>
	
	^self spaceModel distanceFromCell: cell1 toCell: cell2
]

{ #category : 'utilities - space metrics' }
CMModel >> dominance: anAttribute [
	<api>
	<argument: #anAttribute type: #Symbol description: 'The attribute selector used to classify cells into categories'>
	<returnType: #Float description: 'A normalized dominance index between 0 and 1'>
	<doc: 'Answer the dominance index of the cells based on the values of the given attribute.

The dominance index is a biodiversity measure derived from the distribution of attribute values across all cells. It indicates whether one category dominates the spatial grid or whether all categories have similar proportions.

Categories are defined by distinct values of the specified attribute. A value close to 1 indicates that a single category dominates the grid, while a value close to 0 indicates a more even distribution among categories.'>
	<example: 'self dominance: #state'>

	^ self spaceModel dominance: anAttribute
]

{ #category : 'accessing - entities' }
CMModel >> entities [

	<api>
	<returnType: #Array description:
	'All entities currently living in the model'>
	<doc:
	'Answer a new array with all entities living in the model, including agents, cells, aggregates, and any other subclasses of CMEntity.

This method is useful when performing operations on all entities regardless of their specific type.'>
	<example: 'self entities'>
	<example: 'self entities size'>
	<example: 'self askAll: self entities toDo: #step'>
	<seeAlso:
	#( askAll:toDo: entitiesOfClass: allEntitiesOfClass: #'@@' agents cells )>
	^ (self class allEntityClasses flatCollect: [ :each |
		   self entitiesOfClass: each ]) asArray
]

{ #category : 'accessing - entities' }
CMModel >> entitiesOfClass: aClass [

	<api>
	<argument: #aClass type: #Class description:
	'The entity class to retrieve. Must be a subclass of #CMEntity'>
	<returnType: #Array description:
	'The living entities that are direct instances of the specified class'>
	<doc:
	'Answer a new array with the entities of the given class that live in this model now. It does not change when entities die or are born afterwards, so you can kill entities while looping over it. To give turns to entities, use askAll:toDo: instead: it skips those that died in the meantime.

Use this method to retrieve all instances of the specified class that were created by the model. The answer may contain agents, cells, or any other type of entity depending on the class provided.

Unlike #allEntitiesOfClass:, this method does not include instances of subclasses.'>
	<example: 'self entitiesOfClass: Farmer'>
	<example: 'self entitiesOfClass: Plot'>
	<example: '(self entitiesOfClass: Farmer) size'>
	<seeAlso: #( askAll:toDo: allEntitiesOfClass: #'@@' entities agents cells )>
	| population |
	population := self populationOf: aClass.
	population removeAllSuchThat: [ :each | each isDead ].
	^ population asArray
]

{ #category : 'utilities - space metrics' }
CMModel >> euclideanDistanceFromCell: cell1 toCell: cell2 [
	<api>
	<doc: 'Return the euclidian distance (unit = cell) using the Euclidean distance formula: square root of [(Xa - Xb)^2 + (Ya - Yb)^2)]'>
	
	^self spaceModel euclideanDistanceFromCell: cell1 toCell: cell2
]

{ #category : 'init' }
CMModel >> initEntities [
	"Initialize all the Entity classes of the model"

	"Remove all the entities from previous simulation and reset the ID counter"

	self agentClasses do: [ :aClass |
		self initializeAgentsOfClass: aClass ].
	self class allEntityClasses do: [ :cl | self resetEntities: cl ]
]

{ #category : 'initialization' }
CMModel >> initialize [

	super initialize.

	self simulationContext: self newSimulationContext.

	entities := Dictionary new.
	entityIds := Dictionary new.

	self initializeParameters.
	self initializeModelClasses.
	self initializeSpaceModel.

	areAgentsCenteredInCells := true
]

{ #category : 'accessing' }
CMModel >> initializeAgentsOfClass: aClass [

	(aClass isAbstract not and: [ aClass isLocated ]) ifTrue: [ 
		(self entitiesOfClass: aClass) do: [ :each | each leave ] ].
		
	self resetEntities: aClass
]

{ #category : 'initialization' }
CMModel >> initializeModelClasses [

	| classes |
	
	classes := self class allEntityClasses.
	
	self cellClass: (classes
		detect: [ :each | each inheritsFrom: CMCell ]
		ifNone: [ nil ]).
	
	self agentClasses: (classes select: [ : each | each inheritsFrom: CMAgent ]).
]

{ #category : 'initialization' }
CMModel >> initializeParameters [

	"Model parameters"
	self parameters do: [ :parameter |
		parameter isInstanceSide
			ifTrue: [ parameter setDefaultValueFor: self ]
			ifFalse: [ parameter setDefaultValueFor: self class ] ].
		
	"Parameters of entity classes"
	self class allEntityClasses do: [ :eachClass |
		eachClass resetParameters ]
]

{ #category : 'initialization' }
CMModel >> initializeSpaceModel [
	" Private - Setup the receiver's space model only if the model has a spatial entity cell class defined "

	self cellClass ifNil: [ ^ nil ].
	self spaceModel: (CMSpaceModel forModel: self).

]

{ #category : 'accessing' }
CMModel >> instanceSideParameters [

	^ self class instanceSideParameters 
]

{ #category : 'accessing - entities' }
CMModel >> links [

	<api>
	<returnType: #Array description: 'All links in the model'>
	<doc:
	'Answer a new array with all links currently living in the model, of every class. Use this method when you need to iterate over all links regardless of their class. Use entitiesOfClass: to get the links of one class.'>
	<example: 'self links size'>
	<example: 'self askAll: self links toDo: #deteriorate'>
	<seeAlso: #( askAll:toDo: agents cells entitiesOfClass: newEntity:from:to: )>
	^ self allEntitiesOfClass: CMLink
]

{ #category : 'accessing - entities' }
CMModel >> lowerLeftCell [
	<api>
	<doc: 'Purpose: returns the cell located at the lower left location of the spatial grid'>

	^ self spaceModel lowerLeftCell
]

{ #category : 'accessing - entities' }
CMModel >> lowerRightCell [
	<api>
	<doc: 'Purpose: returns the cell located at the lower right location of the spatial grid'>

	^ self spaceModel lowerRightCell
]

{ #category : 'as yet unclassified' }
CMModel >> makeAgentsCenteredInCells [
	<api>
	areAgentsCenteredInCells := true
]

{ #category : 'as yet unclassified' }
CMModel >> makeAgentsScatteredInCells [
	<api>
	areAgentsCenteredInCells := false
]

{ #category : 'perspectives' }
CMModel >> nameOfPerspective: aSelector [
	"Answer the words of aSelector without its perspective prefix: #perspectiveHiddenCows is named 'Hidden cows'"

	| words |
	words := ((aSelector withoutPrefix: 'perspective') piecesCutWhere: [
		          :a
		          :b | b isUppercase ]) collect: [ :each | each asLowercase ].
	words at: 1 put: words first capitalized.
	^ ' ' join: words
]

{ #category : 'api' }
CMModel >> newEntity: aClass [

	<api>
	<argument: #aClass type: #Class description:
	'The class of the entity to create. Must be a subclass of #CMEntity'>
	<returnType: #CMEntity description:
	'A newly created and initialized entity'>
	<doc: 'Create and answer a new entity of the given class.

This method should be used to create all Cormas entities. In addition to instantiating the object, it performs the necessary initialization, registers the entity in the and gives it access to shared simulation resources.

Do not create entities using `new`. Those entities will not be properly registered which can lead to unexpected behavior.

Use this method only for instances of subclasses of #CMEntity. Regular Pharo objects should be created using `new`.'>
	<example: 'farmer := self newEntity: Farmer'>
	<example: 'plot := self newEntity: Plot'>
	<example: '(1 to: 100) collect: [ :i | self newEntity: Farmer ]'>
	<seeAlso: #( newEntity:locatedAt: )>
	| anEntity |
	anEntity := aClass basicNew
		            cormasModel: self;
		            simulationContext: context;
		            initialize;
		            yourself.

	self addEntityToCollection: anEntity.

	^ anEntity
]

{ #category : 'instance creation - agents & objects' }
CMModel >> newEntity: aLinkClass from: anEntity to: anotherEntity [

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

The ends must be things such as cells, agents or aggregates, and cannot be links. They can be off the grid, but they must be alive, exist in this model and be two different entities. Signal an error otherwise.

The same two entities can be linked several times.'>
	<example: 'road := self newEntity: Road from: cellA to: cellB'>
	<example:
	'self cormasModel newEntity: Trust from: self to: otherFarmer'>
	<seeAlso: #( newEntity: newEntity:locatedAt: )>
	self checkCanLink: anEntity to: anotherEntity.
	^ (self newEntity: aLinkClass)
		  setFrom: anEntity to: anotherEntity;
		  yourself
]

{ #category : 'instance creation - agents & objects' }
CMModel >> newEntity: aClass locatedAt: aCell [

	<api>
	<argument: #aClass type: #Class description:
	'The class of the entity to create. It must be able to move to a cell, as agents do'>
	<argument: #aCell type: #CMCell description:
	'The cell on which the new entity is placed'>
	<returnType: #CMEntity description:
	'The newly created entity, located on the cell'>
	<doc:
	'Create a new instance of the given class, register it in the model, place it on the given cell and answer it.'>
	<example:
	'farmer := self newEntity: Farmer locatedAt: self centralCell'>
	<seeAlso: #( newEntity: )>
	| entity |
	entity := self newEntity: aClass.
	entity moveTo: aCell.
	^ entity
]

{ #category : 'init-release entities' }
CMModel >> newIdFor: aClass [
	"Return the next id for an entity of aClass in this model. Each class is numbered from 1, so that the same init gives the same ids whatever other models exist"

	^ entityIds
		  at: aClass
		  put: (entityIds at: aClass ifAbsent: [ 0 ]) + 1
]

{ #category : 'initialization' }
CMModel >> newSimulationContext [
	"This method can be overriden by plugins"
	
	^ CMSimulationContext new
]

{ #category : 'accessing' }
CMModel >> parameterValues [
	"Return the current values of my parameters and of the class-side parameters of my entity classes, by class name then by getter"

	| values |
	values := OrderedDictionary new.
	values at: self class name put: (self parameters
			 inject: OrderedDictionary new
			 into: [ :result :each |
					 result
						 at: each getterSelector
						 put: (each valueFor: (each isInstanceSide
										   ifTrue: [ self ]
										   ifFalse: [ self class ]));
						 yourself ]).
	self class allEntityClasses do: [ :aClass |
			aClass classSideParameters ifNotEmpty: [ :parameters |
					values
						at: aClass name
						put:
							(parameters
								 inject: OrderedDictionary new
								 into: [ :result :each |
										 result
											 at: each getterSelector put: (each valueFor: aClass);
											 yourself ]) ] ].
	^ values
]

{ #category : 'accessing' }
CMModel >> parameterValues: aDictionary [
	"Set my parameters and the class-side parameters of my entity classes from aDictionary, as parameterValues returns it, with class names and getters as strings"

	aDictionary keysAndValuesDo: [ :className :values |
			| aClass parameters |
			aClass := self class environment
				          at: className asSymbol
				          ifAbsent: [
				          self error: 'The image has no class ' , className ].
			parameters := aClass = self class
				              ifTrue: [ self parameters ]
				              ifFalse: [ aClass classSideParameters ].
			values keysAndValuesDo: [ :getter :value |
					| parameter |
					parameter := parameters
						             detect: [ :each |
						             each getterSelector = getter asSymbol ]
						             ifNone: [
						             self error:
							             className , ' has no parameter ' , getter ].
					parameter
						setValue: (parameter valueFromJson: value)
						for: ((aClass = self class and: [ parameter isInstanceSide ])
								 ifTrue: [ self ]
								 ifFalse: [ aClass ]) ] ]
]

{ #category : 'accessing' }
CMModel >> parameters [

	^ self class parameters
]

{ #category : 'perspectives' }
CMModel >> perspectiveNamed: aSelector [
	"Answer the perspective defined by my method aSelector, named after it"

	(self perspectiveSelectors includes: aSelector) ifFalse: [
			self error:
				('{1} has no perspective #{2}. Its perspectives are {3}' format:
					 {
						 self class name.
						 aSelector.
						 (', ' join:
							  (self perspectiveSelectors collect: [ :each | '#' , each ])) }) ].
	^ (self perform: aSelector)
		  name: (self nameOfPerspective: aSelector);
		  yourself
]

{ #category : 'perspectives' }
CMModel >> perspectiveSelectors [
	"Answer the selectors of the methods that define my perspectives, sorted"

	^ ((Pragma allNamed: #perspective from: self class to: CMModel)
		   collect: [ :each | each method selector ]
		   as: Set) asArray sorted
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomCell [
	<api>
	"Purpose: return a spatialEntityElement (aCell) picked randomly from the spatial grid.
	Example: self pickCell"

	^ self selectRandomlyFrom: self cells
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomCellConstrainedBy: aBlock [
	<api>
	"Purpose: return a random cell of the grid. The cell verifies the block condition.
	Example:  self pickCellConstrainedBy: [:aCell | state=#land] or self pickCellConstrainedBy: [: aCell | aCell energy > 1] "

	^ self selectRandomlyFrom: (self cells asArray select: [ :aCell | aBlock value: aCell ])
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomCellWithoutAnyOccupantsOfClass: aClass [
	<api>
	"Return a cell (picked randomly) without any instance of aClassName"

	^ self pickRandomCellConstrainedBy: [ :aCell | (aCell occupantsOfClass: aClass) isEmpty ]
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomCells: anInteger [
	<api>
	"Return a collection of spatialEntityElements (some Cells) picked randomly from the spatial grid (without replacement)"

	^ self selectRandomlyFrom: self cells size: anInteger
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomEntities: anInteger ofClass: aClass [
	<api>
	"Return a collection of entities belonging to a class"

	^ self
		selectRandomlyFrom: (self allEntitiesOfClass: aClass)
		size: anInteger
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomEntities: anInteger ofClass: aClass constrainedBy: aBlock [
	<api>
	"Return a collection of entities belonging to a class and verifying a condition"

	^ self
		selectRandomlyFrom: ((self allEntitiesOfClass: aClass) select: [ :c | aBlock value: c ])
		size: anInteger
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomEntityOfClass: aClass [
	<api>
	"Return an entity belonging to a class, picked randomly"

	^ self selectRandomlyFrom: (self allEntitiesOfClass: aClass)
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomEntityOfClass: aClass constrainedBy: aBlock [
	<api>
	"Return a random entity belonging to a class and verifying the block condition"

	^ self selectRandomlyFrom: ((self allEntitiesOfClass: aClass) select: [ :c | aBlock value: c ])
]

{ #category : 'accessing - entities' }
CMModel >> pickRandomUnoccupiedCell [
	<api>
	"Purpose: return a random cell not occuppied of the grid
	Return Value: a cell"

	^ self pickRandomCellConstrainedBy: [ :aCell | aCell hasNoOccupants ]
]

{ #category : 'private - entities' }
CMModel >> populationOf: aClass [
	"The stored population of aClass. It may still hold entities that died since it was last compacted, so only registration, reset and entitiesOfClass: use it"

	^ entities at: aClass ifAbsentPut: [ OrderedCollection new ]
]

{ #category : 'printing' }
CMModel >> printOn: aStream [
	" Private - See superimplementor's comment "
	
	super printOn: aStream.
	aStream
		space;
		<< '(entities: ';
		<< self entities size asString;
		<< ')'
]

{ #category : 'initialization' }
CMModel >> release [

	super release.
	self spaceModel release.
	self spaceModel: nil.
	
	self cells do: #initOccupants
]

{ #category : 'init-release entities' }
CMModel >> releaseAggregateType: aggregateClass [
	"Kill the instances of aggregateClass. Their components survive"

	(self entitiesOfClass: aggregateClass) do: [ :each | each die ]
]

{ #category : 'init-release entities' }
CMModel >> resetEntities: aClass [
	"Drop the entities of aClass left by the previous run, without killing them or telling them, and start their ids again"

	(self populationOf: aClass) removeAll.
	entityIds removeKey: aClass ifAbsent: [ ]
]

{ #category : 'accessing - entities' }
CMModel >> selectCellsBetweenRow: lineNumber1 andRow: lineNumber2 column: colNumber1 andColumn: colNumber2 [
	<api>
	"Purpose: Return the cells between the lines lineNumber1 and lineNumber2, and between the columns colNumber1 and colNumber2 of the spatial grid. The Cells are sorted by id.
Arguments: lineNumber1   <Integer> lineNumber = Positive Integer
Arguments: lineNumber2   <Integer> colNumber = Positive Integer
Arguments: colNumber1   <Integer> lineNumber = Positive Integer
Arguments: colNumber2   <Integer> colNumber = Positive Integer
Example:  cellsBetweenLine1: 1 line2: 6 andColumn1: 2 column2: 3  ->  a collection of cells between columns 2 and 3, and between lines 1 and 6, and ordered from line 1 to line 6"

	^ self spaceModel
		cellsBetweenRow: lineNumber1
		andRow: lineNumber2
		column: colNumber1
		andColumn: colNumber2
]

{ #category : 'accessing - entities' }
CMModel >> selectCellsInRectangleOriginCell: cell1 cornerCell: cell2 [
	<api>
	"Purpose: return a collection of the cells located in a rectangle defined by an origin cell and a cell at the opposit corner of the rectangle. The collection of cells is ordered from cell1 to cell2.
	Arguments : cell1   <SpatialEntityElement>
	Arguments : cell2   <SpatialEntityElement>
	Example: self createAggregate: City from: (self selectCellsInRectangleOriginCell: self upperLeftCell  cornerCell: self pickCell)"

	^ self spaceModel cellsInRectangleFrom: cell1 to: cell2
]

{ #category : 'accessing - entities' }
CMModel >> selectCellsOfColumn: colNumber [
	<api>
	"Purpose: return a collection of the cells belonging to the specified column of the spatial grid.
	Arguments: colNumber   <Integer> colNumber = Positive Integer
	Example: self ask: (self selectCellsOfColumn: 2) toDo: #flash"

	^ self spaceModel cellsOfColumn: colNumber
]

{ #category : 'accessing - entities' }
CMModel >> selectCellsOfLine: lineNumber [
	<api>
	"Purpose: return a collection of the cells belonging to the specified line of the spatial grid.
	Arguments : lineNumber   <Integer> lineNumber = Positive Integer
	Example: self ask: (self selectCellsOfLine: 2) toDo: #flash"

	^ self spaceModel cellsOfRow: lineNumber
]

{ #category : 'init - spatial entities' }
CMModel >> setLinearGradientForAttribute: aString centralValue: cv borderValue: bv [
	"Purpose: Set the value of anAttribute of all spatial entity elements of the spatial grid in order to create a linear gradient for anAttribute starting from centre of the spatial grid with the value cv to the border of the spatial grid with the value bv. The horizontal and vertical grid dimensions have to be an odd number.
Arguments: cv and bv are numbers (integer or float). anAttribute is the name of the attribute as symbol. 
Example: self setLinearGradientForAttribute: #energy centralValue: 10 borderValue: 0.1"
	
	^self spaceModel setLinearGradientForAttribute: aString centralValue: cv
		borderValue: bv
]

{ #category : 'init - spatial entities' }
CMModel >> setLinearGradientForAttribute: anAttribute centralValue: cv borderValue: bv bySections: anArray [
	"Purpose: Set the value of anAttribute of all spatial entity elements of the spatial grid in order to create a gradient by layers for anAttribute starting from centre of the spatial grid with the value cv to the border of the spatial grid with the value bv. The horizontal and vertical grid dimensions have to be an odd number.
Arguments: cv and bv are numbers (integer or float). anAttribute is the name of the attribute as symbol. 
anArray is an array made of two values arrays. The first value specifies the number of layers affected and the second value is a factor affecting the gradient for the concerned layer.
Example: self setLinearGradientForAttribute: #energy centralValue: 10 borderValue: 0.1 bySections: #( #(2 0.5) #(4 1) #(2 0.5))"
	
	^self spaceModel setLinearGradientForAttribute: anAttribute centralValue:
			cv borderValue: bv bySections: anArray
]

{ #category : 'as yet unclassified' }
CMModel >> simulationContext [

	^ context
]

{ #category : 'as yet unclassified' }
CMModel >> simulationContext: aContext [

	context := aContext
]

{ #category : 'accessing' }
CMModel >> spaceModel [
	
	spaceModel ifNil: [ self initializeSpaceModel ].
	^ spaceModel
]

{ #category : 'accessing' }
CMModel >> spaceModel: aSpaceModel [
	spaceModel := aSpaceModel
]

{ #category : 'control' }
CMModel >> stepAsynchronously [
	<api>
	<doc: 'Purpose: To active the transition function and to update asynchronously a cellular automata: each cell in turn, in random order, computes its new state and takes it at once, so the next cells see it'>
	
	self askAll: self cells toDo: [ :each | 
		each newState.
		each updateState ]
]

{ #category : 'deprecated' }
CMModel >> stepAsynchronouslyCA: t [
	
	self
		deprecated: 'Use #stepAsynchronously instead'
		transformWith: '`@rec stepAsynchronouslyCA: `@arg' -> '`@rec stepAsynchronously'
]

{ #category : 'control' }
CMModel >> stepSynchronously [
	<api>
	<doc: 'Purpose: To active the transition function and to update synchronously a cellular automata
Example: See the mosdels Conway http://cormas.cirad.fr/en/applica/conway.htm or Fire http://cormas.cirad.fr/en/applica/fireautomata.htm'>
	
	self askInOrder: self cells toDo: #newState.
	self askInOrder: self cells toDo: #updateState
]

{ #category : 'deprecated' }
CMModel >> stepSynchronously: t [
	
	self
		deprecated: 'Use #stepSynchronously instead'
		transformWith: '`@rec stepSynchronously: `@arg' -> '`@rec stepSynchronously'
]

{ #category : 'deprecated' }
CMModel >> stepSynchronouslyCA: t [

	self
		deprecated: 'Use #stepSynchronously instead'
		transformWith: '`@rec stepSynchronouslyCA: `@arg' -> '`@rec stepSynchronously'
]

{ #category : 'accessing - entities' }
CMModel >> upperLeftCell [
	<api>
	"Purpose: returns the cell located at the upper left location of the spatial grid"

	^ self spaceModel upperLeftCell
]

{ #category : 'accessing - entities' }
CMModel >> upperRightCell [
	<api>
	"Purpose: return the cell located at the upper right location of the spatial grid"

	^ self spaceModel upperRightCell
]

{ #category : 'utilities - space metrics' }
CMModel >> wayFromCell: cell1 toCell: cell2 [
	<api>
	"Purpose: return a collection of cells from cell1 to cell2 (including cell1 and cell2)"
	
	^self spaceModel wayFromCell: cell1 toCell: cell2
]
