"
I represent a Cormas workspace: the folder on the modeler's computer where their models live, one folder per model.

## Responsibility:

- I know my folder and the folders inside it: `Models`, `Examples`, `Catalog` and `Backups`.
- I create a new workspace, or open an existing one, and refuse a folder where Cormas cannot write, with a message naming the folder and the reason.
- I remember the workspace of the image, so the modeler chooses it once per image.
- I save every code change of the image into the folder of the installed model it belongs to, while I am the current workspace.
- I bring installed models up to date with their folders when the image starts and when asked: I follow a folder that was renamed or moved, and reload what changed outside Cormas after backing up the code in the image.
- I register the folder of an installed model with Iceberg when it is a git repository, so that git users can commit from the image, and I refresh a model after an Iceberg operation changed its folder.
- I download examples from the library into `Examples`, and update them to its latest version, backing up the files someone edited by hand.
- I create new models: a `CMModelTemplate` writes their folder in `Models`, and they are installed from it.
- I export a model folder as a zip, and install a model from a zip into a new folder of `Models`.
- I install and uninstall models, remember which folder each installed model comes from, and delete folders; I back up before removing any code.

## Collaborators:

- `CMModelFolder` describes each folder in `Models` and `Examples`.
- `CMModelLoader` loads a model from the Tonel files of its folder, with the libraries it needs, or leaves the image as it was.
- `Iceberg` lists the folders that are git repositories; I never load code through it.
- `FileReference` gives me my folder; I never assume it is on a particular disk, so tests use a memory file system.
- `CMLoadedLibraries` knows which libraries Cormas loaded for my models, and which of them can be removed or replaced.
- `CMExampleEdited` asks the modeler whether to copy an example they edited.
- `CMWorkspaceError` is what I raise when a folder cannot be used.

## Public API and Key Messages

- `CMWorkspace createAt: aFileReference` creates a new workspace.
- `CMWorkspace at: aFileReference` opens an existing workspace.
- `CMWorkspace isWorkspace: aFileReference` tells whether a folder is a workspace: it is when it contains a `Models` folder.
- `CMWorkspace current` and `CMWorkspace current:` give and set the workspace of the image.
- `CMWorkspace changeTo: aWorkspace` changes the workspace of the image: the models installed from the previous one are uninstalled, and nothing changes while one is not saved.
- `CMWorkspace defaultLocation` is the folder suggested to the modeler, `Cormas` in their home folder.
- `folders` returns a `CMModelFolder` for each folder in `Models` and `Examples`, whether it is a model or not.
- `backUp: aFolder` zips a folder, with everything in it, into `Backups` and returns the zip. Cormas calls it before destroying any code; restoring is unzipping into `Models`.
- `download: aRepositoryUrl` clones a model of the library into a new folder of `Examples`, named after its baseline, without installing it.
- `copyEditedExample: anInstalledModel` is called before the code of an installed example is saved: it signals `CMExampleEdited`, and copies the example to `Models` for the model to use from then on, or stops saving the model when the modeler declines.
- `catalog` returns the `CMCatalog` of my `Catalog` folder, whose `update` downloads the catalog of example models.
- `updateExamples` resets every example to the latest version of its repository, then reloads the installed ones. Files added by hand, such as outputs, are kept.
- `createModelFrom: aModelTemplate` writes a new model into a new folder of `Models`, installs it and returns the folder.
- `export: aModelFolder to: aZipFile` zips the whole folder, as it is on disk.
- `restoreFolderOf: anInstalledModel` writes the code of a model whose folder is gone, as it is in the image, into a new folder of `Models`, and uses it from then on.
- `announcer` announces `CMWorkspaceChanged` whenever the installed models or the folders change, and `CMWorkspaceReplaced` when another workspace becomes the workspace of the image, so that every tool showing the workspace stays up to date.
- `installModelFrom: aString` clones a git repository into `Models` and installs the model from it, such as `'https://github.com/owner/repository.git'` for its default branch, or `'https://github.com/owner/repository.git:v1.0.0'` for another branch, a tag or a commit. `CMWorkspace currentOrChoose` gives the workspace to send it to, and asks for one when none was chosen yet.
- `addFromZip: aZipFile` extracts a zip into a new folder of `Models`, following single folders down to the one holding `cormas.json`, and returns that model folder, without installing it.
- `install: aModelFolder` loads a model from the files in its folder and remembers the folder. It refuses, leaving the image as it was, to replace any code already in the image.
- `modelsUsing: aLibraryName` returns the installed models that need a library.
- `uninstall: aBaselineName` backs up the code of a model as it is in the image, then removes it; the folder is left untouched. It asks with `CMLibraryRemovalAsked` whether to remove the libraries that only this model used.
- `switchTo: aModelFolder` installs another version of a model in place of the installed one, without a question: the libraries that only the outgoing version used are replaced or removed.
- `delete: aModelFolder` backs up a folder, uninstalls its model if it is installed from there, then deletes it.
- `saveClassNamed: aClassName inPackageNamed: aPackageName` and `savePackageNamed: aPackageName` write what changed into the folder of the installed model the package belongs to; `installedModelNamed:` tells whether that model is saved.
- `orphanPackages` returns the loaded packages named like the packages of an installed model but outside its baseline, whose changes are saved nowhere, with the model they seem to belong to.
- `folderOf: aClass` returns the folder of the installed model that a class belongs to; `CMModel>>folder` uses it.
- `refresh` finds the folder of every installed model and reloads what changed in it, asking with `CMLibrariesAsked` before it downloads new libraries. The class side calls it on the current workspace when the image starts, asks once the image has started, says when that folder is not found, and opens `CMWorkspaceChooser` in an interactive image without a workspace.
- `isFound` tells whether my folder is still there, so that an unplugged drive is never taken for deleted models.

For example, the first time an image starts:

```smalltalk
| location |
location := CMWorkspace defaultLocation.
CMWorkspace current: ((CMWorkspace isWorkspace: location)
	ifTrue: [ CMWorkspace at: location ]
	ifFalse: [ CMWorkspace createAt: location ])
```

## Internal Representation

- `location` is the `FileReference` of my folder.
- `installed` maps the baseline name of each installed model to its `CMInstalledModel`.
- `loadedLibraries` is the `CMLoadedLibraries` of my models.
- The class-side `current` is the workspace of the image, or `nil` until one is chosen.

### Implementation Points

- A model is always loaded from its files with `tonel://`, even when its folder is a git repository: Iceberg would load the last commit instead of what is in the folder. Iceberg only registers the folder, with `src` as its source directory; a folder without `.project` shows in Iceberg as a project to commit.
- The class side also listens to `IceRepositoryModified`, which Iceberg announces after a commit, a checkout or a pull, and when its working copy becomes dirty; the refresh that follows reloads only when files changed.
- Examples are cloned and updated with libgit2 through Iceberg's classes, without registering them with Iceberg. Whether an example was edited by hand is found by comparing its files with those of its last commit.
- The class side listens to the code changes announced by `SystemAnnouncer` and passes them to the current workspace. Each change saves one class in the packages it affected. A removed or renamed class is saved in every package of the installed models, because Pharo does not announce that the extension methods of other packages went with it.
- Uninstalling and reloading forget the model while its code is removed or loaded, so that this is not saved back into its folder.
- A refresh uses the folder a model was installed from while its `cormas.json` names the same baseline. Otherwise it follows the only other folder with that baseline; with none or several, it keeps the code, stops saving and records the problem for the modeler to decide.
"
Class {
	#name : 'CMWorkspace',
	#superclass : 'Object',
	#instVars : [
		'location',
		'installed',
		'announcer',
		'loadedLibraries'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'instance creation' }
CMWorkspace class >> at: aFileReference [
	"Return the existing workspace in a folder. Raise a CMWorkspaceError if the folder is not a workspace or if Cormas cannot write there"

	(self isWorkspace: aFileReference) ifFalse: [
			CMWorkspaceError signal: aFileReference fullName
				, ' is not a workspace (it has no Models folder)' ].
	^ (self new setLocation: aFileReference)
		  checkWritable;
		  yourself
]

{ #category : 'accessing' }
CMWorkspace class >> changeTo: aWorkspace [
	"Make aWorkspace the workspace of the image, as Change working directory does. The models installed from the previous workspace are uninstalled, each backed up first, so that every model of the image comes from aWorkspace, and the tools that show the previous workspace are told to show aWorkspace. Raise a CMWorkspaceError, changing nothing, while a model is not saved"

	| previous |
	previous := current.
	previous ifNotNil: [
			previous location = aWorkspace location ifTrue: [ ^ self ].
			previous uninstallAll ].
	current := aWorkspace.
	previous ifNotNil: [
		previous announcer announce: (CMWorkspaceReplaced by: aWorkspace) ]
]

{ #category : 'checking' }
CMWorkspace class >> checkModelName: aString [
	"Raise a CMWorkspaceError unless aString can be the name of a model, which is also the name of its baseline: letters and digits of the English alphabet, starting with a letter"

	(aString notEmpty and: [
			 aString first isLetter and: [
					 aString allSatisfy: [ :each |
						 each isAlphaNumeric and: [ each asInteger < 128 ] ] ] ])
		ifFalse: [
				CMWorkspaceError signal:
					'Use only letters and digits, starting with a letter' ]
]

{ #category : 'code changes' }
CMWorkspace class >> classChanged: anAnnouncement [

	current ifNotNil: [ :workspace |
		workspace classChanged: anAnnouncement ]
]

{ #category : 'code changes' }
CMWorkspace class >> classRenamedOrRemoved: anAnnouncement [

	current ifNotNil: [ :workspace |
		workspace classRenamedOrRemoved: anAnnouncement ]
]

{ #category : 'instance creation' }
CMWorkspace class >> createAt: aFileReference [
	"Create a new workspace in a folder that is not a workspace yet, and return it. Raise a CMWorkspaceError if the folder is already a workspace or if Cormas cannot write there"

	(self isWorkspace: aFileReference) ifTrue: [
			CMWorkspaceError signal:
				aFileReference fullName , ' is already a workspace' ].
	^ (self new setLocation: aFileReference)
		  createFolders;
		  checkWritable;
		  yourself
]

{ #category : 'accessing' }
CMWorkspace class >> current [
	"Return the workspace of this image. Raise a CMWorkspaceError if none was chosen yet"

	^ current ifNil: [
		  CMWorkspaceError signal: 'No workspace was chosen for this image' ]
]

{ #category : 'accessing' }
CMWorkspace class >> current: aWorkspace [

	current := aWorkspace
]

{ #category : 'accessing' }
CMWorkspace class >> currentIfNone: aBlock [
	"Return the workspace of this image, or the value of aBlock if none was chosen yet"

	^ current ifNil: aBlock
]

{ #category : 'accessing' }
CMWorkspace class >> currentOrChoose [
	"Return the workspace of this image, for a script that a modeler runs: ask them to choose one if none was chosen yet. Raise a CMWorkspaceError if they cancel, or when there is nobody to ask"

	^ self currentIfNone: [
			  Smalltalk isInteractiveGraphic ifTrue: [ CMWorkspaceChooser open ].
			  self current ]
]

{ #category : 'accessing' }
CMWorkspace class >> defaultLocation [
	"Return the folder suggested to the modeler when an image has no workspace yet"

	^ FileLocator home asFileReference / 'Cormas'
]

{ #category : 'code changes' }
CMWorkspace class >> icebergRepositoryModified: anAnnouncement [

	current ifNotNil: [ :workspace |
		workspace icebergRepositoryModified: anAnnouncement repository ]
]

{ #category : 'class initialization' }
CMWorkspace class >> initialize [
	"Listen to the code changes of the image and to Iceberg, so that the current workspace saves changes into the folders of its models and refreshes a model whose folder Iceberg changed, and refresh the current workspace when the image starts"

	SessionManager default registerUserClassNamed: self name.
	SystemAnnouncer uniqueInstance unsubscribe: self.
	SystemAnnouncer uniqueInstance
		when:
			MethodAnnouncement , ClassAdded , ClassModifiedClassDefinition
			, ClassCommented , ClassRepackaged , ClassParentRenamed
		send: #classChanged:
		to: self;
		when: ClassRenamed , ClassRemoved
		send: #classRenamedOrRemoved:
		to: self;
		when: PackageTagRenamed send: #packageTagRenamed: to: self;
		when: PackageRenamed send: #packageRenamed: to: self;
		when: PackageRemoved send: #packageRemoved: to: self.
	Iceberg announcer unsubscribe: self.
	Iceberg announcer
		when: IceRepositoryModified
		send: #icebergRepositoryModified:
		to: self
]

{ #category : 'testing' }
CMWorkspace class >> isWorkspace: aFileReference [
	"A folder is a workspace if and only if it contains a Models folder"

	^ (aFileReference / 'Models') isDirectory
]

{ #category : 'code changes' }
CMWorkspace class >> packageRemoved: anAnnouncement [
	current ifNotNil: [ :workspace | workspace packageRemoved: anAnnouncement ]
]

{ #category : 'code changes' }
CMWorkspace class >> packageRenamed: anAnnouncement [
	current ifNotNil: [ :workspace | workspace packageRenamed: anAnnouncement ]
]

{ #category : 'code changes' }
CMWorkspace class >> packageTagRenamed: anAnnouncement [

	current ifNotNil: [ :workspace |
		workspace savePackageNamed: anAnnouncement package name ]
]

{ #category : 'system startup' }
CMWorkspace class >> startUp: resuming [
	"When the image starts, bring the models of the current workspace up to date with their folders, which may have changed while the image was closed. Ask about new libraries only once the image has started. When the workspace folder is not there, as on an unplugged drive, say so and change nothing. An interactive image without a workspace asks the modeler to choose one"

	resuming ifFalse: [ ^ self ].
	current ifNil: [
			Smalltalk isInteractiveGraphic ifTrue: [
				UIManager default defer: [ CMWorkspaceChooser open ] ].
			^ self ].
	current isFound ifFalse: [
			^ UIManager default inform:
				  'Cormas workspace not found: ' , current location fullName
				  , '. Nothing was changed.' ].
	current refreshWithoutAsking ifTrue: [
		UIManager default defer: [ current refresh ] ]
]

{ #category : 'sharing' }
CMWorkspace >> addFromZip: aZipFile [
	"Extract a zip into a new folder of Models, never over another one, and return that model folder. Installing the model is a separate step"

	| folder |
	self inTemporaryFolderOf: self modelsFolder do: [ :temporary |
			| model |
			self extract: aZipFile to: temporary.
			model := self modelFolderIn: temporary ifNone: [
					         CMWorkspaceError signal:
						         aZipFile basename , ' holds no model (no cormas.json)' ].
			folder := self
				          newFolderNamed: (model = temporary
						           ifTrue: [ aZipFile basenameWithoutExtension ]
						           ifFalse: [ model basename ])
				          in: self modelsFolder.
			CMWorkspaceError
				whileWritingIn: self modelsFolder
				do: [ model moveTo: folder ] ].
	self announceChange.
	^ CMModelFolder in: self at: folder
]

{ #category : 'accessing' }
CMWorkspace >> announceChange [
	"Tell the tools that show me that my installed models changed"

	announcer announce: CMWorkspaceChanged new
]

{ #category : 'accessing' }
CMWorkspace >> announcer [

	^ announcer
]

{ #category : 'private' }
CMWorkspace >> anyFileIn: aCommitFolder differsFrom: aFolder [
	"Answer whether a file of aCommitFolder, looking into its subfolders, is missing from aFolder or has other contents there"

	^ aCommitFolder children anySatisfy: [ :each |
			  | file |
			  file := aFolder / each basename.
			  each isDirectory
				  ifTrue: [ self anyFileIn: each differsFrom: file ]
				  ifFalse: [
						  file isFile not or: [
								  (file binaryReadStreamDo: [ :stream | stream upToEnd ])
								  ~= (each binaryReadStreamDo: [ :stream | stream upToEnd ]) ] ] ]
]

{ #category : 'backups' }
CMWorkspace >> backUp: aFolder [
	"Zip aFolder, with everything in it, into my Backups folder and return the zip. Unzipping it into Models restores the folder. A backup never replaces another one. Cormas backs up code before destroying it, so when this raises an error, nothing must be destroyed"

	^ self backUp: aFolder as: aFolder basename
]

{ #category : 'backups' }
CMWorkspace >> backUp: aFolder as: aName [
	"Zip aFolder, with everything in it, into my Backups folder under aName and the time, and return the zip"

	| zip |
	CMWorkspaceError whileWritingIn: self backupsFolder do: [
			self backupsFolder ensureCreateDirectory.
			zip := self newBackupFor: aName.
			self zip: aFolder to: zip ].
	^ zip
]

{ #category : 'backups' }
CMWorkspace >> backUpCodeOf: aBaselineName [
	"Back up the code of an installed model as it is in the image, in the layout of a model folder, so that unzipping and installing the backup restores it. Return the zip"

	| folder src |
	folder := FileSystem memory
	          / (aBaselineName , ' (code in the image)').
	src := folder / 'src'.
	src ensureCreateDirectory.
	folder / 'cormas.json' writeStreamDo: [ :stream |
			stream nextPutAll:
				(STONJSON toString: (Dictionary with: 'baseline' -> aBaselineName)) ].
	src / '.properties' writeStreamDo: [ :stream |
		stream nextPutAll: '{ #format : #tonel }' ].
	(self installedModelNamed: aBaselineName) writePackagesTo: src.
	^ self backUp: folder
]

{ #category : 'accessing' }
CMWorkspace >> backupsFolder [

	^ location / 'Backups'
]

{ #category : 'examples' }
CMWorkspace >> bring: anExample to: aVersion [
	"Bring the folder of anExample to aVersion of the catalog, or to the latest commit of its branch when aVersion is nil, backing it up first when files of its version were edited by hand"

	| repository latest |
	repository := IceRepositoryCreator new
		              location: anExample location;
		              createRepository.
	[
		repository fetch.
		latest := aVersion
			          ifNil: [ repository branch upstream commit ]
			          ifNotNil: [ self commitOf: aVersion in: repository ] ]
		on: IceError
		do: [ :error |
				CMWorkspaceError signal:
					'Cormas cannot download the latest version of ' , anExample name
					, ' (' , error description , ')' ].
	(self
		 anyFileIn: repository headCommit fileSystem
		 differsFrom: anExample location) ifTrue: [
		self backUp: anExample location ].
	aVersion
		ifNil: [ repository branch commit: latest ]
		ifNotNil: [ self checkOut: latest of: aVersion in: repository ]
]

{ #category : 'accessing' }
CMWorkspace >> catalog [

	^ CMCatalog in: self catalogFolder
]

{ #category : 'accessing' }
CMWorkspace >> catalogFolder [

	^ location / 'Catalog'
]

{ #category : 'private' }
CMWorkspace >> catalogVersionOf: anExample [
	"Return the version of anExample that the catalog offers, or nil when the catalog does not list it"

	^ self catalog models
		  detect: [ :each |
		  anExample hasBaselineNamed: (each at: 'baseline') ]
		  ifFound: [ :each | self catalog offeredVersionOf: each ]
		  ifNone: [ nil ]
]

{ #category : 'renaming' }
CMWorkspace >> checkCanRename: anInstalledModel to: aNewName [

	| folder |
	self class checkModelName: aNewName.
	self checkNameIsFree: aNewName.
	folder := CMModelFolder in: self at: anInstalledModel folder.
	folder isExample ifTrue: [
			CMWorkspaceError signal: anInstalledModel baselineName
				,
				' is an example, which cannot be changed: make your own copy to rename it' ].
	folder isReadOnlyVersion ifTrue: [
			CMWorkspaceError signal: anInstalledModel baselineName
				, ' is a read-only version, which cannot be changed' ].
	anInstalledModel isSaved ifFalse: [
			CMWorkspaceError signal: anInstalledModel baselineName
				, ' is not saved: reload it from its folder before renaming it' ]
]

{ #category : 'checking' }
CMWorkspace >> checkClassesAreFreeFor: aModelTemplate [
	"Raise a CMWorkspaceError if a class that the template would create is already in the image"

	aModelTemplate classNames do: [ :each |
			Smalltalk globals at: each asSymbol ifPresent: [ :existing |
					CMWorkspaceError signal: each , ' is already in this image, in '
						, (self describePackageOf: existing) , ': choose another prefix' ] ]
]

{ #category : 'installing' }
CMWorkspace >> checkClassesOf: anInstalledModel inPackages: packageNames [
	"Raise a CMWorkspaceError if one of the packages, in the folder of the model, defines a class that is already in the image. Loading it would silently move that class into the model"

	packageNames do: [ :package |
		(anInstalledModel classNamesDefinedInPackageNamed: package) do: [ :each |
			Smalltalk globals at: each asSymbol ifPresent: [ :existing |
				CMWorkspaceError signal: each , ' is already in this image, in '
					, (self describePackageOf: existing) , ', so '
					, anInstalledModel baselineName , ' cannot be installed' ] ] ]
]

{ #category : 'private' }
CMWorkspace >> checkIsNotInImage: anInstalledModel [
	"Raise a CMWorkspaceError if the model is already installed, or in the image for another reason, as when it is a library of another model"

	| name users |
	name := anInstalledModel baselineName.
	installed at: name ifPresent: [ :other |
			CMWorkspaceError signal:
				name , ' is already installed from ' , other folder fullName ].
	(self packageOrganizer hasPackage:
		 anInstalledModel baselinePackageName) ifFalse: [ ^ self ].
	users := self modelsUsing: name.
	CMWorkspaceError signal: (users
			 ifEmpty: [
					 anInstalledModel baselinePackageName
					 ,
					 ' is already in this image, but not installed from the workspace' ]
			 ifNotEmpty: [
					 name , ' is already in this image, as a library of '
					 , (', ' join: (users collect: [ :each | each baselineName ]))
					 , ', so it cannot also be installed as a model' ])
]

{ #category : 'checking' }
CMWorkspace >> checkNameIsFree: aName [
	"Raise a CMWorkspaceError if a model of the workspace or a baseline of the image already has that name"

	((self folders anySatisfy: [ :each | each hasBaselineNamed: aName ])
		 or: [
				 (self packageOrganizer hasPackage: 'BaselineOf' , aName) or: [
					 Smalltalk globals includesKey: ('BaselineOf' , aName) asSymbol ] ])
		ifTrue: [
		CMWorkspaceError signal: 'There is already a model named ' , aName ]
]

{ #category : 'private' }
CMWorkspace >> checkOut: aVersion in: aFolder [
	"Bring a fresh clone to a version of the catalog"

	| repository |
	repository := IceRepositoryCreator new
		              location: aFolder;
		              createRepository.
	self
		checkOut: (self commitOf: aVersion in: repository)
		of: aVersion
		in: repository
]

{ #category : 'private' }
CMWorkspace >> checkOut: aRevision named: aName in: aModelFolder [
	"Put the files of the commit aRevision names in a fresh clone, on its own, with no branch. Call it aName when this fails"

	[
		self checkOutDetached: aRevision in: (IceRepositoryCreator new
				 location: aModelFolder location;
				 createRepository) ]
		on: IceError , LGitAbstractError
		do: [ :error |
				CMWorkspaceError signal:
					'Cormas cannot check out ' , aName , ' of '
					, aModelFolder originUrl , ' (' , error description , ')' ]
]

{ #category : 'private' }
CMWorkspace >> checkOut: aCommit of: aVersion in: aRepository [
	"Put the files of aCommit in the folder of aRepository. In the dev line, the local branch of the version follows its remote branch, so that Update brings its latest commit. In a released line, the commit is checked out on its own"

	| ref |
	ref := aVersion at: 'ref'.
	[
		self catalog isReleasedLine
			ifTrue: [ self checkOutDetached: aCommit id in: aRepository ]
			ifFalse: [ self put: aRepository onBranch: ref at: aCommit ] ]
		on: IceError , LGitAbstractError
		do: [ :error |
				CMWorkspaceError signal:
					'Cormas cannot check out ' , ref , ' of ' , (aVersion at: 'url')
					, ' (' , error description , ')' ]
]

{ #category : 'private' }
CMWorkspace >> checkOutDetached: aRevision in: aRepository [
	"Put the files of the commit aRevision names, such as a commit id or 'refs/tags/v1.0.0^{commit}', in the folder of aRepository, on its own, with no branch"

	| handle gitCommit |
	handle := aRepository repositoryHandle.
	gitCommit := handle revparse: aRevision.
	handle
		checkout_treeish: gitCommit
		opts: (LGitCheckoutOptions defaults
				 checkoutStrategy: LGitCheckoutStrategyEnum git_checkout_force;
				 yourself).
	handle setHeadDetached: gitCommit
]

{ #category : 'private' }
CMWorkspace >> checkOutLatestOf: aBranchName in: aFolder [
	"Put a fresh clone on the latest commit of a branch of its origin"

	| repository |
	repository := IceRepositoryCreator new
		              location: aFolder;
		              createRepository.
	[
		self
			put: repository
			onBranch: aBranchName
			at: (repository remoteBranchNamed: 'origin/' , aBranchName) commit ]
		on: IceError , LGitAbstractError
		do: [ :error |
				CMWorkspaceError signal:
					'Cormas cannot check out the branch ' , aBranchName , ' of '
					, repository origin url , ' (' , error description , ')' ]
]

{ #category : 'private' }
CMWorkspace >> checkOutTag: aTag in: aModelFolder [
	"Put the files of the commit of aTag in a fresh clone, on its own, with no branch"

	self
		checkOut: 'refs/tags/' , aTag , '^{commit}'
		named: aTag
		in: aModelFolder
]

{ #category : 'private - git' }
CMWorkspace >> checkOutVersionOf: aGitUrl in: aModelFolder [
	"Put a fresh clone on the branch that aGitUrl names, or at its tag or commit, on no branch. Never guess: raise a CMWorkspaceError when the version is nothing in the repository, or both a branch and a tag. Without a version, leave the clone on the default branch, where git puts it"

	| version isBranch isTag |
	version := aGitUrl version.
	version ifEmpty: [ ^ self ].
	isBranch := aModelFolder hasBranchOfOriginNamed: version.
	isTag := aModelFolder tags includes: version.
	(isBranch and: [ isTag ]) ifTrue: [
			CMWorkspaceError signal:
				version , ' is both a branch and a tag of '
				, aGitUrl repositoryUrl , ': use the id of a commit instead' ].
	isBranch ifTrue: [
		^ self checkOutLatestOf: version in: aModelFolder location ].
	isTag ifTrue: [ ^ self checkOutTag: version in: aModelFolder ].
	aGitUrl isVersionLikeACommit ifFalse: [
			CMWorkspaceError signal:
				aGitUrl repositoryUrl , ' has no branch, tag or commit ' , version ].
	self checkOut: version , '^{commit}' named: version in: aModelFolder
]

{ #category : 'private' }
CMWorkspace >> checkWritable [
	"Create and delete a file, so that a folder where Cormas cannot write is refused when it is chosen rather than when the first model is saved"

	| probe |
	probe := location / '.cormas-write-check'.
	CMWorkspaceError whileWritingIn: location do: [
			probe writeStreamDo: [ :stream | stream nextPutAll: 'Cormas' ].
			probe delete ]
]

{ #category : 'examples' }
CMWorkspace >> chooseVersion: aVersion of: anExample [
	"Check out aVersion of the catalog in the folder of anExample, then reload its model when it is installed. Unless aVersion is the one this Cormas offers, the example stays at it: Update no longer moves it until the offered version is chosen again"

	self bring: anExample to: aVersion.
	(aVersion at: 'ref') = ((self catalogVersionOf: anExample) at: 'ref')
		ifTrue: [ anExample forgetChosenVersion ]
		ifFalse: [ anExample recordChosenVersion: (aVersion at: 'ref') ].
	self refresh.
	self announceChange
]

{ #category : 'code changes' }
CMWorkspace >> classChanged: anAnnouncement [
	"Save the class in every package the change affected: a method moved from one package to another changes both. A question about a read-only version learns which change it is about, so that it can show it again"

	[
		anAnnouncement packagesAffected do: [ :each |
				self
					saveClassNamed: anAnnouncement classAffected instanceSide name
					inPackageNamed: each name ] ]
		on: CMOldVersionEdited
		do: [ :question |
				question change: anAnnouncement.
				question pass ]
]

{ #category : 'code changes' }
CMWorkspace >> classRenamedOrRemoved: anAnnouncement [
	"Renaming the baseline of a model is renaming the model, which is asked once the refactoring is over. Otherwise, save the class under its old and new names in every package of the installed models: Pharo does not announce that the extension methods of other packages on the class went with it"

	| classNames |
	(anAnnouncement isKindOf: ClassRenamed) ifTrue: [
		installed
			detect: [ :each | each baselinePackageName = anAnnouncement oldName ]
			ifFound: [ :model |
				^ UIManager default defer: [
					  self
						  renameBaselineOf: model
						  to: anAnnouncement newName
						  undoing: [
							  (self class environment at: anAnnouncement newName asSymbol)
								  rename: anAnnouncement oldName ] ] ] ].
	classNames := { anAnnouncement classAffected instanceSide
		              originalName } asSet.
	(anAnnouncement isKindOf: ClassRenamed) ifTrue: [
		classNames add: anAnnouncement oldName ].
	installed do: [ :model |
			model loadedPackages do: [ :package |
					classNames do: [ :each |
						model saveClassNamed: each inPackageNamed: package name ] ] ]
]

{ #category : 'private' }
CMWorkspace >> clone: aRepositoryUrl to: aFolder [

	[
		IceGitLibGitClone new
			location: aFolder;
			url: aRepositoryUrl;
			execute ]
		on: IceError
		do: [ :error |
				CMWorkspaceError signal:
					'Cormas cannot download ' , aRepositoryUrl , ' ('
					, error description , ')' ]
]

{ #category : 'versions' }
CMWorkspace >> codeVersionOf: aClass [
	"Return the git state of the folder of the installed model that the package of aClass belongs to, as CMModelFolder>>codeVersion does, or nothing when it is not part of an installed model"

	^ installed
		  detect: [ :each | each ownsPackageNamed: aClass package name ]
		  ifFound: [ :each |
		  (CMModelFolder in: self at: each folder) codeVersion ]
		  ifNone: [ OrderedDictionary new ]
]

{ #category : 'private' }
CMWorkspace >> commitOf: aVersion in: aRepository [
	"Return the commit of a version of the catalog in a clone of its repository: the head of a branch in the dev line, which Cormas follows, or the commit of a tag in a released line, which must be the one the catalog recorded"

	| ref commitId |
	ref := aVersion at: 'ref'.
	self catalog isReleasedLine ifFalse: [
			aRepository
				remoteBranchNamed: 'origin/' , ref
				ifPresent: [ :branch | ^ branch commit ]
				ifAbsent: [
						CMWorkspaceError signal:
							(aVersion at: 'url') , ' has no branch ' , ref ] ].
	commitId := [
	            (CMModelFolder in: self at: aRepository location)
		            commitOfTag: ref ]
		            on: Error
		            do: [
			            CMWorkspaceError signal:
				            (aVersion at: 'url') , ' has no tag ' , ref ].
	commitId = (aVersion at: 'commit') ifFalse: [
			CMWorkspaceError signal:
				'The tag ' , ref , ' of ' , (aVersion at: 'url')
				,
				' has moved since the catalog recorded it: Cormas does not install it' ].
	^ aRepository lookupCommit: commitId
]

{ #category : 'examples' }
CMWorkspace >> copyEditedExample: anInstalledModel [
	"Ask what to do with the example whose code changed. With a copy, made in Models without git, the installed model uses it from then on, so its changes are saved there and nothing is unloaded. Otherwise raise a CMWorkspaceError, which stops saving the model until it is reloaded from the example, or replaced by its version in development"

	| copy |
	(CMExampleEdited signalFor: anInstalledModel) ifFalse: [
			CMWorkspaceError signal: anInstalledModel baselineName
				, ' is an example: its changes are not saved' ].
	copy := self
		        newFolderNamed: anInstalledModel folder basename
		        in: self modelsFolder.
	CMWorkspaceError whileWritingIn: self modelsFolder do: [
			anInstalledModel folder copyAllTo: copy.
			(copy / '.git') ensureDeleteAll ].
	self forgetIcebergRepositoriesAt: anInstalledModel folder.
	anInstalledModel folder: copy.
	self announceChange
]

{ #category : 'private' }
CMWorkspace >> createFolders [

	CMWorkspaceError
		whileWritingIn: location
		do: [ self modelsFolder ensureCreateDirectory ]
]

{ #category : 'creating models' }
CMWorkspace >> createModelFrom: aModelTemplate [
	"Write a new model from the template into a new folder of Models and install it from there, like any other model. Return the folder. Raise a CMWorkspaceError, leaving the image and the workspace as they were, when the model cannot be created"

	| folder modelFolder |
	self checkNameIsFree: aModelTemplate baselineName.
	self checkClassesAreFreeFor: aModelTemplate.
	folder := self newFolderForModelNamed: aModelTemplate baselineName.
	CMWorkspaceError
		whileWritingIn: folder
		do: [ aModelTemplate writeTo: folder ].
	modelFolder := CMModelFolder in: self at: folder.
	[ self install: modelFolder ]
		on: CMWorkspaceError
		do: [ :error |
				folder ensureDeleteAll.
				error pass ].
	^ modelFolder
]

{ #category : 'installing' }
CMWorkspace >> delete: aModelFolder [
	"Back up a folder of the workspace, then delete it. When this image installed a model from that folder, uninstall it first"

	self backUp: aModelFolder location.
	installed
		detect: [ :each | each folder = aModelFolder location ]
		ifFound: [ :model | self uninstall: model baselineName ].
	CMWorkspaceError
		whileWritingIn: aModelFolder location
		do: [ aModelFolder location deleteAll ].
	self announceChange
]

{ #category : 'installing' }
CMWorkspace >> describePackageOf: aGlobal [
	| packageName |
	packageName := (aGlobal isClass or: [ aGlobal isTrait ])
		               ifTrue: [ aGlobal package name ]
		               ifFalse: [ ^ 'a global variable' ].
	^ installed
		  detect: [ :each | each ownsPackageNamed: packageName ]
		  ifFound: [ :model | packageName , ' of the model ' , model baselineName ]
		  ifNone: [ packageName ]
]

{ #category : 'examples' }
CMWorkspace >> developmentFolderOf: anExample [
	"Return the folder of Models to contribute to anExample from: a clone of its origin on the branch dev, where examples are developed. The first time, clone its latest commit. Later, reuse that folder as it is: it belongs to the modeler, who pulls when they want"

	| url folder |
	url := anExample originUrl.
	self folders
		detect: [ :each |
				each isExample not and: [
					(each isOnBranch: 'dev') and: [ each originUrl = url ] ] ]
		ifFound: [ :each | ^ each ].
	self inTemporaryFolderOf: self modelsFolder do: [ :temporary |
			self clone: url to: temporary.
			self checkOutLatestOf: 'dev' in: temporary.
			folder := self
				          newFolderNamed: anExample baselineName
				          in: self modelsFolder.
			CMWorkspaceError
				whileWritingIn: self modelsFolder
				do: [ temporary moveTo: folder ] ].
	self announceChange.
	^ CMModelFolder in: self at: folder
]

{ #category : 'examples' }
CMWorkspace >> download: aCatalogModel [
	"Clone the version of a catalog model that this Cormas offers into a new folder of Examples, named after its baseline, and return the folder. The model is not installed. Raise a CMWorkspaceError, leaving nothing in Examples, when the version cannot be cloned, holds no model, or when that example is already downloaded"

	| version folder |
	version := (self catalog offeredVersionOf: aCatalogModel) ifNil: [
			           CMWorkspaceError signal:
				           (aCatalogModel at: 'baseline')
				           , ' has no version for this Cormas' ].
	self inTemporaryFolderOf: self examplesFolder do: [ :temporary |
			| clone |
			clone := CMModelFolder in: self at: temporary.
			self clone: (version at: 'url') to: temporary.
			self checkOut: version in: temporary.
			clone isModel ifFalse: [
					CMWorkspaceError signal:
						(version at: 'url') , ' holds no model (no cormas.json)' ].
			self folders
				detect: [ :each |
					each isExample and: [ each hasBaselineNamed: clone baselineName ] ]
				ifFound: [ :each |
						CMWorkspaceError signal:
							clone baselineName , ' is already downloaded, in '
							, each location fullName ].
			folder := self
				          newFolderNamed: clone baselineName
				          in: self examplesFolder.
			CMWorkspaceError
				whileWritingIn: self examplesFolder
				do: [ temporary moveTo: folder ] ].
	self announceChange.
	^ CMModelFolder in: self at: folder
]

{ #category : 'versions' }
CMWorkspace >> editOldVersion: anInstalledModel [
	"A read-only version must stay as it was committed. When the modeler makes a new model from it, copy its folder without git to a new folder of Models, such as 'Forest v1.0.0 copy': the installed model uses the copy from then on, so the change is saved there. Otherwise raise a CMWorkspaceError, which stops saving the version"

	| copy |
	(CMOldVersionEdited signalFor: anInstalledModel) ifFalse: [
			CMWorkspaceError signal: anInstalledModel folder basename
				, ' is a read-only version: its changes are not saved' ].
	copy := self
		        newFolderNamed: anInstalledModel folder basename , ' copy'
		        in: self modelsFolder.
	CMWorkspaceError whileWritingIn: self modelsFolder do: [
			anInstalledModel folder copyAllTo: copy.
			(copy / '.git') ensureDeleteAll ].
	self forgetIcebergRepositoriesAt: anInstalledModel folder.
	anInstalledModel folder: copy.
	self announceChange
]

{ #category : 'private' }
CMWorkspace >> exampleDirectories [
	"Examples is only created when the first example is downloaded"

	^ self examplesFolder exists
		  ifTrue: [ self examplesFolder directories ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing' }
CMWorkspace >> examplesFolder [

	^ location / 'Examples'
]

{ #category : 'sharing' }
CMWorkspace >> export: aModelFolder to: aZipFile [
	"Zip the whole folder of a model, as it is on disk, so that it can be sent and installed elsewhere"

	CMWorkspaceError
		whileWritingIn: aZipFile parent
		do: [ self zip: aModelFolder location to: aZipFile ]
]

{ #category : 'private' }
CMWorkspace >> extract: aZipFile to: aFolder [

	CMWorkspaceError
		whileWritingIn: aFolder parent
		do: [ aFolder ensureCreateDirectory ].
	[ (ZipArchive new readFrom: aZipFile) extractAllTo: aFolder ]
		on: Error
		do: [ :error |
				CMWorkspaceError signal:
					aZipFile basename , ' cannot be read as a zip file ('
					, error messageText , ')' ]
]

{ #category : 'refreshing' }
CMWorkspace >> findFolderOf: anInstalledModel [
	"Use the folder the model was installed from while it still holds it. Otherwise, follow the only folder with the same baseline, as when the folder was renamed or moved; with none or several, keep the code and stop saving until the modeler decides. Return whether the model has a folder"

	| candidates |
	((CMModelFolder in: self at: anInstalledModel folder)
		 hasBaselineNamed: anInstalledModel baselineName) ifTrue: [ ^ true ].
	candidates := self folders select: [ :each |
		              each hasBaselineNamed: anInstalledModel baselineName ].
	candidates size = 1 ifFalse: [
			anInstalledModel cannotChooseAmongFolders: candidates.
			self announceChange.
			^ false ].
	self forgetIcebergRepositoriesAt: anInstalledModel folder.
	anInstalledModel folder: candidates first location.
	self registerWithIceberg: anInstalledModel.
	self announceChange.
	^ true
]

{ #category : 'private - git' }
CMWorkspace >> folderNameFor: aClone of: aGitUrl [
	"Return the name of the repository, followed by the tag or the short id of the commit when the clone is on no branch"

	| version |
	aClone isReadOnlyVersion ifFalse: [ ^ aGitUrl repositoryName ].
	version := (aClone tags includes: aGitUrl version)
		           ifTrue: [ aGitUrl version ]
		           ifFalse: [ aClone commit first: 7 ].
	^ aGitUrl repositoryName , ' '
	  , (version copyReplaceAll: '/' with: '-')
]

{ #category : 'installing' }
CMWorkspace >> folderOf: aClass [
	"Return the folder of the installed model that the package of aClass belongs to"

	^ (installed
		   detect: [ :each | each ownsPackageNamed: aClass package name ]
		   ifNone: [
				   CMWorkspaceError signal:
					   aClass name
					   , ' is not part of a model installed from the workspace' ])
		  folder
]

{ #category : 'versions' }
CMWorkspace >> folderOfVersion: aTag of: aModelFolder [
	"Return a folder of Models holding the version aTag of the model in aModelFolder, such as 'Forest v1.0.0'. The first time, clone aModelFolder at that tag, on no branch, which makes it read-only. Later, reuse that folder while it is still at the commit of the tag: it keeps the files simulations wrote in it. aModelFolder is never touched"

	| name folder |
	name := aModelFolder location basename , ' ' , aTag.
	folder := CMModelFolder in: self at: self modelsFolder / name.
	(folder isReadOnlyVersion and: [
		 folder commit = (aModelFolder commitOfTag: aTag) ]) ifTrue: [
		^ folder ].
	self inTemporaryFolderOf: self modelsFolder do: [ :temporary |
			self clone: aModelFolder location fullName to: temporary.
			self checkOutTag: aTag in: (CMModelFolder in: self at: temporary).
			folder := CMModelFolder
				          in: self
				          at: (self newFolderNamed: name in: self modelsFolder).
			CMWorkspaceError
				whileWritingIn: self modelsFolder
				do: [ temporary moveTo: folder location ] ].
	self announceChange.
	^ folder
]

{ #category : 'accessing' }
CMWorkspace >> folders [
	"Return a CMModelFolder for each folder directly in Models and Examples, models or not, so that the modeler sees every folder and why it is not a model. Hidden folders are left out"

	^ (self modelsFolder directories , self exampleDirectories reject: [
		   :each | each basename beginsWith: '.' ]) collect: [ :each |
		  CMModelFolder in: self at: each ]
]

{ #category : 'private - git' }
CMWorkspace >> foldersReplaceableBy: aClone [
	"Return the folders of Models that hold what aClone holds: the folder of the same model that can be changed for a clone on a branch, or the read-only folder at the same commit for the others"

	| baselineName |
	baselineName := aClone baselineName.
	^ self folders select: [ :each |
			  each isExample not and: [
					  (each hasBaselineNamed: baselineName) and: [
							  each isReadOnlyVersion = aClone isReadOnlyVersion and: [
								  aClone isReadOnlyVersion not or: [
									  each commit = aClone commit ] ] ] ] ]
]

{ #category : 'iceberg' }
CMWorkspace >> forgetIcebergRepositoriesAt: aFolder [

	(self icebergRepositoriesAt: aFolder) do: [ :each | each forget ]
]

{ #category : 'iceberg' }
CMWorkspace >> icebergRepositoriesAt: aFolder [

	^ IceRepository registry select: [ :each | each location = aFolder ]
]

{ #category : 'iceberg' }
CMWorkspace >> icebergRepositoryModified: anIceRepository [
	"An Iceberg operation, such as a checkout or a pull, may have changed the folder of a model: bring that model up to date with it"

	(installed select: [ :each | each folder = anIceRepository location ])
		do: [ :each | self refresh: each ]
]

{ #category : 'private - git' }
CMWorkspace >> inTemporaryFolderOf: aFolder do: aBlock [
	"Return the value of aBlock, given a hidden folder of aFolder that does not exist yet. Whatever is there in the end is deleted: what must stay is moved out of it once it is complete"

	| name |
	name := '.cormas-' , UUID new asString.
	^ [ aBlock value: aFolder / name ] ensure: [
		  (aFolder / name) ensureDeleteAll ]
]

{ #category : 'initialization' }
CMWorkspace >> initialize [

	super initialize.
	installed := Dictionary new.
	announcer := Announcer new
]

{ #category : 'installing' }
CMWorkspace >> install: aModelFolder [
	"Load the model in aModelFolder into the image, from the files in its folder and with the libraries it needs, and remember that folder. Raise a CMWorkspaceError when the model cannot be installed, leaving the image as it was: an installation never replaces code that is already in the image"

	self install: aModelFolder replacing: #(  )
]

{ #category : 'installing' }
CMWorkspace >> install: aModelFolder inPlaceOf: anUninstalledModel [
	"Install another version of a model that was just uninstalled. The libraries that only that model used are replaced, or removed when they are not needed any more"

	self
		install: aModelFolder
		replacing: (self loadedLibraries removableWith: anUninstalledModel).
	self loadedLibraries remove:
		(self loadedLibraries removableWith: anUninstalledModel)
]

{ #category : 'installing' }
CMWorkspace >> install: aModelFolder replacing: libraryNames [
	"Do as install:, but the libraries with these names can be replaced by the versions that the model needs"

	| model |
	aModelFolder isModel ifFalse: [
			CMWorkspaceError signal: aModelFolder location fullName
				, ' is not a model (it has no cormas.json)' ].
	model := CMInstalledModel
		         in: self
		         baselineName: aModelFolder baselineName
		         folder: aModelFolder location.
	self checkIsNotInImage: model.
	CMModelLoader load: model in: self replacing: libraryNames.
	model
		recordFiles;
		recordLibraries.
	installed at: model baselineName put: model.
	self registerWithIceberg: model.
	self announceChange.
	self tellIfCormasIsDeclaredBy: model
]

{ #category : 'private - git' }
CMWorkspace >> installClone: aClone named: aName [
	"Install the clone from a new folder of Models. When this fails, leave no folder there"

	| folder |
	folder := self newFolderNamed: aName in: self modelsFolder.
	CMWorkspaceError
		whileWritingIn: self modelsFolder
		do: [ aClone location moveTo: folder ].
	[ self switchTo: (CMModelFolder in: self at: folder) ]
		on: CMWorkspaceError
		do: [ :error |
				folder ensureDeleteAll.
				error pass ]
]

{ #category : 'private - git' }
CMWorkspace >> installClone: aClone of: aGitUrl [
	"Ask what must be asked before changing anything, then move the clone into Models and install it"

	| replaceable |
	replaceable := self foldersReplaceableBy: aClone.
	replaceable size > 1 ifTrue: [
			CMWorkspaceError signal: aClone baselineName
				,
				' is in several folders, and Cormas cannot know which one to replace: '
				,
				(', ' join:
					 (replaceable collect: [ :each | each pathInWorkspace ])) ].
	replaceable do: [ :each |
		(CMReplacementAsked signalFor: each) ifFalse: [ ^ self ] ].
	installed at: aClone baselineName ifPresent: [ :model |
			((replaceable anySatisfy: [ :each | each location = model folder ])
				 or: [ CMSwitchAsked
					 signalFor: model
					 to: (self versionNameOf: aClone of: aGitUrl) ])
				ifFalse: [ ^ self ] ].
	replaceable
		ifEmpty: [
				self
					installClone: aClone
					named: (self folderNameFor: aClone of: aGitUrl) ]
		ifNotEmpty: [ self replace: replaceable first with: aClone ]
]

{ #category : 'git' }
CMWorkspace >> installModelFrom: aString [
	"Clone a version of a model into Models and install it. aString is the URL of a git repository, with SSH or HTTPS, such as 'https://github.com/owner/repository.git' for its default branch, or 'https://github.com/owner/repository.git:v1.0.0' for another branch, a tag or a commit. CMGitUrl can build it. On a branch, the model can be changed. At a tag or a commit, it is read-only, in its own folder. Ask before replacing a folder or a version that is installed. Raise a CMWorkspaceError when the version cannot be downloaded or installed"

	self installModelFrom: aString if: [ :folder | true ]
]

{ #category : 'git' }
CMWorkspace >> installModelFrom: aString if: aBlock [
	"Do as installModelFrom:, but once the model is downloaded, install it only if aBlock answers true for its folder, which is a temporary one. Otherwise change nothing"

	| url |
	url := CMGitUrl fromString: aString.
	self inTemporaryFolderOf: self modelsFolder do: [ :temporary |
			| clone |
			clone := CMModelFolder in: self at: temporary.
			self clone: url repositoryUrl to: temporary.
			self checkOutVersionOf: url in: clone.
			clone isModel ifFalse: [
					CMWorkspaceError signal:
						url repositoryUrl , ' holds no model (no cormas.json)' ].
			(aBlock value: clone) ifTrue: [ self installClone: clone of: url ] ]
]

{ #category : 'installing' }
CMWorkspace >> installedModelNamed: aBaselineName [

	^ installed
		  at: aBaselineName
		  ifAbsent: [
		  CMWorkspaceError signal: aBaselineName , ' is not installed' ]
]

{ #category : 'installing' }
CMWorkspace >> installedModels [

	^ installed values
]

{ #category : 'testing' }
CMWorkspace >> isFound [
	"Answer whether my folder is still a workspace. When it is not (a drive unplugged, a network share down), Cormas must change nothing rather than conclude that models were deleted"

	^ self class isWorkspace: location
]

{ #category : 'iceberg' }
CMWorkspace >> isIcebergLoading: anInstalledModel [
	"Return whether Iceberg is loading the code of the model, as when it checks out another branch. Iceberg changes the folder by itself, after the image"

	^ (self icebergRepositoriesAt: anInstalledModel folder) anySatisfy: [
		  :each | each workingCopy shouldIgnoreNotifications ]
]

{ #category : 'installing' }
CMWorkspace >> isInstalled: aBaselineName [

	^ installed includesKey: aBaselineName
]

{ #category : 'refreshing' }
CMWorkspace >> loadNewLibrariesOf: anInstalledModel [
	"Ask whether to load the libraries that the baseline of the model declares since it was changed, then load them, in place of the versions that only this model used. Raise a CMWorkspaceError when they are not loaded. A library that is no longer declared stays in the image, without a question"

	| libraries question |
	anInstalledModel areLibrariesRecorded ifTrue: [ ^ self ].
	libraries := anInstalledModel newLibraries.
	question := CMLibrariesAsked for: anInstalledModel needing: libraries.
	(libraries isEmpty or: [ question signal ]) ifFalse: [
		CMWorkspaceError signal: question refusal ].
	CMModelLoader
		loadLibraries: libraries keys
		of: anInstalledModel
		in: self
		replacing: (self loadedLibraries removableWith: anInstalledModel).
	anInstalledModel recordLibraries
]

{ #category : 'accessing' }
CMWorkspace >> loadedLibraries [
	"Return the libraries that Cormas loaded for my models. A workspace that was opened before Cormas remembered them has none yet"

	^ loadedLibraries ifNil: [
		  loadedLibraries := CMLoadedLibraries in: self ]
]

{ #category : 'accessing' }
CMWorkspace >> location [

	^ location
]

{ #category : 'saving' }
CMWorkspace >> manageBaselineOf: anInstalledModel [
	"Ask whether the modeler, who changed the baseline that Cormas manages for the model, manages it from now on. If so, mark it so and save it. Otherwise raise a CMWorkspaceError, which stops saving the model until it is reloaded from its folder"

	(CMBaselineEdited signalFor: anInstalledModel) ifFalse: [
		CMWorkspaceError signal: 'The baseline of ' , anInstalledModel baselineName
			, ' was changed: its changes are not saved' ].
	anInstalledModel stopManagingBaseline
]

{ #category : 'private' }
CMWorkspace >> metacelloFor: aModelFolder [
	"Always load from the files, never through Iceberg, which loads the last commit rather than what is in the folder"

	^ Metacello new
		  baseline: aModelFolder baselineName;
		  repository: 'tonel://' , (aModelFolder location / 'src') fullName;
		  yourself
]

{ #category : 'saving' }
CMWorkspace >> migrate: anInstalledModel to: aVersion [
	"Ask whether to migrate a model made with another major of Cormas to aVersion, before saving a change to it. When migrating, back up its folder first, named after the Cormas it was made with. Otherwise raise a CMWorkspaceError, which stops saving and leaves the folder untouched; the question then has the change undone by reloading the model"

	| madeWith |
	madeWith := (CMModelFolder in: self at: anInstalledModel folder)
		            madeWith.
	(CMMigrationAsked
		 signalFor: anInstalledModel
		 madeWith: madeWith
		 to: aVersion) ifFalse: [
			CMWorkspaceError signal:
				anInstalledModel baselineName , ' was made with Cormas '
				, madeWith majorMinorString
				, ': the change is not saved, so that it stays a Cormas '
				, madeWith majorMinorString , ' model' ].
	self
		backUp: anInstalledModel folder
		as: anInstalledModel folder basename , ' (Cormas '
			, madeWith majorMinorString , ')'
]

{ #category : 'private' }
CMWorkspace >> modelFolderIn: aFolder ifNone: aBlock [
	"Return the folder holding cormas.json, following single folders down from aFolder, as zips are made in many ways. Hidden folders and the __MACOSX folder that macOS adds to zips are ignored"

	| current subfolders |
	current := aFolder.
	[ (current / 'cormas.json') isFile ] whileFalse: [
			subfolders := current directories reject: [ :each |
				              (each basename beginsWith: '.') or: [
					              each basename = '__MACOSX' ] ].
			subfolders size = 1 ifFalse: [ ^ aBlock value ].
			current := subfolders first ].
	^ current
]

{ #category : 'accessing' }
CMWorkspace >> modelsFolder [

	^ location / 'Models'
]

{ #category : 'accessing' }
CMWorkspace >> modelsUsing: aLibraryName [
	"Return the installed models that need the library, directly or through another one"

	^ installed values select: [ :each |
		  each libraries includesKey: aLibraryName ]
]

{ #category : 'installing' }
CMWorkspace >> nameOfModelClass: aClass [
	"Return the name of the installed model that the package of aClass belongs to, or the name of aClass when it belongs to none"

	^ (installed
		   detect: [ :each | each ownsPackageNamed: aClass package name ]
		   ifNone: [ ^ aClass name ]) baselineName
]

{ #category : 'private' }
CMWorkspace >> newBackupFor: aName [
	"Return a file in Backups that does not exist yet, named after aName and the time"

	^ self newFileNamed: aName extension: 'zip' in: self backupsFolder
]

{ #category : 'accessing' }
CMWorkspace >> newFileNamed: aName extension: anExtension in: aFolder [
	"Return a file of aFolder that does not exist yet, named after aName and the time, such as 'Forest 2026-11-06 14-05-09.zip', then 'Forest 2026-11-06 14-05-09 2.zip' within the same second: such files never replace each other"

	| now stem candidate index |
	now := DateAndTime now.
	stem := aName , ' ' , now asDate yyyymmdd , ' '
	        , (now asTime print24 copyReplaceAll: ':' with: '-').
	candidate := aFolder / (stem , '.' , anExtension).
	index := 1.
	[ candidate exists ] whileTrue: [
			index := index + 1.
			candidate := aFolder
			             / (stem , ' ' , index printString , '.' , anExtension) ].
	^ candidate
]

{ #category : 'creating models' }
CMWorkspace >> newFolderForModelNamed: aName [
	"Return the folder of Models where a new model with that name goes, which does not exist yet"

	^ self newFolderNamed: aName in: self modelsFolder
]

{ #category : 'private' }
CMWorkspace >> newFolderNamed: aName in: aParentFolder [
	"Return a folder of aParentFolder that does not exist yet, named aName, or 'aName 2', 'aName 3' and so on when it is taken"

	| candidate index |
	candidate := aParentFolder / aName.
	index := 1.
	[ candidate exists ] whileTrue: [
			index := index + 1.
			candidate := aParentFolder / (aName , ' ' , index printString) ].
	^ candidate
]

{ #category : 'code changes' }
CMWorkspace >> orphanPackages [
	"Return, for each loaded package named like the packages of an installed model but declared by no installed model, the model it seems to belong to. Its changes are saved nowhere until it is added to that model"

	| orphans |
	orphans := Dictionary new.
	installed do: [ :model |
			(self packageOrganizer packageNames select: [ :each |
					 (model isNamedLikeMyPackages: each) and: [
						 installed noneSatisfy: [ :other | other ownsPackageNamed: each ] ] ])
				do: [ :each | orphans at: each put: model ] ].
	^ orphans
]

{ #category : 'saving' }
CMWorkspace >> packageRemoved: anAnnouncement [
	"Have the installed model whose baseline Cormas manages forget its removed package"

	installed
		detect: [ :each |
			each hasManagedBaseline and: [
				each packageNames includes: anAnnouncement package name ] ]
		ifFound: [ :model | model removePackageNamed: anAnnouncement package name ]
]

{ #category : 'saving' }
CMWorkspace >> packageRenamed: anAnnouncement [
	"Renaming the package of the baseline of a model is renaming the model, which is asked once the refactoring is over. Otherwise, have the installed model whose baseline Cormas manages follow its package to its new name"

	installed
		detect: [ :each | each baselinePackageName = anAnnouncement oldName ]
		ifFound: [ :model |
			^ UIManager default defer: [
				  self
					  renameBaselineOf: model
					  to: anAnnouncement newName
					  undoing: [
						  (self packageOrganizer packageNamed: anAnnouncement newName)
							  renameTo: anAnnouncement oldName ] ] ].
	installed
		detect: [ :each |
			each hasManagedBaseline and: [
				each packageNames includes: anAnnouncement oldName ] ]
		ifFound: [ :model |
			model
				renamePackageNamed: anAnnouncement oldName
				to: anAnnouncement newName ]
]

{ #category : 'private' }
CMWorkspace >> put: aRepository onBranch: aBranchName at: aCommit [
	"Put the files of aCommit in the folder of aRepository, on the local branch that follows the branch of that name of its origin"

	| branch |
	branch := (aRepository hasLocalBranchNamed: aBranchName)
		          ifTrue: [
				          (aRepository branchNamed: aBranchName)
					          switch;
					          yourself ]
		          ifFalse: [
		          aRepository createBranch: aBranchName inCommit: aCommit ].
	branch setUpstream:
		(aRepository remoteBranchNamed: 'origin/' , aBranchName).
	branch commit: aCommit
]

{ #category : 'refreshing' }
CMWorkspace >> refresh [
	"Bring every installed model up to date with its folder, as at startup: find its folder, then reload from it what changed outside Cormas, backing up the code in the image first. When my own folder is not found, change nothing: a drive that is not plugged in is no reason to forget models"

	self isFound ifFalse: [ ^ self ].
	installed copy do: [ :each | self refresh: each ]
]

{ #category : 'refreshing' }
CMWorkspace >> refresh: anInstalledModel [
	"Find the folder of the model, then reload from it what changed outside Cormas"

	(self findFolderOf: anInstalledModel) ifFalse: [ ^ self ].
	anInstalledModel isUpToDate ifFalse: [ self reload: anInstalledModel ].
	self registerWithIceberg: anInstalledModel
]

{ #category : 'refreshing' }
CMWorkspace >> refreshWithoutAsking [
	"Refresh while nobody can answer, as when the image starts: the models that need other libraries stay as they are. Return whether there are any, so that a later refresh asks about them"

	| isAnyLeft |
	isAnyLeft := false.
	[ self refresh ]
		on: CMLibrariesAsked
		do: [ :question |
				isAnyLeft := true.
				question resume: false ].
	^ isAnyLeft
]

{ #category : 'iceberg' }
CMWorkspace >> registerWithIceberg: anInstalledModel [
	"When the folder of the model is a git repository, register it with Iceberg so that git users can commit from the image, or go back to a branch from a read-only version. Iceberg only reads the folder: Cormas loads the code itself, from the files rather than from the last commit"

	(anInstalledModel folder / '.git') exists ifFalse: [ ^ self ].
	(self icebergRepositoriesAt: anInstalledModel folder) ifNotEmpty: [
		^ self ].
	(IceRepositoryCreator new
		 location: anInstalledModel folder;
		 subdirectory: 'src';
		 ensureProjectFile;
		 addLocalRepository) register
]

{ #category : 'refreshing' }
CMWorkspace >> reload: anInstalledModel [
	"Back up the code of the model as it is in the image, then reload it from its folder. The model is forgotten while it loads, so that loading is not saved back into its folder"

	self backUpCodeOf: anInstalledModel baselineName.
	installed removeKey: anInstalledModel baselineName.
	[ anInstalledModel reload ] ensure: [
			installed at: anInstalledModel baselineName put: anInstalledModel.
			self announceChange ]
]

{ #category : 'installing' }
CMWorkspace >> removeFromImage: anInstalledModel [
	"The code in the image is backed up first, so nothing is lost even if it differs from the folder or the folder is gone. The model is forgotten before its code is removed, so that the removal is not saved into its folder"

	self backUpCodeOf: anInstalledModel baselineName.
	installed removeKey: anInstalledModel baselineName.
	self forgetIcebergRepositoriesAt: anInstalledModel folder.
	anInstalledModel loadedPackages do: [ :each | each removeFromSystem ].
	Metacello new
		baseline: anInstalledModel baselineName;
		unregister.
	self announceChange
]

{ #category : 'installing' }
CMWorkspace >> removeLibrariesOf: anUninstalledModel [
	"Ask whether to remove the libraries that only this model used. Those with changes that are not committed stay, and the modeler is told"

	| removable edited |
	removable := anUninstalledModel librariesNamed:
		             (self loadedLibraries removableWith: anUninstalledModel).
	edited := self loadedLibraries editedWith: anUninstalledModel.
	(removable isEmpty or: [
			 CMLibraryRemovalAsked
				 signalFor: anUninstalledModel
				 libraries: removable ]) ifFalse: [ ^ self ].
	self loadedLibraries remove: removable keys.
	edited do: [ :each |
			self inform: each
				,
				' stays in the image, because it has changes that are not committed.' ]
]

{ #category : 'installing' }
CMWorkspace >> rename: aBaselineName to: aNewName [
	"Rename an installed model of Models: its baseline class and package, its cormas.json, and its folder when the folder has the old name and the new one is free. The other packages and classes keep their names. The model is forgotten while it is renamed, so that the renaming is not saved under its old name"

	| model |
	model := self installedModelNamed: aBaselineName.
	self checkCanRename: model to: aNewName.
	installed removeKey: aBaselineName.
	[ model renameBaselineTo: aNewName ] ensure: [
		installed at: model baselineName put: model ].
	Metacello new
		baseline: aBaselineName;
		unregister.
	(self metacelloFor: (CMModelFolder in: self at: model folder)) register.
	self renameFolderOf: model from: aBaselineName.
	self announceChange
]

{ #category : 'installing' }
CMWorkspace >> renameBaselineOf: anInstalledModel to: aClassName undoing: anUndoBlock [
	"The modeler renamed the baseline of the model, or its package, to aClassName from a Pharo tool. Undo it, then treat it as renaming the model. An example or a read-only version cannot be changed, so offer to make a copy first, as for any other change, and rename the copy. A model of Models is renamed when the modeler confirms"

	| folder newName |
	anUndoBlock value.
	(aClassName beginsWith: 'BaselineOf') ifFalse: [
			^ UIManager default inform:
				  'A baseline is named BaselineOf followed by the name of its model, so '
				  , aClassName , ' was renamed back to '
				  , anInstalledModel baselinePackageName ].
	newName := aClassName allButFirst: 'BaselineOf' size.
	folder := CMModelFolder in: self at: anInstalledModel folder.
	[
		folder isExample ifTrue: [ self copyEditedExample: anInstalledModel ].
		folder isReadOnlyVersion ifTrue: [
			self editOldVersion: anInstalledModel ] ]
		on: CMWorkspaceError
		do: [ ^ self ].
	((folder isExample or: [ folder isReadOnlyVersion ]) or: [
		 CMModelRenamed signalFor: anInstalledModel to: newName ]) ifFalse: [
		^ self ].
	[ self rename: anInstalledModel baselineName to: newName ]
		on: CMWorkspaceError
		do: [ :error | UIManager default inform: error messageText ]
]

{ #category : 'installing' }
CMWorkspace >> renameFolderOf: anInstalledModel from: anOldName [
	"Name the folder of the model after it, when the folder had its old name and the new name is free"

	| newFolder |
	anInstalledModel folder basename = anOldName ifFalse: [ ^ self ].
	newFolder := anInstalledModel folder parent / anInstalledModel baselineName.
	newFolder exists ifTrue: [ ^ self ].
	self forgetIcebergRepositoriesAt: anInstalledModel folder.
	CMWorkspaceError
		whileWritingIn: self modelsFolder
		do: [ anInstalledModel folder moveTo: newFolder ].
	anInstalledModel folder: newFolder.
	self registerWithIceberg: anInstalledModel
]

{ #category : 'private - git' }
CMWorkspace >> replace: aModelFolder with: aClone [
	"Back up the folder with everything in it, put the clone in its place and install it. When this fails, say where the backup is"

	| folder backup outgoing |
	folder := aModelFolder location.
	backup := self backUp: folder.
	outgoing := installed values select: [ :each | each folder = folder ].
	[
		outgoing do: [ :each | self removeFromImage: each ].
		self forgetIcebergRepositoriesAt: folder.
		self inTemporaryFolderOf: self modelsFolder do: [ :replaced |
				CMWorkspaceError
					whileWritingIn: self modelsFolder
					do: [ "moveTo: changes the reference that it moves"
							folder copy moveTo: replaced.
							aClone location moveTo: folder ] ].
		outgoing
			ifEmpty: [ self switchTo: aModelFolder ]
			ifNotEmpty: [ self install: aModelFolder inPlaceOf: outgoing first ] ]
		on: CMWorkspaceError
		do: [ :error |
				CMWorkspaceError signal:
					error messageText
					, '. The folder that was replaced is backed up in '
					, backup fullName ]
]

{ #category : 'refreshing' }
CMWorkspace >> restoreFolderOf: anInstalledModel [
	"Write the code of a model whose folder is gone, as it is in the image, into a new folder of Models named like the lost one, and use that folder from then on. Return it. Only the code comes back: the README, data, outputs and git history were in the lost folder"

	| restored |
	restored := self
		            newFolderNamed: anInstalledModel folder basename
		            in: self modelsFolder.
	CMWorkspaceError whileWritingIn: self modelsFolder do: [
			(restored / 'src') ensureCreateDirectory.
			(restored / 'data') ensureCreateDirectory.
			(restored / 'output') ensureCreateDirectory.
			CMModelTemplate writeProjectFilesTo: restored.
			(CMModelFolder in: self at: restored)
				writeMetadata:
					(Dictionary with: 'baseline' -> anInstalledModel baselineName);
				recordMadeWith: CMVersion current.
			anInstalledModel writePackagesTo: restored / 'src' ].
	anInstalledModel restoredIn: restored.
	self registerWithIceberg: anInstalledModel.
	self announceChange.
	^ CMModelFolder in: self at: restored
]

{ #category : 'saving' }
CMWorkspace >> saveClassNamed: aClassName inPackageNamed: aPackageName [
	"Write what a package defines on a class, as it is in the image, into the folder of the installed model the package belongs to. A package of no installed model is not saved anywhere"

	installed
		detect: [ :each | each ownsPackageNamed: aPackageName ]
		ifFound: [ :model |
			model saveClassNamed: aClassName inPackageNamed: aPackageName ]
]

{ #category : 'saving' }
CMWorkspace >> savePackageNamed: aPackageName [
	"Write a package, as it is in the image, into the folder of the installed model it belongs to. A package of no installed model is not saved anywhere"

	installed
		detect: [ :each | each ownsPackageNamed: aPackageName ]
		ifFound: [ :model | model savePackageNamed: aPackageName ]
]

{ #category : 'initialization' }
CMWorkspace >> setLocation: aFileReference [

	location := aFileReference
]

{ #category : 'versions' }
CMWorkspace >> switchTo: aModelFolder [
	"Install the model of aModelFolder in place of the model installed with the same baseline, if any, which is uninstalled after its code is backed up. When this fails, install again the one that was there"

	| model previous |
	(self isInstalled: aModelFolder baselineName) ifFalse: [
		^ self install: aModelFolder ].
	model := self installedModelNamed: aModelFolder baselineName.
	previous := CMModelFolder in: self at: model folder.
	self removeFromImage: model.
	[ self install: aModelFolder inPlaceOf: model ]
		on: CMWorkspaceError
		do: [ :error |
				previous isModel ifTrue: [ self install: previous ].
				error pass ]
]

{ #category : 'private' }
CMWorkspace >> tellIfCormasIsDeclaredBy: anInstalledModel [

	(anInstalledModel dependencyNames includes: 'Cormas') ifTrue: [
			self inform: anInstalledModel baselineName
				,
				' declares Cormas as a dependency. Models should not do this: it is ignored, and the model uses the Cormas of this image, '
				, CMVersion current printString , '.' ]
]

{ #category : 'installing' }
CMWorkspace >> uninstall: aBaselineName [
	"Remove the code of an installed model from the image and forget its folder, which is left untouched. Then ask whether to remove the libraries that only this model used"

	| model |
	model := self installedModelNamed: aBaselineName.
	self removeFromImage: model.
	self removeLibrariesOf: model
]

{ #category : 'installing' }
CMWorkspace >> uninstallAll [
	"Uninstall every installed model. Raise a CMWorkspaceError, uninstalling nothing, while a model is not saved"

	installed do: [ :each |
			each isSaved ifFalse: [
					CMWorkspaceError signal:
						each baselineName , ' is not saved: ' , each problem ] ].
	installed keys do: [ :each | self uninstall: each ]
]

{ #category : 'examples' }
CMWorkspace >> update: anExample [
	"Bring the folder of anExample to the version the catalog offers, or to the latest commit of its branch when the catalog does not list it. An example whose version the modeler chose stays at it"

	anExample chosenVersion ifNotNil: [ ^ self ].
	self bring: anExample to: (self catalogVersionOf: anExample)
]

{ #category : 'examples' }
CMWorkspace >> updateCatalog [
	"Download the catalog of example models, and tell the tools that show me"

	self catalog update.
	self announceChange
]

{ #category : 'examples' }
CMWorkspace >> updateExamples [
	"Reset every downloaded example to the latest version of its library repository, then reload the installed ones from their folders. Files of the library edited by hand in an example are backed up first. Files added by hand, such as outputs, are kept"

	(self folders select: [ :each |
		 each isExample and: [ (each location / '.git') isDirectory ] ])
		do: [ :each | self update: each ].
	self refresh.
	self announceChange
]

{ #category : 'private - git' }
CMWorkspace >> versionNameOf: aClone of: aGitUrl [
	"Return what to call the version of the clone: as aGitUrl names it, or the default branch"

	aGitUrl version ifNotEmpty: [ :version | ^ version ].
	^ aClone isReadOnlyVersion
		  ifTrue: [ aClone versionName ]
		  ifFalse: [ aClone branchName ]
]

{ #category : 'private' }
CMWorkspace >> zip: aFolder to: aZipFile [
	"Write a zip holding aFolder itself with everything in it, so that unzipping it gives the folder back"

	ZipArchive new
		addTree: aFolder relativeTo: aFolder parent match: [ :each | true ];
		writeToFile: aZipFile
]
