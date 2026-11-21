# Test Execution Results — Smart Home Lighting Control System

This document records the automated and demonstration test results for the **Smart Home Lighting System**, verifying logic programming correctness, execution trace generation, bridge communication, and GUI integration.

---

## 1. Summary of Test Results

| Test Category | Test Suite | Framework | Tests Executed | Passed | Failed | Status |
|---|---|---|---|---|---|---|
| **Domain Logic** | `domain_tests` | SWI-Prolog PlUnit | 12 | 12 | 0 | **PASSED** |
| **Actions & Applicability** | `actions_tests` | SWI-Prolog PlUnit | 5 | 5 | 0 | **PASSED** |
| **State Transitions** | `state_tests` | SWI-Prolog PlUnit | 5 | 5 | 0 | **PASSED** |
| **DFS Planner** | `planner_tests` | SWI-Prolog PlUnit | 5 | 5 | 0 | **PASSED** |
| **Plan Execution** | `execution_tests` | SWI-Prolog PlUnit | 3 | 3 | 0 | **PASSED** |
| **Application Facade** | `main_facade_tests` | SWI-Prolog PlUnit | 6 | 6 | 0 | **PASSED** |
| **Python Client / Bridge** | `TestPrologClient` | Python `unittest` | 7 | 7 | 0 | **PASSED** |
| **Total** | | | **43** | **43** | **0** | **100% SUCCESS** |

---

## 2. Course Brief Demonstration Queries

### Demonstration Test A: Single Room Goal
- **Initial State:**
  - `living_room`: `off`
  - `bedroom`: `on`
  - `kitchen`: `off`
  - `bathroom`: `on`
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
    "message": "Invalid initial state, goal, or search depth specification"
  }
  ```
- **Result:**
  Rejected safely without creating untrusted atoms or causing exceptions.

---

## 3. PlUnit Automated Test Log Output

```text
% [1/36] domain_tests:supported_rooms ............... passed (0.067 sec)
% [2/36] domain_tests:valid_statuses ................ passed (0.000 sec)
% [3/36] domain_tests:default_initial_state_valid ... passed (0.000 sec)
% [4/36] domain_tests:reject_missing_room ........... passed (0.000 sec)
% [5/36] domain_tests:reject_duplicate_room ......... passed (0.000 sec)
% [6/36] domain_tests:reject_unknown_room ........... passed (0.000 sec)
% [7/36] domain_tests:reject_invalid_status ......... passed (0.000 sec)
% [8/36] domain_tests:valid_partial_goal ............ passed (0.000 sec)
% [9/36] domain_tests:valid_empty_goal .............. passed (0.000 sec)
% [10/36] domain_tests:reject_goal_invalid_room ..... passed (0.000 sec)
% [11/36] domain_tests:reject_goal_duplicate_room ... passed (0.000 sec)
% [12/36] domain_tests:reject_goal_invalid_status ... passed (0.000 sec)
% [13/36] actions_tests:applicable_turn_on .......... passed (0.000 sec)
% [14/36] actions_tests:applicable_turn_off ......... passed (0.000 sec)
% [15/36] actions_tests:reject_turn_on_already_on ... passed (0.000 sec)
% [16/36] actions_tests:reject_turn_off_already_off . passed (0.000 sec)
% [17/36] actions_tests:reject_action_unknown_room .. passed (0.000 sec)
% [18/36] state_tests:result_preserves_unrelated .... passed (0.000 sec)
% [19/36] state_tests:result_fails_inapplicable ..... passed (0.000 sec)
% [20/36] state_tests:goal_reached_partial_true ..... passed (0.000 sec)
% [21/36] state_tests:goal_reached_partial_false .... passed (0.000 sec)
% [22/36] state_tests:goal_reached_empty_true ....... passed (0.000 sec)
% [23/36] planner_tests:single_room_plan ............ passed (0.000 sec)
% [24/36] planner_tests:multi_room_plan ............. passed (0.000 sec)
% [25/36] planner_tests:already_satisfied_empty_plan  passed (0.000 sec)
% [26/36] planner_tests:fail_insufficient_depth ..... passed (0.000 sec)
% [27/36] planner_tests:fail_invalid_goal .......... passed (0.000 sec)
% [28/36] execution_tests:execute_empty_plan ........ passed (0.000 sec)
% [29/36] execution_tests:execute_sequential_trace .. passed (0.000 sec)
% [30/36] execution_tests:execute_illegal_sequence .. passed (0.000 sec)
% [31/36] main_facade_tests:solve_success ........... passed (0.000 sec)
% [32/36] main_facade_tests:solve_invalid_goal ...... passed (0.000 sec)
% [33/36] main_facade_tests:solve_depth_exceeded .... passed (0.000 sec)
% [34/36] main_facade_tests:manual_action_success ... passed (0.000 sec)
% [35/36] main_facade_tests:manual_action_inapplicable passed (0.000 sec)
% [36/36] main_facade_tests:manual_action_invalid_room passed (0.000 sec)
```

---

## 4. Python Client Integration Test Log Output

```text
test_client_finds_swipl (test_client.TestPrologClient.test_client_finds_swipl) ... ok
test_get_initial_state (test_client.TestPrologClient.test_get_initial_state) ... ok
test_manual_action_inapplicable_rejection (test_client.TestPrologClient.test_manual_action_inapplicable_rejection) ... ok
test_manual_action_success (test_client.TestPrologClient.test_manual_action_success) ... ok
test_solve_already_reached_goal (test_client.TestPrologClient.test_solve_already_reached_goal) ... ok
test_solve_and_execute_success (test_client.TestPrologClient.test_solve_and_execute_success) ... ok
test_solve_invalid_goal_rejection (test_client.TestPrologClient.test_solve_invalid_goal_rejection) ... ok

----------------------------------------------------------------------
Ran 7 tests in 2.808s

OK
```
