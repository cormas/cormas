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
CMModelFolderTest >> testCormasJsonWithoutBaselineRaisesAnError [

	self folderNamed: 'Forest' withCormasJson: '{ "summary": "Trees" }'.
	self
		should: [ (self folderNamed: 'Forest') baselineName ]
		raise: CMWorkspaceError
]

{ #category : 'tests' }
CMModelFolderTest >> testFolderWithCormasJsonIsAModel [

	self folderNamed: 'Forest' withCormasJson: '{ "baseline": "Forest" }'.
	(workspace modelsFolder / 'Untitled folder') ensureCreateDirectory.
	self assert: (self folderNamed: 'Forest') isModel.
	self deny: (self folderNamed: 'Untitled folder') isModel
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
