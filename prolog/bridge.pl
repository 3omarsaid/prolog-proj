:- module(bridge, [
    run_bridge/0,
    handle_request/2
]).

/** <module> Smart Home Lighting JSON Bridge
 *
 * Implements a robust JSON over standard I/O communication bridge between
 * external frontends (such as Python Tkinter) and the Prolog logic engine.
 * Enforces strict whitelisting on rooms, statuses, and action types.
 */

:- use_module(library(http/json)).
:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).
:- use_module(main).

%!  run_bridge is det.
%
%   Main bridge entry point for standard I/O subprocess execution:
%   Reads a JSON dictionary from standard input, processes the requested
%   operation, writes exactly one JSON response dictionary to standard output,
%   flushes the output stream, and halts cleanly.
run_bridge :-
    catch(
        (   json_read_dict(current_input, RequestDict),
            handle_request(RequestDict, ResponseDict)
        ),
        Error,
        (   format(user_error, "[bridge error] Exception caught: ~w~n", [Error]),
            ResponseDict = _{
                status: "failure",
                error_type: "bridge_exception",
                message: "An internal error or malformed JSON request occurred"
            }
        )
    ),
    json_write_dict(current_output, ResponseDict),
    nl(current_output),
    flush_output(current_output).

%!  handle_request(+RequestDict, -ResponseDict) is det.
%
%   Dispatches and executes the requested operation.
handle_request(Request, Response) :-
    get_dict_value(Request, operation, Op),
    !,
    dispatch_operation(Op, Request, Response).

handle_request(_Request, Response) :-
    Response = _{
        status: "failure",
        error_type: "missing_operation",
        message: "Request dictionary must contain an 'operation' field"
    }.

%!  dispatch_operation(+Operation, +Request, -Response) is det.
%
%   Handles specific operation types.

% Operation: get_initial_state
dispatch_operation(Op, _Request, Response) :-
    is_op(Op, "get_initial_state"),
    !,
    initial_state(State),
    state_to_json(State, JsonState),
    Response = _{
        status: "success",
        initial_state: JsonState
    }.

% Operation: solve (Plan and Execute)
dispatch_operation(Op, Request, Response) :-
    is_op(Op, "solve"),
    !,
    (   parse_solve_request(Request, InitialState, Goal, MaxDepth)
    ->  solve(InitialState, Goal, MaxDepth, Result),
        solve_result_to_response(Result, Response)
    ;   Response = _{
            status: "failure",
            error_type: "validation_error",
            message: "Invalid initial state, goal, or search depth specification"
        }
    ).

% Operation: manual_action
dispatch_operation(Op, Request, Response) :-
    is_op(Op, "manual_action"),
    !,
    (   parse_manual_request(Request, InitialState, Action)
    ->  manual_action(InitialState, Action, Result),
        manual_result_to_response(Result, Response)
    ;   Response = _{
            status: "failure",
            error_type: "validation_error",
            message: "Invalid initial state or action parameters"
        }
    ).

% Unknown operation
dispatch_operation(Op, _Request, Response) :-
    format(string(Msg), "Unknown or unsupported operation: ~w", [Op]),
    Response = _{
        status: "failure",
        error_type: "unsupported_operation",
        message: Msg
    }.

%!  is_op(+Value, +ExpectedString) is semidet.
%
%   Matches operation name whether represented as atom or string.
is_op(Val, Expected) :-
    (   atom(Val), atom_string(Val, Expected)
    ;   string(Val), Val = Expected
    ),
    !.

%!  parse_solve_request(+Request, -Initial, -Goal, -MaxDepth) is semidet.
%
%   Extracts and validates input state, goal, and depth limit.
parse_solve_request(Request, Initial, Goal, MaxDepth) :-
    get_dict_value(Request, initial, JsonInitial),
    parse_state_list(JsonInitial, Initial),
    get_dict_value(Request, goal, JsonGoal),
    parse_goal_list(JsonGoal, Goal),
    (   get_dict_value(Request, max_depth, DepthVal), integer(DepthVal), DepthVal >= 0
    ->  MaxDepth = DepthVal
    ;   MaxDepth = 10
    ).

%!  parse_manual_request(+Request, -Initial, -Action) is semidet.
%
%   Extracts and validates current state and requested action term.
parse_manual_request(Request, Initial, Action) :-
    get_dict_value(Request, initial, JsonInitial),
    parse_state_list(JsonInitial, Initial),
    get_dict_value(Request, action, JsonAction),
    parse_action_dict(JsonAction, Action).

%!  parse_action_dict(+JsonAction, -Action) is semidet.
%
%   Extracts action type and room using strict whitelist matching.
parse_action_dict(JsonAction, Action) :-
    get_dict_value(JsonAction, type, TypeVal),
    get_dict_value(JsonAction, room, RoomVal),
    whitelist_action_type(TypeVal, ActionType),
    whitelist_room(RoomVal, Room),
    Action =.. [ActionType, Room].

%!  parse_state_list(+JsonList, -State) is semidet.
%
%   Parses a JSON list of {room: R, status: S} into light(Room, Status) terms.
parse_state_list(JsonList, State) :-
    is_list(JsonList),
    maplist(parse_light_item, JsonList, State).

%!  parse_goal_list(+JsonList, -Goal) is semidet.
%
%   Parses a partial or complete JSON goal list into light(Room, Status) terms.
parse_goal_list(JsonList, Goal) :-
    is_list(JsonList),
    maplist(parse_light_item, JsonList, Goal).

%!  parse_light_item(+Dict, -LightTerm) is semidet.
%
%   Converts an individual {room: R, status: S} dictionary into light(Room, Status).
parse_light_item(Dict, light(Room, Status)) :-
    get_dict_value(Dict, room, RoomVal),
    get_dict_value(Dict, status, StatusVal),
    whitelist_room(RoomVal, Room),
    whitelist_status(StatusVal, Status).

%!  whitelist_room(+Input, -Room) is semidet.
%
%   Strictly maps allowed room inputs to domain atoms without creating new atoms.
whitelist_room("living_room", living_room) :- !.
whitelist_room(living_room,   living_room) :- !.
whitelist_room("bedroom",     bedroom)     :- !.
whitelist_room(bedroom,       bedroom)     :- !.
whitelist_room("kitchen",     kitchen)     :- !.
whitelist_room(kitchen,       kitchen)     :- !.
whitelist_room("bathroom",    bathroom)    :- !.
whitelist_room(bathroom,      bathroom)    :- !.

%!  whitelist_status(+Input, -Status) is semidet.
%
%   Strictly maps allowed status inputs to domain atoms.
whitelist_status("on",  on)  :- !.
whitelist_status(on,    on)  :- !.
whitelist_status("off", off) :- !.
whitelist_status(off,   off) :- !.

%!  whitelist_action_type(+Input, -ActionType) is semidet.
%
%   Strictly maps allowed action types to functor atoms.
whitelist_action_type("turn_on",  turn_on)  :- !.
whitelist_action_type(turn_on,    turn_on)  :- !.
whitelist_action_type("turn_off", turn_off) :- !.
whitelist_action_type(turn_off,   turn_off) :- !.

%!  get_dict_value(+Dict, +Key, -Val) is semidet.
%
%   Retrieves value from Dict ensuring key is an atom.
get_dict_value(Dict, Key, Val) :-
    is_dict(Dict),
    (   atom(Key)
    ->  AtomKey = Key
    ;   string(Key)
    ->  atom_string(AtomKey, Key)
    ),
    get_dict(AtomKey, Dict, Val).

%!  solve_result_to_response(+Result, -Response) is det.
%
%   Transforms Prolog solve/4 result into JSON response dict.
solve_result_to_response(result(success, Plan, Trace, FinalState), Response) :-
    plan_to_json(Plan, JsonPlan),
    trace_to_json(Trace, JsonTrace),
    state_to_json(FinalState, JsonFinalState),
    Response = _{
        status: "success",
        plan: JsonPlan,
        trace: JsonTrace,
        final_state: JsonFinalState,
        goal_reached: true
    }.

solve_result_to_response(result(failure, Reason, _State), Response) :-
    format_failure_message(Reason, Msg),
    atom_string(Reason, ReasonStr),
    Response = _{
        status: "failure",
        error_type: ReasonStr,
        message: Msg
    }.

%!  manual_result_to_response(+Result, -Response) is det.
%
%   Transforms Prolog manual_action/3 result into JSON response dict.
manual_result_to_response(result(success, Action, step(Action, Room, OldStatus, NewStatus), NewState), Response) :-
    action_to_json(Action, JsonAction),
    trace_step_to_json(step(Action, Room, OldStatus, NewStatus), JsonStep),
    state_to_json(NewState, JsonNewState),
    Response = _{
        status: "success",
        action: JsonAction,
        trace: [JsonStep],
        final_state: JsonNewState
    }.

manual_result_to_response(result(failure, Reason, _State), Response) :-
    format_failure_message(Reason, Msg),
    atom_string(Reason, ReasonStr),
    Response = _{
        status: "failure",
        error_type: ReasonStr,
        message: Msg
    }.

%!  format_failure_message(+Reason, -Message) is det.
%
%   Returns human-readable explanation of failure reasons.
format_failure_message(invalid_initial_state, "The provided house state is structurally invalid or incomplete.") :- !.
format_failure_message(invalid_goal, "The specified goal contains unknown rooms, duplicate entries, or invalid statuses.") :- !.
format_failure_message(invalid_action, "The requested action is not recognized or targets an unknown room.") :- !.
format_failure_message(inapplicable_action, "The requested action cannot be applied because the light is already in the target status.") :- !.
format_failure_message(no_valid_plan, "No valid action sequence could be found to reach the goal within the search depth limit.") :- !.
format_failure_message(execution_error, "An error occurred while executing the action sequence.") :- !.
format_failure_message(goal_not_reached, "Execution completed but the final state does not satisfy the requested goal.") :- !.
format_failure_message(Reason, Msg) :-
    format(string(Msg), "Operation failed with reason: ~w", [Reason]).

%!  state_to_json(+State, -JsonList) is det.
state_to_json([], []).
state_to_json([light(Room, Status) | Rest], [_{room: RoomStr, status: StatusStr} | RestJson]) :-
    atom_string(Room, RoomStr),
    atom_string(Status, StatusStr),
    state_to_json(Rest, RestJson).

%!  plan_to_json(+Plan, -JsonList) is det.
plan_to_json([], []).
plan_to_json([Action | Rest], [JsonAction | RestJson]) :-
    action_to_json(Action, JsonAction),
    plan_to_json(Rest, RestJson).

%!  action_to_json(+Action, -JsonAction) is det.
action_to_json(turn_on(Room), _{type: "turn_on", room: RoomStr}) :-
    atom_string(Room, RoomStr).
action_to_json(turn_off(Room), _{type: "turn_off", room: RoomStr}) :-
    atom_string(Room, RoomStr).

%!  trace_to_json(+Trace, -JsonList) is det.
trace_to_json([], []).
trace_to_json([Step | Rest], [JsonStep | RestJson]) :-
    trace_step_to_json(Step, JsonStep),
    trace_to_json(Rest, RestJson).

%!  trace_step_to_json(+Step, -JsonStep) is det.
trace_step_to_json(step(turn_on(Room), Room, Old, New),
                   _{type: "turn_on", room: RoomStr, before: OldStr, after: NewStr}) :-
    atom_string(Room, RoomStr),
    atom_string(Old, OldStr),
    atom_string(New, NewStr).
trace_step_to_json(step(turn_off(Room), Room, Old, New),
                   _{type: "turn_off", room: RoomStr, before: OldStr, after: NewStr}) :-
    atom_string(Room, RoomStr),
    atom_string(Old, OldStr),
    atom_string(New, NewStr).
