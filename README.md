# Smart Home Lighting Control System

A complete, working **Smart Home Lighting Control System** developed with **SWI-Prolog** (symbolic logic engine, DFS planner, and deterministic state transitions) and **Python / Tkinter** (modern desktop graphical user interface).

Built for a university **Logic Programming** course.

---

## 1. System Features

- **Prolog as the Source of Truth:**
  All domain validation, action applicability checks, state transitions, Depth-Limited DFS planning, and execution verification reside strictly in SWI-Prolog.
- **Manual Control:**
  Toggle individual room lights (`living_room`, `bedroom`, `kitchen`, `bathroom`) via Prolog state transitions. Invalid or redundant actions (e.g., turning ON an already ON light) are formally rejected by Prolog.
- **Automated Planning & Execution:**
  Select desired room targets (`Keep Current`, `ON`, `OFF`). Prolog searches for an ordered action sequence using Depth-Limited DFS, executes each step against the house state, generates a verifiable trace, and confirms goal satisfaction.
- **Robust JSON Bridge:**
  Safe communication between Python and Prolog over standard I/O with strict room and status whitelists to eliminate untrusted atom creation or injection.
- **Comprehensive Automated Tests:**
  36 automated unit & integration tests using SWI-Prolog's **PlUnit** framework plus 7 automated Python integration tests.

---

## 2. Project Directory Structure

```text
smart-home-lighting/
│
├── prolog/
│   ├── domain.pl            # Rooms, statuses, default state, state & goal validators
│   ├── actions.pl           # turn_on/1, turn_off/1, applicability preconditions
│   ├── state.pl             # result/3 state transitions, goal_reached/2 verification
│   ├── planner.pl           # Depth-Limited DFS planner with visited-state loop prevention
│   ├── execution.pl         # execute_plan/4 sequential execution & trace generation
│   ├── main.pl              # Unified public API (solve/4, manual_action/3)
│   ├── bridge.pl            # JSON stdio bridge for Python communication
│   └── tests.pl             # PlUnit automated test suite (36 tests)
│
├── gui/
│   ├── app.py               # Tkinter desktop application dashboard
│   ├── styles.py            # Visual design tokens, color palette, typography
│   └── prolog_client.py     # Subprocess communication layer & JSON client
│
├── docs/
│   ├── system_design.md     # System architecture, data contract, decisions
│   ├── predicates_reference.md # Full documentation of all Prolog predicates
│   └── test_results.md      # Test logs, verification tables, demo queries
│
├── test_client.py           # Python integration test runner (7 tests)
├── README.md                # Project documentation and user guide
├── requirements.txt         # Dependency documentation (zero external pip packages)
└── .gitignore               # Git ignore rules
```

---

## 3. Prerequisites & Installation

### Requirements:
1. **SWI-Prolog (v8.x or v9.x):**
   - Ensure `swipl` is installed and available in your system `PATH`, or installed at standard locations:
     - Windows: `C:\Program Files\swipl\bin\swipl.exe`
     - Linux / macOS: `/usr/bin/swipl` or `/usr/local/bin/swipl`
   - Alternatively, set the environment variable:
     ```bash
     export SWIPL_PATH="/path/to/swipl"       # Linux / macOS
     $env:SWIPL_PATH="C:\path\to\swipl.exe"   # Windows PowerShell
     ```
2. **Python 3.10+:**
   - Standard Python installation with `tkinter` enabled.
   - No external third-party `pip` dependencies are required.

---

## 4. How to Run the Automated Tests

### A. Run SWI-Prolog PlUnit Tests (36 tests)
From the project root directory, run:

```bash
swipl -q -s prolog/tests.pl -g "run_all_tests" -t halt
```

*Expected output:*
```text
% [1/36] domain_tests:supported_rooms ............... passed
...
% [36/36] main_facade_tests:manual_action_invalid_room passed
```

### B. Run Python Client Integration Tests (7 tests)
From the project root directory, run:

```bash
python -m unittest test_client.py
```

*Expected output:*
```text
.......
----------------------------------------------------------------------
Ran 7 tests in 2.808s

OK
```

---

## 5. How to Launch the Desktop GUI

To launch the graphical desktop interface:

```bash
python gui/app.py
```
or:
```bash
python -m gui.app
```

---

## 6. How to Use the Application

1. **Dashboard Overview:**
   Upon launch, the application loads the initial house state from Prolog:
   - Living Room: `OFF`
   - Bedroom: `ON`
   - Kitchen: `OFF`
   - Bathroom: `ON`
2. **Manual Control:**
   - Click **Turn ON** or **Turn OFF** on any room card.
   - The action is sent to Prolog, validated against preconditions, executed, and the card updates immediately.
   - The execution log on the right records the action.
3. **Automated Planning & Execution:**
   - In the **Desired Goal** section, select target statuses:
     - `Keep Current` (default — room omitted from goal constraints).
     - `ON` (target status).
     - `OFF` (target status).
   - Click **⚡ Generate Plan & Execute**.
   - Prolog computes a valid action sequence via Depth-Limited DFS, executes each action sequentially, updates the house state cards, and displays the plan and step-by-step trace in the log.
4. **Reset:**
   - Click **Reset to Initial State** at any time to return the house to the default configuration.

---

## 7. Demonstration Scenarios (Course Requirements)

- **Scenario 1: Single Room Goal**
  - Living Room is OFF $\rightarrow$ Target: ON.
  - Plan: `[turn_on(living_room)]`
  - Trace: `✓ Living Room: OFF → ON`
- **Scenario 2: Multi-Room Goal**
  - Goal: Living Room ON, Bedroom OFF, Kitchen ON.
  - Plan: `[turn_on(living_room), turn_off(bedroom), turn_on(kitchen)]`
  - All three transitions executed sequentially; final state verified.
- **Scenario 3: Already-Satisfied Goal**
  - Set goal to current state.
  - Prolog returns an empty plan `[]` with zero transitions, reporting immediate goal satisfaction.
- **Scenario 4: Rejection of Invalid Action / Target**
  - Manual action attempting to turn ON an already ON light is rejected with `inapplicable_action`.
  - Request with unknown room (e.g. `swimming_pool`) is safely rejected during input validation without crashing.

---

## 8. Team Module Summary

- `domain.pl` (Domain & Validation): Rooms, statuses, default state, `valid_state/1`, `valid_goal/1`.
- `actions.pl` (Actions & Applicability): `action/1`, `applicable/2`.
- `state.pl` (State Transitions): `result/3`, `goal_reached/2`.
- `planner.pl` (Planning Algorithm): Recursive Depth-Limited DFS with visited loop prevention.
- `execution.pl` (Execution Engine): `execute_plan/4` producing verifiable transition traces.
- `main.pl` (Public Facade): `solve/4`, `manual_action/3`.
- `bridge.pl` (JSON Bridge): Standard I/O interface using SWI-Prolog `library(http/json)`.
- `gui/` (Presentation Layer): Tkinter user interface and communication client.
