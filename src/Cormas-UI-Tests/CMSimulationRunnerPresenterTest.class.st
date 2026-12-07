"
I check that a simulation runner shows any number of views of the same simulation, in tabs or in windows of their own, each with its own choices.
"
Class {
	#name : 'CMSimulationRunnerPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'runner',
		'windows'
	],
	#category : 'Cormas-UI-Tests',
	#package : 'Cormas-UI-Tests'
}

{ #category : 'helpers' }
CMSimulationRunnerPresenterTest >> charts [
	^ runner chartsPresenter
]

{ #category : 'private' }
CMSimulationRunnerPresenterTest >> pageTitles [

	^ (runner notebook pages collect: [ :each | each title ]) asArray
]

{ #category : 'running' }
CMSimulationRunnerPresenterTest >> setUp [

	| simulation application |
	super setUp.
	simulation := (CMSimulation for: CMMockModel new)
		              randomSeed: 41;
		              activeInitSelector: #initFixed;
		              activeControlSelector: #step;
		              initializeSimulation;
		              yourself.
	application := CMSimulationApplication new.
	application simulation: simulation.
	application cormasModel: simulation cormasModel.
	runner := application newPresenter: CMSimulationRunnerPresenter.
	windows := OrderedCollection new
]

{ #category : 'running' }
CMSimulationRunnerPresenterTest >> skipWithoutARealInterface [
	"Skip the test when the interface runs deferred blocks at once, as UIManager does when there is no UI, such as on the continuous integration of Pharo 14. Selecting a page while the notebook announces the selection of another one is ignored, so the runner defers it"

	| ran |
	ran := false.
	runner application defer: [ ran := true ].
	ran ifTrue: [
		self skip: 'The interface runs deferred blocks at once' ]
]

{ #category : 'running' }
CMSimulationRunnerPresenterTest >> tearDown [

	runner closeAllViews.
	windows do: [ :each | each close ].
	super tearDown
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testADuplicateOfTheChartsTabOpensInAWindowShowingTheSameChart [
	| duplicate |
	self charts show: #chartCells.
	self charts shownChart hiddenSeries add: 'numberOfDeadCells'.
	duplicate := runner duplicateCharts: self charts.
	windows add: duplicate window.
	self assert: duplicate isInWindow.
	self assert: duplicate shownChart title equals: 'Cells'.
	self assert: (duplicate shownChart hiddenSeries includes: 'numberOfDeadCells').
	self assert: (self pageTitles includes: 'Charts').
	self assert: self charts shownChart title equals: 'Cells'
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testAModelWithoutProbesOrChartsHasNeitherDataNorChartsTab [

	| simulation application otherRunner |
	simulation := (CMSimulation for: CMMockModelWithoutData new)
		              activeInitSelector: #initGrid;
		              activeControlSelector: #step;
		              initializeSimulation;
		              yourself.
	application := CMSimulationApplication new.
	application simulation: simulation.
	application cormasModel: simulation cormasModel.
	otherRunner := application newPresenter: CMSimulationRunnerPresenter.
	self
		assert:
		(otherRunner notebook pages collect: [ :each | each title ]) asArray
		equals: #( 'Inspector' 'Space' '' )
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testANewSimulationClosesItsViewsAndShowsANewOne [

	| view |
	view := runner views first.
	view observer perspective hide: CMMockCow.
	runner newView.
	runner moveToWindow: runner views last.
	windows add: runner views last detachedWindow.
	runner initializeNotebookPages.
	self assert: runner views size equals: 1.
	self deny: runner views first isInWindow.
	self deny: runner views first observer isModified.
	self assert:
		(runner views first observer perspective isVisible: CMMockCow)
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testANewSimulationShowsThePerspectiveNamedByItsInitMethod [

	runner simulation
		activeInitSelector: #initFixedWithHiddenCows;
		initializeSimulation.
	runner initializeNotebookPages.
	self
		assert: runner views first observer original name
		equals: 'Hidden cows'.
	self deny:
		(runner views first observer perspective isVisible: CMMockCow).
	self assert: runner views first title equals: 'Space — Hidden cows'
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testAViewMovedBackToTheTabsClosesItsWindow [

	| moved window back |
	moved := runner moveToWindow: runner views first.
	window := moved detachedWindow.
	windows add: window.
	back := runner moveToTabs: moved.
	self deny: back isInWindow.
	self assert: window isClosed.
	self assert: runner views size equals: 1
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testAViewMovedToAWindowKeepsItsChoices [

	| view moved |
	view := runner views first.
	view observer perspective hide: CMMockCow.
	moved := runner moveToWindow: view.
	windows add: moved detachedWindow.
	self assert: moved isInWindow.
	self deny: (moved observer perspective isVisible: CMMockCow).
	self assert: runner views size equals: 1
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testChoosingAChartDrawsItWithTheLatestData [
	| canvas |
	canvas := self charts shownChart chartView canvas.
	self charts show: #chartCells.
	runner simulation runStep.
	self charts show: #chartAliveCells.
	self deny: self charts shownChart chartView canvas identicalTo: canvas
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testChoosingAPerspectiveInAViewShowsIt [

	| view |
	view := runner views first.
	view perspectiveDropList selectIndex: 2.
	self deny: (view observer perspective isVisible: CMMockCow).
	self deny:
		(view aspects rows detect: [ :each | each entityClass = CMMockCow ])
			visibilityCheckBox state.
	self deny: view observer isModified
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testClosingAllViewsClosesTheirWindows [

	| moved |
	moved := runner moveToWindow: runner views first.
	windows add: moved detachedWindow.
	runner closeAllViews.
	self assert: moved detachedWindow isClosed.
	self assertEmpty: runner views
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testClosingTheTabOfAViewClosesTheView [

	runner newView.
	(runner notebook pages detect: [ :each | each title = 'Space' ])
		removeFromNotebook.
	self
		assert: (runner views collect: [ :each | each title ]) asArray
		equals: #( 'Space (2)' )
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testInspectingAnEntityInASpaceOpensItsCormasInspector [

	| view cow before inspector |
	view := runner views first.
	cow := (view cormasModel entitiesOfClass: CMMockCow) first.
	before := CMEntityInspectorPresenter allInstances.
	(((view spaceBuilder contextMenuFor: cow) menuGroups flatCollect: [
		  :each | each menuItems ]) detect: [ :each | each name = 'Inspect' ])
		performMenuActionWith: nil.
	inspector := (CMEntityInspectorPresenter allInstances
		              copyWithoutAll: before) detect: [ :each |
		             each entity == cow ].
	windows add: inspector window.
	self assert: inspector isDisplayed
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testResetInAViewGoesBackToItsPerspective [

	| view |
	view := runner newViewWith: #perspectiveHiddenCows.
	self deny: view resetButton isEnabled.
	(view aspects rows detect: [ :each | each entityClass = CMMockCow ])
		visibilityCheckBox state: true.
	self assert: view resetButton isEnabled.
	view resetButton click.
	self deny:
		(view aspects rows detect: [ :each | each entityClass = CMMockCow ])
			visibilityCheckBox state.
	self deny: view observer isModified.
	self
		assert:
		(runner notebook pages at: runner notebook pages size - 1) title
		equals: 'Space — Hidden cows'
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testSelectingTheLastTabShowsANewView [

	self skipWithoutARealInterface.
	runner notebook selectPage: runner notebook pages last.
	self waitForTheInterface.
	self assert: runner views size equals: 2.
	self assert: runner notebook selectedPage title equals: 'Space (2)'
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testStartsWithOneView [

	self assert: runner views size equals: 1.
	self assert: runner views first title equals: 'Space'
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testTheChartsOfTheModelShareOneTab [
	self
		assert: self pageTitles
		equals: #( 'Data' 'Charts' 'Inspector' 'Space' '' )
]

{ #category : 'tests' }
CMSimulationRunnerPresenterTest >> testTheShownChartIsDrawnAgainAfterADisplayedStepOnlyWhenTheChartsTabIsSelected [
	| canvas |
	self charts shownChart drawChart.
	canvas := self charts shownChart chartView canvas.
	runner simulation runStep.
	runner updateSelectedNotebookPage.
	self assert: self charts shownChart chartView canvas identicalTo: canvas.
	runner notebook selectPage: (runner notebook pages detect: [ :each | each title = 'Charts' ]).
	runner simulation runStep.
	runner updateSelectedNotebookPage.
	self deny: self charts shownChart chartView canvas identicalTo: canvas
]

{ #category : 'running' }
CMSimulationRunnerPresenterTest >> waitForTheInterface [
	"Wait until the interface has run what was deferred so far"

	| done |
	done := Semaphore new.
	runner application defer: [ done signal ].
	self deny: (done waitTimeoutMilliseconds: 2000)
]
