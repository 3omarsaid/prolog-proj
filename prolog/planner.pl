:- module(planner, [
    plan/4
]).

/** <module> Smart Home Lighting Depth-Limited DFS Planner
 *
 * Implements a recursive Depth-Limited Depth-First Search (DFS) planner with
 * cycle prevention via visited-state tracking along the current search path.
 *
 * Candidate actions are generated via backtracking, prioritizing actions that
 * resolve unmet goal constraints before exploring other transitions.
 *
 * Note: While Depth-Limited DFS finds a valid plan within MaxDepth, Depth-First
 * Search does not guarantee theoretical plan minimality.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).

%!  plan(+Initial, +Goal, +MaxDepth, -Plan) is semidet.
%
%   Searches for an ordered sequence of actions Plan that transforms Initial
%   state into a state satisfying Goal within MaxDepth transitions.
%
%   - Initial: valid complete house state.
%   - Goal: valid partial or complete goal state.
%   - MaxDepth: non-negative integer maximum search depth.
%   - Plan: resulting ordered list of action terms.
plan(Initial, Goal, MaxDepth, Plan) :-
    integer(MaxDepth),
    MaxDepth >= 0,
    valid_state(Initial),
    valid_goal(Goal),
    dfs(Initial, Goal, MaxDepth, [Initial], Plan).

%!  dfs(+CurrentState, +Goal, +RemainingDepth, +Visited, -Plan) is nondet.
%
%   Recursive Depth-Limited Search:
%   - Base Case: If CurrentState already satisfies Goal, no further actions needed (Plan = []).
%   - Recursive Step: Try an applicable action, ensure NextState has not been visited
%     on the current search path, decrement depth limit, and continue search.
dfs(CurrentState, Goal, _RemainingDepth, _Visited, []) :-
    goal_reached(CurrentState, Goal),
    !.

dfs(CurrentState, Goal, RemainingDepth, Visited, [Action | RemainingPlan]) :-
    RemainingDepth > 0,
    candidate_action(Goal, CurrentState, Action),
    applicable(Action, CurrentState),
    result(Action, CurrentState, NextState),
    \+ member(NextState, Visited),
    NewDepth is RemainingDepth - 1,
    dfs(NextState, Goal, NewDepth, [NextState | Visited], RemainingPlan).

%!  candidate_action(+Goal, +State, -Action) is nondet.
%
%   Generates candidate actions through backtracking:
%   1. Actions addressing unmet goal conditions are explored first.
%   2. Other legal domain actions are explored on backtracking.
candidate_action(Goal, State, Action) :-
    goal_directed_action(Goal, State, Action).
candidate_action(Goal, State, Action) :-
    action(Action),
    \+ goal_directed_action(Goal, State, Action).

%!  goal_directed_action(+Goal, +State, -Action) is nondet.
%
%   Finds an action that immediately changes an unsatisfied room in State
%   towards its requested status in Goal.
goal_directed_action(Goal, State, turn_on(Room)) :-
    member(light(Room, on), Goal),
    member(light(Room, off), State).

goal_directed_action(Goal, State, turn_off(Room)) :-
    member(light(Room, off), Goal),
    member(light(Room, on), State).
