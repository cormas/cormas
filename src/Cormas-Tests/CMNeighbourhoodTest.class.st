Class {
	#name : 'CMNeighbourhoodTest',
	#superclass : 'CMTestObject',
	#category : 'Cormas-Tests-Space',
	#package : 'Cormas-Tests',
	#tag : 'Space'
}

{ #category : 'tests' }
CMNeighbourhoodTest >> testNeighbourInEachDirection [
	"Each case is the row and column of a cell, a direction, and the row and column of the neighbour of the cell in that direction, or nil when the cell is on the edge of this closed grid of 4 by 4 cells"

	#(
		#( 1 1 #N nil nil )
		#( 1 1 #NE nil nil )
		#( 1 1 #E 1 2 )
		#( 1 1 #SE 2 2 )
		#( 1 1 #S 2 1 )
		#( 1 1 #SW nil nil )
		#( 1 1 #W nil nil )
		#( 1 1 #NW nil nil )
		#( 1 2 #N nil nil )
		#( 1 2 #NE nil nil )
		#( 1 2 #E 1 3 )
		#( 1 2 #SE 2 3 )
		#( 1 2 #S 2 2 )
		#( 1 2 #SW 2 1 )
		#( 1 2 #W 1 1 )
		#( 1 2 #NW nil nil )
		#( 1 4 #N nil nil )
		#( 1 4 #NE nil nil )
		#( 1 4 #E nil nil )
		#( 1 4 #SE nil nil )
		#( 1 4 #S 2 4 )
		#( 1 4 #SW 2 3 )
		#( 1 4 #W 1 3 )
		#( 1 4 #NW nil nil )
		#( 2 1 #N 1 1 )
		#( 2 1 #NE 1 2 )
		#( 2 1 #E 2 2 )
		#( 2 1 #SE 3 2 )
		#( 2 1 #S 3 1 )
		#( 2 1 #SW nil nil )
		#( 2 1 #W nil nil )
		#( 2 1 #NW nil nil )
		#( 2 2 #N 1 2 )
		#( 2 2 #NE 1 3 )
		#( 2 2 #E 2 3 )
		#( 2 2 #SE 3 3 )
		#( 2 2 #S 3 2 )
		#( 2 2 #SW 3 1 )
		#( 2 2 #W 2 1 )
		#( 2 2 #NW 1 1 )
		#( 2 4 #N 1 4 )
		#( 2 4 #NE nil nil )
		#( 2 4 #E nil nil )
		#( 2 4 #SE nil nil )
		#( 2 4 #S 3 4 )
		#( 2 4 #SW 3 3 )
		#( 2 4 #W 2 3 )
		#( 2 4 #NW 1 3 )
		#( 4 1 #N 3 1 )
		#( 4 1 #NE 3 2 )
		#( 4 1 #E 4 2 )
		#( 4 1 #SE nil nil )
		#( 4 1 #S nil nil )
		#( 4 1 #SW nil nil )
		#( 4 1 #W nil nil )
		#( 4 1 #NW nil nil )
		#( 4 2 #N 3 2 )
		#( 4 2 #NE 3 3 )
		#( 4 2 #E 4 3 )
		#( 4 2 #SE nil nil )
		#( 4 2 #S nil nil )
		#( 4 2 #SW nil nil )
		#( 4 2 #W 4 1 )
		#( 4 2 #NW 3 1 )
		#( 4 4 #N 3 4 )
		#( 4 4 #NE nil nil )
		#( 4 4 #E nil nil )
		#( 4 4 #SE nil nil )
		#( 4 4 #S nil nil )
		#( 4 4 #SW nil nil )
		#( 4 4 #W 4 3 )
		#( 4 4 #NW 3 3 )
	) do: [ :case |
		| cell neighbour description |
		cell := model cellAt: case first at: case second.
		neighbour := [ cell perform: ('neighbour' , case third) asSymbol ].
		description := 'neighbour ' , case third , ' of the cell at '
		               , case first printString , ', ' , case second printString.
		case fourth
			ifNil: [ self should: neighbour raise: Error description: description ]
			ifNotNil: [ :row |
				self
					assert: neighbour value = (model cellAt: row at: case fifth)
					description: description ] ]
]

{ #category : 'tests' }
CMNeighbourhoodTest >> testNeighbourhoodOfEachKindOfCell [
	"Each case is a cell, as row@column, and its neighbours in this closed grid of 4 by 4 cells with 8 neighbours: inside the grid, on each edge and in each corner"

	{
		{ (1@1). { (1@2). (2@1). (2@2) } }.
		{ (1@2). { (1@1). (1@3). (2@1). (2@2). (2@3) } }.
		{ (1@4). { (1@3). (2@3). (2@4) } }.
		{ (2@1). { (1@1). (1@2). (2@2). (3@1). (3@2) } }.
		{ (2@2). { (1@1). (1@2). (1@3). (2@1). (2@3). (3@1). (3@2). (3@3) } }.
		{ (2@4). { (1@3). (1@4). (2@3). (3@3). (3@4) } }.
		{ (4@1). { (3@1). (3@2). (4@2) } }.
		{ (4@2). { (3@1). (3@2). (3@3). (4@1). (4@3) } }.
		{ (4@4). { (3@3). (3@4). (4@3) } } } do: [ :case |
		| cell neighbours description |
		cell := model cellAt: case first x at: case first y.
		neighbours := (case second collect: [ :each |
			               model cellAt: each x at: each y ]) asSet.
		description := 'neighbourhood of the cell at ' , case first printString.
		self
			assert: cell neighbourhood asSet = neighbours
			description: description.
		self
			assert: cell neighbourhoodAndSelf asSet = (neighbours copyWith: cell)
			description: description , ' and self' ]
]
