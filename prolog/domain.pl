:- module(domain, [
    room/1,
    status/1,
    initial_state/1,
    goal_state/1,
    valid_state/1,
    valid_goal/1
]).

/** <module> Smart Home Lighting Domain
 *
 * Defines rooms, statuses, initial state, default goal state, and validation rules.
 */

% Supported rooms and statuses
room(living_room).
room(bedroom).
room(kitchen).
room(bathroom).

status(on).
status(off).

% Default house state
initial_state([
    light(living_room, off),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]).

% Default final goal state (Turn on living room, turn off bedroom)
goal_state([
    light(living_room, on),
    light(bedroom, off)
]).

%!  valid_state(?State)
%   Represents or validates any valid 4-room house state.
%   When State is unbound, enumerates valid complete house states.
%   When State is bound, verifies it contains all 4 supported rooms with valid statuses.
valid_state(State) :-
    var(State),
    !,
    State = [
        light(living_room, S1),
        light(bedroom, S2),
        light(kitchen, S3),
        light(bathroom, S4)
    ],
    status(S1),
    status(S2),
    status(S3),
    status(S4).
valid_state(State) :-
    is_list(State),
    length(State, 4),
    member(light(living_room, S1), State), status(S1),
    member(light(bedroom, S2), State), status(S2),
    member(light(kitchen, S3), State), status(S3),
    member(light(bathroom, S4), State), status(S4),
    !.

%!  valid_goal(+Goal)
%   A goal is a list of lights with valid rooms/statuses and no duplicate rooms.
valid_goal([]) :- !.
valid_goal([light(Room, Status) | Rest]) :-
    room(Room),
    status(Status),
    \+ member(light(Room, _), Rest),
    valid_goal(Rest).
