# System Design Document — Smart Home Lighting Control System

## 1. Overview and High-Level Architecture

The **Smart Home Lighting Control System** is a hybrid logic-programming and desktop application designed for simulated residential lighting automation. It bridges symbolic AI logic implemented in **SWI-Prolog** with a modern graphical user interface implemented in **Python / Tkinter**.

### Architectural Hierarchy

```
+-------------------------------------------------------------+
|                     PYTHON / TKINTER GUI                    |
|   - gui/app.py (Dashboard, Room Cards, Planning Controls)   |
|   - gui/styles.py (Design Tokens, Palette, Typography)      |
+------------------------------+------------------------------+
                               |
                               | (JSON over Stdio)
                               v
+-------------------------------------------------------------+
|             PYTHON CLIENT (gui/prolog_client.py)            |
|   - Subprocess lifecycle, JSON encode/decode, Timeout, Err  |
+------------------------------+------------------------------+
                               |
                               | (Subprocess Stdin / Stdout)
                               v
+-------------------------------------------------------------+
|                PROLOG BRIDGE (prolog/bridge.pl)             |
|   - JSON serialization, Whitelist validation, Error handling|
+------------------------------+------------------------------+
                               |
                               v
+-------------------------------------------------------------+
|                 PUBLIC FACADE (prolog/main.pl)              |
|   - solve/3, solve/4 (Coordination: Plan + Execute + Verify)|
|   - manual_action/3, manual_action/4 (Direct transitions)   |
+--------------+---------------+--------------+---------------+
               |               |              |
               v               v              v
         prolog/domain.pl prolog/planner.pl prolog/execution.pl
               |               |              |
               v               v              v
         prolog/actions.pl <------- prolog/state.pl
```

---

## 2. Module Responsibilities

| Layer / Module | File Path | Primary Responsibilities |
|---|---|---|
| **Domain** | `prolog/domain.pl` | Defines supported room facts (`living_room`, `bedroom`, `kitchen`, `bathroom`), valid statuses (`on`, `off`), default initial house state, and validation predicates `valid_state/1` and `valid_goal/1`. Rejects missing, unknown, or duplicate rooms. |
| **Actions** | `prolog/actions.pl` | Defines legal domain actions (`turn_on(Room)`, `turn_off(Room)`) and enforces precondition rules via `applicable/2` (a light can only turn ON if OFF; can only turn OFF if ON). |
| **State** | `prolog/state.pl` | Implements deterministic state transitions `result/3` (modifying only the target room while preserving other rooms' statuses and order) and goal evaluation `goal_reached/2`. |
| **Planner** | `prolog/planner.pl` | Implements recursive Depth-Limited Depth-First Search (`plan/4`) with visited-state loop prevention along the search branch and goal-directed action prioritization. |
| **Execution** | `prolog/execution.pl` | Sequentially applies an ordered action sequence against the state (`execute_plan/4`), generating a verifiable trace of transitions and computing the true final state. |
| **Facade** | `prolog/main.pl` | Provides high-level entry points (`solve/4`, `solve/3`, `manual_action/3`, `manual_action/4`) that coordinate validation, planning, execution, and verification. |
| **Bridge** | `prolog/bridge.pl` | Implements JSON communication over standard I/O using SWI-Prolog's `library(http/json)`. Uses strict whitelisting to eliminate arbitrary atom creation. |
| **Tests** | `prolog/tests.pl` | Automated PlUnit test suite with 36 test cases covering domain, actions, state transitions, planning, execution, and facade behavior. |
| **Python Client** | `gui/prolog_client.py` | Encapsulates SWI-Prolog process invocation, binary auto-detection across OS locations, JSON transmission, and structured Python exception mapping. |
| **GUI Design** | `gui/styles.py` | Defines visual design tokens, color palette, fonts, and room metadata. |
| **GUI App** | `gui/app.py` | Interactive Tkinter dashboard featuring 4 room cards, dynamic ON/OFF indicators, manual toggle buttons, goal selectors, execution logs, and status notifications. |

---

## 3. Shared Data Contract

### 3.1 Atoms & Representations
- **Rooms:** `living_room`, `bedroom`, `kitchen`, `bathroom`
- **Statuses:** `on`, `off`
- **State Entry:** `light(Room, Status)`
- **Complete State:** A 4-element list containing exactly one entry for each supported room:
  ```prolog
  [
      light(living_room, off),
      light(bedroom, on),
      light(kitchen, off),
      light(bathroom, on)
  ]
  ```
- **Partial Goal:** A list of `light(Room, Status)` specifying targets for one or more rooms. Unspecified rooms have no constraint and remain unchanged:
  ```prolog
  [
      light(living_room, on),
      light(bedroom, off)
  ]
  ```
- **Action Terms:**
  - `turn_on(Room)`
  - `turn_off(Room)`
- **Trace Step Term:**
  - `step(Action, Room, OldStatus, NewStatus)` (e.g. `step(turn_on(living_room), living_room, off, on)`)

---

## 4. Design Decisions & Resolution of Specification Ambiguities

1. **Empty Goal Support (`valid_goal([])`):**
   - *Ambiguity:* Section 4.8 stated that goals should contain at least one entry unless the team deliberately supports empty goals.
   - *Decision:* `valid_goal([])` is explicitly supported as a valid goal representing "no changes requested" (i.e. all rooms "Keep Current"). In this case, `goal_reached/2` succeeds immediately, `plan/4` returns `[]`, and execution performs zero transitions, returning the unchanged state gracefully.
2. **Deterministic State Transitions & Choicepoint Elimination:**
   - In Prolog, predicates like `valid_state/1`, `applicable/2`, and `result/3` were equipped with cuts (`!`) when arguments are bound. This prevents unnecessary backtracking choicepoints and ensures deterministic execution.
3. **Candidate Action Prioritization in DFS Planner:**
   - Pure Depth-First Search with arbitrary action generation can explore deep branches that toggle irrelevant rooms before reaching the goal.
   - *Decision:* The planner prioritizes candidate actions that directly satisfy unmet goal constraints (`goal_directed_action/3`), falling back to general actions on backtracking. This guarantees direct, efficient action sequences while preserving pure Depth-Limited DFS semantics.
4. **Security & Atom Whitelisting in JSON Bridge:**
   - Strings received from external JSON are never converted to atoms dynamically using `atom_string/2`.
   - Instead, strict pattern matching (`whitelist_room/2`, `whitelist_status/2`, `whitelist_action_type/2`) accepts only predefined valid symbols, rejecting unknown inputs safely.
5. **No Logic Duplication in Python:**
   - The Python application maintains no independent house state transition logic. All button clicks and planning requests invoke Prolog via `prolog_client.py`.
