:- module(actions, [
    action/1,
    applicable/2
]).

/** <module> Smart Home Lighting Actions and Preconditions
 *
 * Defines candidate control actions and precondition applicability checks
 * against a given house state.
 */

:- use_module(domain).

%!  action(?Action) is nondet.
%
%   Generates or validates supported lighting actions for valid rooms:
%   - turn_on(Room)
%   - turn_off(Room)
action(turn_on(Room)) :-
    room(Room).
action(turn_off(Room)) :-
    room(Room).

%!  applicable(+Action, +State) is semidet.
%
%   Checks whether Action can legally be applied to State:
%   - turn_on(Room) requires the room to exist and its current status to be 'off'.
%   - turn_off(Room) requires the room to exist and its current status to be 'on'.
%   Fails cleanly for invalid rooms, duplicate entries, or already-satisfied states.
applicable(turn_on(Room), State) :-
    room(Room),
    member(light(Room, off), State),
    !.

applicable(turn_off(Room), State) :-
    room(Room),
    member(light(Room, on), State),
    !.
