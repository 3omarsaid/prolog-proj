:- module(tests, [
    run_all_tests/0,
    run_tests/0
]).

/** <module> Smart Home Lighting - Three Sample Valid Queries
 *
 * Minimal academic verification suite containing three sample valid queries
 * that test state representation, action/state transition, and planning.
 */

:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).
:- use_module(main).

run_tests :- run_all_tests.

%!  run_all_tests
%   Executes the 3 sample valid queries and prints a clear pass/fail report.
run_all_tests :-
    format('~n============================================================~n'),
    format('        SMART HOME PROLOG - 3 SAMPLE VALID QUERIES         ~n'),
    format('============================================================~n'),
    run_scenario(1, "Valid State Verification", test_valid_state),
    run_scenario(2, "Action & State Transition (turn_on)", test_state_transition),
    run_scenario(3, "Planning & Execution to Final Goal State", test_plan_to_goal),
    format('============================================================~n'),
    format('All 3 sample valid queries completed successfully!~n'),
    format('============================================================~n~n').

% Helper to run a test and print clear pass/fail output
run_scenario(Num, Label, Goal) :-
    (   call(Goal)
    ->  format('[PASS] Test ~w: ~w~n', [Num, Label])
    ;   format('[FAIL] Test ~w: ~w~n', [Num, Label]),
        throw(test_failed(Label))
    ).

% --- Three Sample Valid Queries ---

% Query 1: Verify the default initial state is a valid 4-room house state.
test_valid_state :-
    initial_state(State),
    valid_state(State),
    member(light(living_room, off), State),
    member(light(bedroom, on), State).

% Query 2: Verify applying a valid action transitions only the target room.
test_state_transition :-
    initial_state(S0),
    result(turn_on(living_room), S0, S1),
    member(light(living_room, on), S1),
    member(light(bedroom, on), S1),
    member(light(kitchen, off), S1),
    member(light(bathroom, on), S1).

% Query 3: Verify planning and executing from the initial state to the final goal state.
test_plan_to_goal :-
    initial_state(Init),
    goal_state(Goal),
    plan(Init, Goal, Plan),
    solve(Init, Goal, result(success, Plan, Trace, FinalState)),
    Plan == [turn_on(living_room), turn_off(bedroom)],
    length(Trace, 2),
    goal_reached(FinalState, Goal).
