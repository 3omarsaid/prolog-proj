# Smart Home Lighting System --- Technical Specification & Team Execution Plan

**Course:** Logic Programming (Prolog)\
**Project:** Smart Home Lighting Control\
**Team size:** 7 students\
**Target level:** Balanced\
**GUI:** Included, implemented after the core Prolog modules are stable\
**Recommended tools:** SWI-Prolog + Python/Tkinter

------------------------------------------------------------------------

## 1. Project understanding and scope

### 1.1 What the course brief explicitly asks for

The supplied *Project Ideas* document describes **Smart Home Lighting
Control** with this example scenario:

> Turn on the lights in the living room and turn off the lights in the
> bedroom.

It asks the team to provide:

1.  **Action Representation:** represent operations such as
    `turn_on_light(Room)` and `turn_off_light(Room)`.
2.  **State Representation:** represent the house state, such as
    `light_status(Room, on/off)`.
3.  **Goal State:** for the example, Living Room = ON and Bedroom = OFF.
4.  **Planning Rules:** rules that allow the system to reach the goal
    from a valid initial configuration.
5.  **Tests:** three valid queries demonstrating correct plans.

The course guide says a GUI is optional and earns bonus credit. It does
not require connecting to real electrical devices.

### 1.2 Our implementation decision

We will build a **simulated smart-home application** with two ways to
control the lights:

-   **Manual Control:** the user directly turns a room light ON or OFF
    using a button.
-   **Automatic Planning & Execution:** the user specifies a desired
    house state. Prolog finds a valid action sequence, then the
    application executes that sequence against the simulated state and
    displays the updated house.

This is a suitable practical extension of the brief. The core logic
remains in Prolog; the GUI only collects input and displays results.

### 1.3 What "execution" means in this project

Execution means applying each planned action to the program's in-memory
house state:

``` text
Before: living_room = off
Action: turn_on(living_room)
After:  living_room = on
```

It does **not** mean switching a physical bulb, using Wi-Fi, IoT
hardware, Arduino, or a real smart-home device. Those are outside the
agreed scope.

### 1.4 Fixed project scope

-   Four rooms: `living_room`, `bedroom`, `kitchen`, `bathroom`.
-   Each room has one light.
-   A light has exactly two statuses: `on` or `off`.
-   The current house state contains exactly one status for each of the
    four rooms.
-   A goal may specify one, several, or all rooms. Rooms omitted from a
    goal should remain unchanged.
-   The system supports manual actions and automatic plan
    generation/execution.
-   Invalid rooms and invalid states must be rejected.
-   If the goal is already satisfied, the planner returns an empty plan
    and execution reports that no action is needed.
-   No physical device integration.

------------------------------------------------------------------------

## 2. User experience and expected application behavior

The GUI should have one main window with three areas.

### 2.1 Current House State / Manual Control

Show the four rooms as cards or rows. Each room displays:

-   Room name.
-   Current light status (`ON` / `OFF`).
-   A button: `Turn ON` when currently OFF, or `Turn OFF` when currently
    ON.

When the user presses the button:

1.  GUI sends the room and requested action to the Prolog bridge.
2.  Prolog validates and applies the action.
3.  Prolog returns the updated house state.
4.  GUI refreshes all room indicators.

Manual control is not a separate hard-coded Python simulation. It must
call the Prolog action/state logic.

### 2.2 Desired State / Automatic Planning

Provide a target selector for each room:

-   `Keep current` (no goal constraint),
-   `ON`,
-   `OFF`.

The user then presses `Generate Plan & Execute`.

The application must:

1.  Send the current state and requested goal to Prolog.
2.  Prolog validates the input.
3.  Prolog searches for a valid plan.
4.  Prolog returns the ordered plan.
5.  The application executes the plan through Prolog state-transition
    rules.
6.  The GUI displays the execution steps and refreshes the current state
    after each step or after receiving the complete execution trace.
7.  The final state is checked against the requested goal.

**Important:** "Keep current" is a GUI input convenience. It should be
omitted from the Prolog goal list, not represented as a third light
status.

### 2.3 Execution Log / Result

Display:

-   Generated actions in order.
-   Each action's before and after state (or at least the affected
    room's before/after status).
-   Success or failure.
-   Final house state.
-   A clear `Goal Reached` or `No valid plan` result.

Example:

``` text
Plan:
1. turn_on(living_room)
2. turn_off(bedroom)
3. turn_on(kitchen)

Execution:
1. living_room: off -> on       SUCCESS
2. bedroom: on -> off           SUCCESS
3. kitchen: off -> on           SUCCESS

Final state:
living_room = on
bedroom     = off
kitchen     = on
bathroom    = on

Goal reached.
```

The GUI may animate the steps or update the room cards sequentially.
Animation is optional; correctness of the Prolog execution is required
for our design.

------------------------------------------------------------------------

## 3. Overall technical architecture

``` text
                 PYTHON / TKINTER GUI
        +------------------------------------+
        | Current State / Manual Controls    |
        | Desired State / Plan & Execute     |
        | Execution Log / Final Result       |
        +------------------+-----------------+
                           |
                           | JSON request/response
                           v
                 bridge.pl (Prolog API)
                           |
                           v
                    main.pl (Facade)
                           |
             +-------------+--------------+
             |             |              |
             v             v              v
         domain.pl     planner.pl      execution.pl
             |             |              |
             |             +------+-------+
             |                    |
             v                    v
         actions.pl <-------- state.pl
```

Conceptual responsibilities:

-   `domain.pl`: rooms, statuses, initial state, input validation.
-   `actions.pl`: action definitions and applicability conditions.
-   `state.pl`: state transitions and goal checking.
-   `planner.pl`: search for a sequence of actions.
-   `execution.pl`: apply a plan in order and produce an execution
    trace/final state.
-   `main.pl`: public application predicates and coordination.
-   `bridge.pl`: JSON input/output for the Python GUI.
-   `tests.pl`: automated Prolog tests.
-   `gui/`: Python/Tkinter interface.

Testing is a cross-cutting activity and tests the Prolog modules and
public interface.

------------------------------------------------------------------------

## 4. Shared data contract --- all members must follow this

This contract must be agreed before implementation. Do not independently
rename predicates, action terms, or data structures.

### 4.1 Room atoms

``` prolog
living_room
bedroom
kitchen
bathroom
```

### 4.2 Status atoms

``` prolog
on
off
```

### 4.3 Complete house state

A state is a list containing exactly one `light(Room, Status)` term for
each room:

``` prolog
[
    light(living_room, off),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]
```

The order of rooms should be kept consistent when generating a new
state.

### 4.4 Partial goal

A goal is a list of desired statuses for one or more known rooms:

``` prolog
[
    light(living_room, on),
    light(bedroom, off)
]
```

A partial goal means unspecified rooms have no constraint and should not
be changed by the planner.

### 4.5 Actions

Use these exact action terms:

``` prolog
turn_on(Room)
turn_off(Room)
```

Example:

``` prolog
turn_on(living_room)
```

### 4.6 Plan

A plan is an ordered list of action terms:

``` prolog
[
    turn_on(living_room),
    turn_off(bedroom),
    turn_on(kitchen)
]
```

### 4.7 Predicate interfaces

  --------------------------------------------------------------------------------------------------
  Module                  Predicate               Contract
  ----------------------- ----------------------- --------------------------------------------------
  domain                  `room/1`                succeeds for a supported room

  domain                  `status/1`              succeeds for `on` or `off`

  domain                  `initial_state/1`       returns the default complete state

  domain                  `valid_state/1`         validates a complete state

  domain                  `valid_goal/1`          validates a partial goal

  actions                 `action/1`              generates a supported action

  actions                 `applicable/2`          checks whether an action can be applied to a state

  state                   `result/3`              `result(Action, OldState, NewState)`

  state                   `goal_reached/2`        checks whether a state satisfies a partial goal

  planner                 `plan/4`                `plan(Initial, Goal, MaxDepth, Plan)`

  execution               `execute_plan/4`        `execute_plan(Initial, Plan, FinalState, Trace)`

  main                    `solve/4`               validates, plans, executes, and returns result
                                                  data

  main                    `manual_action/4`       applies one manual action and returns new
                                                  state/result
  --------------------------------------------------------------------------------------------------

Use module-qualified imports/exports consistently. If a member needs an
additional helper predicate, keep it private unless the team agrees to
add it to this contract.

### 4.8 Validation rules

A valid complete state must:

-   Be a list.
-   Contain exactly four `light(Room, Status)` entries.
-   Contain each supported room exactly once.
-   Use only `on` or `off`.

A valid goal must:

-   Be a list.
-   Contain at least one `light(Room, Status)` entry (unless the team
    deliberately supports an empty goal).
-   Refer only to supported rooms.
-   Use only `on` or `off`.
-   Not contain duplicate room entries.

The planner should not silently repair invalid input.

------------------------------------------------------------------------

## 5. Exact file structure

Recommended repository:

``` text
smart-home-lighting/
|
+-- prolog/
|   +-- domain.pl
|   +-- actions.pl
|   +-- state.pl
|   +-- planner.pl
|   +-- execution.pl
|   +-- main.pl
|   +-- bridge.pl
|   +-- tests.pl
|
+-- gui/
|   +-- app.py
|   +-- styles.py
|   +-- prolog_client.py
|
+-- docs/
|   +-- system_design.md
|   +-- predicates_reference.md
|   +-- test_results.md
|
+-- README.md
+-- requirements.txt
+-- .gitignore
```

### File ownership summary

  File                     Primary owner
  ------------------------ ---------------
  `prolog/domain.pl`       Member 1
  `prolog/actions.pl`      Member 2
  `prolog/state.pl`        Member 3
  `prolog/planner.pl`      Member 4
  `prolog/execution.pl`    Member 5
  `prolog/main.pl`         Member 5
  `prolog/bridge.pl`       Member 5
  `prolog/tests.pl`        Member 6
  `gui/app.py`             Member 7
  `gui/styles.py`          Member 7
  `gui/prolog_client.py`   Member 7

Member 5 owns application integration and execution orchestration.
Member 7 owns the GUI and Python client. Both must agree on the bridge
JSON contract before coding the connection.

------------------------------------------------------------------------

## 6. Detailed seven-member task breakdown

## Member 1 --- Domain and input validation

**Files:** `prolog/domain.pl`

**Purpose:** define the smart-home domain and enforce valid input
structures.

Tasks:

1.  Define the four room facts.
2.  Define the two valid statuses.
3.  Provide a default initial state.
4.  Implement `valid_state/1`.
5.  Implement `valid_goal/1`.
6.  Reject missing rooms, duplicate rooms, unknown rooms, and invalid
    statuses.
7.  Test the predicates independently.

Prototype:

``` prolog
:- module(domain, [
    room/1,
    status/1,
    initial_state/1,
    valid_state/1,
    valid_goal/1
]).

room(living_room).
room(bedroom).
room(kitchen).
room(bathroom).

status(on).
status(off).

initial_state([
    light(living_room, off),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]).

% TODO: implement valid_state/1
% TODO: implement valid_goal/1
```

**Deliverable:** working `domain.pl`, plus example valid and invalid
inputs.

**Dependencies:** none after the shared contract is agreed.

**Can start:** Day 1.

------------------------------------------------------------------------

## Member 2 --- Action representation and action rules

**Files:** `prolog/actions.pl`

**Purpose:** define which operations exist and when they are legal.

Tasks:

1.  Define `action/1` to generate `turn_on(Room)` and `turn_off(Room)`
    for supported rooms.
2.  Implement `applicable(Action, State)`.
3.  A turn-on action is applicable only if the room exists and its light
    is currently OFF.
4.  A turn-off action is applicable only if the room exists and its
    light is currently ON.
5.  Ensure actions cannot be applied to unknown rooms.
6.  Test both successful and rejected actions.

Prototype:

``` prolog
:- module(actions, [
    action/1,
    applicable/2
]).

:- use_module(domain).

action(turn_on(Room)) :-
    room(Room).

action(turn_off(Room)) :-
    room(Room).

applicable(turn_on(Room), State) :-
    room(Room),
    member(light(Room, off), State).

applicable(turn_off(Room), State) :-
    room(Room),
    member(light(Room, on), State).
```

**Deliverable:** working `actions.pl`.

**Dependencies:** needs the agreed room/status naming and `domain.pl`
interface. Can use a temporary stub while Member 1 works.

**Can start:** Day 1.

------------------------------------------------------------------------

## Member 3 --- State transition engine

**Files:** `prolog/state.pl`

**Purpose:** apply a valid action to a state and produce a new state.

Tasks:

1.  Implement `result(Action, OldState, NewState)`.
2.  Check action applicability before applying it.
3.  Change only the targeted room's status.
4.  Preserve the other rooms' statuses.
5.  Implement `goal_reached(State, Goal)` for partial goals.
6.  Test every transition, including invalid actions.

Prototype:

``` prolog
:- module(state, [
    result/3,
    goal_reached/2
]).

:- use_module(actions).

result(turn_on(Room), OldState, NewState) :-
    applicable(turn_on(Room), OldState),
    replace_status(OldState, Room, on, NewState).

result(turn_off(Room), OldState, NewState) :-
    applicable(turn_off(Room), OldState),
    replace_status(OldState, Room, off, NewState).

% TODO: implement replace_status/4
% TODO: implement goal_reached/2
```

Suggested helper behavior:

``` text
replace_status(
    OldState,
    TargetRoom,
    DesiredStatus,
    NewState
)
```

Example:

``` text
Old:
[living_room-off, bedroom-on, kitchen-off, bathroom-on]

Action:
turn_on(living_room)

New:
[living_room-on, bedroom-on, kitchen-off, bathroom-on]
```

**Deliverable:** working `state.pl` and transition examples.

**Dependencies:** depends on Member 2's `applicable/2` interface. Can
implement against the agreed interface and a temporary stub.

**Can start:** Day 1.

------------------------------------------------------------------------

## Member 4 --- Planning algorithm

**Files:** `prolog/planner.pl`

**Purpose:** search for an ordered action sequence that reaches the
goal.

Tasks:

1.  Implement `plan(Initial, Goal, MaxDepth, Plan)`.
2.  Validate the initial state and goal through the agreed public
    interface (or rely on `main.pl` to validate, but document the
    decision).
3.  Implement depth-limited DFS.
4.  Use recursion for continued search.
5.  Use Prolog backtracking to try alternative actions.
6.  Track visited states along the current path to avoid loops.
7.  Decrease the remaining depth after every action.
8.  Return `[]` if the initial state already satisfies the goal.
9.  Fail cleanly if no plan is found within the limit.

Algorithm outline:

``` text
dfs(CurrentState, Goal, RemainingDepth, Visited, Plan):

    If CurrentState satisfies Goal:
        Plan = []
        succeed

    If RemainingDepth = 0:
        fail

    Generate a candidate Action
    Check Action is applicable
    Apply Action to get NextState
    Ensure NextState is not already in Visited

    Recursively search:
        dfs(
            NextState,
            Goal,
            RemainingDepth - 1,
            [NextState | Visited],
            RemainingPlan
        )

    Plan = [Action | RemainingPlan]
```

Prototype:

``` prolog
:- module(planner, [
    plan/4
]).

:- use_module(actions).
:- use_module(state).

plan(Initial, Goal, MaxDepth, Plan) :-
    integer(MaxDepth),
    MaxDepth >= 0,
    dfs(Initial, Goal, MaxDepth, [Initial], Plan).

% TODO: implement DFS base case
% TODO: implement DFS recursive case
```

**Deliverable:** working `planner.pl`, with successful and unsuccessful
planning examples.

**Dependencies:** uses `applicable/2` from Member 2 and `result/3`,
`goal_reached/2` from Member 3. Can start using stubs and the contract.

**Can start:** Day 1.

**Algorithm note:** depth-limited DFS finds a valid plan within the
depth bound, but it does not guarantee the shortest plan. For this
four-room project, that is acceptable. The team must avoid claiming
optimality.

------------------------------------------------------------------------

## Member 5 --- Execution engine, application integration, and Prolog bridge

**Files:** `prolog/execution.pl`, `prolog/main.pl`, `prolog/bridge.pl`

**Purpose:** turn the planner output into actual simulated state changes
and expose a stable interface to the GUI.

### A. `execution.pl`

Implement:

``` prolog
execute_plan(Initial, Plan, FinalState, Trace).
```

Responsibilities:

1.  Receive the initial state and an ordered plan.
2.  Apply the first action using `result/3`.
3.  Continue applying each action to the latest state.
4.  Record each step in the trace.
5.  Return the final state.
6.  Verify the final state satisfies the goal in the application layer.

Suggested trace representation:

``` prolog
[
    step(
        turn_on(living_room),
        OldState1,
        NewState1
    ),
    step(
        turn_off(bedroom),
        OldState2,
        NewState2
    )
]
```

A compact trace containing only action, room, old status, and new status
is also acceptable, provided the GUI can display the execution result.

### B. `main.pl`

Expose a small public API:

``` prolog
solve(Initial, Goal, Result).
manual_action(Initial, Action, Result).
```

Recommended result structure for planning:

``` prolog
result(
    success,
    Plan,
    Trace,
    FinalState
).
```

If no plan is found:

``` prolog
result(
    failure,
    no_valid_plan,
    Initial
).
```

The exact representation can be adjusted, but it must be documented and
consistently used by the bridge.

`solve/3` should:

1.  Validate the initial state.
2.  Validate the goal.
3.  Call `plan/4`.
4.  Call `execute_plan/4`.
5.  Confirm the final state satisfies the goal.
6.  Return success/failure and the relevant outputs.

`manual_action/3` should:

1.  Validate the current state.
2.  Apply the requested action through `result/3`.
3.  Return the updated state.
4.  Reject invalid operations.

### C. `bridge.pl`

Provide a JSON interface for Python.

Recommended request types:

**Plan and execute request**

``` json
{
  "operation": "solve",
  "initial": [
    {"room": "living_room", "status": "off"},
    {"room": "bedroom", "status": "on"},
    {"room": "kitchen", "status": "off"},
    {"room": "bathroom", "status": "on"}
  ],
  "goal": [
    {"room": "living_room", "status": "on"},
    {"room": "bedroom", "status": "off"}
  ]
}
```

**Manual action request**

``` json
{
  "operation": "manual_action",
  "initial": [
    {"room": "living_room", "status": "off"},
    {"room": "bedroom", "status": "on"},
    {"room": "kitchen", "status": "off"},
    {"room": "bathroom", "status": "on"}
  ],
  "action": {
    "type": "turn_on",
    "room": "living_room"
  }
}
```

Recommended successful response:

``` json
{
  "status": "success",
  "plan": [
    {"type": "turn_on", "room": "living_room"},
    {"type": "turn_off", "room": "bedroom"}
  ],
  "trace": [
    {
      "type": "turn_on",
      "room": "living_room",
      "before": "off",
      "after": "on"
    },
    {
      "type": "turn_off",
      "room": "bedroom",
      "before": "on",
      "after": "off"
    }
  ],
  "final_state": [
    {"room": "living_room", "status": "on"},
    {"room": "bedroom", "status": "off"},
    {"room": "kitchen", "status": "off"},
    {"room": "bathroom", "status": "on"}
  ]
}
```

Recommended failure response:

``` json
{
  "status": "failure",
  "message": "Invalid room or no valid plan found"
}
```

The implementation should distinguish invalid input from a valid input
for which no plan was found.

**Bridge requirements:**

-   Use SWI-Prolog JSON support (`library(http/json)`).
-   Read one JSON request from standard input.
-   Write exactly one JSON response to standard output.
-   Send debugging messages to standard error, not standard output.
-   Convert room/status strings through an explicit whitelist of the
    four rooms and two statuses.
-   Do not create arbitrary atoms from untrusted GUI strings.
-   Return structured errors instead of crashing.

**Deliverable:** `execution.pl`, `main.pl`, and `bridge.pl`.

**Dependencies:** can create skeletons immediately. Final integration
requires Member 2, 3, and 4's agreed interfaces.

**Can start:** Day 1.

------------------------------------------------------------------------

## Member 6 --- Testing and validation

**Files:** `prolog/tests.pl`, `docs/test_results.md`

**Purpose:** prove that the system plans and executes correctly.

Use SWI-Prolog's PlUnit framework.

Minimum tests:

1.  Valid room facts.
2.  Valid default initial state.
3.  Reject a state with a missing room.
4.  Reject duplicate room entries.
5.  Reject an unknown room.
6.  Turn ON a room that is OFF.
7.  Turn OFF a room that is ON.
8.  Reject turning ON a room already ON.
9.  Reject turning OFF a room already OFF.
10. Verify that other rooms do not change after an action.
11. Plan for one target room.
12. Plan for multiple target rooms.
13. Empty plan when the goal is already reached.
14. Fail for an invalid goal.
15. Execute a plan and verify the final state.
16. Verify every trace step is a legal transition.

Three required demonstration queries should include:

**Test A --- one room**

``` text
Initial: living_room off
Goal:    living_room on
Expected: turn_on(living_room)
```

**Test B --- multiple rooms**

``` text
Initial:
living_room off
bedroom on
kitchen off
bathroom on

Goal:
living_room on
bedroom off
kitchen on

Expected:
a valid plan containing the three required changes
```

**Test C --- invalid target**

``` text
Goal:
swimming_pool on

Expected:
input validation failure
```

Also test the difference between:

-   Invalid input.
-   Valid input but no plan within the configured depth.
-   Goal already satisfied.

**Deliverable:** executable `tests.pl` and a short test-results document
showing test names, expected results, and actual results.

**Dependencies:** can prepare tests from the contract on Day 1. Full
execution requires the modules to be available.

------------------------------------------------------------------------

## Member 7 --- GUI and Python-Prolog client

**Files:** `gui/app.py`, `gui/styles.py`, `gui/prolog_client.py`

**Purpose:** provide a usable visual interface for manual control and
planning/execution.

### A. `app.py`

Implement:

-   Main application window.
-   Four room cards.
-   Current ON/OFF status for each room.
-   Manual `Turn ON` / `Turn OFF` buttons.
-   Desired-state selectors (`Keep current`, `ON`, `OFF`).
-   `Generate Plan & Execute` button.
-   Execution log.
-   Final result indicator.
-   Input/error messages.

### B. `styles.py`

Keep visual styling separate:

-   Colors.
-   Fonts.
-   Spacing.
-   Button styles.
-   Room-card styles.
-   Status indicators.

### C. `prolog_client.py`

Implement functions such as:

``` python
def manual_action(initial_state, action):
    """Send a manual action request to Prolog and return JSON result."""

def solve_and_execute(initial_state, goal):
    """Ask Prolog to plan and execute the goal, then return the result."""
```

Use `subprocess.run` to launch SWI-Prolog and send JSON to the bridge.
Set a timeout, capture errors, and parse the JSON response.

The GUI should not implement the planning algorithm or independently
decide which actions are needed. All planning and state transitions must
be performed by Prolog.

### GUI development stages

**Stage 1 --- Mock UI:** build the room cards, controls, and result area
using temporary local data. This can start on Day 1.

**Stage 2 --- Manual control connection:** connect room buttons to
`manual_action`.

**Stage 3 --- Planning connection:** connect goal selectors to
`solve_and_execute`.

**Stage 4 --- Execution display:** show each trace step and update the
displayed room statuses.

**Stage 5 --- Error handling:** show invalid input, no plan, and
connection errors clearly.

**Deliverable:** a working Tkinter GUI connected to the Prolog backend.

**Dependencies:** visual design has no dependency. Final connection
depends on Member 5's bridge contract.

------------------------------------------------------------------------

## 7. Parallel development and dependencies

All seven members should start on Day 1. Nobody should wait for another
member to finish the entire project.

The way to achieve this is to freeze the shared contract first, then
allow members to implement against it. Temporary stubs and mock data are
allowed during development, but must be replaced by the real modules
before integration.

### 7.1 Dependency table

  Member                       Can start immediately?   Needs for final integration
  ---------------------------- ------------------------ ---------------------------------------------
  1 --- Domain                 Yes                      None
  2 --- Actions                Yes                      Domain contract
  3 --- State                  Yes                      Actions contract
  4 --- Planner                Yes                      Actions and State interfaces
  5 --- Execution/API/Bridge   Yes                      State, Planner, Domain interfaces
  6 --- Testing                Yes                      Shared contract; real modules for final run
  7 --- GUI                    Yes                      Bridge JSON contract for connection

### 7.2 Dependency diagram

``` text
                         SHARED CONTRACT
                               |
          +--------------------+--------------------+
          |                    |                    |
          v                    v                    v
      Member 1             Member 6             Member 7
      domain.pl            tests.pl             Mock GUI
          |                                       |
          v                                       |
      Member 2                                    |
      actions.pl                                  |
          |                                       |
          v                                       |
      Member 3                                    |
      state.pl                                    |
          |                                       |
          v                                       |
      Member 4                                    |
      planner.pl                                  |
          |                                       |
          v                                       |
      Member 5                                    |
      execution/main/bridge                       |
          |                                       |
          +-------------------+-------------------+
                              |
                              v
                     GUI + Backend Integration
                              |
                              v
                      Full System Testing
```

This is a dependency diagram, not a requirement to work sequentially.
Members 3--5 can implement against the frozen interfaces and temporary
stubs while earlier modules are being completed.

### 7.3 Integration checkpoints

-   **Checkpoint 1:** Domain and action interfaces compile.
-   **Checkpoint 2:** one action correctly changes a state.
-   **Checkpoint 3:** planner returns a valid plan for one-room and
    multi-room goals.
-   **Checkpoint 4:** execution applies the plan and returns a correct
    final state.
-   **Checkpoint 5:** JSON bridge works independently of the GUI.
-   **Checkpoint 6:** GUI manual controls and planning/execution both
    work.
-   **Checkpoint 7:** automated tests pass on the integrated project.

Do not wait until the last day to integrate. Merge and test small pieces
as soon as their interfaces are ready.

------------------------------------------------------------------------

## 8. Suggested 7-day implementation schedule

This is a suggested schedule, not a course deadline.

  -----------------------------------------------------------------------
  Day               Backend members   Testing member    GUI member
  ----------------- ----------------- ----------------- -----------------
  1                 Agree contract;   Prepare test      Build mock GUI
                    create module     cases             
                    skeletons                           

  2                 Implement domain, Write PlUnit      Finish room cards
                    actions,          tests against     and controls
                    transitions,      contract          
                    planner                             

  3                 Finish planning   Test available    Add desired-state
                    and execution     modules           selectors and log

  4                 Integrate         Run module tests  Implement Python
                    `main.pl` and                       client against
                    JSON bridge                         bridge

  5                 Fix integration   Test manual and   Connect manual
                    issues            automatic         controls and
                                      operations        planning

  6                 Fix bugs and edge Full regression   Display execution
                    cases             tests             trace and errors

  7                 Freeze final      Verify acceptance Final GUI checks
                    version           tests             and demo
                                                        rehearsal
  -----------------------------------------------------------------------

### Suggested daily workflow

1.  Each member works on their assigned branch.
2.  Commit small, meaningful changes.
3.  Push changes and open a Pull Request.
4.  Review the interface and test the changed module.
5.  Merge only when the module passes its basic tests.
6.  Keep `main` runnable.

Suggested branches:

``` text
main
feature/domain
feature/actions
feature/state
feature/planner
feature/execution-bridge
feature/tests
feature/gui
```

------------------------------------------------------------------------

## 9. Detailed test scenarios and expected behavior

### Scenario 1 --- Manual turn ON

Initial state:

``` prolog
[
    light(living_room, off),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]
```

User presses `Turn ON` for Living Room.

Expected:

``` prolog
[
    light(living_room, on),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]
```

Only Living Room changes.

### Scenario 2 --- Manual turn OFF

Initial state has Bedroom ON.

User presses `Turn OFF` for Bedroom.

Expected: Bedroom becomes OFF; all other rooms remain unchanged.

### Scenario 3 --- Automatic multi-room planning and execution

Initial:

``` prolog
[
    light(living_room, off),
    light(bedroom, on),
    light(kitchen, off),
    light(bathroom, on)
]
```

Goal:

``` prolog
[
    light(living_room, on),
    light(bedroom, off),
    light(kitchen, on)
]
```

Expected plan: three valid actions, in any order that is legal.

Expected final state:

``` prolog
[
    light(living_room, on),
    light(bedroom, off),
    light(kitchen, on),
    light(bathroom, on)
]
```

### Scenario 4 --- Goal already reached

If the current state already satisfies the goal:

-   Planner returns `[]`.
-   Execution performs zero actions.
-   GUI displays `Goal already reached`.
-   Final state remains unchanged.

### Scenario 5 --- Invalid room

A goal referencing `swimming_pool` must be rejected during validation.
It must not be treated as a normal planning failure.

### Scenario 6 --- Invalid manual action

Trying to turn ON an already ON light must be rejected as an
inapplicable action. The state must remain unchanged.

### Scenario 7 --- No plan within depth limit

A valid goal that is not reached within the configured search depth
should return a clear failure. The GUI should not claim that the goal is
impossible in all circumstances; it should say no plan was found within
the current search limit.

------------------------------------------------------------------------

## 10. Acceptance criteria --- when is the project complete?

The project is ready for demonstration when all of the following are
true:

### Prolog logic

-   [ ] Four rooms are represented.
-   [ ] ON/OFF statuses are represented.
-   [ ] Initial state is represented as a list.
-   [ ] Partial goals are supported.
-   [ ] Turn-on and turn-off actions are defined.
-   [ ] Invalid actions are rejected.
-   [ ] State transitions update only the target room.
-   [ ] Goal checking works.
-   [ ] Planning uses recursion and backtracking.
-   [ ] Visited-state checking prevents loops along the current search
    path.
-   [ ] Depth limit is respected.
-   [ ] A plan is returned for valid solvable examples.
-   [ ] An empty plan is returned when the goal is already satisfied.

### Execution

-   [ ] Every action in a returned plan is applied to the current state.
-   [ ] The execution trace records each step.
-   [ ] The final state is returned.
-   [ ] The final state satisfies the requested goal.
-   [ ] Failed execution does not falsely report success.

### GUI and integration

-   [ ] Four rooms are displayed.
-   [ ] Current light status is visible.
-   [ ] Manual ON/OFF controls work through Prolog.
-   [ ] Desired-state selectors work.
-   [ ] Generate Plan & Execute works.
-   [ ] Execution steps are displayed.
-   [ ] Room statuses update after execution.
-   [ ] Invalid input and failure messages are displayed.
-   [ ] Python communicates with Prolog through the agreed JSON
    contract.

### Testing and delivery

-   [ ] At least three valid demonstration queries are available.
-   [ ] Invalid-input tests are available.
-   [ ] Manual action tests pass.
-   [ ] Planning tests pass.
-   [ ] Execution tests pass.
-   [ ] The integrated project runs from the documented entry point.
-   [ ] Each team member can explain their module.

------------------------------------------------------------------------

## 11. What is required by the brief vs. what we are adding?

  -----------------------------------------------------------------------
  Feature                             Status
  ----------------------------------- -----------------------------------
  Action representation               Explicitly required by the project
                                      idea

  State representation                Explicitly required

  Goal state                          Explicitly required

  Planning rules                      Explicitly required

  Three test queries                  Explicitly required

  Four-room example                   Our chosen scope

  Manual GUI controls                 Our extension

  Automatic plan execution            Our extension to demonstrate state
                                      changes

  Execution trace                     Our extension

  Python/Tkinter GUI                  Optional GUI bonus route

  Real IoT hardware                   Not required and not included
  -----------------------------------------------------------------------

The team should prioritize the Prolog requirements first. The GUI is
valuable, but it must not replace or hide the Prolog logic.

------------------------------------------------------------------------

## 12. Recommended demo sequence

Use this order in the final presentation:

1.  Introduce the four rooms and the light-state representation.
2.  Show the current house state.
3.  Demonstrate manual control: turn ON one room and show the updated
    state.
4.  Set a multi-room goal.
5.  Press `Generate Plan & Execute`.
6.  Show the generated plan.
7.  Show the execution trace and room status changes.
8.  Show the final state and `Goal Reached`.
9.  Demonstrate an invalid room or invalid action.
10. Show the Prolog predicates and explain Facts, Rules, Lists,
    Recursion, and Backtracking.

This sequence demonstrates both the logic-programming work and the
user-facing application.

------------------------------------------------------------------------

## 13. Final decisions to freeze before coding

The team should confirm these decisions in its first meeting:

1.  Four rooms only.
2.  `light(Room, Status)` for state entries.
3.  `turn_on(Room)` and `turn_off(Room)` for actions.
4.  Partial goals are allowed.
5.  Depth-limited DFS with visited-state checking.
6.  Planning and execution both run in Prolog.
7.  Manual control also calls Prolog.
8.  Python/Tkinter is presentation and input only.
9.  JSON is the Python-Prolog bridge format.
10. No physical smart-home hardware is included.

**Most important rule:** Python must not independently implement the
planning algorithm or change the authoritative house state. Prolog owns
the domain rules, planning, and state transitions. The GUI sends
requests and displays the results.
