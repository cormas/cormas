"
I test how the libraries that a model needs are installed with it: which are recorded, which are refused, and what stays in the image when an installation fails.

The projects are small and temporary. They are written into the folder of a temporary workspace, two versions of a library being two folders, and are really loaded with Metacello, without the network.
"
Class {
	#name : 'CMLibraryTest',
	#superclass : 'CMGitRepositoryTest',
	#instVars : [
		'packagesBefore',
		'registryBefore'
	],
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'helpers' }
CMLibraryTest >> assertInstalling: aModelFolder failsWith: texts [
	"The error says all the texts, and the image stays as it was"

	| packages projects |
	packages := self temporaryPackages.
	projects := self registeredProjects.
	self
		should: [ workspace install: aModelFolder ]
		raise: CMWorkspaceError
		withExceptionDo: [ :error |
				texts do: [ :each |
						self
							assert: (error messageText includesSubstring: each)
							description: error messageText ] ].
	self assert: self temporaryPackages equals: packages.
	self assert: self registeredProjects equals: projects.
	self deny: (workspace isInstalled: aModelFolder baselineName)
]

{ #category : 'helpers' }
CMLibraryTest >> classNamed: aName [

	^ self class environment at: aName asSymbol
]

{ #category : 'helpers' }
CMLibraryTest >> cloneFolder [
	"Where the only clone of a library is, with the name of its repository"

	^ workspace location / 'cmtemporaryliby'
]

{ #category : 'helpers' }
CMLibraryTest >> cloneLibraryOf: anOwner [
	"Register with Iceberg a clone of cmtemporaryliby, which holds the library Y at v1.0.0, as if it came from the GitHub account of anOwner"

	self writeProject: 'CMTemporaryY' in: self cloneFolder needing: #(  ).
	self
		write: '{ ''srcDirectory'' : ''src'' }'
		to: self cloneFolder / '.project'.
	git := LGitRepository on: self cloneFolder.
	git init.
	self commit: #(  ).
	git
		createTag: 'v1.0.0'
		targetId: (git revparse: 'HEAD^{commit}') id
		force: false.
	(IceRepositoryCreator new
		 location: self cloneFolder;
		 createRepository)
		addRemote: (IceGitRemote
				 name: 'origin'
				 url: 'git@github.com:' , anOwner , '/cmtemporaryliby.git');
		register
]

{ #category : 'helpers' }
CMLibraryTest >> forgetProjects: names [
	"Have Metacello forget these projects, whose code stays in the image"

	names do: [ :each |
			Metacello new
				baseline: each;
				unregister ]
]

{ #category : 'helpers' }
CMLibraryTest >> install: aModelFolder [
	"Return the installed model"

	workspace install: aModelFolder.
	^ workspace installedModelNamed: aModelFolder baselineName
]

{ #category : 'tests - cormas' }
CMLibraryTest >> installModelDeclaringCormas [
	"Return what the modeler is told"

	| messages |
	messages := OrderedCollection new.
	[
		self install: (self
				 model: 'CMTemporaryForest'
				 needing: { ('Cormas' -> 'github://cormas/cormas:v0.0.0') }) ]
		on: ProvideAnswerNotification
		do: [ :notification |
				messages add: notification messageText.
				notification resume: true ].
	^ messages
]

{ #category : 'helpers' }
CMLibraryTest >> library: aName version: aVersion [

	^ self library: aName version: aVersion needing: #(  )
]

{ #category : 'helpers' }
CMLibraryTest >> library: aName version: aVersion needing: libraries [
	"Write a version of a library, and return its name with its repository, as a baseline declares them"

	| folder |
	folder := workspace location / 'libraries' / (aName , '-' , aVersion).
	self writeProject: aName in: folder needing: libraries.
	^ aName -> ('tonel://' , (folder / 'src') fullName)
]

{ #category : 'helpers' }
CMLibraryTest >> model: aName needing: libraries [
	"Write a model into Models and return its folder"

	| folder |
	folder := workspace modelsFolder / aName.
	self
		write: '{ "baseline": "' , aName , '" }'
		to: folder / 'cormas.json'.
	self writeProject: aName in: folder needing: libraries.
	^ CMModelFolder in: workspace at: folder
]

{ #category : 'helpers' }
CMLibraryTest >> modelNeedingLibraryOnGitHub [

	^ self
		  model: 'CMTemporaryForest'
		  needing:
		  { ('CMTemporaryY' -> 'github://alice/cmtemporaryliby:v1.0.0/src') }
]

{ #category : 'helpers' }
CMLibraryTest >> registeredProjects [
	"Return the projects that Metacello knows, each with its repository and whether it is locked"

	^ (MetacelloProjectRegistration registry registrations collect: [
			   :each |
			   {
				   each projectName.
				   each repositoryDescriptions asArray.
				   each locked } ]) asSet
]

{ #category : 'running' }
CMLibraryTest >> setUp [

	super setUp.
	packagesBefore := self packageOrganizer packageNames asSet.
	registryBefore := MetacelloProjectRegistration registry copy
]

{ #category : 'running' }
CMLibraryTest >> tearDown [
	"The workspace must no longer be the current one when the packages of its models are removed, or it would save the removal"

	CMWorkspace instVarNamed: 'current' put: previousWorkspace.
	(self packageOrganizer packages reject: [ :each |
		 packagesBefore includes: each name ]) do: [ :each |
		each removeFromSystem ].
	MetacelloProjectRegistration registry: registryBefore.
	workspace forgetIcebergRepositoriesAt: self cloneFolder.
	super tearDown
]

{ #category : 'helpers' }
CMLibraryTest >> temporaryPackages [
	"Return the names of the packages loaded since the test began"

	^ (self packageOrganizer packageNames reject: [ :each |
		   packagesBefore includes: each ]) sorted asArray
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testAFailedInstallationLeavesTheImageAsItWas [
	"Its libraries are fine, but the folder of its package is missing"

	| fire |
	fire := self
		        model: 'CMTemporaryFire'
		        needing: { (self library: 'CMTemporaryY' version: 'v1') }.
	(fire location / 'src' / 'CMTemporaryFire') deleteAll.
	self
		assertInstalling: fire
		failsWith: #( 'CMTemporaryFire could not be installed' )
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testAnotherVersionNeededByALibraryIsRefused [

	| y1 y2 w |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	w := self library: 'CMTemporaryW' version: 'v1' needing: { y2 }.
	self install: (self model: 'CMTemporaryForest' needing: { y1 }).
	self
		assertInstalling: (self model: 'CMTemporaryFire' needing: { w })
		failsWith: {
				y1 value.
				y2 value.
				'CMTemporaryForest' }
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testAnotherVersionOfALibraryIsRefused [

	| y1 y2 |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	self install: (self model: 'CMTemporaryForest' needing: { y1 }).
	self
		assertInstalling: (self model: 'CMTemporaryFire' needing: { y2 })
		failsWith: {
				'CMTemporaryFire needs CMTemporaryY'.
				y1 value.
				y2 value.
				'CMTemporaryForest' }
]

{ #category : 'tests - cormas' }
CMLibraryTest >> testDeclaredCormasIsIgnored [

	| projects |
	projects := self registeredProjects.
	self
		assert: self installModelDeclaringCormas asArray
		equals:
			{ ('CMTemporaryForest declares Cormas as a dependency. Models should not do this: it is ignored, and the model uses the Cormas of this image, '
			 , CMVersion current printString , '.') }.
	self assertEmpty:
		(workspace installedModelNamed: 'CMTemporaryForest') libraries.
	self assert: (self registeredProjects includesAll: projects)
]

{ #category : 'tests - cormas' }
CMLibraryTest >> testDeclaredCormasIsIgnoredWhenMetacelloDoesNotKnowCormas [
	"As when Cormas was loaded with Iceberg"

	Metacello new
		baseline: 'Cormas';
		unregister.
	self installModelDeclaringCormas.
	self assert: (workspace isInstalled: 'CMTemporaryForest').
	self assert:
		(self registeredProjects noneSatisfy: [ :each |
			 each first = 'Cormas' ])
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testInstallationThatWouldLoseChangesOfALibraryIsRefused [

	| y |
	y := self
		     library: 'CMTemporaryY'
		     version: 'v1'
		     needing: { (self library: 'CMTemporaryZ' version: 'v1') }.
	self install: (self model: 'CMTemporaryForest' needing: { y }).
	(self packageOrganizer packageNamed: 'CMTemporaryZ') removeFromSystem.
	(self classNamed: 'CMTemporaryYAgent') compile: 'edited'.
	self
		assertInstalling: (self model: 'CMTemporaryFire' needing: { y })
		failsWith: #( 'CMTemporaryFire' 'CMTemporaryY' 'changes' ).
	self assert:
		((self classNamed: 'CMTemporaryYAgent') includesSelector: #edited)
]

{ #category : 'tests - installing' }
CMLibraryTest >> testLibrariesAreInstalledAndRecorded [

	| y z model |
	z := self library: 'CMTemporaryZ' version: 'v1'.
	y := self library: 'CMTemporaryY' version: 'v1' needing: { z }.
	model := self install:
		         (self model: 'CMTemporaryForest' needing: { y }).
	self
		assert: self temporaryPackages
		equals: #( 'BaselineOfCMTemporaryForest'
			   'BaselineOfCMTemporaryY' 'BaselineOfCMTemporaryZ'
			   'CMTemporaryForest' 'CMTemporaryY' 'CMTemporaryZ' ).
	self assert: model libraries equals: {
			y.
			z } asDictionary
]

{ #category : 'tests - installing' }
CMLibraryTest >> testLibraryEditedInTheImageIsKeptByTheNextModel [

	| y projects |
	y := self library: 'CMTemporaryY' version: 'v1'.
	self install: (self model: 'CMTemporaryForest' needing: { y }).
	projects := self registeredProjects.
	(self classNamed: 'CMTemporaryYAgent') compile: 'edited'.
	self
		assert:
			(self install: (self model: 'CMTemporaryFire' needing: { y }))
				libraries
		equals: { y } asDictionary.
	self assert:
		((self classNamed: 'CMTemporaryYAgent') includesSelector: #edited).
	self assert: (self registeredProjects includesAll: projects)
]

{ #category : 'tests - clones' }
CMLibraryTest >> testLibraryIsNotTakenFromTheCloneOfAnotherOwner [

	self cloneLibraryOf: 'bob'.
	self assertInstalling: self modelNeedingLibraryOnGitHub failsWith: {
			'CMTemporaryForest needs CMTemporaryY'.
			'github://alice/cmtemporaryliby:v1.0.0'.
			self cloneFolder fullName }
]

{ #category : 'tests - clones' }
CMLibraryTest >> testLibraryIsTakenFromItsClone [

	self cloneLibraryOf: 'Alice'.
	self
		assert: (self install: self modelNeedingLibraryOnGitHub) libraries
		equals:
			{ ('CMTemporaryY' -> 'github://alice/cmtemporaryliby:v1.0.0/src') }
				asDictionary
]

{ #category : 'tests - models as libraries' }
CMLibraryTest >> testLibraryOfAModelCannotBeInstalledAsAModel [

	self install: (self
			 model: 'CMTemporaryForest'
			 needing: { (self library: 'CMTemporaryY' version: 'v1') }).
	self
		assertInstalling: (self model: 'CMTemporaryY' needing: #(  ))
		failsWith:
		#( 'CMTemporaryY is already in this image, as a library of CMTemporaryForest' )
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testLibraryOfUnknownOriginIsNotReplaced [
	"As Roassal, which Pharo holds with its own libraries, without Metacello knowing any of them. Nothing is downloaded: the repository does not exist"

	self install: (self model: 'CMTemporaryForest' needing: { (self
				  library: 'CMTemporaryY'
				  version: 'v1'
				  needing: { (self library: 'CMTemporaryZ' version: 'v1') }) }).
	self forgetProjects: #( 'CMTemporaryY' 'CMTemporaryZ' ).
	self
		assertInstalling: (self
				 model: 'CMTemporaryFire'
				 needing: { ('CMTemporaryY' -> 'tonel:///cmtemporary/nowhere') })
		failsWith:
		#( 'CMTemporaryFire needs CMTemporaryY, which is already in this image' )
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testLibraryOfUnknownOriginNeededByALibraryIsNotReplaced [

	| z1 z2 |
	z1 := self library: 'CMTemporaryZ' version: 'v1'.
	z2 := self library: 'CMTemporaryZ' version: 'v2'.
	self install: (self model: 'CMTemporaryForest' needing: { z1 }).
	self forgetProjects: #( 'CMTemporaryZ' ).
	self
		assertInstalling: (self
				 model: 'CMTemporaryFire'
				 needing:
				 { (self library: 'CMTemporaryY' version: 'v1' needing: { z2 }) })
		failsWith:
		#( 'CMTemporaryFire needs CMTemporaryZ, which is already in this image' )
]

{ #category : 'tests - installing' }
CMLibraryTest >> testMissingPackageOfALibraryIsLoadedForTheNextModel [

	| y |
	y := self
		     library: 'CMTemporaryY'
		     version: 'v1'
		     needing: { (self library: 'CMTemporaryZ' version: 'v1') }.
	self install: (self model: 'CMTemporaryForest' needing: { y }).
	(self packageOrganizer packageNamed: 'CMTemporaryZ') removeFromSystem.
	self install: (self model: 'CMTemporaryFire' needing: { y }).
	self assert: (self packageOrganizer hasPackage: 'CMTemporaryZ')
]

{ #category : 'tests - models as libraries' }
CMLibraryTest >> testModelOfTheWorkspaceIsNoLibrary [

	| forest |
	forest := self model: 'CMTemporaryForest' needing: #(  ).
	self install: forest.
	self
		assertInstalling: (self
				 model: 'CMTemporaryFire'
				 needing: { (self library: 'CMTemporaryForest' version: 'v1') })
		failsWith: #( 'CMTemporaryFire needs CMTemporaryForest'
			   'installed from the workspace' )
]

{ #category : 'tests - refusing' }
CMLibraryTest >> testModelThatNeedsTwoVersionsOfALibraryIsRefused [

	| y1 y2 w |
	y1 := self library: 'CMTemporaryY' version: 'v1'.
	y2 := self library: 'CMTemporaryY' version: 'v2'.
	w := self library: 'CMTemporaryW' version: 'v1' needing: { y2 }.
	self
		assertInstalling: (self model: 'CMTemporaryFire' needing: {
					 y1.
					 w })
		failsWith: {
				'CMTemporaryFire needs two versions of CMTemporaryY'.
				y1 value.
				y2 value }
]

{ #category : 'tests - installing' }
CMLibraryTest >> testModelWithoutLibrariesRecordsNone [

	self assertEmpty:
		(self install: (self model: 'CMTemporaryForest' needing: #(  )))
			libraries
]

{ #category : 'helpers' }
CMLibraryTest >> write: aString to: aFile [

	aFile parent ensureCreateDirectory.
	aFile ensureDelete.
	aFile writeStreamDo: [ :stream | stream nextPutAll: aString ]
]

{ #category : 'helpers' }
CMLibraryTest >> writeProject: aName in: aFolder needing: libraries [
	"Write into aFolder the code of a project with one package, which holds one class. libraries are the names of the projects it needs, each with its repository"

	| source baseline |
	source := aFolder / 'src'.
	baseline := 'BaselineOf' , aName.
	self write: '{ #format : #tonel }' to: source / '.properties'.
	self
		write: 'Package { #name : #' , aName , ' }'
		to: source / aName / 'package.st'.
	self
		write: 'Class { #name : #' , aName
			, 'Agent, #superclass : #Object, #category : #' , aName , ' }'
		to: source / aName / (aName , 'Agent.class.st').
	self
		write: 'Package { #name : #' , baseline , ' }'
		to: source / baseline / 'package.st'.
	self
		write: (String streamContents: [ :stream |
					 stream
						 nextPutAll: 'Class { #name : #';
						 nextPutAll: baseline;
						 nextPutAll: ', #superclass : #BaselineOf, #category : #';
						 nextPutAll: baseline;
						 nextPutAll: ' }';
						 cr;
						 cr;
						 nextPutAll: '{ #category : #baselines }';
						 cr;
						 nextPutAll: baseline;
						 nextPutAll: ' >> baseline: spec [';
						 cr;
						 nextPutAll: '<baseline>';
						 cr;
						 nextPutAll: 'spec for: #common do: [';
						 cr.
					 libraries do: [ :each |
							 stream
								 nextPutAll: 'spec baseline: ';
								 print: each key;
								 nextPutAll: ' with: [ spec repository: ';
								 print: each value;
								 nextPutAll: ' ].';
								 cr ].
					 stream
						 nextPutAll: 'spec package: ';
						 print: aName;
						 nextPutAll: ' ]';
						 cr;
						 nextPutAll: ']' ])
		to: source / baseline / (baseline , '.class.st')
]
