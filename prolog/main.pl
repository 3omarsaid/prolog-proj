:- module(main, [
    solve/3,
    solve/4,
    manual_action/3,
    manual_action/4
]).

/** <module> Smart Home Lighting Public Application Facade
 *
 * Provides a unified public API for automated planning & execution and
 * manual single-room control, isolating callers from internal planner
 * and state-transition details.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).

%!  solve(+Initial, +Goal, -Result) is det.
%
%   Convenience entry point using a default search depth of 10.
solve(Initial, Goal, Result) :-
    solve(Initial, Goal, 10, Result).

%!  solve(+Initial, +Goal, +MaxDepth, -Result) is det.
%
%   Coordinates validation, planning, execution, and goal verification:
%   - Validates Initial complete state.
%   - Validates Goal partial/complete specification.
%   - Searches for an action sequence via planner:plan/4.
%   - Executes generated actions via execution:execute_plan/4.
%   - Verifies the final state satisfies the goal.
%
%   Result returns one of:
%   - result(success, Plan, Trace, FinalState)
%   - result(failure, Reason, State)
solve(Initial, _Goal, _MaxDepth, result(failure, invalid_initial_state, Initial)) :-
    \+ valid_state(Initial),
    !.

solve(Initial, Goal, _MaxDepth, result(failure, invalid_goal, Initial)) :-
    \+ valid_goal(Goal),
    !.

solve(Initial, _Goal, MaxDepth, result(failure, invalid_max_depth, Initial)) :-
    (   \+ integer(MaxDepth) ; MaxDepth < 0 ),
    !.

solve(Initial, Goal, MaxDepth, Result) :-
    (   plan(Initial, Goal, MaxDepth, Plan)
    ->  (   execute_plan(Initial, Plan, FinalState, Trace)
        ->  (   goal_reached(FinalState, Goal)
            ->  Result = result(success, Plan, Trace, FinalState)
            ;   Result = result(failure, goal_not_reached, FinalState)
            )
        ;   Result = result(failure, execution_error, Initial)
        )
    ;   Result = result(failure, no_valid_plan, Initial)
    ).

%!  manual_action(+Initial, +Action, -Result) is det.
%
%   Validates and applies a single manual action:
%   - Validates initial state.
%   - Validates action structure and room.
%   - Checks precondition applicability (e.g. light must be off to turn on).
%   - Computes transition via state:result/3.
%
%   Result returns one of:
%   - result(success, Action, StepTrace, NewState)
%   - result(failure, Reason, Initial)
manual_action(Initial, _Action, result(failure, invalid_initial_state, Initial)) :-
    \+ valid_state(Initial),
    !.

manual_action(Initial, Action, result(failure, invalid_action, Initial)) :-
    \+ action(Action),
    !.

manual_action(Initial, Action, result(failure, inapplicable_action, Initial)) :-
    \+ applicable(Action, Initial),
    !.

manual_action(Initial, Action, result(success, Action, step(Action, Room, OldStatus, NewStatus), NewState)) :-
    action_info(Action, Room, OldStatus, NewStatus),
    result(Action, Initial, NewState).

%!  manual_action(+Initial, +RoomOrAction, +ActionTypeOrNewState, -ResultOrStatus) is det.
%
%   Dual-compatibility entry point supporting either:
%   1. manual_action(+Initial, +Room, +ActionType, -Result)
%   2. manual_action(+Initial, +Action, -NewState, -Status)
manual_action(Initial, Room, ActionType, Result) :-
    atom(ActionType),
    atom(Room),
    room(Room),
    !,
    Action =.. [ActionType, Room],
    manual_action(Initial, Action, Result).

manual_action(Initial, Action, NewState, success) :-
    manual_action(Initial, Action, result(success, Action, _, NewState)),
    !.

manual_action(Initial, _Action, Initial, failure).
