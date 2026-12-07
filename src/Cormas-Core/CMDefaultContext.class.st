"
I am the context of entities that live outside any simulation, such as a cow created with `new` in a Playground or a test.

## Responsibility:

- I give a lone entity its own random number generator, seeded at random.
- I keep a time step that starts at 0 and that only changes when someone sets it by hand.
- I am shared by the lone entity and the entities it creates, and I am collected with them.

## Collaborators:

- `CMEntity`: creates me the first time it needs a context and has none.
- `CMSimulationContext`: my superclass, which gives me the random number generator, the time step and the announcer.

## Public API and Key Messages

- `currentTimeStep` and `currentTimeStep:` to read and set the time by hand.
- `randomNumberGenerator`, `randomSeed:` to make the random numbers reproducible.
- Nobody creates me directly: an entity does it with `CMDefaultContext new`.

Example:

```
| cow |
cow := CMMockCow new.
cow random. ""a number between 0 and 1""
cow simulationContext currentTimeStep: 5.
cow currentTimeStep. ""5""
```

### Implementation Points

- No simulation advances my time step, so it stays where it was set.
"
Class {
	#name : 'CMDefaultContext',
	#superclass : 'CMSimulationContext',
	#category : 'Cormas-Core-Kernel',
	#package : 'Cormas-Core',
	#tag : 'Kernel'
}
