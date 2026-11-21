:- module(state, [
    result/3,
    goal_reached/2,
    replace_status/4
]).

/** <module> Smart Home Lighting State Transitions and Goal Verification
 *
 * Implements deterministic state transitions resulting from legal actions,
 * preserving unchanged room states, and verifies goal conditions.
 */

:- use_module(domain).
:- use_module(actions).

%!  result(+Action, +OldState, -NewState) is semidet.
%
%   Applies Action to OldState, yielding NewState:
%   - Checks precondition via applicable/2.
%   - Replaces the status of the target room with the action's effect.
%   - Preserves all other rooms in their original order.
%   - Fails if the action is not applicable.
result(turn_on(Room), OldState, NewState) :-
    applicable(turn_on(Room), OldState),
    !,
    replace_status(OldState, Room, on, NewState).

result(turn_off(Room), OldState, NewState) :-
    applicable(turn_off(Room), OldState),
    !,
    replace_status(OldState, Room, off, NewState).

%!  replace_status(+StateIn, +Room, +NewStatus, -StateOut) is semidet.
%
%   Replaces the light status for Room in StateIn with NewStatus,
%   maintaining list order for all elements.
replace_status([], _, _, []).
replace_status([light(Room, _OldStatus) | Tail], Room, NewStatus, [light(Room, NewStatus) | Tail]) :-
    !.
replace_status([Light | Tail], Room, NewStatus, [Light | RestTail]) :-
    replace_status(Tail, Room, NewStatus, RestTail).

%!  goal_reached(+State, +Goal) is semidet.
%
%   Checks whether State satisfies Goal:
%   - An empty goal [] is trivially satisfied.
%   - A partial goal is satisfied if every required light(Room, Status) in Goal
%     is present in State.
goal_reached(_State, []) :-
    !.
goal_reached(State, [light(Room, Status) | RestGoal]) :-
    member(light(Room, Status), State),
    !,
    goal_reached(State, RestGoal).
