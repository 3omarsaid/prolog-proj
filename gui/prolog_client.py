"""Prolog Client Interface for Smart Home Lighting System.

Communicates with SWI-Prolog backend via the stdio JSON bridge.
Handles process lifecycle, timeouts, JSON serialization, and error translation.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional


class PrologClientError(Exception):
    """Base exception for all Prolog client errors."""
    pass


class PrologNotFoundError(PrologClientError):
    """Raised when the SWI-Prolog binary cannot be found."""
    pass


class PrologTimeoutError(PrologClientError):
    """Raised when a query to Prolog times out."""
    pass


class PrologJSONError(PrologClientError):
    """Raised when Prolog returns invalid or malformed JSON."""
    pass


class PrologExecutionError(PrologClientError):
    """Raised when Prolog reports an operational or validation failure."""
    def __init__(self, error_type: str, message: str) -> None:
        super().__init__(f"[{error_type}] {message}")
        self.error_type = error_type
        self.message = message


class PrologClient:
    """Manages communication with the Prolog JSON bridge."""

    DEFAULT_WINDOWS_PATHS = [
        r"C:\Program Files\swipl\bin\swipl.exe",
        r"C:\Program Files (x86)\swipl\bin\swipl.exe",
        r"C:\swipl\bin\swipl.exe",
        os.path.expanduser(r"~\AppData\Local\Programs\swipl\bin\swipl.exe"),
    ]

    def __init__(
        self,
        swipl_path: Optional[str] = None,
        bridge_path: Optional[str] = None,
        timeout: float = 10.0,
    ) -> None:
        """Initialize the client.

        Args:
            swipl_path: Custom path to SWI-Prolog executable.
            bridge_path: Custom path to bridge.pl.
            timeout: Subprocess execution timeout in seconds.
        """
        self.timeout = timeout
        self.swipl_path = self._find_swipl(swipl_path)
        self.bridge_path = self._find_bridge(bridge_path)

    @classmethod
    def _find_swipl(cls, override_path: Optional[str] = None) -> str:
        """Locates the SWI-Prolog executable."""
        if override_path and os.path.isfile(override_path):
            return override_path

        env_path = os.environ.get("SWIPL_PATH")
        if env_path and os.path.isfile(env_path):
            return env_path

        which_path = shutil.which("swipl")
        if which_path:
            return which_path

        if os.name == "nt":
            for win_path in cls.DEFAULT_WINDOWS_PATHS:
                if os.path.isfile(win_path):
                    return win_path

        raise PrologNotFoundError(
            "SWI-Prolog executable ('swipl') was not found. "
            "Please install SWI-Prolog and ensure it is in your system PATH, "
            "or set the SWIPL_PATH environment variable."
        )

    @staticmethod
    def _find_bridge(override_path: Optional[str] = None) -> str:
        """Locates the bridge.pl file relative to this script or project root."""
        if override_path and os.path.isfile(override_path):
            return override_path

        current_dir = Path(__file__).resolve().parent
        # Look in ../prolog/bridge.pl
        candidate1 = (current_dir.parent / "prolog" / "bridge.pl").resolve()
        if candidate1.is_file():
            return str(candidate1)

        # Look in ./prolog/bridge.pl
        candidate2 = (current_dir / "prolog" / "bridge.pl").resolve()
        if candidate2.is_file():
            return str(candidate2)

        # Look in workspace root
        candidate3 = Path("prolog/bridge.pl").resolve()
        if candidate3.is_file():
            return str(candidate3)

        raise FileNotFoundError(
            f"Could not locate 'prolog/bridge.pl'. Checked: {candidate1}, {candidate2}, {candidate3}"
        )

    def send_request(self, payload: Dict[str, Any]) -> Dict[str, Any]:
        """Sends a JSON request to the Prolog bridge and returns parsed response.

        Args:
            payload: Request dictionary to serialize to JSON.

        Returns:
            Parsed JSON response dictionary from Prolog.

        Raises:
            PrologTimeoutError: If execution exceeds configured timeout.
            PrologExecutionError: If Prolog returns status: 'failure'.
            PrologJSONError: If stdout cannot be decoded as JSON.
            PrologClientError: On unexpected subprocess failures.
        """
        request_json = json.dumps(payload)
        cmd = [
            self.swipl_path,
            "-q",
            "-s",
            self.bridge_path,
            "-g",
            "run_bridge",
            "-t",
            "halt",
        ]

        try:
            result = subprocess.run(
                cmd,
                input=request_json,
                text=True,
                capture_output=True,
                timeout=self.timeout,
                check=False,
            )
        except subprocess.TimeoutExpired as e:
            raise PrologTimeoutError(
                f"Prolog execution timed out after {self.timeout} seconds."
            ) from e
        except OSError as e:
            raise PrologClientError(f"Failed to execute SWI-Prolog process: {e}") from e

        stdout_clean = result.stdout.strip()
        if not stdout_clean:
            stderr_info = result.stderr.strip() or "No error output."
            raise PrologClientError(
                f"Prolog process returned empty response (code {result.returncode}). Stderr: {stderr_info}"
            )

        try:
            response: Dict[str, Any] = json.loads(stdout_clean)
        except json.JSONDecodeError as e:
            raise PrologJSONError(
                f"Failed to parse JSON response from Prolog: {e}. Output was: {stdout_clean[:200]}"
            ) from e

        if response.get("status") == "failure":
            error_type = str(response.get("error_type", "unknown_error"))
            message = str(response.get("message", "Prolog operation failed."))
            raise PrologExecutionError(error_type=error_type, message=message)

        return response

    def get_initial_state(self) -> List[Dict[str, str]]:
        """Fetches the default initial house state from Prolog."""
        res = self.send_request({"operation": "get_initial_state"})
        return res.get("initial_state", [])

    def manual_action(
        self, current_state: List[Dict[str, str]], room: str, action_type: str
    ) -> Dict[str, Any]:
        """Applies a single manual action (turn_on / turn_off) via Prolog.

        Args:
            current_state: Current list of room statuses.
            room: Target room ('living_room', 'bedroom', 'kitchen', 'bathroom').
            action_type: Desired action ('turn_on' or 'turn_off').

        Returns:
            Dictionary containing updated 'final_state' and 'trace'.
        """
        payload = {
            "operation": "manual_action",
            "initial": current_state,
            "action": {
                "type": action_type,
                "room": room,
            },
        }
        return self.send_request(payload)

    def solve_and_execute(
        self,
        current_state: List[Dict[str, str]],
        goal: List[Dict[str, str]],
        max_depth: int = 10,
    ) -> Dict[str, Any]:
        """Computes a plan and executes it sequentially via Prolog.

        Args:
            current_state: Current complete house state.
            goal: Desired partial or complete goal state.
            max_depth: Maximum search depth.

        Returns:
            Dictionary containing 'plan', 'trace', 'final_state', and 'goal_reached'.
        """
        payload = {
            "operation": "solve",
            "initial": current_state,
            "goal": goal,
            "max_depth": max_depth,
        }
        return self.send_request(payload)
