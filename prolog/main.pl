:- module(main, [
    solve/2,
    solve/3,
    solve/4,
    manual_action/3,
    manual_action/4,
    manual_action_by_room/4
]).

/** <module> Smart Home Lighting Application Facade
 *
 * Clean public interface for planning, execution, and manual control.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).

%!  solve(+Initial, -Result)
solve(Initial, Result) :-
    goal_state(Goal),
    solve(Initial, Goal, Result).

%!  solve(+Initial, +Goal, -Result)
solve(Initial, Goal, Result) :-
    solve(Initial, Goal, 10, Result).

%!  solve(+Initial, +Goal, +MaxDepth, -Result)
solve(Initial, Goal, MaxDepth, Result) :-
    (   \+ valid_state(Initial)
    ->  Result = result(failure, invalid_initial_state, Initial)
    ;   \+ valid_goal(Goal)
    ->  Result = result(failure, invalid_goal, Initial)
    ;   ( \+ integer(MaxDepth) ; MaxDepth < 0 )
    ->  Result = result(failure, invalid_max_depth, Initial)
    ;   plan(Initial, Goal, MaxDepth, Plan)
    ->  execute_plan(Initial, Plan, FinalState, Trace),
        Result = result(success, Plan, Trace, FinalState)
    ;   Result = result(failure, no_valid_plan, Initial)
    ), !.

%!  manual_action(+Initial, +Action, -Result)
manual_action(Initial, Action, Result) :-
    (   \+ valid_state(Initial)
    ->  Result = result(failure, invalid_initial_state, Initial)
    ;   \+ action(Action)
    ->  Result = result(failure, invalid_action, Initial)
    ;   result(Action, Initial, NewState)
    ->  action_info(Action, Room, Old, New),
        Result = result(success, Action, step(Action, Room, Old, New), NewState)
    ;   Result = result(failure, inapplicable_action, Initial)
    ), !.

%!  manual_action(+Initial, +Action, -NewState, -Status)
manual_action(Initial, Action, NewState, success) :-
    manual_action(Initial, Action, result(success, Action, _, NewState)), !.
manual_action(Initial, _Action, Initial, failure).

%!  manual_action_by_room(+Initial, +Room, +ActionType, -Result)
manual_action_by_room(Initial, Room, ActionType, Result) :-
    (   atom(ActionType), atom(Room), member(ActionType, [turn_on, turn_off])
    ->  Action =.. [ActionType, Room],
        manual_action(Initial, Action, Result)
    ;   Result = result(failure, invalid_action, Initial)
    ).
