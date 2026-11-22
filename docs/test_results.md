# Test Execution Results — Smart Home Lighting Control System

This document records the automated and demonstration test results for the **Smart Home Lighting System**, verifying logic programming correctness, validation architecture, execution trace generation, bridge communication, and GUI integration.

---

## 1. Summary of Test Results

| Test Category | Test Suite | Framework | Tests Executed | Passed | Failed | Status |
|---|---|---|---|---|---|---|
| **Domain Logic** | `domain_tests` | SWI-Prolog PlUnit | 12 | 12 | 0 | **PASSED** |
| **Actions & Applicability** | `actions_tests` | SWI-Prolog PlUnit | 5 | 5 | 0 | **PASSED** |
| **State Transitions** | `state_tests` | SWI-Prolog PlUnit | 6 | 6 | 0 | **PASSED** |
| **DFS Planner** | `planner_tests` | SWI-Prolog PlUnit | 7 | 7 | 0 | **PASSED** |
| **Plan Execution** | `execution_tests` | SWI-Prolog PlUnit | 5 | 5 | 0 | **PASSED** |
| **Application Facade** | `main_facade_tests` | SWI-Prolog PlUnit | 14 | 14 | 0 | **PASSED** |
| **Python Client / Bridge** | `TestPrologClient` | Python `unittest` | 7 | 7 | 0 | **PASSED** |
| **Total** | | | **56** | **56** | **0** | **100% SUCCESS** |

---

## 2. Course Brief Demonstration Queries

### Demonstration Test A: Single Room Goal
- **Initial State:**
  - `living_room`: `off`, `bedroom`: `on`, `kitchen`: `off`, `bathroom`: `on`
- **Goal:**
  `[light(living_room, on)]`
- **Generated Plan:**
  `[turn_on(living_room)]`
- **Execution Trace:**
  `[step(turn_on(living_room), living_room, off, on)]`
- **Final State:**
  `[light(living_room, on), light(bedroom, on), light(kitchen, off), light(bathroom, on)]`
- **Result:**
  Goal reached successfully. Unrelated rooms preserved.

---

### Demonstration Test B: Multi-Room Goal
- **Initial State:**
  `[light(living_room, off), light(bedroom, on), light(kitchen, off), light(bathroom, on)]`
- **Goal:**
  `[light(living_room, on), light(bedroom, off), light(kitchen, on)]`
- **Generated Plan:**
  `[turn_on(living_room), turn_off(bedroom), turn_on(kitchen)]`
- **Execution Trace:**
  1. `step(turn_on(living_room), living_room, off, on)`
  2. `step(turn_off(bedroom), bedroom, on, off)`
  3. `step(turn_on(kitchen), kitchen, off, on)`
- **Final State:**
  `[light(living_room, on), light(bedroom, off), light(kitchen, on), light(bathroom, on)]`
- **Result:**
  Goal reached successfully. All three actions executed in sequence.

---

### Demonstration Test C: Invalid Target Rejection
- **Initial State:** Default valid house state.
- **Goal:**
  `[light(swimming_pool, on)]`
- **Behavior:**
  Input validation fails immediately via `domain:valid_goal/1` and `bridge.pl` whitelist.
- **Prolog Output:**
  `result(failure, invalid_goal, InitialState)`
- **JSON Response:**
  ```json
  {
    "status": "failure",
    "error_type": "validation_error",
    "message": "Invalid state or goal format"
  }
  ```
- **Result:**
  Rejected safely without creating untrusted atoms or causing exceptions.

---

## 3. PlUnit Automated Test Log Output (44 Tests)

```text
% [1/44] domain_tests:supported_rooms ............... passed (0.066 sec)
% [2/44] domain_tests:valid_statuses ................ passed (0.000 sec)
% [3/44] domain_tests:default_initial_state_valid ... passed (0.000 sec)
% [4/44] domain_tests:reject_missing_room ........... passed (0.000 sec)
% [5/44] domain_tests:reject_duplicate_room ......... passed (0.000 sec)
% [6/44] domain_tests:reject_unknown_room ........... passed (0.000 sec)
% [7/44] domain_tests:reject_invalid_status ......... passed (0.000 sec)
% [8/44] domain_tests:valid_partial_goal ............ passed (0.000 sec)
% [9/44] domain_tests:valid_empty_goal .............. passed (0.000 sec)
% [10/44] domain_tests:reject_goal_invalid_room ..... passed (0.000 sec)
% [11/44] domain_tests:reject_goal_duplicate_room ... passed (0.000 sec)
% [12/44] domain_tests:reject_goal_invalid_status ... passed (0.000 sec)
% [13/44] actions_tests:applicable_turn_on .......... passed (0.000 sec)
% [14/44] actions_tests:applicable_turn_off ......... passed (0.000 sec)
% [15/44] actions_tests:reject_turn_on_already_on ... passed (0.000 sec)
% [16/44] actions_tests:reject_turn_off_already_off . passed (0.000 sec)
% [17/44] actions_tests:reject_action_unknown_room .. passed (0.000 sec)
% [18/44] state_tests:result_preserves_unrelated .... passed (0.000 sec)
% [19/44] state_tests:result_fails_inapplicable ..... passed (0.000 sec)
% [20/44] state_tests:result_fails_for_unknown_room . passed (0.000 sec)
% [21/44] state_tests:goal_reached_partial_true ..... passed (0.000 sec)
% [22/44] state_tests:goal_reached_partial_false .... passed (0.000 sec)
% [23/44] state_tests:goal_reached_empty_true ....... passed (0.000 sec)
% [24/44] planner_tests:single_room_plan ............ passed (0.000 sec)
% [25/44] planner_tests:multi_room_plan ............. passed (0.000 sec)
% [26/44] planner_tests:already_satisfied_empty_plan  passed (0.000 sec)
% [27/44] planner_tests:fail_insufficient_depth ..... passed (0.000 sec)
% [28/44] planner_tests:fail_invalid_goal .......... passed (0.000 sec)
% [29/44] planner_tests:plan_rejects_invalid_state .. passed (0.000 sec)
% [30/44] planner_tests:plan_rejects_negative_depth . passed (0.000 sec)
% [31/44] execution_tests:execute_empty_plan ........ passed (0.000 sec)
% [32/44] execution_tests:execute_sequential_trace .. passed (0.000 sec)
% [33/44] execution_tests:execute_preserves_valid ... passed (0.000 sec)
% [34/44] execution_tests:execute_rejects_invalid ... passed (0.000 sec)
% [35/44] execution_tests:execute_illegal_sequence .. passed (0.000 sec)
% [36/44] main_facade_tests:solve_success ........... passed (0.000 sec)
% [37/44] main_facade_tests:solve_invalid_init_state  passed (0.000 sec)
% [38/44] main_facade_tests:solve_invalid_goal ...... passed (0.000 sec)
% [39/44] main_facade_tests:solve_invalid_depth ..... passed (0.000 sec)
% [40/44] main_facade_tests:solve_depth_exceeded .... passed (0.000 sec)
% [41/49] main_facade_tests:manual_action_success ... passed (0.000 sec)
% [42/49] main_facade_tests:manual_action_inapplicable passed (0.000 sec)
% [43/49] main_facade_tests:manual_action_invalid_room passed (0.000 sec)
% [44/49] main_facade_tests:manual_action_invalid_init passed (0.000 sec)
% [45/49] main_facade_tests:manual_action_4_success .. passed (0.000 sec)
% [46/49] main_facade_tests:manual_action_4_failure .. passed (0.000 sec)
% [47/49] main_facade_tests:manual_action_by_room_success passed (0.000 sec)
% [48/49] main_facade_tests:manual_action_by_room_invalid passed (0.000 sec)
% [49/49] main_facade_tests:solve_3_default_depth .... passed (0.000 sec)
```
