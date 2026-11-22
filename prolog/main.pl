:- module(main, [
    solve/3,
    solve/4,
    manual_action/3,
    manual_action/4,
    manual_action_by_room/4
]).

/** <module> Smart Home Lighting Application Facade
 *
 * Provides a clean, unambiguous public interface for planning, execution,
 * and manual control without redundant internal validations.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).

%!  solve(+Initial, +Goal, -Result) is det.
%
%   Convenience wrapper executing solve/4 with default search depth 10.
solve(Initial, Goal, Result) :-
    solve(Initial, Goal, 10, Result).

%!  solve(+Initial, +Goal, +MaxDepth, -Result) is det.
%
%   Public facade entry point: validates boundary inputs, runs the DFS planner,
%   executes the resulting plan sequentially, and returns structured result data:
%   - result(success, Plan, Trace, FinalState)
%   - result(failure, invalid_initial_state, Initial)
%   - result(failure, invalid_goal, Initial)
%   - result(failure, invalid_max_depth, Initial)
%   - result(failure, no_valid_plan, Initial)
solve(Initial, _Goal, _MaxDepth, result(failure, invalid_initial_state, Initial)) :-
    \+ valid_state(Initial),
    !.

solve(Initial, Goal, _MaxDepth, result(failure, invalid_goal, Initial)) :-
    \+ valid_goal(Goal),
    !.

solve(Initial, _Goal, MaxDepth, result(failure, invalid_max_depth, Initial)) :-
    ( \+ integer(MaxDepth) ; MaxDepth < 0 ),
    !.

solve(Initial, Goal, MaxDepth, Result) :-
    (   plan(Initial, Goal, MaxDepth, Plan)
    ->  execute_plan(Initial, Plan, FinalState, Trace),
        Result = result(success, Plan, Trace, FinalState)
    ;   Result = result(failure, no_valid_plan, Initial)
    ).

%!  manual_action(+Initial, +Action, -Result) is det.
%
%   Public facade entry point: applies a single manual action:
%   1. Validates Initial state.
%   2. Validates Action term existence (must be turn_on/1 or turn_off/1 for a known room).
%   3. Delegates directly to result/3 which verifies precondition applicability
%      and performs the state transition in a single pass.
%   4. If result/3 fails, the action is known but inapplicable (light is already in target status).
%
%   Returns:
%   - result(success, Action, StepTrace, NewState)
%   - result(failure, invalid_initial_state, Initial)
%   - result(failure, invalid_action, Initial)
%   - result(failure, inapplicable_action, Initial)
manual_action(Initial, _Action, result(failure, invalid_initial_state, Initial)) :-
    \+ valid_state(Initial),
    !.

manual_action(Initial, Action, result(failure, invalid_action, Initial)) :-
    \+ action(Action),
    !.

manual_action(Initial, Action, result(success, Action, step(Action, Room, Old, New), NewState)) :-
    result(Action, Initial, NewState),
    !,
    action_info(Action, Room, Old, New).

manual_action(Initial, _Action, result(failure, inapplicable_action, Initial)).

%!  manual_action(+Initial, +Action, -NewState, -Status) is det.
%
%   Course contract 4-argument interface: applies Action to Initial,
%   returning NewState and status atom (success / failure).
manual_action(Initial, Action, NewState, success) :-
    manual_action(Initial, Action, result(success, Action, _, NewState)),
    !.
manual_action(Initial, _Action, Initial, failure).

%!  manual_action_by_room(+Initial, +Room, +ActionType, -Result) is det.
%
%   Convenience interface accepting Room and ActionType as separate atoms.
manual_action_by_room(Initial, Room, ActionType, Result) :-
    (   atom(ActionType), atom(Room), member(ActionType, [turn_on, turn_off])
    ->  Action =.. [ActionType, Room],
        manual_action(Initial, Action, Result)
    ;   Result = result(failure, invalid_action, Initial)
    ).
