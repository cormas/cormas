"
I load a model into the image with the libraries that it needs, or leave the image as it was.

## Responsibility:

- I find which libraries the model needs, directly or through one another, and refuse those that would replace code of the image, before any of their code is loaded.
- I load only what is missing. A library that is already in the image at the right version stays as it is, with its changes.
- I ignore Cormas when the model declares it, with what only Cormas would load: the model uses the Cormas of the image.

## Collaborators:

- `CMWorkspace` asks me to load a model that it installs, or the libraries that an installed model newly needs, and tells me which models use a library.
- `CMInstalledModel` is what I load. I give it its libraries.
- `Metacello` finds the libraries and loads the code. Its registry says which projects are in the image, and from where.
- `Iceberg` clones the libraries. I check that it does not use the repository of somebody else.

## Public API and Key Messages

- `CMModelLoader load: anInstalledModel in: aWorkspace` loads the model, or raises a `CMWorkspaceError` that says why it cannot be installed.
- `CMModelLoader loadLibraries: projectNames of: anInstalledModel in: aWorkspace` loads only these libraries of a model that is already in the image.

```smalltalk
CMModelLoader load: model in: CMWorkspace current.
model libraries ""a Dictionary('DataFrame'->'github://PolyMathOrg/DataFrame:v3.0')""
```

## Internal Representation

- `libraries` maps the name of each library that the model needs to its repository.
- `packagesBefore` and `registryBefore` are the names of the packages of the image and the registry of Metacello before I began, to put them back when I fail.
- `packagesOfLibraries` maps the name of each library to the names of the packages that the model needs from it, with its baseline.

### Implementation Points

- Metacello compares the versions while it records what it would load, and then holds only the baselines of the new libraries. It does not compare those of a locked project, so I lock the libraries only once they are recorded.
- The image is put back after Metacello has returned: while it returns, it puts back a registry of its own, where the model is still registered.
"
Class {
	#name : 'CMModelLoader',
	#superclass : 'Object',
	#instVars : [
		'workspace',
		'model',
		'packagesBefore',
		'registryBefore',
		'packagesOfLibraries',
		'libraries'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'loading' }
CMModelLoader class >> load: anInstalledModel in: aWorkspace [
	"Load the model and its libraries into the image. Raise a CMWorkspaceError when this is not possible, leaving the image as it was"

	self new
		setModel: anInstalledModel workspace: aWorkspace;
		load
]

{ #category : 'loading' }
CMModelLoader class >> loadLibraries: projectNames of: anInstalledModel in: aWorkspace [
	"Load these libraries, which the baseline of the model declares and which the model did not need until now, without loading the model. Raise a CMWorkspaceError when this is not possible, leaving the image as it was"

	self new
		setModel: anInstalledModel workspace: aWorkspace;
		loadLibraries: projectNames
]

{ #category : 'loading' }
CMModelLoader >> checkAndFind: projectNames thenLoad: aBlock [
	"Check the libraries that the baseline declares before looking for what they need, which downloads them, then check everything again before evaluating aBlock, which loads them"

	projectNames do: [ :each |
		self checkLibrary: each withPackages: { ('BaselineOf' , each) } ].
	self lockCormasWhile: [
			self findLibraries.
			packagesOfLibraries keysAndValuesDo: [ :name :packages |
					self checkLibrary: name withPackages: packages.
					(self isRegistered: name) ifFalse: [ self checkCloneOf: name ] ].
			self lock: self librariesToKeep while: aBlock ]
]

{ #category : 'checking' }
CMModelLoader >> checkCloneOf: aName [
	"Raise a CMWorkspaceError if Iceberg takes the library from a clone of another repository. It looks for a clone by the name of the repository, whoever owns it"

	| description |
	description := libraries at: aName.
	(IceProviderRepositoryType allSubclasses select: [ :each |
		 each isSuitableForLocation: description ]) do: [ :each |
			| type path |
			type := each location: description.
			path := (type mcRepositoryClass location: description) projectPath.
			IceRepository registry
				detect: [ :clone |
						clone name = type projectName and: [
							(self isClone: clone of: path) not ] ]
				ifFound: [ :clone |
						CMWorkspaceError signal:
							model baselineName , ' needs ' , aName , ' from ' , description
							, ', but Iceberg already has another repository named '
							, clone name , ', in ' , clone location fullName
							, '. Remove it from Iceberg first' ] ]
]

{ #category : 'checking' }
CMModelLoader >> checkIsNoInstalledModel: aName [

	(workspace isInstalled: aName) ifTrue: [
			CMWorkspaceError signal:
				model baselineName , ' needs ' , aName , ' as a library, but '
				, aName
				, ' is a model installed from the workspace. Uninstall it first' ]
]

{ #category : 'checking' }
CMModelLoader >> checkLibrary: aName withPackages: packageNames [
	"Raise a CMWorkspaceError if the library is a model of the workspace, or if its packages are in the image and Metacello does not know their version. It compares the versions of the libraries that it knows"

	self checkIsNoInstalledModel: aName.
	((self isRegistered: aName) not and: [
		 packagesBefore includesAny: packageNames ]) ifTrue: [
			CMWorkspaceError signal: model baselineName , ' needs ' , aName
				,
				', which is already in this image. Cormas cannot tell which version it is, and does not replace it. If the model works with it, remove it from '
				, model baselinePackageName ]
]

{ #category : 'checking' }
CMModelLoader >> checkNoPackageIsReplaced [
	"Raise a CMWorkspaceError if loading the model would replace a package or a class of the image"

	model packageNames
		detect: [ :each | packagesBefore includes: each ]
		ifFound: [ :each |
				CMWorkspaceError signal:
					each , ' is already in this image, so ' , model baselineName
					, ' cannot be installed' ].
	workspace checkClassesOf: model inPackages: model packageNames
]

{ #category : 'loading' }
CMModelLoader >> explain: anException [
	"Return what to tell the modeler when the model or its libraries cannot be loaded"

	(anException isKindOf: CMWorkspaceError) ifTrue: [
		^ anException messageText ].
	^ model baselineName , ' could not be loaded: '
	  , ((anException isKindOf: MCMergeOrLoadWarning)
			   ifTrue: [
					   'this would lose the changes made in the image to '
					   , (', ' join:
							    (anException versions collect: [ :each | each package name ]))
					   , '. Commit or undo them first' ]
			   ifFalse: [ anException messageText ])
]

{ #category : 'libraries' }
CMModelLoader >> findLibraries [
	"Ask Metacello what it would load, and keep what comes from the libraries"

	self metacello record packageDirectivesDo: [ :each |
			| baseline name |
			baseline := each spec project label asString.
			baseline = model baselinePackageName ifFalse: [
					name := MetacelloScriptEngine baseNameOf: baseline.
					libraries at: name put: each repositorySpecs first description.
					(packagesOfLibraries
						 at: name
						 ifAbsentPut: [ OrderedCollection with: baseline ]) add:
						each spec name ] ]
]

{ #category : 'checking' }
CMModelLoader >> isClone: anIceRepository of: aPath [
	"Answer whether a remote of the clone is the repository at aPath, such as owner/repository. A contributor may have a fork as origin"

	^ anIceRepository remotes anySatisfy: [ :each |
			  | url |
			  url := CMGitUrl fromIncompleteString: each url.
			  url owner , '/' , url repositoryName sameAs: aPath ]
]

{ #category : 'libraries' }
CMModelLoader >> isRegistered: aProjectName [
	"Answer whether Metacello knew the project before I began"

	^ registryBefore registrations anySatisfy: [ :each |
		  each projectName = aProjectName ]
]

{ #category : 'libraries' }
CMModelLoader >> librariesToKeep [
	"Return the names of the libraries that were already in the image. When a package of theirs is missing, return none, because Metacello would not load it"

	| loaded |
	loaded := libraries keys select: [ :each | self isRegistered: each ].
	^ (loaded allSatisfy: [ :each |
		   packagesBefore includesAll: (packagesOfLibraries at: each) ])
		  ifTrue: [ loaded ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'loading' }
CMModelLoader >> load [
	"Load the model and the libraries it needs"

	self loadOrRestoreImage: [
			self metacello get.
			self checkNoPackageIsReplaced.
			self
				checkAndFind: (model librarySpecs collect: [ :each | each name ])
				thenLoad: [ self metacello load ] ]
]

{ #category : 'loading' }
CMModelLoader >> loadLibraries: projectNames [
	"Load these libraries only, and find again which ones the model needs"

	self loadOrRestoreImage: [
			self
				checkAndFind: projectNames
				thenLoad: [
				projectNames ifNotEmpty: [ self metacello load: projectNames ] ] ]
]

{ #category : 'loading' }
CMModelLoader >> loadOrRestoreImage: aBlock [
	"Evaluate aBlock, which loads code, or leave the image as it was and raise a CMWorkspaceError. Monticello warns when loading a package would lose changes: refuse instead. The model knows its libraries once they are loaded"

	| failure |
	failure := [
		           aBlock value.
		           nil ]
		           on: Error , MCMergeOrLoadWarning
		           do: [ :error | error return: error ].
	failure ifNotNil: [
			self restoreImage.
			CMWorkspaceError signal: (self explain: failure) ].
	model libraries: libraries
]

{ #category : 'metacello' }
CMModelLoader >> lock: projectNames while: aBlock [
	"Have Metacello skip these projects, with what only they would load, while evaluating aBlock. Those that were already locked stay so"

	| unlocked |
	unlocked := (registryBefore registrations select: [ :each |
		             each locked not and: [
			             projectNames includes: each projectName ] ]) collect: [
		            :each | each projectName ].
	self setLocked: true of: unlocked.
	aBlock ensure: [ self setLocked: false of: unlocked ]
]

{ #category : 'metacello' }
CMModelLoader >> lockCormasWhile: aBlock [
	"Metacello does not know Cormas when it was loaded with Iceberg: register it meanwhile"

	(self isRegistered: 'Cormas') ifTrue: [
		^ self lock: #( 'Cormas' ) while: aBlock ].
	Metacello new
		baseline: 'Cormas';
		repository: 'github://cormas/cormas';
		lock.
	aBlock ensure: [
			Metacello new
				baseline: 'Cormas';
				unregister ]
]

{ #category : 'metacello' }
CMModelLoader >> metacello [
	"Return a new script that refuses to load another version of a library, instead of asking or replacing it. For Metacello, loading the same version of a baseline again is an upgrade: only that of a configuration has another version"

	| refuse |
	refuse := [ :exception :loaded :needed |
	          self refuse: needed insteadOf: loaded ].
	^ (workspace metacelloFor:
			   (CMModelFolder in: workspace at: model folder))
		  onConflict: refuse;
		  onDowngrade: refuse;
		  onUpgrade: [ :exception :loaded :needed |
				  needed configurationProjectSpec
					  ifNil: [ exception allow ]
					  ifNotNil: [ self refuse: needed insteadOf: loaded ] ];
		  yourself
]

{ #category : 'metacello' }
CMModelLoader >> refuse: aRegistration insteadOf: anotherRegistration [
	"Raise a CMWorkspaceError that names both versions, and the models that use the one in the image"

	| name needed other users |
	name := aRegistration projectName.
	self checkIsNoInstalledModel: name.
	needed := aRegistration repositoryDescriptions first.
	other := anotherRegistration repositoryDescriptions first.
	(self isRegistered: name) ifFalse: [
			CMWorkspaceError signal:
				model baselineName , ' needs two versions of ' , name , ': '
				, other , ' and ' , needed , '. An image can hold only one' ].
	users := workspace modelsUsing: name.
	CMWorkspaceError signal:
		model baselineName , ' needs ' , name , ' from ' , needed
		, ', but this image has it from ' , other
		, (users ifEmpty: [ '' ] ifNotEmpty: [
					 ', used by '
					 , (', ' join: (users collect: [ :each | each baselineName ])) ])
		,
		'. An image can hold only one version, and Cormas does not replace it'
]

{ #category : 'loading' }
CMModelLoader >> restoreImage [
	"Remove the packages that appeared, and forget the projects that Metacello registered"

	(self packageOrganizer packages reject: [ :each |
		 packagesBefore includes: each name ]) do: [ :each |
		each removeFromSystem ].
	MetacelloProjectRegistration registry: registryBefore
]

{ #category : 'metacello' }
CMModelLoader >> setLocked: aBoolean of: projectNames [

	(MetacelloProjectRegistration registry registrations select: [ :each |
		 projectNames includes: each projectName ]) do: [ :each |
		each copyOnWrite: [ :copy | copy locked: aBoolean ] ]
]

{ #category : 'initialization' }
CMModelLoader >> setModel: anInstalledModel workspace: aWorkspace [

	model := anInstalledModel.
	workspace := aWorkspace.
	packagesBefore := self packageOrganizer packageNames asSet.
	registryBefore := MetacelloProjectRegistration registry copy.
	libraries := Dictionary new.
	packagesOfLibraries := Dictionary new
]
