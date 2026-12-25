"""Prolog Client Interface for Smart Home Lighting System.

Secondary GUI Ownership: [Member 7 - bridge.pl]
Communicates with the SWI-Prolog JSON bridge over standard input/output.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional


class PrologError(Exception):
    """Exception raised for Prolog bridge or execution failures."""
    def __init__(self, error_type: str, message: str = "") -> None:
        super().__init__(f"[{error_type}] {message}" if message else error_type)
        self.error_type = error_type
        self.message = message


# Aliases for backward compatibility
PrologClientError = PrologError
PrologExecutionError = PrologError


class PrologClient:
    """Simple client to call Prolog via subprocess and exchange JSON."""

    def __init__(self, swipl_path: Optional[str] = None, timeout: float = 10.0) -> None:
        self.timeout = timeout
        self.swipl_path = swipl_path or self._find_swipl()
        self.bridge_path = str(Path(__file__).parent.parent / "prolog" / "bridge.pl")

    @staticmethod
    def _find_swipl() -> str:
        """Finds SWI-Prolog binary on PATH, SWIPL_PATH, or standard Windows locations."""
        if env_path := os.environ.get("SWIPL_PATH"):
            if os.path.isfile(env_path):
                return env_path
        if which_path := shutil.which("swipl"):
            return which_path
        windows_defaults = [
            r"C:\Program Files\swipl\bin\swipl.exe",
            r"C:\Program Files (x86)\swipl\bin\swipl.exe",
            r"C:\swipl\bin\swipl.exe",
        ]
        for path in windows_defaults:
            if os.path.isfile(path):
                return path
        raise PrologError("not_found", "SWI-Prolog executable ('swipl') not found.")

    def send_request(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        """Sends a JSON request to Prolog bridge and returns the parsed response."""
        cmd = [self.swipl_path, "-q", "-s", self.bridge_path, "-g", "run_bridge", "-t", "halt"]
        try:
            res = subprocess.run(
                cmd,
                input=json.dumps(payload),
                text=True,
                capture_output=True,
                timeout=self.timeout,
            )
            data = json.loads(res.stdout.strip())
        except Exception as e:
            raise PrologError("bridge_error", str(e)) from e

        if data.get("status") == "failure":
            raise PrologError(data.get("error_type", "failure"), data.get("message", ""))
        return data

    def get_initial_state(self) -> List[Dict[str, str]]:
        """Returns the default initial house state from Prolog."""
        return self.send_request({"operation": "get_initial_state"}).get("initial_state", [])

    def manual_action(self, state: List[Dict[str, str]], room: str, action_type: str) -> Dict[str, Any]:
        """Applies a manual turn_on or turn_off action via Prolog."""
        payload = {
            "operation": "manual_action",
            "initial": state,
            "action": {"type": action_type, "room": room},
        }
        return self.send_request(payload)

    def solve_and_execute(
        self, state: List[Dict[str, str]], goal: List[Dict[str, str]], max_depth: int = 10
    ) -> Dict[str, Any]:
        """Asks Prolog to plan and execute actions to reach the goal."""
        payload = {
            "operation": "solve",
            "initial": state,
            "goal": goal,
            "max_depth": max_depth,
        }
        return self.send_request(payload)
