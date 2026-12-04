"
I am a workspace that records which models are installed without loading any code, which would make the tests slow.

`failToInstall:` gives the name of the folder whose installation fails.
"
Class {
	#name : 'CMWorkspaceMock',
	#superclass : 'CMWorkspace',
	#instVars : [
		'failing'
	],
	#category : 'Cormas-Workspace-Tests',
	#package : 'Cormas-Workspace-Tests'
}

{ #category : 'accessing' }
CMWorkspaceMock >> failToInstall: aFolderName [

	failing := aFolderName
]

{ #category : 'installing' }
CMWorkspaceMock >> install: aModelFolder replacing: libraryNames [

	aModelFolder name = failing ifTrue: [
		CMWorkspaceError signal: 'It could not be installed' ].
	installed at: aModelFolder baselineName put: (CMInstalledModel
			 in: self
			 baselineName: aModelFolder baselineName
			 folder: aModelFolder location)
]

{ #category : 'installing' }
CMWorkspaceMock >> removeFromImage: anInstalledModel [

	installed removeKey: anInstalledModel baselineName
]
