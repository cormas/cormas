"
I let a presenter show all the charts of a model or of an entity in one Charts tab of its notebook, and open copies of that tab in windows.

## Responsibility:

- Add the Charts tab, unless there is no chart or only the last step of the simulation is recorded.
- Open and close copies of the charts in windows of their own, so that several charts can be seen at the same time.
- Draw the shown charts again after a displayed step, in the UI process.

## Collaborators:

- `CMChartsPresenter` is the content of the tab and of each window. I am its host.
- My users, `CMSimulationRunnerPresenter` and `CMEntityInspectorPresenter`, send `initializeCharts` when they are initialized, and give me their `notebook` and their `simulation`.

## Public API and Key Messages

- `addChartsPageFor:` adds the tab with the charts of a model or of an entity.
- `duplicateCharts:` opens a copy of the charts in a window, and `closeChartsInWindows` closes all the copies.
- `updateShownCharts` draws again the charts that are displayed.

```smalltalk
inspector addChartsPageFor: aCow.
inspector duplicateCharts: inspector chartsPresenter
```

## Internal Representation

- `chartsPresenter`: the charts in the tab, and `chartsPage`: the tab. Both are nil when there is no tab.
- `chartsInWindows`: the copies in windows.
"
Trait {
	#name : 'TCMChartsHost',
	#instVars : [
		'chartsPresenter',
		'chartsPage',
		'chartsInWindows'
	],
	#category : 'Cormas-UI-Simulation',
	#package : 'Cormas-UI',
	#tag : 'Simulation'
}

{ #category : 'hosting charts' }
TCMChartsHost >> addChartsPageFor: aModelOrAnEntity [
	"Add a tab that shows the charts of aModelOrAnEntity, unless it has none or only the last step is recorded"

	| selectors |
	chartsPresenter := nil.
	chartsPage := nil.
	selectors := aModelOrAnEntity class chartSelectors.
	(self simulation recordsLastStepOnly or: [ selectors isEmpty ])
		ifTrue: [ ^ self ].
	chartsPresenter := (self instantiate: CMChartsPresenter)
		                   host: self
		                   subject: aModelOrAnEntity
		                   chart: selectors first;
		                   yourself.
	chartsPage := SpNotebookPage
		              title: 'Charts'
		              provider: [ chartsPresenter ].
	self notebook addPage: chartsPage
]

{ #category : 'accessing' }
TCMChartsHost >> chartsInWindows [

	^ chartsInWindows
]

{ #category : 'accessing' }
TCMChartsHost >> chartsPresenter [

	^ chartsPresenter
]

{ #category : 'hosting charts' }
TCMChartsHost >> closeCharts: aChartsPresenter [
	"The window of aChartsPresenter, a copy of the Charts tab, was closed"

	chartsInWindows remove: aChartsPresenter ifAbsent: [ ]
]

{ #category : 'hosting charts' }
TCMChartsHost >> closeChartsInWindows [

	chartsInWindows copy do: [ :each |
			chartsInWindows remove: each.
			each window close ]
]

{ #category : 'hosting charts' }
TCMChartsHost >> duplicateCharts: aChartsPresenter [
	"Open a copy of aChartsPresenter in a window of its own, showing the same chart, so that another chart can be chosen in each. Return the copy"

	| copy |
	copy := aChartsPresenter copyFor: self.
	chartsInWindows add: copy.
	copy openInWindow.
	^ copy
]

{ #category : 'initialization' }
TCMChartsHost >> initializeCharts [

	chartsInWindows := OrderedCollection new
]

{ #category : 'accessing' }
TCMChartsHost >> notebook [

	^ self explicitRequirement
]

{ #category : 'accessing' }
TCMChartsHost >> simulation [

	^ self explicitRequirement
]

{ #category : 'updating' }
TCMChartsHost >> updateInInterface: aBlock [
	"Run aBlock in the UI process, since Spec and Morphic widgets may only change there. From the simulation's process, wait until it is done, or until I am no longer displayed"

	| done |
	Processor activeProcess == UIManager default uiProcess ifTrue: [
		^ aBlock value ].
	done := Semaphore new.
	self application defer: [ [ aBlock value ] ensure: [ done signal ] ].
	[ done waitTimeoutMilliseconds: 200 ] whileTrue: [
		self isDisplayed ifFalse: [ ^ self ] ]
]

{ #category : 'updating' }
TCMChartsHost >> updateShownCharts [
	"Draw again the charts in windows, and those of the Charts tab when it is selected. A tab that is not selected is not displayed, so it is not updated"

	(chartsPage isNotNil and: [ self notebook selectedPage == chartsPage ])
		ifTrue: [ chartsPresenter updateDiagram ].
	chartsInWindows do: [ :each | each updateDiagram ]
]
