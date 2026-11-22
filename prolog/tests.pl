:- module(tests, [
    run_all_tests/0
]).

/** <module> Automated Test Suite for Smart Home Lighting System
 *
 * Implements comprehensive automated unit and integration tests using
 * SWI-Prolog's PlUnit framework.
 */

:- use_module(library(plunit)).
:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).
:- use_module(main).

% ==============================================================================
% 1. DOMAIN UNIT TESTS
% ==============================================================================
:- begin_tests(domain_tests).

test(supported_rooms, [all(R == [living_room, bedroom, kitchen, bathroom])]) :-
    room(R).

test(valid_statuses, [all(S == [on, off])]) :-
    status(S).

test(default_initial_state_valid) :-
    initial_state(State),
    valid_state(State).

test(reject_missing_room, [fail]) :-
    % State with only 3 rooms
    valid_state([
        light(living_room, off),
        light(bedroom, on),
        light(kitchen, off)
    ]).

test(reject_duplicate_room, [fail]) :-
    % State with duplicate living_room and missing bedroom
    valid_state([
        light(living_room, off),
        light(living_room, on),
        light(kitchen, off),
        light(bathroom, on)
    ]).

test(reject_unknown_room, [fail]) :-
    valid_state([
        light(living_room, off),
        light(bedroom, on),
        light(kitchen, off),
        light(garage, on)
    ]).

test(reject_invalid_status, [fail]) :-
    valid_state([
        light(living_room, dimmed),
        light(bedroom, on),
        light(kitchen, off),
        light(bathroom, on)
    ]).

test(valid_partial_goal) :-
    valid_goal([
        light(living_room, on),
        light(bedroom, off)
    ]).

test(valid_empty_goal) :-
    valid_goal([]).

test(reject_goal_invalid_room, [fail]) :-
    valid_goal([light(swimming_pool, on)]).

test(reject_goal_duplicate_room, [fail]) :-
    valid_goal([
        light(living_room, on),
        light(living_room, off)
    ]).

test(reject_goal_invalid_status, [fail]) :-
    valid_goal([light(bedroom, blinking)]).

:- end_tests(domain_tests).


% ==============================================================================
% 2. ACTIONS AND APPLICABILITY TESTS
% ==============================================================================
:- begin_tests(actions_tests).

test(applicable_turn_on) :-
    initial_state(S), % living_room is off
    applicable(turn_on(living_room), S).

test(applicable_turn_off) :-
    initial_state(S), % bedroom is on
    applicable(turn_off(bedroom), S).

test(reject_turn_on_already_on, [fail]) :-
    initial_state(S), % bedroom is already on
    applicable(turn_on(bedroom), S).

test(reject_turn_off_already_off, [fail]) :-
    initial_state(S), % living_room is already off
    applicable(turn_off(living_room), S).

test(reject_action_unknown_room, [fail]) :-
    initial_state(S),
    applicable(turn_on(attic), S).

:- end_tests(actions_tests).


% ==============================================================================
% 3. STATE TRANSITION AND GOAL TESTS
% ==============================================================================
:- begin_tests(state_tests).

test(result_preserves_unrelated_rooms) :-
    initial_state(S0),
    result(turn_on(living_room), S0, S1),
    % Check targeted room changed
    member(light(living_room, on), S1),
    % Check all other rooms remained exactly as in S0
    member(light(bedroom, on), S1),
    member(light(kitchen, off), S1),
    member(light(bathroom, on), S1),
    valid_state(S1),
    !.

test(result_fails_for_inapplicable_action, [fail]) :-
    initial_state(S0), % living_room is off
    result(turn_off(living_room), S0, _).

test(result_fails_for_unknown_room, [fail]) :-
    initial_state(S0),
    result(turn_on(balcony), S0, _).

test(goal_reached_partial_true) :-
    initial_state(S0), % bedroom: on, bathroom: on
    goal_reached(S0, [light(bedroom, on), light(bathroom, on)]).

test(goal_reached_partial_false, [fail]) :-
    initial_state(S0), % living_room is off
    goal_reached(S0, [light(living_room, on)]).

test(goal_reached_empty_true) :-
    initial_state(S0),
    goal_reached(S0, []).

:- end_tests(state_tests).


% ==============================================================================
% 4. PLANNER TESTS
% ==============================================================================
:- begin_tests(planner_tests).

test(single_room_plan, [nondet]) :-
    initial_state(S0), % living_room is off
    plan(S0, [light(living_room, on)], 5, Plan),
    Plan == [turn_on(living_room)].

test(multi_room_plan, [nondet]) :-
    initial_state(S0), % living_room: off, bedroom: on, kitchen: off, bathroom: on
    Goal = [light(living_room, on), light(bedroom, off), light(kitchen, on)],
    plan(S0, Goal, 5, Plan),
    % Verify the plan achieves the goal
    execute_plan(S0, Plan, FinalState, _),
    goal_reached(FinalState, Goal).

test(already_satisfied_goal_returns_empty_plan) :-
    initial_state(S0), % living_room is off
    plan(S0, [light(living_room, off)], 5, Plan),
    !,
    Plan == [].

test(fail_cleanly_on_insufficient_depth, [fail]) :-
    initial_state(S0), % needs 2 actions
    Goal = [light(living_room, on), light(bedroom, off)],
    plan(S0, Goal, 1, _Plan).

test(fail_cleanly_on_invalid_goal, [fail]) :-
    initial_state(S0),
    plan(S0, [light(swimming_pool, on)], 5, _Plan).

test(plan_rejects_invalid_initial_state, [fail]) :-
    % Incomplete state (missing bedroom)
    InvalidState = [light(living_room, off), light(kitchen, off), light(bathroom, on)],
    plan(InvalidState, [light(living_room, on)], 5, _Plan).

test(plan_rejects_negative_depth, [fail]) :-
    initial_state(S0),
    plan(S0, [light(living_room, on)], -1, _Plan).

:- end_tests(planner_tests).


% ==============================================================================
% 5. EXECUTION ENGINE TESTS
% ==============================================================================
:- begin_tests(execution_tests).

test(execute_empty_plan) :-
    initial_state(S0),
    execute_plan(S0, [], FinalState, Trace),
    FinalState == S0,
    Trace == [].

test(execute_plan_sequential_state_and_trace) :-
    initial_state(S0),
    Plan = [turn_on(living_room), turn_off(bedroom)],
    execute_plan(S0, Plan, FinalState, Trace),
    % Verify final state
    member(light(living_room, on), FinalState),
    member(light(bedroom, off), FinalState),
    member(light(kitchen, off), FinalState),
    member(light(bathroom, on), FinalState),
    valid_state(FinalState),
    % Verify trace
    Trace = [
        step(turn_on(living_room), living_room, off, on),
        step(turn_off(bedroom), bedroom, on, off)
    ],
    !.

test(execute_plan_preserves_valid_state) :-
    initial_state(S0),
    Plan = [turn_on(living_room), turn_off(bedroom), turn_on(kitchen)],
    execute_plan(S0, Plan, FinalState, _Trace),
    valid_state(FinalState),
    !.

test(execute_plan_rejects_invalid_initial_state, [fail]) :-
    InvalidState = [light(living_room, off), light(kitchen, off)],
    execute_plan(InvalidState, [], _, _).

test(execute_fails_on_illegal_action_sequence, [fail]) :-
    initial_state(S0),
    % Second turn_on(living_room) is illegal because it is already ON
    Plan = [turn_on(living_room), turn_on(living_room)],
    execute_plan(S0, Plan, _, _).

:- end_tests(execution_tests).


% ==============================================================================
% 6. MAIN APPLICATION FACADE TESTS
% ==============================================================================
:- begin_tests(main_facade_tests).

test(solve_success, [nondet]) :-
    initial_state(S0),
    Goal = [light(living_room, on), light(bedroom, off)],
    solve(S0, Goal, 5, result(success, Plan, Trace, FinalState)),
    Plan = [turn_on(living_room), turn_off(bedroom)],
    length(Trace, 2),
    goal_reached(FinalState, Goal).

test(solve_failure_invalid_initial_state) :-
    Invalid = [light(living_room, off)],
    solve(Invalid, [light(living_room, on)], 5, result(failure, invalid_initial_state, Invalid)).

test(solve_failure_invalid_goal) :-
    initial_state(S0),
    solve(S0, [light(garden, on)], 5, result(failure, invalid_goal, S0)).

test(solve_failure_invalid_depth) :-
    initial_state(S0),
    solve(S0, [light(living_room, on)], -3, result(failure, invalid_max_depth, S0)).

test(solve_failure_depth_exceeded) :-
    initial_state(S0),
    Goal = [light(living_room, on), light(bedroom, off)],
    solve(S0, Goal, 1, result(failure, no_valid_plan, S0)).

test(manual_action_success) :-
    initial_state(S0),
    manual_action(S0, turn_on(living_room), result(success, turn_on(living_room), Step, NewState)),
    Step = step(turn_on(living_room), living_room, off, on),
    member(light(living_room, on), NewState),
    valid_state(NewState),
    !.

test(manual_action_inapplicable) :-
    initial_state(S0), % bedroom is on
    manual_action(S0, turn_on(bedroom), result(failure, inapplicable_action, S0)).

test(manual_action_invalid_room) :-
    initial_state(S0),
    manual_action(S0, turn_on(cellar), result(failure, invalid_action, S0)).

test(manual_action_invalid_initial_state) :-
    Invalid = [light(living_room, off)],
    manual_action(Invalid, turn_on(living_room), result(failure, invalid_initial_state, Invalid)).

test(manual_action_4_success) :-
    initial_state(S0),
    manual_action(S0, turn_on(living_room), NewState, Status),
    Status == success,
    member(light(living_room, on), NewState),
    !.

test(manual_action_4_failure) :-
    initial_state(S0), % bedroom is on
    manual_action(S0, turn_on(bedroom), NewState, Status),
    Status == failure,
    NewState == S0,
    !.

test(manual_action_by_room_success) :-
    initial_state(S0),
    manual_action_by_room(S0, living_room, turn_on, result(success, turn_on(living_room), _, NewState)),
    member(light(living_room, on), NewState),
    !.

test(manual_action_by_room_invalid) :-
    initial_state(S0),
    manual_action_by_room(S0, basement, turn_on, result(failure, invalid_action, S0)).

test(solve_3_default_depth) :-
    initial_state(S0),
    solve(S0, [light(living_room, on)], result(success, Plan, _Trace, FinalState)),
    Plan == [turn_on(living_room)],
    member(light(living_room, on), FinalState),
    !.

:- end_tests(main_facade_tests).


%!  run_all_tests is det.
%
%   Convenience predicate to execute all test suites.
run_all_tests :-
    run_tests([
        domain_tests,
        actions_tests,
        state_tests,
        planner_tests,
        execution_tests,
        main_facade_tests
    ]).
