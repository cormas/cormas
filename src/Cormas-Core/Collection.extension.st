Extension { #name : 'Collection' }

{ #category : '*Cormas-Core' }
Collection >> entitiesAskedBy: anAsker [
	"Private, used only by the ask messages of TCMAsking. The array keeps the turns independent of later changes to the collection"

	^ self asArray
]
