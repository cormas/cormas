Class {
	#name : 'CMImageTest',
	#superclass : 'TestCase',
	#category : 'Cormas-Tests-Look',
	#package : 'Cormas-Tests',
	#tag : 'Look'
}

{ #category : 'tests' }
CMImageTest >> testAnImageCoversTheCellUntilItIsGivenASize [

	| tree |
	tree := CMImage named: 'tree'.
	self assert: tree coversTheCell.
	tree size: 1.
	self deny: tree coversTheCell.
	self assert: tree size equals: 1
]

{ #category : 'tests' }
CMImageTest >> testImagesNamedAlikeAreEqual [

	self
		assert: (CMImage named: 'grass')
		equals: (CMImage named: 'grass').
	self
		assert: (CMImage named: 'grass') hash
		equals: (CMImage named: 'grass') hash.
	self
		deny: (CMImage named: 'grass')
		equals: (CMImage named: 'tall-grass')
]

{ #category : 'tests' }
CMImageTest >> testPlusLaysTheSecondImageOverTheFirst [

	| grass tree |
	grass := CMImage named: 'grass'.
	tree := (CMImage named: 'tree') size: 0.5.
	self assert: (grass + tree) layers equals: {
			grass.
			tree }.
	self
		assert: grass + tree
		equals:
		(CMImage named: 'grass') + ((CMImage named: 'tree') size: 0.5).
	self deny: grass + tree equals: tree + grass
]
