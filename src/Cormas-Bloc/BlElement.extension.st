Extension { #name : 'BlElement' }

{ #category : '*Cormas-Bloc' }
BlElement >> cormasImageFolderIfNone: aBlock [
	"Return the folder of the images of the model shown by the view I am in, or the value of aBlock outside a view"

	self hasParent ifFalse: [ ^ aBlock value ].
	^ self parent cormasImageFolderIfNone: aBlock
]

{ #category : '*Cormas-Bloc' }
BlElement >> cormasImageScale [
	"Return the pixels per point with which Cormas draws the images of my children: those of the view I am in, or 1 outside a view"

	self hasParent ifFalse: [ ^ 1 ].
	^ self parent cormasImageScale
]
