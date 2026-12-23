# What each library does with an illegal event

| Library | By default | Made quiet by | A final state is left by |
|---|---|---|---|
| transitions (Python) 0.9 | raises `MachineError` | `ignore_invalid_triggers=True`: returns `False`. A failed `conditions=` guard returns `False` too | `source='*'` |
| python-statemachine 3 | raises `TransitionNotAllowed` | `allow_event_without_transition=True`: returns `None` | a wildcard source, where the version has one |
| XState 5 | ignores it, no error; `can()` is false; ignored after a final state | the default itself | a root-level `on` handler: read whether it applies |
| AASM (Ruby) | raises `InvalidTransition` | `whiny_transitions: false`: returns `false` | `transitions` with no `from:` |
| looplab/fsm (Go) | returns an error | the error dropped (`_ =` or a bare call) | a `Src` list naming it |
| Spring Statemachine | the result says `DENIED` | the result never read | (unread) |
| .NET Stateless | throws `InvalidOperationException` | `OnUnhandledTrigger` that does not throw | (unread) |

django-fsm, viewflow, Symfony Workflow, spatie model states, qmuntal/stateless: read the installed source.

Direct status writes raise when the model opts in: AASM `no_direct_assignment: true`, django-fsm-2 `FSMField(protected=True)`, viewflow's state descriptor. Such a write is not a §2 row.

Property to keep with a fix: a model-based test (fast-check commands, Hypothesis `RuleBasedStateMachine`, jqwik) where the state and the effect counts match the transition table after every step. Show it fails on the old code first.
