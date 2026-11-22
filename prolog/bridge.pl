:- module(bridge, [
    run_bridge/0,
    handle_request/2
]).

/** <module> Smart Home Lighting JSON Bridge
 *
 * Provides a clean JSON interface over standard I/O for Python communication.
 */

:- use_module(library(http/json)).
:- use_module(domain).
:- use_module(actions).
:- use_module(state).
:- use_module(planner).
:- use_module(execution).
:- use_module(main).

%!  run_bridge is det.
%   Reads one JSON request from standard input, processes it, and writes JSON to standard output.
run_bridge :-
    catch(
        ( json_read_dict(current_input, Req), handle_request(Req, Resp) ),
        _Error,
        Resp = _{status: "failure", error_type: "bridge_exception", message: "Malformed JSON or server error"}
    ),
    json_write_dict(current_output, Resp),
    nl(current_output),
    flush_output(current_output).

%!  handle_request(+Request, -Response) is det.
%   Dispatches the operation to the appropriate handler.
handle_request(Req, Resp) :-
    Op = Req.get(operation),
    (   match_op(Op, "get_initial_state")
    ->  initial_state(State),
        maplist(light_to_dict, State, JsonState),
        Resp = _{status: "success", initial_state: JsonState}
    ;   match_op(Op, "solve")
    ->  handle_solve(Req, Resp)
    ;   match_op(Op, "manual_action")
    ->  handle_manual(Req, Resp)
    ;   Resp = _{status: "failure", error_type: "unknown_operation", message: "Unsupported operation"}
    ).

match_op(Val, Target) :-
    ( atom(Val) -> atom_string(Val, Target) ; Val == Target ), !.

%!  handle_solve(+Request, -Response) is det.
handle_solve(Req, Resp) :-
    (   catch((maplist(dict_to_light, Req.initial, Initial),
               maplist(dict_to_light, Req.goal, Goal)), _, fail)
    ->  Depth = Req.get(max_depth, 10),
        solve(Initial, Goal, Depth, Result),
        (   Result = result(success, Plan, Trace, FinalState)
        ->  maplist(action_to_dict, Plan, JsonPlan),
            maplist(trace_to_dict, Trace, JsonTrace),
            maplist(light_to_dict, FinalState, JsonFinal),
            Resp = _{status: "success", plan: JsonPlan, trace: JsonTrace, final_state: JsonFinal, goal_reached: true}
        ;   Result = result(failure, Reason, _)
        ->  atom_string(Reason, ReasonStr),
            Resp = _{status: "failure", error_type: ReasonStr, message: "Planning or validation failed"}
        )
    ;   Resp = _{status: "failure", error_type: "validation_error", message: "Invalid state or goal format"}
    ).

%!  handle_manual(+Request, -Response) is det.
handle_manual(Req, Resp) :-
    (   catch((maplist(dict_to_light, Req.initial, Initial),
               dict_to_action(Req.action, Action)), _, fail)
    ->  manual_action(Initial, Action, Result),
        (   Result = result(success, Action, Step, NewState)
        ->  action_to_dict(Action, JsonAction),
            trace_to_dict(Step, JsonStep),
            maplist(light_to_dict, NewState, JsonNewState),
            Resp = _{status: "success", action: JsonAction, trace: [JsonStep], final_state: JsonNewState}
        ;   Result = result(failure, Reason, _)
        ->  atom_string(Reason, ReasonStr),
            Resp = _{status: "failure", error_type: ReasonStr, message: "Action cannot be applied"}
        )
    ;   Resp = _{status: "failure", error_type: "validation_error", message: "Invalid state or action format"}
    ).

% --- Conversions between JSON dicts and Prolog terms ---

dict_to_light(Dict, light(Room, Status)) :-
    to_room(Dict.room, Room),
    to_status(Dict.status, Status).

light_to_dict(light(Room, Status), _{room: Room, status: Status}).

dict_to_action(Dict, Action) :-
    to_room(Dict.room, Room),
    Type = Dict.type,
    ( (Type == "turn_on" ; Type == turn_on)   -> Action = turn_on(Room)
    ; (Type == "turn_off" ; Type == turn_off) -> Action = turn_off(Room)
    ).

action_to_dict(turn_on(Room), _{type: "turn_on", room: Room}).
action_to_dict(turn_off(Room), _{type: "turn_off", room: Room}).

trace_to_dict(step(Action, Room, Old, New), _{type: Type, room: Room, before: Old, after: New}) :-
    ( Action = turn_on(_) -> Type = "turn_on" ; Type = "turn_off" ).

to_room(Val, Room) :-
    member(Room, [living_room, bedroom, kitchen, bathroom]),
    ( Val == Room ; atom_string(Room, Val) ), !.

to_status(Val, Status) :-
    member(Status, [on, off]),
    ( Val == Status ; atom_string(Status, Val) ), !.
