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

%!  execute_plan(+InitialState, +Plan, -FinalState, -Trace) is semidet.
%
%   Public entry point: validates that InitialState is a valid complete state
%   and Plan is a list, then delegates to execute_steps/4.
%   Fails cleanly if the initial state is invalid, plan is malformed,
%   or any action in the plan is illegal or inapplicable.
execute_plan(InitialState, Plan, FinalState, Trace) :-
    valid_state(InitialState),
    is_list(Plan),
    execute_steps(InitialState, Plan, FinalState, Trace).

%!  execute_steps(+CurrentState, +Plan, -FinalState, -Trace) is semidet.
%
%   Internal recursive step executor:
%   - Base Case: An empty plan produces no state change and an empty trace.
%   - Recursive Step: For each action, extracts expected transition details,
%     applies result/3 (which verifies precondition applicability and performs the transition),
%     records the step in Trace, and recursively executes the remainder of the plan.
execute_steps(State, [], State, []) :-
    !.
execute_steps(CurrentState, [Action | RestActions], FinalState, [TraceStep | RestTrace]) :-
    action_info(Action, Room, OldStatus, NewStatus),
    result(Action, CurrentState, NextState),
    TraceStep = step(Action, Room, OldStatus, NewStatus),
    execute_steps(NextState, RestActions, FinalState, RestTrace).

%!  action_info(+Action, -Room, -OldStatus, -NewStatus) is semidet.
%
%   Maps an action term to its targeted room, required precondition status,
%   and resulting postcondition status.
action_info(turn_on(Room), Room, off, on) :-
    room(Room).
action_info(turn_off(Room), Room, on, off) :-
    room(Room).
