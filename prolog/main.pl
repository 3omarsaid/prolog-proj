:- module(main, [
    solve/3,
    solve/4,
    manual_action/3,
    manual_action/4
]).

/** <module> Smart Home Lighting Application Facade
 *
 * Provides a simple public interface for planning, execution, and manual control.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).

%!  solve(+Initial, +Goal, -Result) is det.
%   Calls solve with default depth limit of 10.
solve(Initial, Goal, Result) :-
    solve(Initial, Goal, 10, Result).

%!  solve(+Initial, +Goal, +MaxDepth, -Result) is det.
%   Validates inputs, plans, executes the plan, and returns the result.
solve(Initial, _Goal, _MaxDepth, result(failure, invalid_initial_state, Initial)) :-
    \+ valid_state(Initial), !.

solve(Initial, Goal, _MaxDepth, result(failure, invalid_goal, Initial)) :-
    \+ valid_goal(Goal), !.

solve(Initial, _Goal, MaxDepth, result(failure, invalid_max_depth, Initial)) :-
    ( \+ integer(MaxDepth) ; MaxDepth < 0 ), !.

solve(Initial, Goal, MaxDepth, Result) :-
    (   plan(Initial, Goal, MaxDepth, Plan)
    ->  execute_plan(Initial, Plan, FinalState, Trace),
        Result = result(success, Plan, Trace, FinalState)
    ;   Result = result(failure, no_valid_plan, Initial)
    ).

%!  manual_action(+Initial, +Action, -Result) is det.
%   Validates and applies a single manual action (turn_on / turn_off).
manual_action(Initial, _Action, result(failure, invalid_initial_state, Initial)) :-
    \+ valid_state(Initial), !.

manual_action(Initial, Action, result(failure, invalid_action, Initial)) :-
    \+ action(Action), !.

manual_action(Initial, Action, result(failure, inapplicable_action, Initial)) :-
    \+ applicable(Action, Initial), !.

manual_action(Initial, Action, result(success, Action, step(Action, Room, Old, New), NewState)) :-
    action_info(Action, Room, Old, New),
    result(Action, Initial, NewState).

%!  manual_action(+Initial, +Room, +ActionType, -Result) is det.
manual_action(Initial, Room, ActionType, Result) :-
    atom(ActionType),
    atom(Room),
    room(Room),
    !,
    Action =.. [ActionType, Room],
    manual_action(Initial, Action, Result).

manual_action(Initial, Action, NewState, success) :-
    manual_action(Initial, Action, result(success, Action, _, NewState)), !.
manual_action(Initial, _Action, Initial, failure).
