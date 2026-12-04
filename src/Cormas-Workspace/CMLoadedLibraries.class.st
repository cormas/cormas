"
I know the libraries that Cormas loaded into the image for the models of a workspace. They are the only ones that it may remove or replace.

## Responsibility:

- I remember the packages of each library that Cormas loaded. A library that was in the image before is none of them.
- I find the libraries that only one model uses, and among them those that can go: nothing else in the image needs them, and they have no change that is not committed.
- I remove libraries from the image. Their clones stay on the computer.

## Collaborators:

- `CMWorkspace` tells me which models use a library, and asks me what can go when a model is uninstalled or replaced.
- `CMModelLoader` tells me what it loaded.
- `Metacello` knows the projects of the image. The baseline of each says what it needs.
- `Monticello` knows which packages were changed.

## Public API and Key Messages

- `CMLoadedLibraries in: aWorkspace` creates an instance.
- `removableWith: anInstalledModel` returns the names of the libraries that only this model needs and that can go.
- `editedWith: anInstalledModel` returns the names of those that only this model uses, but that stay because of their changes.
- `remove: names` removes libraries from the image.

```smalltalk
CMWorkspace current loadedLibraries removableWith: model ""#('DataFrame')""
```

## Internal Representation

- `packages` maps the name of each library to the names of its packages that Cormas loaded, with its baseline.
"
Class {
	#name : 'CMLoadedLibraries',
	#superclass : 'Object',
	#instVars : [
		'workspace',
		'packages'
	],
	#category : 'Cormas-Workspace',
	#package : 'Cormas-Workspace'
}

{ #category : 'instance creation' }
CMLoadedLibraries class >> in: aWorkspace [

	^ self new
		  setWorkspace: aWorkspace;
		  yourself
]

{ #category : 'baselines' }
CMLoadedLibraries class >> namesOfProjectsDeclaredBy: aProjectName [
	"A baseline may declare the same project several times, under names of its choice: the name of its class says which one it is"

	^ (self projectsDeclaredBy: aProjectName) collect: [ :each |
		  MetacelloScriptEngine baseNameOf: each className ]
]

{ #category : 'baselines' }
CMLoadedLibraries class >> projectsDeclaredBy: aProjectName [
	"Return what the baseline of a project declares about each project it needs, or nothing when that baseline is not in the image"

	^ (self environment
		   at: ('BaselineOf' , aProjectName) asSymbol
		   ifAbsent: [ ^ #(  ) ]) project version projects
]

{ #category : 'accessing' }
CMLoadedLibraries >> add: aLibraryName packages: packageNames [
	"Remember that Cormas loaded these packages of the library, besides those it loaded before"

	(packages at: aLibraryName ifAbsentPut: [ Set new ]) addAll:
		packageNames
]

{ #category : 'removing' }
CMLoadedLibraries >> editedWith: anInstalledModel [
	"Return the names of the libraries that only this model uses, but that stay because of their changes"

	^ (self usedOnlyBy: anInstalledModel) select: [ :each |
		  self isEdited: each ]
]

{ #category : 'testing' }
CMLoadedLibraries >> includes: aLibraryName [
	"Answer whether Cormas loaded the library. Without its baseline, which says what it needs, Cormas leaves it alone"

	^ (packages includesKey: aLibraryName) and: [
		  self packageOrganizer hasPackage: 'BaselineOf' , aLibraryName ]
]

{ #category : 'testing' }
CMLoadedLibraries >> isEdited: aLibraryName [
	"Answer whether the library has changes that are not committed"

	^ (self packagesOf: aLibraryName) anySatisfy: [ :each |
		  each mcWorkingCopy modified ]
]

{ #category : 'accessing' }
CMLoadedLibraries >> packagesOf: aLibraryName [
	"Return the packages of the library that are in the image. Somebody may have removed others by hand"

	^ (packages at: aLibraryName)
		  select: [ :each | self packageOrganizer hasPackage: each ]
		  thenCollect: [ :each | self packageOrganizer packageNamed: each ]
]

{ #category : 'removing' }
CMLoadedLibraries >> removableWith: anInstalledModel [
	"Return the names of the libraries that nothing needs without this model, and that have no change to lose"

	^ self
		  withoutThoseNeededElsewhere:
			  ((self usedOnlyBy: anInstalledModel) reject: [ :each |
				   self isEdited: each ])
		  ignoring: anInstalledModel baselineName
]

{ #category : 'removing' }
CMLoadedLibraries >> remove: names [
	"Remove the libraries from the image, and have Metacello forget them"

	names do: [ :each |
			(self packagesOf: each) do: [ :package | package removeFromSystem ].
			Metacello new
				baseline: each;
				unregister.
			packages removeKey: each ]
]

{ #category : 'removing' }
CMLoadedLibraries >> removePackagesOf: aLibraryName except: packageNames [
	"Remove from the image what the library does not have any more, now that another version of it is loaded"

	(self packagesOf: aLibraryName) do: [ :each |
		(packageNames includes: each name) ifFalse: [ each removeFromSystem ] ].
	packages at: aLibraryName put: packageNames asSet
]

{ #category : 'initialization' }
CMLoadedLibraries >> setWorkspace: aWorkspace [

	workspace := aWorkspace.
	packages := Dictionary new
]

{ #category : 'removing' }
CMLoadedLibraries >> usedOnlyBy: anInstalledModel [
	"The model may be uninstalled already"

	^ anInstalledModel libraries keys select: [ :each |
			  (self includes: each) and: [
					  (workspace modelsUsing: each) allSatisfy: [ :user |
						  user == anInstalledModel ] ] ]
]

{ #category : 'removing' }
CMLoadedLibraries >> withoutThoseNeededElsewhere: names ignoring: aProjectName [
	"Leave out what a project that stays in the image needs. What is left out stays too, with what it needs, so look again until nothing more is left out"

	| staying needed removable |
	staying := (MetacelloProjectRegistration registry baselineProjectSpecs
		            collect: [ :each |
			            MetacelloScriptEngine baseNameOf: each className ])
		           reject: [ :each |
			           each = aProjectName or: [ names includes: each ] ].
	needed := staying flatCollect: [ :each |
		          self class namesOfProjectsDeclaredBy: each ].
	removable := names reject: [ :each | needed includes: each ].
	^ removable size = names size
		  ifTrue: [ names ]
		  ifFalse: [
			  self
				  withoutThoseNeededElsewhere: removable
				  ignoring: aProjectName ]
]
