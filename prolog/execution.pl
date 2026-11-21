:- module(execution, [
    execute_plan/4,
    action_info/4
]).

/** <module> Smart Home Lighting Plan Execution Engine
 *
 * Sequentially executes each action in a generated plan against the house
 * state using formal state transitions, producing a verifiable execution trace
 * and the final resulting house state.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).

%!  execute_plan(+CurrentState, +Plan, -FinalState, -Trace) is semidet.
%
%   Applies an ordered list of actions Plan sequentially starting from CurrentState:
%   - Base Case: An empty plan produces no state change and an empty trace.
%   - Recursive Step: For the head action, verifies applicability, extracts transition
%     details (Room, OldStatus, NewStatus), computes NextState via result/3, records
%     the step in Trace, and recursively executes the remaining actions.
%   Fails cleanly if any action in the plan is invalid or inapplicable.
execute_plan(State, [], State, []) :-
    valid_state(State),
    !.

execute_plan(CurrentState, [Action | RestActions], FinalState, [TraceStep | RestTrace]) :-
    valid_state(CurrentState),
    action_info(Action, Room, OldStatus, NewStatus),
    applicable(Action, CurrentState),
    result(Action, CurrentState, NextState),
    TraceStep = step(Action, Room, OldStatus, NewStatus),
    execute_plan(NextState, RestActions, FinalState, RestTrace).

%!  action_info(+Action, -Room, -OldStatus, -NewStatus) is semidet.
%
%   Maps an action term to its targeted room, required precondition status,
%   and resulting postcondition status.
action_info(turn_on(Room), Room, off, on) :-
    room(Room).
action_info(turn_off(Room), Room, on, off) :-
    room(Room).
