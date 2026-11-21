"""Automated test suite for gui/prolog_client.py."""

import unittest
from gui.prolog_client import (
    PrologClient,
    PrologClientError,
    PrologExecutionError,
)


class TestPrologClient(unittest.TestCase):
    def setUp(self) -> None:
        self.client = PrologClient()

    def test_client_finds_swipl(self) -> None:
        self.assertTrue(bool(self.client.swipl_path))
        self.assertTrue(bool(self.client.bridge_path))

    def test_get_initial_state(self) -> None:
        state = self.client.get_initial_state()
        self.assertEqual(len(state), 4)
        rooms = {item["room"]: item["status"] for item in state}
        self.assertEqual(rooms["living_room"], "off")
        self.assertEqual(rooms["bedroom"], "on")
        self.assertEqual(rooms["kitchen"], "off")
        self.assertEqual(rooms["bathroom"], "on")

    def test_manual_action_success(self) -> None:
        state0 = self.client.get_initial_state()
        # living_room is off, turn it on
        result = self.client.manual_action(state0, "living_room", "turn_on")
        self.assertEqual(result["status"], "success")
        new_state = {item["room"]: item["status"] for item in result["final_state"]}
        self.assertEqual(new_state["living_room"], "on")
        self.assertEqual(new_state["bedroom"], "on")

    def test_manual_action_inapplicable_rejection(self) -> None:
        state0 = self.client.get_initial_state()
        # bedroom is already on, turning on should raise PrologExecutionError
        with self.assertRaises(PrologExecutionError) as ctx:
            self.client.manual_action(state0, "bedroom", "turn_on")
        self.assertEqual(ctx.exception.error_type, "inapplicable_action")

    def test_solve_and_execute_success(self) -> None:
        state0 = self.client.get_initial_state()
        goal = [
            {"room": "living_room", "status": "on"},
            {"room": "bedroom", "status": "off"},
        ]
        result = self.client.solve_and_execute(state0, goal)
        self.assertEqual(result["status"], "success")
        self.assertTrue(result["goal_reached"])
        self.assertEqual(len(result["plan"]), 2)
        self.assertEqual(len(result["trace"]), 2)
        final_rooms = {item["room"]: item["status"] for item in result["final_state"]}
        self.assertEqual(final_rooms["living_room"], "on")
        self.assertEqual(final_rooms["bedroom"], "off")
        self.assertEqual(final_rooms["kitchen"], "off")
        self.assertEqual(final_rooms["bathroom"], "on")

    def test_solve_invalid_goal_rejection(self) -> None:
        state0 = self.client.get_initial_state()
        goal = [{"room": "swimming_pool", "status": "on"}]
        with self.assertRaises(PrologExecutionError) as ctx:
            self.client.solve_and_execute(state0, goal)
        self.assertEqual(ctx.exception.error_type, "validation_error")

    def test_solve_already_reached_goal(self) -> None:
        state0 = self.client.get_initial_state()
        # living_room is already off
        goal = [{"room": "living_room", "status": "off"}]
        result = self.client.solve_and_execute(state0, goal)
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["plan"], [])
        self.assertEqual(result["trace"], [])
        self.assertTrue(result["goal_reached"])


if __name__ == "__main__":
    unittest.main()
