"
I am the command of the context menu of the space that kills an entity, by sending it `die` as a model does. ""Kill"" reads more naturally than ""Die"" in a menu.

I am offered for every kind of entity except cells, which make the grid and cannot die: agents, aggregates, links and networks.

## Responsibility:

- Kill my owner, so that the model forgets it at once.
- Show the same label, ""Kill"", whatever the kind of my owner.

## Collaborators:

- `CMEntity`: my owner, which I send `die`. A container releases what it contains, and a dead entity's own links die with it.
- `CMBlElement`: offers me in the menu of an entity, and the view redraws through the announcements it already listens to.

## Public API and Key Messages

- `forOwner:` creates me for an entity.
- `action` kills it.

```
(CMKillSpaceContextMenuCommand forOwner: aSheep) action
```
"
Class {
	#name : 'CMKillSpaceContextMenuCommand',
	#superclass : 'CMSpaceContextMenuCommand',
	#category : 'Cormas-UI-Commands',
	#package : 'Cormas-UI-Commands'
}

{ #category : 'accessing' }
CMKillSpaceContextMenuCommand class >> order [

	^ 2
]

{ #category : 'action' }
CMKillSpaceContextMenuCommand >> action [

	owner die
]

{ #category : 'accessing' }
CMKillSpaceContextMenuCommand >> icon [

	^ self iconNamed: #delete
]

{ #category : 'accessing' }
CMKillSpaceContextMenuCommand >> name [

	^ 'Kill'
]
