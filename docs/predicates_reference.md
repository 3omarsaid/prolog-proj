# Prolog Predicates Reference Guide

Comprehensive documentation of all public and internal predicates implemented in the **Smart Home Lighting System**.

---

## 1. Domain Module (`prolog/domain.pl`)

### `room(?Room)`
- **Mode:** `nondet`
- **Description:** Enumerates or checks supported rooms in the residence.
- **Valid values:** `living_room`, `bedroom`, `kitchen`, `bathroom`.

### `status(?Status)`
- **Mode:** `nondet`
- **Description:** Enumerates or checks valid light statuses (`on` or `off`).

### `initial_state(-State)`
- **Mode:** `det`
- **Description:** Returns the standard default house state:
  ```prolog
  [
      light(living_room, off),
      light(bedroom, on),
      light(kitchen, off),
      light(bathroom, on)
  ]
  ```

### `valid_state(+State)`
- **Mode:** `semidet`
- **Description:** Validates that `State` is a proper list of length 4, containing each supported room exactly once with a valid status (`on` or `off`). Fails if any room is missing, unknown, or duplicated.

### `valid_goal(+Goal)`
- **Mode:** `semidet`
- **Description:** Validates that `Goal` is a proper list where each element is `light(Room, Status)` with valid room and status, and contains no duplicate room entries. Empty goal `[]` is valid.

---

## 2. Actions Module (`prolog/actions.pl`)

### `action(?Action)`
- **Mode:** `nondet`
- **Description:** Generates or validates candidate action terms:
  - `turn_on(Room)`
  - `turn_off(Room)`
- **Precondition:** `room(Room)` must hold.

### `applicable(+Action, +State)`
- **Mode:** `semidet`
- **Description:** Verifies that `Action` can legally execute against `State`:
  - `applicable(turn_on(Room), State)` requires `Room` to be currently `off` in `State`.
  - `applicable(turn_off(Room), State)` requires `Room` to be currently `on` in `State`.
  - Fails if `Room` is unknown or the light is already in the target status.

---

## 3. State Module (`prolog/state.pl`)

### `result(+Action, +OldState, -NewState)`
- **Mode:** `semidet`
- **Description:** Applies `Action` to `OldState`, producing `NewState`.
- **Properties:**
  - Verifies applicability via `applicable(Action, OldState)`.
  - Modifies only the target room's status.
  - Preserves unchanged rooms and list order.
  - Fails if the action is inapplicable.

### `replace_status(+StateIn, +Room, +NewStatus, -StateOut)`
- **Mode:** `semidet`
- **Description:** Internal helper that replaces the status entry for `Room` with `NewStatus` while preserving relative ordering.

### `goal_reached(+State, +Goal)`
- **Mode:** `semidet`
- **Description:** Evaluates whether `State` satisfies `Goal`. For partial goals, checks that every `light(Room, Status)` in `Goal` is a member of `State`. Empty goal `[]` succeeds immediately.

---

## 4. Planner Module (`prolog/planner.pl`)

### `plan(+Initial, +Goal, +MaxDepth, -Plan)`
- **Mode:** `semidet`
- **Description:** Computes an ordered sequence of actions `Plan` that transforms `Initial` into a state satisfying `Goal` within `MaxDepth` steps using Depth-Limited DFS.
- **Arguments:**
  - `+Initial`: Valid complete house state.
  - `+Goal`: Valid partial or complete goal state.
  - `+MaxDepth`: Non-negative integer search depth limit.
  - `-Plan`: Resulting list of action terms (e.g. `[turn_on(living_room), turn_off(bedroom)]`).
- **Loop Avoidance:** Tracks `Visited` states along the active search path.
- **Action Ordering:** Prioritizes goal-directed actions over arbitrary transitions.

---

## 5. Execution Module (`prolog/execution.pl`)

### `execute_plan(+CurrentState, +Plan, -FinalState, -Trace)`
- **Mode:** `semidet`
- **Description:** Sequentially executes each action in `Plan` against `CurrentState` using `result/3`.
- **Arguments:**
  - `+CurrentState`: Complete starting house state.
  - `+Plan`: Ordered list of action terms.
  - `-FinalState`: Computed final house state.
  - `-Trace`: Ordered list of transition steps:
    `step(Action, Room, OldStatus, NewStatus)`.
- **Error Behavior:** Fails cleanly if any action in the plan is illegal or inapplicable.

### `action_info(+Action, -Room, -OldStatus, -NewStatus)`
- **Mode:** `semidet`
- **Description:** Maps an action term to its room, required precondition status, and resulting postcondition status.

---

## 6. Main Application Facade (`prolog/main.pl`)

### `solve(+Initial, +Goal, -Result)`
- **Mode:** `det`
- **Description:** Calls `solve(Initial, Goal, 10, Result)` with default depth limit 10.

### `solve(+Initial, +Goal, +MaxDepth, -Result)`
- **Mode:** `det`
- **Description:** Comprehensive entry point that coordinates input validation, planning, execution, and final goal verification.
- **Returns:**
  - `result(success, Plan, Trace, FinalState)`
  - `result(failure, Reason, State)` where `Reason` is one of:
    `invalid_initial_state`, `invalid_goal`, `invalid_max_depth`, `no_valid_plan`, `execution_error`, `goal_not_reached`.

### `manual_action(+Initial, +Action, -Result)`
- **Mode:** `det`
- **Description:** Validates and executes a single action term against `Initial` in a single pass without duplicate applicability checks.
- **Returns:**
  - `result(success, Action, StepTrace, NewState)`
  - `result(failure, Reason, Initial)` where `Reason` is `invalid_initial_state`, `invalid_action`, or `inapplicable_action`.

### `manual_action(+Initial, +Action, -NewState, -Status)`
- **Mode:** `det`
- **Description:** 4-argument state/status interface returning resulting state and status atom (`success` or `failure`).

### `manual_action_by_room(+Initial, +Room, +ActionType, -Result)`
- **Mode:** `det`
- **Description:** Convenience entry point accepting room and action type as separate atoms, converting to `Action` and calling `manual_action/3`.

---

## 7. JSON Bridge (`prolog/bridge.pl`)

### `run_bridge/0`
- **Mode:** `det`
- **Description:** Top-level executable entry point. Reads one JSON request dictionary from `current_input`, invokes the relevant operation, writes one JSON response dictionary to `current_output`, and halts.

### `handle_request(+RequestDict, -ResponseDict)`
- **Mode:** `det`
- **Description:** Dispatches incoming operations:
  - `"get_initial_state"`
  - `"manual_action"`
  - `"solve"`
- **Security:** Validates inputs using strict room/status/action whitelists before constructing Prolog terms.
