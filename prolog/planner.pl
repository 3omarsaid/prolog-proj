:- module(planner, [
    plan/4
]).

/** <module> Smart Home Lighting Depth-Limited DFS Planner
 *
 * Implements Depth-Limited Depth-First Search (DFS) with cycle prevention
 * to find an ordered sequence of actions achieving the desired goal.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).

%!  plan(+Initial, +Goal, +MaxDepth, -Plan) is semidet.
%
%   Public entry point: validates boundary inputs (Initial state, Goal, MaxDepth)
%   and launches depth-limited search with visited-state loop prevention.
plan(Initial, Goal, MaxDepth, Plan) :-
    integer(MaxDepth),
    MaxDepth >= 0,
    valid_state(Initial),
    valid_goal(Goal),
    dfs(Initial, Goal, MaxDepth, [Initial], Plan).

%!  dfs(+State, +Goal, +Depth, +Visited, -Plan) is nondet.
%
%   Recursive Depth-Limited DFS:
%   - Base Case: Goal is already reached -> empty plan.
%   - Recursive Step: Selects an action addressing an unmet goal condition,
%     applies it via result/3 (which enforces precondition applicability),
%     prevents cycles via the Visited list, and recurses with decremented depth.
dfs(State, Goal, _, _, []) :-
    goal_reached(State, Goal),
    !.

dfs(State, Goal, Depth, Visited, [Action | RestPlan]) :-
    Depth > 0,
    relevant_action(Goal, State, Action),
    result(Action, State, NextState),
    \+ member(NextState, Visited),
    NewDepth is Depth - 1,
    dfs(NextState, Goal, NewDepth, [NextState | Visited], RestPlan).

%!  relevant_action(+Goal, +State, -Action) is nondet.
%
%   Generates candidate actions that transition an unsatisfied room towards its goal status.
relevant_action(Goal, State, turn_on(Room)) :-
    member(light(Room, on), Goal),
    member(light(Room, off), State).

relevant_action(Goal, State, turn_off(Room)) :-
    member(light(Room, off), Goal),
    member(light(Room, on), State).
