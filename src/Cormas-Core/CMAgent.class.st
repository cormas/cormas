"
CMAgent is the abstract class of all agents classes in CORMAS.
"
Class {
	#name : 'CMAgent',
	#superclass : 'CMEntity',
	#traits : 'TCMLocated + TCMLinkable',
	#classTraits : 'TCMLocated classTrait + TCMLinkable classTrait',
	#category : 'Cormas-Core-Entities',
	#package : 'Cormas-Core',
	#tag : 'Entities'
}

{ #category : 'testing' }
CMAgent class >> isCormasAgentClass [

	^ true
]

{ #category : 'aspects' }
CMAgent class >> lookClass [

	^ CMAgentLook
]

{ #category : 'accessing' }
CMAgent >> cormasModel [

	^ cormasModel
]

{ #category : 'initialization' }
CMAgent >> initialize [

	super initialize.
	positionInCell := 0.5 @ 0.5
]

{ #category : 'initialize-release' }
CMAgent >> removedFromModel [

	super removedFromModel.
	self leave.
	self killLinks
]

{ #category : 'control' }
CMAgent >> step [
	self subclassResponsibility
]
