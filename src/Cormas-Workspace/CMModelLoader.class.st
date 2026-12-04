"
I load a model into the image with the libraries that it needs, or leave the image as it was.

## Responsibility:

- I find which libraries the model needs, directly or through one another, and refuse those that would replace code of the image, before any of their code is loaded.
- I load only what is missing. A library that is already in the image at the right version stays as it is, with its changes.
- I replace a library by another version only when I am told that I can, and put the old version back when I fail.
- I ignore Cormas when the model declares it, with what only Cormas would load: the model uses the Cormas of the image.

## Collaborators:

- `CMWorkspace` asks me to load a model that it installs, or the libraries that an installed model newly needs, and tells me which models use a library.
- `CMInstalledModel` is what I load. I give it its libraries.
- `CMLoadedLibraries` remembers which packages of libraries I loaded.
- `Metacello` finds the libraries and loads the code. Its registry says which projects are in the image, and from where.
- `Iceberg` clones the libraries. I check that it does not use the repository of somebody else.

## Public API and Key Messages

- `CMModelLoader load: anInstalledModel in: aWorkspace replacing: libraryNames` loads the model, or raises a `CMWorkspaceError` that says why it cannot be installed.
- `CMModelLoader loadLibraries: projectNames of: anInstalledModel in: aWorkspace replacing: libraryNames` loads only these libraries of a model that is already in the image.

```smalltalk
CMModelLoader load: model in: CMWorkspace current replacing: #(  ).
model libraries ""a Dictionary('DataFrame'->'github://PolyMathOrg/DataFrame:v3.0')""
```

## Internal Representation

- `libraries` maps the name of each library that the model needs to its repository.
- `packagesBefore` and `registryBefore` are the names of the packages of the image and the registry of Metacello before I began, to put them back when I fail.
- `packagesOfLibraries` maps the name of each library to the names of the packages that the model needs from it, with its baseline.
- `replaceable` holds the names of the libraries that can be replaced by another version.
- `versionsBefore` maps the name of each package that I take out or replace to its code and its Monticello ancestors.

### Implementation Points

- Metacello compares the versions while it records what it would load, and then holds only the baselines of the new libraries. It does not compare those of a locked project, so I lock the libraries only once they are recorded.
- Metacello does not load the baseline of another version of a library while one is in the image. I take out the baselines of the libraries that can be replaced while it looks for what the model needs. Their code stays, and is updated in place, so that the classes that inherit from it are not broken.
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
		'libraries',
		'replaceable',
		'versionsBefore'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'loading' }
CMModelLoader class >> load: anInstalledModel in: aWorkspace replacing: libraryNames [
	"Load the model and its libraries into the image. Only the libraries in libraryNames can be replaced by another version. Raise a CMWorkspaceError when this is not possible, leaving the image as it was"

	self new
		setModel: anInstalledModel
		workspace: aWorkspace
		replaceable: libraryNames;
		load
]

{ #category : 'loading' }
CMModelLoader class >> loadLibraries: projectNames of: anInstalledModel in: aWorkspace replacing: libraryNames [
	"Load these libraries, which the baseline of the model declares and which the model did not need until now, without loading the model. Only the libraries in libraryNames can be replaced by another version. Raise a CMWorkspaceError when this is not possible, leaving the image as it was"

	self new
		setModel: anInstalledModel
		workspace: aWorkspace
		replaceable: libraryNames;
		loadLibraries: projectNames
]

{ #category : 'libraries' }
CMModelLoader >> addLibrary: aName from: aRepositoryDescription package: aBaselineName [

	libraries at: aName put: aRepositoryDescription.
	packagesOfLibraries
		at: aName
		ifAbsentPut: [ OrderedCollection with: aBaselineName ]
]

{ #category : 'loading' }
CMModelLoader >> checkAndFind: projectNames thenLoad: aBlock [
	"Check the libraries that the baseline declares before looking for what they need, which downloads them, then check everything again before evaluating aBlock, which loads them"

	projectNames do: [ :each |
		self checkLibrary: each withPackages: { ('BaselineOf' , each) } ].
	self lockCormasWhile: [
			self forgetReplaceable.
			self findLibraries.
			self putBackThoseNotReplaced.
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

{ #category : 'metacello' }
CMModelLoader >> describeUseOf: aLibraryName [
	"Return which models use the library, and whether it has changes to lose"

	| users |
	users := workspace modelsUsing: aLibraryName.
	^ (users ifEmpty: [ '' ] ifNotEmpty: [
			   ', used by '
			   , (', ' join: (users collect: [ :each | each baselineName ])) ])
	  , (((workspace loadedLibraries includes: aLibraryName) and: [
			    workspace loadedLibraries isEdited: aLibraryName ])
			   ifTrue: [ ', with changes that are not committed' ]
			   ifFalse: [ '' ])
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
			| baseline |
			baseline := each spec project label asString.
			baseline = model baselinePackageName ifFalse: [
					self
						addLibrary: (MetacelloScriptEngine baseNameOf: baseline)
						from: each repositorySpecs first description
						package: baseline.
					(packagesOfLibraries at:
						 (MetacelloScriptEngine baseNameOf: baseline)) add:
						each spec name ] ].
	self findLibrariesWithoutPackagesNeededBy: model baselineName
]

{ #category : 'libraries' }
CMModelLoader >> findLibrariesWithoutPackagesNeededBy: aProjectName [
	"Metacello loads no package from a project that only gathers others, so look for those in the baselines"

	(CMLoadedLibraries projectsDeclaredBy: aProjectName) do: [ :each |
			| name |
			name := MetacelloScriptEngine baseNameOf: each className.
			((self isGathering: name) and: [ (libraries includesKey: name) not ])
				ifTrue: [
						self
							addLibrary: name
							from: each repositoryDescriptions first
							package: each className asString.
						self findLibrariesWithoutPackagesNeededBy: name ] ]
]

{ #category : 'replacing' }
CMModelLoader >> forgetReplaceable [
	"Metacello does not load the baseline of another version while one is in the image, so it would not see what that version needs. Take the baselines out while it looks for the libraries: no code depends on them"

	replaceable do: [ :each |
			self rememberPackageNamed: 'BaselineOf' , each.
			(self packageOrganizer packageNamed: 'BaselineOf' , each)
				removeFromSystem.
			Metacello new
				baseline: each;
				unregister ]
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
CMModelLoader >> isGathering: aProjectName [
	"Answer whether the project is in the image and has no package of its own"

	^ aProjectName ~= 'Cormas' and: [
			  self class environment
				  at: ('BaselineOf' , aProjectName) asSymbol
				  ifPresent: [ :baseline |
				  baseline project version packages isEmpty ]
				  ifAbsent: [ false ] ]
]

{ #category : 'libraries' }
CMModelLoader >> isRegistered: aProjectName [
	"Answer whether Metacello knew the project before I began"

	^ registryBefore registrations anySatisfy: [ :each |
		  each projectName = aProjectName ]
]

{ #category : 'replacing' }
CMModelLoader >> isReplaced: aLibraryName [
	"Answer whether the model needs another version of a library that can be replaced"

	^ (replaceable includes: aLibraryName) and: [
			  (libraries includesKey: aLibraryName) and: [
					  (libraries at: aLibraryName)
					  ~=
					  (self registrationBeforeOf: aLibraryName)
						  repositoryDescriptions first ] ]
]

{ #category : 'libraries' }
CMModelLoader >> librariesToKeep [
	"Return the names of the libraries that stay in the image as they are: they were there with every package that the model needs, and are not replaced"

	^ self withoutThoseNeedingMore: (libraries keys select: [ :each |
				   (self isRegistered: each) and: [
						   (self isReplaced: each) not and: [
							   packagesBefore includesAll: (packagesOfLibraries at: each) ] ] ])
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
	self recordLoadedLibraries.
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

{ #category : 'replacing' }
CMModelLoader >> putBackPackageNamed: aPackageName [

	| package version |
	package := MCPackage named: aPackageName.
	version := versionsBefore at: aPackageName.
	MCPackageLoader updatePackage: package withSnapshot: version key.
	package workingCopy ancestry ancestors: version value.
	package workingCopy modified: false
]

{ #category : 'replacing' }
CMModelLoader >> putBackThoseNotReplaced [
	"Put back the baselines of the libraries that stay at the same version or that the model does not need, and remember the code of the others, which is about to be replaced"

	replaceable do: [ :each |
			| baseline |
			baseline := 'BaselineOf' , each.
			(self isReplaced: each)
				ifTrue: [
						(workspace loadedLibraries packagesOf: each) do: [ :package |
								package name = baseline ifFalse: [
									self rememberPackageNamed: package name ] ] ]
				ifFalse: [
						self putBackPackageNamed: baseline.
						(self registrationBeforeOf: each) registerProject ] ]
]

{ #category : 'loading' }
CMModelLoader >> recordLoadedLibraries [
	"Tell the workspace which packages of libraries were loaded. A library that was in the image without Cormas stays out of it"

	packagesOfLibraries keysAndValuesDo: [ :name :packages |
			| loaded |
			loaded := workspace loadedLibraries.
			(self isReplaced: name) ifTrue: [
				loaded removePackagesOf: name except: packages ].
			((loaded includes: name) or: [
				 (packagesBefore includesAny: packages) not ]) ifTrue: [
				loaded add: name packages: packages ] ]
]

{ #category : 'metacello' }
CMModelLoader >> refuse: aRegistration insteadOf: anotherRegistration [
	"Raise a CMWorkspaceError that names both versions, and what keeps the one in the image"

	| name needed other |
	name := aRegistration projectName.
	self checkIsNoInstalledModel: name.
	needed := aRegistration repositoryDescriptions first.
	other := anotherRegistration repositoryDescriptions first.
	((self isRegistered: name) and: [ (replaceable includes: name) not ])
		ifFalse: [
				CMWorkspaceError signal:
					model baselineName , ' needs two versions of ' , name , ': '
					, other , ' and ' , needed , '. An image can hold only one' ].
	CMWorkspaceError signal:
		model baselineName , ' needs ' , name , ' from ' , needed
		, ', but this image has it from ' , other
		, (self describeUseOf: name)
		,
		'. An image can hold only one version, and Cormas does not replace it'
]

{ #category : 'replacing' }
CMModelLoader >> registrationBeforeOf: aProjectName [

	^ registryBefore registrations detect: [ :each |
		  each projectName = aProjectName ]
]

{ #category : 'replacing' }
CMModelLoader >> rememberPackageNamed: aPackageName [
	"Keep the code of the package, and which version it is, to put it back"

	| package |
	package := MCPackage named: aPackageName.
	versionsBefore
		at: aPackageName
		put: package snapshot -> package workingCopy ancestors
]

{ #category : 'loading' }
CMModelLoader >> restoreImage [
	"Put back the packages that were replaced, remove those that appeared, and forget the projects that Metacello registered"

	versionsBefore keysDo: [ :each | self putBackPackageNamed: each ].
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
CMModelLoader >> setModel: anInstalledModel workspace: aWorkspace replaceable: libraryNames [

	model := anInstalledModel.
	workspace := aWorkspace.
	replaceable := libraryNames.
	packagesBefore := self packageOrganizer packageNames asSet.
	registryBefore := MetacelloProjectRegistration registry copy.
	versionsBefore := Dictionary new.
	libraries := Dictionary new.
	packagesOfLibraries := Dictionary new
]

{ #category : 'libraries' }
CMModelLoader >> withoutThoseNeedingMore: names [
	"Leave out the libraries that need one that is to be loaded, because Metacello would skip it with them. Look again until nothing more is left out"

	| kept |
	kept := names select: [ :each |
			        (CMLoadedLibraries namesOfProjectsDeclaredBy: each)
				        allSatisfy: [ :needed |
					        (names includes: needed) or: [
						        (libraries includesKey: needed) not ] ] ].
	^ kept size = names size
		  ifTrue: [ names ]
		  ifFalse: [ self withoutThoseNeedingMore: kept ]
]
