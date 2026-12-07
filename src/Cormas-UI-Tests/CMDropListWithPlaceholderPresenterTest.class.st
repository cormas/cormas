Class {
	#name : 'CMDropListWithPlaceholderPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'dropList'
	],
	#category : 'Cormas-UI-Tests-Core',
	#package : 'Cormas-UI-Tests',
	#tag : 'Core'
}

{ #category : 'running' }
CMDropListWithPlaceholderPresenterTest >> setUp [ 

	super setUp.
	dropList := CMDropListWithPlaceholderPresenter new.
]

{ #category : 'tests' }
CMDropListWithPlaceholderPresenterTest >> testPlaceholderComesBeforeTheItems [

	| classes |
	classes := self class package classes asOrderedCollection.
	dropList items: classes.

	dropList placeholder: 'some text' respondingTo: #name.

	self assert: dropList items first name equals: '-- some text --'.
	self assert: dropList items allButFirst equals: classes
]

{ #category : 'tests' }
CMDropListWithPlaceholderPresenterTest >> testPlaceholderStaysAndIsSelectedWhenTheItemsChange [

	| classes methods |
	classes := self class package classes asOrderedCollection.
	methods := self class methods asOrderedCollection.
	dropList items: classes.
	dropList placeholder: 'some text' respondingTo: #name.
	dropList selectItem: classes anyOne.

	dropList items: methods.

	self assert: dropList items allButFirst equals: methods.
	self assert: dropList selectedItem name equals: '-- some text --'
]
