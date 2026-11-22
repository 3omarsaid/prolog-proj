:- module(bridge, [
    run_bridge/0
]).

/** <module> Smart Home Lighting JSON Bridge
 *
 * Simple bridge between Python/Tkinter and Prolog logic.
 * Reads JSON from standard input, calls Prolog, and writes JSON to standard output.
 */

:- use_module(library(http/json)).
:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(main).

%!  run_bridge
%   Reads JSON request from standard input, processes it, and writes JSON to standard output.
run_bridge :-
    json_read_dict(current_input, Req),
    ( handle(Req, Resp) -> true ; Resp = json{status: "failure", error_type: "unknown_error"} ),
    json_write_dict(current_output, Resp),
    nl(current_output),
    flush_output(current_output).

% 1. Get initial house state
handle(Req, json{status: "success", initial_state: JsonState}) :-
    (Req.operation == "get_initial_state" ; Req.operation == get_initial_state), !,
    initial_state(State),
    state_to_json(State, JsonState).

% 2. Manual control action (turn_on / turn_off)
handle(Req, Resp) :-
    (Req.operation == "manual_action" ; Req.operation == manual_action), !,
    json_to_state(Req.initial, State),
    atom_string(Type, Req.action.type),
    atom_string(Room, Req.action.room),
    Action =.. [Type, Room],
    manual_action(State, Action, Result),
    (   Result = result(success, Action, step(Action, Room, Old, New), NewState)
    ->  state_to_json(NewState, JsonFinal),
        Resp = json{status: "success", final_state: JsonFinal, trace: [json{room: Room, before: Old, after: New}]}
    ;   Result = result(failure, Reason, _)
    ->  atom_string(Reason, ReasonStr),
        Resp = json{status: "failure", error_type: ReasonStr}
    ).

% 3. Automated planning and execution
handle(Req, Resp) :-
    (Req.operation == "solve" ; Req.operation == solve), !,
    json_to_state(Req.initial, State),
    json_to_state(Req.goal, Goal),
    (   \+ valid_goal(Goal)
    ->  Resp = json{status: "failure", error_type: "validation_error"}
    ;   solve(State, Goal, 10, Result),
        (   Result = result(success, Plan, Trace, FinalState)
        ->  state_to_json(FinalState, JsonFinal),
            plan_to_json(Plan, JsonPlan),
            trace_to_json(Trace, JsonTrace),
            Resp = json{status: "success", plan: JsonPlan, trace: JsonTrace, final_state: JsonFinal, goal_reached: true}
        ;   Result = result(failure, Reason, _)
        ->  atom_string(Reason, ReasonStr),
            Resp = json{status: "failure", error_type: ReasonStr}
        )
    ).

% --- Conversions between Prolog terms and JSON dicts ---

state_to_json([], []).
state_to_json([light(R, S) | T], [json{room: R, status: S} | OutT]) :-
    state_to_json(T, OutT).

json_to_state([], []).
json_to_state([D | T], [light(R, S) | OutT]) :-
    atom_string(R, D.room),
    atom_string(S, D.status),
    json_to_state(T, OutT).

plan_to_json([], []).
plan_to_json([Action | T], [json{type: Type, room: Room} | OutT]) :-
    Action =.. [Type, Room],
    plan_to_json(T, OutT).

trace_to_json([], []).
trace_to_json([step(_, Room, Old, New) | T], [json{room: Room, before: Old, after: New} | OutT]) :-
    trace_to_json(T, OutT).
