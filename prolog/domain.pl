:- module(domain, [
    room/1,
    status/1,
    initial_state/1,
    valid_state/1,
    valid_goal/1
]).

/** <module> Smart Home Lighting Domain Definitions and Validation
 *
 * Defines supported rooms, valid statuses, default initial state,
 * and structural validation rules for states and goals.
 */

%!  room(?Room) is nondet.
%
%   Succeeds if Room is one of the four supported rooms in the house.
room(living_room).
room(bedroom).
room(kitchen).
room(bathroom).

%!  status(?Status) is nondet.
%
%   Succeeds if Status is a valid lighting status (on or off).
status(on).
status(off).

%!  initial_state(-State) is det.
%
%   Returns the default house state where:
%   - living_room: off
%   - bedroom: on
%   - kitchen: off
%   - bathroom: on
initial_state([
    light(living_room, off),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]).

%!  valid_state(+State) is semidet.
%
%   Validates that State is a complete, well-formed house state:
%   1. It is a proper list of length 4.
%   2. It contains exactly one entry for each of the 4 distinct supported rooms
%      with a valid status (on/off). By pigeonhole principle, length 4 plus
%      all 4 distinct rooms guarantees no duplicate or unknown rooms.
valid_state(State) :-
    is_list(State),
    length(State, 4),
    all_rooms_valid(State),
    !.

%!  all_rooms_valid(+State) is semidet.
%
%   Ensures every supported room has a valid light(Room, Status) entry.
all_rooms_valid(State) :-
    room(living_room), member(light(living_room, S1), State), status(S1),
    room(bedroom),     member(light(bedroom, S2), State),     status(S2),
    room(kitchen),     member(light(kitchen, S3), State),     status(S3),
    room(bathroom),    member(light(bathroom, S4), State),    status(S4).

%!  valid_goal(+Goal) is semidet.
%
%   Validates that Goal is a well-formed partial or complete goal:
%   1. It is a proper list.
%   2. Every entry is light(Room, Status) with valid Room and Status.
%   3. No duplicate room entries exist.
valid_goal(Goal) :-
    is_list(Goal),
    check_goal_elements(Goal),
    no_duplicate_rooms(Goal),
    !.

%!  check_goal_elements(+GoalList) is semidet.
%
%   Ensures every element in GoalList is a light/2 term with valid room and status.
check_goal_elements([]).
check_goal_elements([light(Room, Status) | Rest]) :-
    room(Room),
    status(Status),
    check_goal_elements(Rest).

%!  no_duplicate_rooms(+LightList) is semidet.
%
%   Ensures no room appears more than once in the light list.
no_duplicate_rooms([]).
no_duplicate_rooms([light(Room, _) | Rest]) :-
    \+ member(light(Room, _), Rest),
    no_duplicate_rooms(Rest).
