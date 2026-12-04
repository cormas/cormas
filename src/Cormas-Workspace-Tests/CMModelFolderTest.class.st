"
I test `CMModelFolder` and how `CMWorkspace` lists the folders in `Models` and `Examples`: which folders are models, what their `cormas.json` says, and the folders that are not models.

I work in a memory file system, so I never touch the disk.
"
Class {
	#name : 'CMModelFolderTest',
	#superclass : 'TestCase',
	#instVars : [
		'workspace'
	],
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'tests' }
CMModelFolderTest >> catalogFor: aVersionString [
	"Return a catalog of a Cormas of version aVersionString, that lists nothing"

	^ CMCatalogMock
		  in: workspace catalogFolder
		  for: (CMVersion fromString: aVersionString)
]

{ #category : 'helpers' }
CMModelFolderTest >> folderNamed: aString [

	^ CMModelFolder in: workspace at: workspace modelsFolder / aString
]

{ #category : 'helpers' }
CMModelFolderTest >> folderNamed: aString in: aFolder withCormasJson: aJsonString [

	| folder |
	folder := aFolder / aString.
	folder ensureCreateDirectory.
	folder / 'cormas.json' writeStreamDo: [ :stream |
		stream nextPutAll: aJsonString ].
	^ folder
]

{ #category : 'helpers' }
CMModelFolderTest >> folderNamed: aString withCormasJson: aJsonString [

	^ self
		  folderNamed: aString
		  in: workspace modelsFolder
		  withCormasJson: aJsonString
]

{ #category : 'helpers' }
CMModelFolderTest >> forestIn: aFolder withHead: aString [
	"Make the model Forest in aFolder, with a git repository whose HEAD is aString"

	| folder |
	folder := self
		          folderNamed: 'Forest'
		          in: aFolder
		          withCormasJson: '{ "baseline": "Forest" }'.
	(folder / '.git') ensureCreateDirectory.
	folder / '.git' / 'HEAD' writeStreamDo: [ :stream |
			stream
				nextPutAll: aString;
				lf ].
	^ CMModelFolder in: workspace at: folder
]

{ #category : 'running' }
CMModelFolderTest >> setUp [

	super setUp.
	workspace := CMWorkspace createAt: FileSystem memory / 'Cormas'
]

{ #category : 'tests' }
CMModelFolderTest >> testBaselineNameAndSummaryComeFromCormasJson [

	| folder |
	self
		folderNamed: 'Forest 2026'
		withCormasJson:
		'{ "baseline": "Forest", "summary": "Trees grow and burn" }'.
	folder := self folderNamed: 'Forest 2026'.
	self assert: folder baselineName equals: 'Forest'.
	self assert: folder summary equals: 'Trees grow and burn'.
	self assert: folder name equals: 'Forest 2026'
]

{ #category : 'tests' }
CMModelFolderTest >> testCormasJsonThatIsNotAnObjectRaisesAnError [

	self folderNamed: 'Forest' withCormasJson: '[ "Forest" ]'.
	self
		should: [ (self folderNamed: 'Forest') baselineName ]
		raise: CMWorkspaceError
]

{ #category : 'tests' }
CMModelFolderTest >> testCormasJsonThatIsNotJsonRaisesAnError [

	self folderNamed: 'Forest' withCormasJson: 'baseline: Forest'.
	self
		should: [ (self folderNamed: 'Forest') baselineName ]
		raise: CMWorkspaceError
]

{ #category : 'tests' }
CMModelFolderTest >> testCormasJsonWithoutBaselineRaisesAnError [

	self folderNamed: 'Forest' withCormasJson: '{ "summary": "Trees" }'.
	self
		should: [ (self folderNamed: 'Forest') baselineName ]
		raise: CMWorkspaceError
]

{ #category : 'tests' }
CMModelFolderTest >> testExampleAtACommitIsNotAReadOnlyVersion [
	"Examples have their own rule: the catalog chooses their version"

	self deny: (self
			 forestIn: workspace examplesFolder
			 withHead: '35a5ea5957e1378f7afe9ebab39a6f33d871b901')
			isReadOnlyVersion
]

{ #category : 'tests' }
CMModelFolderTest >> testFolderWithCormasJsonIsAModel [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	(workspace modelsFolder / 'Untitled folder') ensureCreateDirectory.
	self assert: (self folderNamed: 'Forest') isModel.
	self deny: (self folderNamed: 'Untitled folder') isModel
]

{ #category : 'tests' }
CMModelFolderTest >> testFolderWithoutGitHasNoVersions [

	| folder |
	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	folder := self folderNamed: 'Forest'.
	self assert: folder tags isEmpty.
	self assert: folder chosenVersion isNil.
	self deny: folder isReadOnlyVersion
]

{ #category : 'tests' }
CMModelFolderTest >> testFoldersAreTheFoldersInModelsAndExamples [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	(workspace modelsFolder / 'Untitled folder') ensureCreateDirectory.
	self
		folderNamed: 'Firefighters'
		in: workspace examplesFolder
		withCormasJson: '{ "baseline": "Firefighters" }'.
	self
		assert: (workspace folders collect: [ :each | each name ]) asSet
		equals: #( 'Forest' 'Untitled folder' 'Firefighters' ) asSet
]

{ #category : 'tests' }
CMModelFolderTest >> testFoldersDoNotIncludeFoldersInsideModels [

	self
		folderNamed: 'data'
		in: workspace modelsFolder / 'Forest'
		withCormasJson: '{ "baseline": "Data" }'.
	self
		assert: (workspace folders collect: [ :each | each name ]) asArray
		equals: #( 'Forest' )
]

{ #category : 'tests' }
CMModelFolderTest >> testFoldersIgnoreFilesAndHiddenFolders [

	workspace modelsFolder / 'notes.txt' writeStreamDo: [ :stream |
		stream nextPutAll: 'notes' ].
	(workspace modelsFolder / '.Trash') ensureCreateDirectory.
	self assert: workspace folders isEmpty
]

{ #category : 'tests' }
CMModelFolderTest >> testFoldersWithoutExamplesFolder [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self deny: workspace examplesFolder exists.
	self assert: workspace folders size equals: 1
]

{ #category : 'tests' }
CMModelFolderTest >> testIsExample [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self
		folderNamed: 'Firefighters'
		in: workspace examplesFolder
		withCormasJson: '{ "baseline": "Firefighters" }'.
	self
		assert:
			((workspace folders select: [ :each | each isExample ]) collect: [
				 :each | each name ]) asArray
		equals: #( 'Firefighters' )
]

{ #category : 'tests' }
CMModelFolderTest >> testIsMadeWithAnotherMajor [

	| folder |
	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.2" }'.
	folder := self folderNamed: 'Forest'.
	self assert:
		(folder isMadeWithAnotherMajorThan: (CMVersion fromString: '2.0.0')).
	self assert:
		(folder isMadeWithAnotherMajorThan: (CMVersion fromString: '0.9.0')).
	self deny: (folder isMadeWithAnotherMajorThan:
			 (CMVersion fromString: '1.0.0-dev'))
]

{ #category : 'tests' }
CMModelFolderTest >> testMadeWithComesFromCormasJson [

	| madeWith |
	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.2-dev" }'.
	madeWith := (self folderNamed: 'Forest') madeWith.
	self assert: madeWith major equals: 1.
	self assert: madeWith minor equals: 2.
	self assert: madeWith isDev
]

{ #category : 'tests' }
CMModelFolderTest >> testMadeWithIsNilWhenCormasJsonHasNone [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self assert: (self folderNamed: 'Forest') madeWith isNil
]

{ #category : 'tests' }
CMModelFolderTest >> testMadeWithThatIsNotAVersionRaisesAnError [

	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "recent" }'.
	self
		should: [ (self folderNamed: 'Forest') madeWith ]
		raise: CMWorkspaceError
]

{ #category : 'tests' }
CMModelFolderTest >> testModelAtACommitIsReadOnly [

	self assert: (self
			 forestIn: workspace modelsFolder
			 withHead: '35a5ea5957e1378f7afe9ebab39a6f33d871b901')
			isReadOnlyVersion
]

{ #category : 'tests' }
CMModelFolderTest >> testModelMadeWithANewerMinorOrAnotherMajorIsNotChecked [

	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.1" }'.
	self deny:
		((self folderNamed: 'Forest') isCheckedBy:
			 (self catalogFor: '1.0.0')).
	self deny:
		((self folderNamed: 'Forest') isCheckedBy:
			 (self catalogFor: '2.0.0'))
]

{ #category : 'tests' }
CMModelFolderTest >> testModelMadeWithTheSameMajorAndNoNewerMinorIsChecked [

	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.1" }'.
	self assert:
		((self folderNamed: 'Forest') isCheckedBy:
			 (self catalogFor: '1.1.0')).
	self assert: ((self folderNamed: 'Forest') isCheckedBy:
			 (self catalogFor: '1.2.0-dev'))
]

{ #category : 'tests' }
CMModelFolderTest >> testModelOnABranchIsNotReadOnly [

	self deny: (self
			 forestIn: workspace modelsFolder
			 withHead: 'ref: refs/heads/main') isReadOnlyVersion
]

{ #category : 'tests' }
CMModelFolderTest >> testModelOneLevelDown [

	self
		folderNamed: 'Forest'
		in: workspace modelsFolder / 'Forest'
		withCormasJson: '{ "baseline": "Forest" }'.
	self deny: (self folderNamed: 'Forest') isModel.
	self assert: (self folderNamed: 'Forest') hasModelOneLevelDown
]

{ #category : 'tests' }
CMModelFolderTest >> testModelSwitchedToABranchIsNotReadOnlyAnyMore [
	"As with git checkout in Terminal"

	| forest head |
	forest := self
		          forestIn: workspace modelsFolder
		          withHead: '35a5ea5957e1378f7afe9ebab39a6f33d871b901'.
	self assert: forest isReadOnlyVersion.
	head := forest location / '.git' / 'HEAD'.
	head ensureDelete.
	head writeStreamDo: [ :stream |
			stream
				nextPutAll: 'ref: refs/heads/main';
				lf ].
	self deny: forest isReadOnlyVersion
]

{ #category : 'tests' }
CMModelFolderTest >> testModelThatDoesNotSayWhatItIsMadeWithIsNotChecked [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self deny:
		((self folderNamed: 'Forest') isCheckedBy:
			 (self catalogFor: '1.0.0'))
]

{ #category : 'tests' }
CMModelFolderTest >> testModelThatDoesNotSayWhatItIsMadeWithIsNotMadeWithAnotherMajor [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self deny: ((self folderNamed: 'Forest') isMadeWithAnotherMajorThan:
			 (CMVersion fromString: '1.0.0'))
]

{ #category : 'tests' }
CMModelFolderTest >> testNoModelOneLevelDownInAModel [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self
		folderNamed: 'src'
		in: workspace modelsFolder / 'Forest'
		withCormasJson: '{ "baseline": "Other" }'.
	self deny: (self folderNamed: 'Forest') hasModelOneLevelDown
]

{ #category : 'tests' }
CMModelFolderTest >> testNoModelOneLevelDownWhenTheInnerFolderIsNotAlone [

	self
		folderNamed: 'Forest'
		in: workspace modelsFolder / 'Downloads'
		withCormasJson: '{ "baseline": "Forest" }'.
	(workspace modelsFolder / 'Downloads' / 'Other')
		ensureCreateDirectory.
	self deny: (self folderNamed: 'Downloads') hasModelOneLevelDown
]

{ #category : 'tests' }
CMModelFolderTest >> testRecordMadeWithInAnotherMajorReplacesIt [

	| folder |
	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.0" }'.
	folder := self folderNamed: 'Forest'.
	folder recordMadeWith: (CMVersion fromString: '2.0.0').
	self assert: folder madeWith printString equals: '2.0.0'
]

{ #category : 'tests' }
CMModelFolderTest >> testRecordMadeWithInTheSameMajorReplacesIt [

	| folder |
	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.0-dev" }'.
	folder := self folderNamed: 'Forest'.
	folder recordMadeWith: (CMVersion fromString: '1.2.0').
	self assert: folder madeWith printString equals: '1.2.0'
]

{ #category : 'tests' }
CMModelFolderTest >> testRecordMadeWithKeepsTheOtherFields [

	| folder |
	self
		folderNamed: 'Forest'
		withCormasJson:
		'{ "license": "MIT", "summary": "Trees", "baseline": "Forest", "cormas": "1.0" }'.
	folder := self folderNamed: 'Forest'.
	folder recordMadeWith: (CMVersion fromString: '1.1.0').
	self assert: folder baselineName equals: 'Forest'.
	self assert: folder summary equals: 'Trees'.
	self assert: (folder metadata at: 'license') equals: 'MIT'
]

{ #category : 'tests' }
CMModelFolderTest >> testRecordMadeWithWhenNoneIsRecorded [

	| folder |
	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	folder := self folderNamed: 'Forest'.
	folder recordMadeWith: (CMVersion fromString: '2.1.0').
	self assert: folder madeWith printString equals: '2.1.0'
]

{ #category : 'tests' }
CMModelFolderTest >> testSummaryIsEmptyWhenCormasJsonHasNone [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self assert: (self folderNamed: 'Forest') summary equals: ''
]

{ #category : 'tests' }
CMModelFolderTest >> testWarningSaysWhatTheModelIsMadeWith [

	self
		folderNamed: 'Forest'
		withCormasJson: '{ "baseline": "Forest", "cormas": "1.2" }'.
	self
		assert:
		((self folderNamed: 'Forest') warningFrom:
			 (self catalogFor: '1.0.0'))
		equals:
		'Forest was made with Cormas 1.2 and has not been checked with Cormas 1.0. It may not work.'
]

{ #category : 'tests' }
CMModelFolderTest >> testWarningWhenTheModelDoesNotSayWhatItIsMadeWith [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	self
		assert: ((self folderNamed: 'Forest') warningFrom:
				 (self catalogFor: '1.0.0-dev'))
		equals:
		'Forest does not say which Cormas it was made with, and has not been checked with Cormas 1.0-dev. It may not work.'
]
