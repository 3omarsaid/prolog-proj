# Smart Home Lighting Control (SWI-Prolog + Optional GUI)

Logic Programming Course Project — **Scenario 1.1: Smart Home Lighting Control**
> *"Turn on the lights in the living room and turn off the lights in the bedroom."*

## Project Structure

- `prolog/domain.pl` — Rooms, statuses, initial state, goal state, `valid_state/1`, `valid_goal/1`
- `prolog/actions.pl` — Supported actions (`turn_on/1`, `turn_off/1`) and preconditions (`applicable/2`)
- `prolog/state.pl` — State transition relations (`result/3`, `replace_status/4`) and `goal_reached/2`
- `prolog/planner.pl` — Depth-limited DFS planning rules (`plan/2,3,4`, `dfs/5`, `relevant_action/3`)
- `prolog/execution.pl` — Sequential plan execution and trace generation (`execute_plan/4`)
- `prolog/main.pl` — Unified facade (`solve/2,3,4`, `manual_action/3,4`, `manual_action_by_room/4`)
- `prolog/bridge.pl` — SWI-Prolog JSON bridge (`run_bridge/0`)
- `prolog/tests.pl` — Three sample valid queries (`run_all_tests/0`)
- `gui/` — Optional Tkinter GUI (bonus): `app.py`, `styles.py`, `prolog_client.py`

## How to Run

### 1. Run the 3 Sample Valid Queries (SWI-Prolog)
```bash
swipl -q -s prolog/tests.pl -g "run_all_tests" -t halt
```

### 2. Run Interactive Prolog Queries
```bash
swipl -s prolog/domain.pl -s prolog/actions.pl -s prolog/state.pl -s prolog/planner.pl -s prolog/execution.pl -s prolog/main.pl
```

### 3. Run the Optional GUI (Bonus)
```bash
python gui/app.py
```
