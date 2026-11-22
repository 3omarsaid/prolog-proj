:- module(tests, [
    run_all_tests/0,
    run_tests/0
]).

/** <module> Smart Home Lighting - Academic Logic Verification
 *
 * Simple, direct test suite to prove core logic, planning, and error handling.
 * Runs queries that succeed and queries that fail as expected.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).
:- use_module(main).

run_tests :- run_all_tests.

%!  run_all_tests
%   Executes all verification scenarios and prints an academic report.
run_all_tests :-
    format('~n============================================================~n'),
    format('        SMART HOME PROLOG LOGIC VERIFICATION SUITE         ~n'),
    format('============================================================~n'),
    run_scenario(1, "Domain & Initial State Validity", test_initial_state),
    run_scenario(2, "Manual Action Execution (turn_on)", test_manual_success),
    run_scenario(3, "Reject Inapplicable Action (already on)", test_manual_inapplicable),
    run_scenario(4, "Goal Satisfaction Verification", test_goal_reached),
    run_scenario(5, "Single-Step Planning", test_plan_single_step),
    run_scenario(6, "Multi-Step Planning (2 Rooms)", test_plan_multi_step),
    run_scenario(7, "Already Satisfied Goal (Empty Plan)", test_plan_already_reached),
    run_scenario(8, "Reject Exceeded Depth Limit", test_depth_limit),
    run_scenario(9, "Reject Invalid Goal (Unknown Room)", test_invalid_goal),
    format('============================================================~n'),
    format('All logical verification scenarios completed successfully!~n'),
    format('============================================================~n~n').

% Helper to run a test and print clear pass/fail output
run_scenario(Num, Label, Goal) :-
    (   call(Goal)
    ->  format('[PASS] Test ~w: ~w~n', [Num, Label])
    ;   format('[FAIL] Test ~w: ~w~n', [Num, Label]),
        throw(test_failed(Label))
    ).

% --- Test Scenarios ---

% 1. Verify default initial state has 4 valid rooms
test_initial_state :-
    initial_state(State),
    valid_state(State),
    member(light(living_room, off), State),
    member(light(bedroom, on), State).

% 2. Verify manual action changes the room status correctly
test_manual_success :-
    initial_state(State),
    manual_action(State, turn_on(living_room), result(success, _, _, NewState)),
    member(light(living_room, on), NewState).

% 3. Verify turning on an already-on light is rejected as inapplicable
test_manual_inapplicable :-
    initial_state(State), % bedroom is 'on'
    manual_action(State, turn_on(bedroom), result(failure, inapplicable_action, _)).

% 4. Verify goal_reached logic
test_goal_reached :-
    initial_state(State),
    % bedroom is on, kitchen is off in initial state
    goal_reached(State, [light(bedroom, on), light(kitchen, off)]),
    % but goal of having kitchen on is not reached
    \+ goal_reached(State, [light(kitchen, on)]).

% 5. Verify single-step planning
test_plan_single_step :-
    initial_state(State),
    solve(State, [light(living_room, on)], 10, result(success, Plan, _, FinalState)),
    Plan == [turn_on(living_room)],
    member(light(living_room, on), FinalState).

% 6. Verify multi-step planning (turn on living_room, turn off bedroom)
test_plan_multi_step :-
    initial_state(State),
    Goal = [light(living_room, on), light(bedroom, off)],
    solve(State, Goal, 10, result(success, Plan, Trace, FinalState)),
    length(Plan, 2),
    length(Trace, 2),
    goal_reached(FinalState, Goal).

% 7. Verify an already satisfied goal produces an empty plan
test_plan_already_reached :-
    initial_state(State),
    Goal = [light(living_room, off)],
    solve(State, Goal, 10, result(success, [], [], State)).

% 8. Verify planning fails gracefully when search depth is insufficient
test_depth_limit :-
    initial_state(State),
    Goal = [light(living_room, on), light(kitchen, on)], % Requires 2 actions
    solve(State, Goal, 1, result(failure, no_valid_plan, _)).

% 9. Verify invalid goal with unknown room is cleanly rejected
test_invalid_goal :-
    initial_state(State),
    Goal = [light(garage, on)],
    solve(State, Goal, 10, result(failure, invalid_goal, _)).
