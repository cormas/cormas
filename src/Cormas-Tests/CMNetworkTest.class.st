"
I test `CMNetwork`: what it holds and answers, whatever the shape of its links.
"
Class {
	#name : 'CMNetworkTest',
	#superclass : 'CMTestObject',
	#category : 'Cormas-Tests-Model',
	#package : 'Cormas-Tests',
	#tag : 'Model'
}

{ #category : 'helpers' }
CMNetworkTest >> newCity [

	^ model newEntity: CMMockCity
]

{ #category : 'helpers' }
CMNetworkTest >> newStreet [

	^ model newEntity: CMMockStreet
]

{ #category : 'helpers' }
CMNetworkTest >> road: aThing to: anotherThing [

	^ model newEntity: CMMockRoad from: aThing to: anotherThing
]

{ #category : 'helpers' }
CMNetworkTest >> roadNumber: aNumber [

	^ model
		  newEntity: CMMockRoad
		  from: (model cellAt: 1 at: aNumber)
		  to: (model cellAt: 2 at: aNumber)
]

{ #category : 'tests - membership' }
CMNetworkTest >> testALinkCanBelongToSeveralNetworksInTheOrderItJoinedThem [

	| street city road |
	road := self roadNumber: 1.
	street := self newStreet.
	city := self newCity.
	city add: road.
	street add: road.
	self assert: road networks asArray equals: {
			city.
			street }
]

{ #category : 'tests - shape' }
CMNetworkTest >> testARingHasNoSourcesOrSinks [

	| ring t |
	t := self things: 3.
	ring := self newStreet.
	ring addChainOf: CMMockRoad through: {
			t first.
			t second.
			t third.
			t first }.
	self assert: ring sources isEmpty.
	self assert: ring sinks isEmpty
]

{ #category : 'tests - contents' }
CMNetworkTest >> testAddingAMemberTwiceChangesNothing [

	| street road |
	street := self newStreet.
	road := self roadNumber: 1.
	street add: road.
	street add: road.
	self assert: street members size equals: 1.
	self assert: road networks size equals: 1
]

{ #category : 'tests - queries' }
CMNetworkTest >> testAllDownstreamAndUpstreamEntitiesInFollowTheWholeRiver [

	| river t a b c d e f |
	t := self things: 6.
	a := t first.
	b := t second.
	c := t third.
	d := t fourth.
	e := t fifth.
	f := t sixth.
	river := self newStreet.
	river addChainOf: CMMockRoad through: {
			a.
			b.
			d.
			e.
			f }.
	river addChainOf: CMMockRoad through: {
			c.
			d }.
	self assert: (b allDownstreamEntitiesIn: river) asArray equals: {
			d.
			e.
			f }.
	self assert: (d allUpstreamEntitiesIn: river) asArray equals: {
			b.
			c.
			a }.
	self assert: (f allDownstreamEntitiesIn: river) isEmpty.
	self assert: (a allUpstreamEntitiesIn: river) isEmpty
]

{ #category : 'tests - queries' }
CMNetworkTest >> testAllEntitiesInReachInsideNestedNetworks [

	| street city t |
	t := self things: 3.
	street := self newStreet.
	street add: (self road: t first to: t second).
	city := self newCity.
	city add: street.
	city add: (self road: t second to: t third).
	self
		assert: (t first allDownstreamEntitiesIn: city) asArray
		equals: {
				t second.
				t third }
]

{ #category : 'tests - queries' }
CMNetworkTest >> testAllEntitiesInStopAtTheEdgeOfTheNetwork [

	| street t |
	t := self things: 3.
	street := self newStreet.
	street add: (self road: t first to: t second).
	self road: t second to: t third.
	self
		assert: (t first allDownstreamEntitiesIn: street) asArray
		equals: { t second }.
	self
		assert: (t first allLinkedEntitiesIn: street) asArray
		equals: { t second }
]

{ #category : 'tests' }
CMNetworkTest >> testAllNetworksIncludeOuterLevelsEachOnce [

	| road streetA streetB city |
	road := self roadNumber: 1.
	streetA := self newStreet.
	streetB := self newStreet.
	city := self newCity.
	streetA add: road.
	streetB add: road.
	city addAll: {
			streetA.
			streetB }.

	self assert: road allNetworks asArray equals: {
			streetA.
			streetB.
			city }.
	self assert: streetA allNetworks asArray equals: { city }.
	self assertEmpty: city allNetworks
]

{ #category : 'tests - errors' }
CMNetworkTest >> testCannotAddAThing [

	| street aggregate |
	street := self newStreet.
	aggregate := model
		             createAggregate: CMMockAggregate
		             from: { (model cellAt: 3 at: 3) }.
	{
		(model cellAt: 1 at: 1).
		(model newEntity: CMMockCow).
		aggregate } do: [ :each |
			self
				should: [ street add: each ]
				raise: Error
				withExceptionDo: [ :error |
				self deny: (error isKindOf: MessageNotUnderstood) ] ].
	self assert: street members isEmpty
]

{ #category : 'tests - removing' }
CMNetworkTest >> testCannotRemoveWhatWasNeverAdded [

	| street road |
	street := self newStreet.
	road := self roadNumber: 1.
	self
		should: [ street remove: road ]
		raise: Error
		withExceptionDo: [ :error |
		self deny: (error isKindOf: MessageNotUnderstood) ]
]

{ #category : 'tests - chains' }
CMNetworkTest >> testChainCannotLinkAPlaceToItself [

	| street cell |
	street := self newStreet.
	cell := model cellAt: 1 at: 1.
	self
		should: [
				street addChainOf: CMMockRoad through: {
						cell.
						cell } ]
		raise: Error
		withExceptionDo: [ :error |
		self deny: (error isKindOf: MessageNotUnderstood) ].
	self assert: street members isEmpty.
	self assert: (model entitiesOfClass: CMMockRoad) isEmpty
]

{ #category : 'tests - chains' }
CMNetworkTest >> testChainLinksEachPlaceToTheNextAndAddsTheLinks [

	| street a b c chain |
	street := self newStreet.
	a := model cellAt: 1 at: 1.
	b := model cellAt: 1 at: 2.
	c := model cellAt: 2 at: 2.
	chain := street addChainOf: CMMockRoad through: {
			         a.
			         b.
			         c }.
	self assert: chain size equals: 2.
	self assert: chain first from identicalTo: a.
	self assert: chain first to identicalTo: b.
	self assert: chain second from identicalTo: b.
	self assert: chain second to identicalTo: c.
	self assert: street members asArray equals: chain asArray.
	self assert: (model entitiesOfClass: CMMockRoad) size equals: 2
]

{ #category : 'tests - chains' }
CMNetworkTest >> testChainsCanJoinAtAPlaceToMakeATributary [

	| river a b c d e f |
	river := self newStreet.
	a := model cellAt: 1 at: 1.
	b := model cellAt: 1 at: 2.
	c := model cellAt: 3 at: 1.
	d := model cellAt: 2 at: 2.
	e := model cellAt: 2 at: 3.
	f := model cellAt: 3 at: 3.
	river addChainOf: CMMockRoad through: {
			a.
			b.
			d.
			e.
			f }.
	river addChainOf: CMMockRoad through: {
			c.
			d }.
	self assert: river links size equals: 5.
	self assert: (d incomingLinksOfClass: CMMockRoad) size equals: 2.
	self assert: (d outgoingLinksOfClass: CMMockRoad) size equals: 1
]

{ #category : 'tests - ways' }
CMNetworkTest >> testCheapestWayCanHaveMoreLinks [

	| city t direct first second |
	t := self things: 3.
	direct := self road: t first to: t third.
	first := self road: t first to: t second.
	second := self road: t second to: t third.
	city := self newCity.
	city addAll: {
			direct.
			first.
			second }.
	self
		assert: (t first wayTo: t third in: city cost: [ :road |
					 road == direct
						 ifTrue: [ 10 ]
						 ifFalse: [ 1 ] ]) asArray
		equals: {
				first.
				second }.
	self
		assert: (t first wayTo: t third in: city cost: [ :road |
					 road == direct
						 ifTrue: [ 1 ]
						 ifFalse: [ 10 ] ]) asArray
		equals: { direct }
]

{ #category : 'tests - ways' }
CMNetworkTest >> testConstraintKeepsTheWayAwayFromSomeLinks [

	| city a b c closed open1 open2 |
	a := model cellAt: 1 at: 1.
	b := model cellAt: 2 at: 2.
	c := model cellAt: 1 at: 3.
	closed := self road: a to: c.
	open1 := self road: a to: b.
	open2 := self road: b to: c.
	city := self newCity.
	city addAll: {
			closed.
			open1.
			open2 }.
	self assert: (a wayTo: c in: city) asArray equals: { closed }.
	self
		assert:
		(a wayTo: c in: city constraint: [ :road | road ~~ closed ]) asArray
		equals: {
				open1.
				open2 }
]

{ #category : 'tests - queries' }
CMNetworkTest >> testCrossingRiversOfOneClassStaySeparateAllTheWayToTheirEntities [

	| river1 river2 t crossing |
	t := self things: 7.
	crossing := t third.
	river1 := self newStreet.
	river2 := self newStreet.
	river1 addChainOf: CMMockRoad through: {
			t first.
			crossing.
			t fourth.
			t sixth }.
	river2 addChainOf: CMMockRoad through: {
			t second.
			crossing.
			t fifth.
			t seventh }.
	self
		assert: (crossing allDownstreamEntitiesLinkedBy: CMMockRoad) size
		equals: 4.
	self
		assert: (crossing allDownstreamEntitiesIn: river1) asArray
		equals: {
				t fourth.
				t sixth }.
	self
		assert: (crossing allDownstreamEntitiesIn: river2) asArray
		equals: {
				t fifth.
				t seventh }.
	self
		assert: (crossing allUpstreamEntitiesIn: river1) asArray
		equals: { t first }.
	self assert: (t first allLinkedEntitiesIn: river2) isEmpty
]

{ #category : 'tests - lifecycle' }
CMNetworkTest >> testDeadLinkLeavesEveryNetwork [

	| street city road |
	street := self newStreet.
	city := self newCity.
	road := self roadNumber: 1.
	street add: road.
	city add: road.
	road die.
	self assert: street members isEmpty.
	self assert: city links isEmpty
]

{ #category : 'tests - lifecycle' }
CMNetworkTest >> testDeadNetworkKeepsItsContentsInTheModel [

	| street city road |
	street := self newStreet.
	city := self newCity.
	road := self roadNumber: 1.
	street add: road.
	city add: street.
	city die.
	self assert: street networks isEmpty.
	self assert: street links asArray equals: { road }.
	self assert:
		((model entitiesOfClass: CMMockStreet) identityIncludes: street).
	self assert:
		((model entitiesOfClass: CMMockRoad) identityIncludes: road)
]

{ #category : 'tests - lifecycle' }
CMNetworkTest >> testDeadNetworkLeavesTheNetworksContainingIt [

	| street city road |
	street := self newStreet.
	city := self newCity.
	road := self roadNumber: 1.
	street add: road.
	city add: street.
	street die.
	self assert: city members isEmpty.
	self assert: city links isEmpty.
	self assert: road networks isEmpty.
	self assert:
		((model entitiesOfClass: CMMockRoad) identityIncludes: road)
]

{ #category : 'tests - distances' }
CMNetworkTest >> testDistanceOffTheGridNeedsACost [

	| street t |
	t := self things: 2.
	street := self newStreet.
	street add: (self road: t first to: t second).
	self
		should: [ t first distanceTo: t second in: street ]
		raise: Error
		withExceptionDo: [ :error |
				self deny: (error isKindOf: MessageNotUnderstood).
				self assert: (error messageText includesSubstring: 'cost:') ].
	self
		assert:
		(t first distanceTo: t second in: street cost: [ :road | 3 ])
		equals: 3
]

{ #category : 'tests - distances' }
CMNetworkTest >> testDistanceToAnUnreachableEntityIsAnError [

	| street road |
	road := self roadNumber: 1.
	street := self newStreet.
	street add: road.
	self
		should: [ road to distanceTo: road from in: street ]
		raise: Error
		withExceptionDo: [ :error |
		self deny: (error isKindOf: MessageNotUnderstood) ].
	self
		should: [
		road to distanceTo: road from in: street cost: [ :each | 1 ] ]
		raise: Error
		withExceptionDo: [ :error |
		self deny: (error isKindOf: MessageNotUnderstood) ]
]

{ #category : 'tests - distances' }
CMNetworkTest >> testDistanceWithACostIsTheTotalOfTheCheapestWay [

	| city t direct first second |
	t := self things: 3.
	direct := self road: t first to: t third.
	first := self road: t first to: t second.
	second := self road: t second to: t third.
	city := self newCity.
	city addAll: {
			direct.
			first.
			second }.
	self
		assert: (t first distanceTo: t third in: city cost: [ :road |
					 road == direct
						 ifTrue: [ 10 ]
						 ifFalse: [ 2.5 ] ])
		equals: 5.0
]

{ #category : 'tests - shape' }
CMNetworkTest >> testEntitiesAreTheEndsOfTheLinksEachOnce [

	| street a b c cow |
	street := self newStreet.
	a := model cellAt: 1 at: 1.
	b := model cellAt: 1 at: 2.
	c := model cellAt: 2 at: 2.
	cow := model newEntity: CMMockCow.
	street addChainOf: CMMockRoad through: {
			a.
			b.
			c }.
	street add: (model newEntity: CMMockFriendship from: cow to: a).
	self assert: street entities asArray equals: {
			a.
			b.
			c.
			cow }
]

{ #category : 'tests - contents' }
CMNetworkTest >> testIncludesFindsMembersAtAnyDepth [

	| street city road other |
	road := self roadNumber: 1.
	other := self roadNumber: 2.
	street := self newStreet.
	street add: road.
	city := self newCity.
	city add: street.
	self assert: (street includes: road).
	self assert: (city includes: road).
	self assert: (city includes: street).
	self deny: (city includes: other).
	self deny: (street includes: city).
	self deny: (city includes: city)
]

{ #category : 'tests - contents' }
CMNetworkTest >> testLinksAreAnsweredInTheOrderTheyWereAdded [

	| street road1 road2 road3 |
	street := self newStreet.
	road1 := self roadNumber: 1.
	road2 := self roadNumber: 2.
	road3 := self roadNumber: 3.
	street add: road3.
	street addAll: {
			road1.
			road2 }.
	self assert: street links asArray equals: {
			road3.
			road1.
			road2 }.
	self assert: street members asArray equals: {
			road3.
			road1.
			road2 }
]

{ #category : 'tests - contents' }
CMNetworkTest >> testLinksAreFlattenedAtAnyDepthAndMembersAreNot [

	| district street city road1 road2 road3 |
	road1 := self roadNumber: 1.
	road2 := self roadNumber: 2.
	road3 := self roadNumber: 3.
	street := self newStreet.
	street add: road1.
	district := self newCity.
	district add: street.
	district add: road2.
	city := self newCity.
	city add: district.
	city add: road3.
	self assert: city links asArray equals: {
			road1.
			road2.
			road3 }.
	self assert: city members asArray equals: {
			district.
			road3 }
]

{ #category : 'tests - queries' }
CMNetworkTest >> testLinksInAnswersOnlyTheLinksOfThatNetwork [

	| river1 river2 t into away other |
	t := self things: 5.
	into := self road: t first to: t third.
	away := self road: t third to: t fourth.
	other := self road: t second to: t third.
	self road: t third to: t fifth.
	river1 := self newStreet.
	river1 addAll: {
			into.
			away }.
	river2 := self newStreet.
	river2 add: other.
	self assert: (t third linksIn: river1) asArray equals: {
			into.
			away }.
	self assert: (t third linksIn: river2) asArray equals: { other }
]

{ #category : 'tests - ways' }
CMNetworkTest >> testNegativeCostIsAnError [

	| street t |
	t := self things: 2.
	street := self newStreet.
	street add: (self road: t first to: t second).
	self
		should: [ t first wayTo: t second in: street cost: [ :road | -1 ] ]
		raise: Error
		withExceptionDo: [ :error |
		self deny: (error isKindOf: MessageNotUnderstood) ]
]

{ #category : 'tests - errors' }
CMNetworkTest >> testNetworkCannotContainItself [

	| street |
	street := self newStreet.
	self should: [ street add: street ] raise: Error.
	self assert: street members isEmpty.
	self assert: street networks isEmpty
]

{ #category : 'tests - errors' }
CMNetworkTest >> testNetworkCannotContainItselfThroughAnotherNetwork [

	| street district city |
	street := self newStreet.
	district := self newCity.
	city := self newCity.
	city add: district.
	district add: street.
	self should: [ street add: city ] raise: Error.
	self should: [ street add: district ] raise: Error.
	self should: [ district add: city ] raise: Error.
	self assert: street members isEmpty.
	self assert: district members asArray equals: { street }
]

{ #category : 'tests - membership' }
CMNetworkTest >> testNetworksAnswersOnlyThoseDirectlyContaining [

	| street city road |
	road := self roadNumber: 1.
	street := self newStreet.
	street add: road.
	city := self newCity.
	city add: street.
	self assert: road networks asArray equals: { street }.
	self assert: street networks asArray equals: { city }.
	self assert: city networks isEmpty
]

{ #category : 'tests - contents' }
CMNetworkTest >> testNewNetworkIsEmptyAndInTheModel [

	| street |
	street := self newStreet.
	self assert: street members isEmpty.
	self assert: street links isEmpty.
	self assert:
		((model entitiesOfClass: CMMockStreet) identityIncludes: street)
]

{ #category : 'tests - queries' }
CMNetworkTest >> testNextAndPreviousEntitiesInFollowTheDirection [

	| river t |
	t := self things: 3.
	river := self newStreet.
	river addChainOf: CMMockRoad through: t.
	self
		assert: (t second nextEntitiesIn: river) asArray
		equals: { t third }.
	self
		assert: (t second previousEntitiesIn: river) asArray
		equals: { t first }.
	self assert: (t second linkedEntitiesIn: river) asArray equals: {
			t first.
			t third }.
	self assert: (t first previousEntitiesIn: river) isEmpty.
	self assert: (t third nextEntitiesIn: river) isEmpty
]

{ #category : 'tests - queries' }
CMNetworkTest >> testOutgoingAndIncomingLinksInFollowTheDirection [

	| river t into away |
	t := self things: 3.
	into := self road: t first to: t second.
	away := self road: t second to: t third.
	river := self newStreet.
	river addAll: {
			into.
			away }.
	self
		assert: (t second outgoingLinksIn: river) asArray
		equals: { away }.
	self
		assert: (t second incomingLinksIn: river) asArray
		equals: { into }.
	self assert: (t first incomingLinksIn: river) isEmpty.
	self assert: (t third outgoingLinksIn: river) isEmpty
]

{ #category : 'tests - removing' }
CMNetworkTest >> testRemovedLinkStaysInTheModelAndInItsOtherNetworks [

	| street city road |
	street := self newStreet.
	city := self newCity.
	road := self roadNumber: 1.
	street add: road.
	city add: road.
	street remove: road.
	self assert: street members isEmpty.
	self assert: road networks asArray equals: { city }.
	self assert: (city includes: road).
	self assert:
		((model entitiesOfClass: CMMockRoad) identityIncludes: road)
]

{ #category : 'tests - ways' }
CMNetworkTest >> testShortestWayIsMeasuredInCellsAndNotInLinks [

	| city start goal far middle1 middle2 short1 short2 short3 |
	start := model cellAt: 1 at: 1.
	goal := model cellAt: 1 at: 3.
	far := model cellAt: 3 at: 3.
	middle1 := model cellAt: 1 at: 2.
	middle2 := model cellAt: 2 at: 2.
	short1 := self road: start to: middle1.
	short2 := self road: middle1 to: middle2.
	short3 := self road: middle2 to: goal.
	city := self newCity.
	city addAll: {
			(self road: start to: far).
			(self road: far to: goal) }.
	city addAll: {
			short1.
			short2.
			short3 }.
	self assert: (start wayTo: goal in: city) asArray equals: {
			short1.
			short2.
			short3 }
]

{ #category : 'tests - ways' }
CMNetworkTest >> testShortestWayThatDoesNotExistIsEmpty [

	| street road |
	road := self roadNumber: 1.
	street := self newStreet.
	street add: road.
	self assert: (road to wayTo: road from in: street) isEmpty
]

{ #category : 'tests - shape' }
CMNetworkTest >> testSourcesAndSinksIgnoreLinksOutsideTheNetwork [

	| street t |
	t := self things: 4.
	street := self newStreet.
	street add: (self road: t second to: t third).
	self road: t first to: t second.
	self road: t third to: t fourth.
	self assert: street sources asArray equals: { t second }.
	self assert: street sinks asArray equals: { t third }
]

{ #category : 'tests - shape' }
CMNetworkTest >> testSourcesAndSinksOfARiverWithATributary [

	| river t a b c d e f |
	t := self things: 6.
	a := t first.
	b := t second.
	c := t third.
	d := t fourth.
	e := t fifth.
	f := t sixth.
	river := self newStreet.
	river addChainOf: CMMockRoad through: {
			a.
			b.
			d.
			e.
			f }.
	river addChainOf: CMMockRoad through: {
			c.
			d }.
	self assert: river sources asArray equals: {
			a.
			c }.
	self assert: river sinks asArray equals: { f }
]

{ #category : 'tests - shape' }
CMNetworkTest >> testTerminalsOfARiverWithATributary [

	| river t a b c d e f |
	t := self things: 6.
	a := t first.
	b := t second.
	c := t third.
	d := t fourth.
	e := t fifth.
	f := t sixth.
	river := self newStreet.
	river addChainOf: CMMockRoad through: {
			a.
			b.
			d.
			e.
			f }.
	river addChainOf: CMMockRoad through: {
			c.
			d }.
	self assert: river terminals asArray equals: {
			a.
			f.
			c }
]

{ #category : 'tests - ways' }
CMNetworkTest >> testWayBetweenEqualCostsIsRepeatable [

	| city t ab ac bd cd way |
	t := self things: 4.
	ab := self road: t first to: t second.
	ac := self road: t first to: t third.
	bd := self road: t second to: t fourth.
	cd := self road: t third to: t fourth.
	city := self newCity.
	city addAll: {
			ab.
			ac.
			bd.
			cd }.
	way := t first wayTo: t fourth in: city cost: [ :road | 1 ].
	self assert: way asArray equals: {
			ab.
			bd }.
	10 timesRepeat: [
			self
				assert:
				(t first wayTo: t fourth in: city cost: [ :road | 1 ]) asArray
				equals: way asArray ]
]

{ #category : 'tests - ways' }
CMNetworkTest >> testWayCanFollowAnUndirectedLinkBothWays [

	| street t link |
	t := self things: 2.
	link := self twoWay: t first to: t second.
	street := self newStreet.
	street add: link.
	self
		assert:
		(t first wayTo: t second in: street cost: [ :road | 1 ]) asArray
		equals: { link }.
	self
		assert:
		(t second wayTo: t first in: street cost: [ :road | 1 ]) asArray
		equals: { link }
]

{ #category : 'tests - ways' }
CMNetworkTest >> testWayCannotGoAgainstADirectedLink [

	| street t |
	t := self things: 2.
	street := self newStreet.
	street add: (self road: t first to: t second).
	self assert:
		(t second wayTo: t first in: street cost: [ :road | 1 ]) isEmpty
]

{ #category : 'tests - ways' }
CMNetworkTest >> testWayReachesInsideNestedNetworks [

	| street city t one two |
	t := self things: 3.
	one := self road: t first to: t second.
	two := self road: t second to: t third.
	street := self newStreet.
	street add: one.
	city := self newCity.
	city add: street.
	city add: two.
	self
		assert:
		(t first wayTo: t third in: city cost: [ :road | 1 ]) asArray
		equals: {
				one.
				two }
]

{ #category : 'tests - ways' }
CMNetworkTest >> testWayUsesOnlyLinksInsideTheNetwork [

	| street t long1 long2 |
	t := self things: 3.
	long1 := self road: t first to: t second.
	long2 := self road: t second to: t third.
	self road: t first to: t third.
	street := self newStreet.
	street addAll: {
			long1.
			long2 }.
	self
		assert:
		(t first wayTo: t third in: street cost: [ :road | 1 ]) asArray
		equals: {
				long1.
				long2 }
]

{ #category : 'helpers' }
CMNetworkTest >> things: aNumber [
	"Agents make simple places here, because a test of shape does not need a grid"

	^ (1 to: aNumber) collect: [ :each | model newEntity: CMMockCow ]
]

{ #category : 'helpers' }
CMNetworkTest >> twoWay: aThing to: anotherThing [

	^ model newEntity: CMMockFriendship from: aThing to: anotherThing
]
