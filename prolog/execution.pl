:- module(execution, [
    execute_plan/4,
    action_info/4
]).

/** <module> Smart Home Lighting Plan Execution Engine
 *
 * Sequentially executes an action plan, recording state transitions in a trace.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).

%!  execute_plan(+State, +Plan, -FinalState, -Trace)
%   Validates state once on entry, then sequentially executes each action.
execute_plan(State, Plan, FinalState, Trace) :-
    valid_state(State),
    execute_steps(State, Plan, FinalState, Trace).

execute_steps(State, [], State, []) :- !.
execute_steps(State, [Action | Rest], FinalState, [step(Action, Room, Old, New) | RestTrace]) :-
    action_info(Action, Room, Old, New),
    result(Action, State, NextState),
    execute_steps(NextState, Rest, FinalState, RestTrace).

%!  action_info(+Action, -Room, -OldStatus, -NewStatus)
action_info(turn_on(Room), Room, off, on).
action_info(turn_off(Room), Room, on, off).
