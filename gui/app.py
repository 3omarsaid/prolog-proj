"""Smart Home Lighting Control Application (Tkinter GUI).

Provides an interactive dashboard for manual light control and automated
goal planning & execution, powered strictly by the SWI-Prolog logic backend.
"""

from __future__ import annotations

import sys
import tkinter as tk
from tkinter import messagebox, ttk
from typing import Any, Dict, List, Optional

try:
    from gui.prolog_client import PrologClient, PrologClientError, PrologExecutionError
    from gui.styles import (
        BG_CARD,
        BG_CONTROL,
        BG_MAIN,
        BORDER_COLOR,
        BTN_OFF_BG,
        BTN_ON_BG,
        BTN_PRIMARY_BG,
        BTN_SECONDARY_BG,
        ERROR_COLOR,
        FONT_BODY,
        FONT_BUTTON,
        FONT_CODE,
        FONT_ROOM_NAME,
        FONT_SECTION,
        FONT_STATUS_BADGE,
        FONT_SUBTITLE,
        FONT_TITLE,
        INFO_COLOR,
        ROOM_METADATA,
        STATUS_OFF_BG,
        STATUS_OFF_BORDER,
        STATUS_OFF_FG,
        STATUS_ON_BG,
        STATUS_ON_BORDER,
        STATUS_ON_FG,
        SUCCESS_COLOR,
        TEXT_MUTED,
        TEXT_PRIMARY,
        TEXT_SECONDARY,
    )
except ImportError:
    from prolog_client import PrologClient, PrologClientError, PrologExecutionError
    from styles import (
        BG_CARD,
        BG_CONTROL,
        BG_MAIN,
        BORDER_COLOR,
        BTN_OFF_BG,
        BTN_ON_BG,
        BTN_PRIMARY_BG,
        BTN_SECONDARY_BG,
        ERROR_COLOR,
        FONT_BODY,
        FONT_BUTTON,
        FONT_CODE,
        FONT_ROOM_NAME,
        FONT_SECTION,
        FONT_STATUS_BADGE,
        FONT_SUBTITLE,
        FONT_TITLE,
        INFO_COLOR,
        ROOM_METADATA,
        STATUS_OFF_BG,
        STATUS_OFF_BORDER,
        STATUS_OFF_FG,
        STATUS_ON_BG,
        STATUS_ON_BORDER,
        STATUS_ON_FG,
        SUCCESS_COLOR,
        TEXT_MUTED,
        TEXT_PRIMARY,
        TEXT_SECONDARY,
    )


class SmartHomeApp:
    """Main GUI Application window and interaction controller."""

    SUPPORTED_ROOMS = ["living_room", "bedroom", "kitchen", "bathroom"]

    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.root.title("Smart Home Lighting Control — Prolog Backend")
        self.root.geometry("1020x760")
        self.root.minsize(920, 680)
        self.root.configure(bg=BG_MAIN)

        # Initialize Prolog client
        try:
            self.client = PrologClient()
        except PrologClientError as e:
            messagebox.showerror("Prolog Initialization Error", str(e))
            sys.exit(1)

        # In-memory house state synchronized strictly from Prolog
        self.current_state: List[Dict[str, str]] = []
        self.room_widgets: Dict[str, Dict[str, Any]] = {}
        self.goal_vars: Dict[str, tk.StringVar] = {}

        self._build_ui()
        self._load_initial_state()

    def _build_ui(self) -> None:
        """Constructs all visual components of the dashboard."""
        # Top Header
        header_frame = tk.Frame(self.root, bg=BG_MAIN, pady=12, padx=20)
        header_frame.pack(fill=tk.X)

        title_lbl = tk.Label(
            header_frame,
            text="Smart Home Lighting Control System",
            font=FONT_TITLE,
            fg=TEXT_PRIMARY,
            bg=BG_MAIN,
        )
        title_lbl.pack(anchor=tk.W)

        subtitle_lbl = tk.Label(
            header_frame,
            text="SWI-Prolog Logic Engine | Depth-Limited DFS Planner | Deterministic Execution",
            font=FONT_SUBTITLE,
            fg=TEXT_SECONDARY,
            bg=BG_MAIN,
        )
        subtitle_lbl.pack(anchor=tk.W)

        # Main Container (Split into Left Column: Rooms & Goals, Right Column: Logs)
        main_frame = tk.Frame(self.root, bg=BG_MAIN, padx=20, pady=5)
        main_frame.pack(fill=tk.BOTH, expand=True)

        left_col = tk.Frame(main_frame, bg=BG_MAIN)
        left_col.pack(side=tk.LEFT, fill=tk.BOTH, expand=True, padx=(0, 10))

        right_col = tk.Frame(main_frame, bg=BG_MAIN, width=420)
        right_col.pack(side=tk.RIGHT, fill=tk.BOTH, expand=False, padx=(10, 0))

        # --- Section 1: Room Status Cards & Manual Controls ---
        rooms_section = tk.LabelFrame(
            left_col,
            text=" 🏠 Current House State & Manual Controls ",
            font=FONT_SECTION,
            fg=TEXT_PRIMARY,
            bg=BG_CONTROL,
            padx=12,
            pady=12,
            relief=tk.RIDGE,
            bd=1,
        )
        rooms_section.pack(fill=tk.X, pady=(0, 15))

        grid_frame = tk.Frame(rooms_section, bg=BG_CONTROL)
        grid_frame.pack(fill=tk.X)

        for idx, room in enumerate(self.SUPPORTED_ROOMS):
            row = idx // 2
            col = idx % 2
            card = self._create_room_card(grid_frame, room)
            card.grid(row=row, column=col, padx=8, pady=8, sticky="nsew")
            grid_frame.columnconfigure(col, weight=1)

        # --- Section 2: Desired Goal & Automatic Planning ---
        plan_section = tk.LabelFrame(
            left_col,
            text=" 🎯 Desired Goal & Automated Planning ",
            font=FONT_SECTION,
            fg=TEXT_PRIMARY,
            bg=BG_CONTROL,
            padx=12,
            pady=12,
            relief=tk.RIDGE,
            bd=1,
        )
        plan_section.pack(fill=tk.X)

        selectors_frame = tk.Frame(plan_section, bg=BG_CONTROL)
        selectors_frame.pack(fill=tk.X, pady=(0, 10))

        for idx, room in enumerate(self.SUPPORTED_ROOMS):
            meta = ROOM_METADATA.get(room, {"label": room, "icon": ""})
            row_frame = tk.Frame(selectors_frame, bg=BG_CONTROL)
            row_frame.pack(fill=tk.X, pady=3)

            lbl = tk.Label(
                row_frame,
                text=f"{meta['icon']} {meta['label']}:",
                font=FONT_BODY,
                fg=TEXT_PRIMARY,
                bg=BG_CONTROL,
                width=16,
                anchor=tk.W,
            )
            lbl.pack(side=tk.LEFT)

            var = tk.StringVar(value="Keep Current")
            self.goal_vars[room] = var

            for option in ["Keep Current", "ON", "OFF"]:
                rb = tk.Radiobutton(
                    row_frame,
                    text=option,
                    variable=var,
                    value=option,
                    font=FONT_BODY,
                    fg=TEXT_PRIMARY,
                    bg=BG_CONTROL,
                    activebackground=BG_CONTROL,
                    activeforeground=TEXT_PRIMARY,
                    selectcolor=BG_CARD,
                    padx=6,
                )
                rb.pack(side=tk.LEFT)

        # Action Buttons for Planning
        btn_box = tk.Frame(plan_section, bg=BG_CONTROL)
        btn_box.pack(fill=tk.X, pady=(10, 0))

        self.btn_plan = tk.Button(
            btn_box,
            text="⚡ Generate Plan & Execute",
            font=FONT_BUTTON,
            fg="#FFFFFF",
            bg=BTN_PRIMARY_BG,
            activebackground=BTN_PRIMARY_BG,
            relief=tk.FLAT,
            padx=14,
            pady=8,
            cursor="hand2",
            command=self._on_plan_and_execute,
        )
        self.btn_plan.pack(side=tk.LEFT, padx=(0, 8))

        btn_reset_goal = tk.Button(
            btn_box,
            text="Clear Goal",
            font=FONT_BODY,
            fg=TEXT_PRIMARY,
            bg=BTN_SECONDARY_BG,
            activebackground=BTN_SECONDARY_BG,
            relief=tk.FLAT,
            padx=10,
            pady=6,
            cursor="hand2",
            command=self._clear_goal_selectors,
        )
        btn_reset_goal.pack(side=tk.LEFT, padx=4)

        btn_reset_state = tk.Button(
            btn_box,
            text="Reset to Initial State",
            font=FONT_BODY,
            fg=TEXT_PRIMARY,
            bg=BTN_SECONDARY_BG,
            activebackground=BTN_SECONDARY_BG,
            relief=tk.FLAT,
            padx=10,
            pady=6,
            cursor="hand2",
            command=self._reset_to_default_state,
        )
        btn_reset_state.pack(side=tk.RIGHT)

        # --- Section 3: Execution Log & Results Display ---
        log_section = tk.LabelFrame(
            right_col,
            text=" 📜 Execution Log & Planner Output ",
            font=FONT_SECTION,
            fg=TEXT_PRIMARY,
            bg=BG_CONTROL,
            padx=10,
            pady=10,
            relief=tk.RIDGE,
            bd=1,
        )
        log_section.pack(fill=tk.BOTH, expand=True)

        self.log_text = tk.Text(
            log_section,
            font=FONT_CODE,
            bg="#0B1120",
            fg="#E2E8F0",
            insertbackground="#FFFFFF",
            relief=tk.FLAT,
            wrap=tk.WORD,
            padx=10,
            pady=10,
        )
        log_scroll = ttk.Scrollbar(log_section, orient=tk.VERTICAL, command=self.log_text.yview)
        self.log_text.configure(yscrollcommand=log_scroll.set)
        log_scroll.pack(side=tk.RIGHT, fill=tk.Y)
        self.log_text.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)

        # Configure Text Tags for Coloring
        self.log_text.tag_configure("header", font=("Segoe UI", 11, "bold"), foreground=INFO_COLOR)
        self.log_text.tag_configure("plan_step", font=FONT_CODE, foreground="#FCD34D")
        self.log_text.tag_configure("exec_step", font=FONT_CODE, foreground="#6EE7B7")
        self.log_text.tag_configure("success", font=("Segoe UI", 11, "bold"), foreground=SUCCESS_COLOR)
        self.log_text.tag_configure("error", font=("Segoe UI", 10, "bold"), foreground=ERROR_COLOR)
        self.log_text.tag_configure("muted", font=FONT_CODE, foreground=TEXT_MUTED)

        # Bottom Status Bar
        self.status_bar = tk.Label(
            self.root,
            text="Ready — Connected to SWI-Prolog",
            font=FONT_SUBTITLE,
            fg=TEXT_SECONDARY,
            bg=BG_CARD,
            anchor=tk.W,
            padx=15,
            pady=4,
        )
        self.status_bar.pack(side=tk.BOTTOM, fill=tk.X)

    def _create_room_card(self, parent: tk.Widget, room: str) -> tk.Frame:
        """Builds a single room control card."""
        meta = ROOM_METADATA.get(room, {"label": room, "icon": "💡"})
        card = tk.Frame(parent, bg=BG_CARD, padx=12, pady=12, relief=tk.SOLID, bd=1)

        # Card Title
        lbl_title = tk.Label(
            card,
            text=f"{meta['icon']} {meta['label']}",
            font=FONT_ROOM_NAME,
            fg=TEXT_PRIMARY,
            bg=BG_CARD,
        )
        lbl_title.pack(anchor=tk.W, pady=(0, 6))

        # Status Badge
        lbl_status = tk.Label(
            card,
            text="OFF",
            font=FONT_STATUS_BADGE,
            fg=STATUS_OFF_FG,
            bg=STATUS_OFF_BG,
            padx=10,
            pady=3,
            relief=tk.SOLID,
            bd=1,
        )
        lbl_status.pack(anchor=tk.W, pady=(0, 10))

        # Action Button (Turn ON / Turn OFF)
        btn_toggle = tk.Button(
            card,
            text="Turn ON",
            font=FONT_BUTTON,
            fg="#FFFFFF",
            bg=BTN_ON_BG,
            activebackground=BTN_ON_BG,
            relief=tk.FLAT,
            padx=12,
            pady=5,
            cursor="hand2",
            command=lambda r=room: self._on_manual_toggle(r),
        )
        btn_toggle.pack(fill=tk.X)

        self.room_widgets[room] = {
            "card": card,
            "status_label": lbl_status,
            "toggle_button": btn_toggle,
        }
        return card

    def _load_initial_state(self) -> None:
        """Retrieves and displays the default initial state from Prolog."""
        try:
            self.current_state = self.client.get_initial_state()
            self._update_ui_state()
            self._log_info("System initialized with default house state from Prolog domain.")
        except PrologClientError as e:
            self._log_error(f"Failed to load initial state: {e}")
            self._set_status(f"Error connecting to Prolog: {e}", is_error=True)

    def _update_ui_state(self) -> None:
        """Refreshes all room card badges and button texts based on self.current_state."""
        for item in self.current_state:
            room = item["room"]
            status = item["status"]

            if room not in self.room_widgets:
                continue

            widgets = self.room_widgets[room]
            lbl = widgets["status_label"]
            btn = widgets["toggle_button"]

            if status == "on":
                lbl.configure(
                    text="💡 ON",
                    fg=STATUS_ON_FG,
                    bg=STATUS_ON_BG,
                )
                btn.configure(
                    text="Turn OFF",
                    bg=BTN_OFF_BG,
                    activebackground=BTN_OFF_BG,
                )
            else:
                lbl.configure(
                    text="⚫ OFF",
                    fg=STATUS_OFF_FG,
                    bg=STATUS_OFF_BG,
                )
                btn.configure(
                    text="Turn ON",
                    bg=BTN_ON_BG,
                    activebackground=BTN_ON_BG,
                )

    def _on_manual_toggle(self, room: str) -> None:
        """Executes a single room manual action through the Prolog backend."""
        # Find current status of room
        current_status = next(
            (item["status"] for item in self.current_state if item["room"] == room), None
        )
        if not current_status:
            return

        action_type = "turn_off" if current_status == "on" else "turn_on"
        meta = ROOM_METADATA.get(room, {"label": room})

        self._set_status(f"Executing manual action {action_type}({room}) via Prolog...")

        try:
            result = self.client.manual_action(self.current_state, room, action_type)
            self.current_state = result["final_state"]
            self._update_ui_state()

            before_status = "OFF" if action_type == "turn_on" else "ON"
            after_status = "ON" if action_type == "turn_on" else "OFF"

            self._log_header("\n[Manual Control Action]")
            self._log_step(
                f"✓ {meta['label']}: {before_status} → {after_status} (Success via Prolog)",
                tag="exec_step",
            )
            self._set_status(f"Manual action executed: {room} is now {after_status}")

        except PrologExecutionError as e:
            self._log_error(f"Prolog rejected action: {e.message}")
            self._set_status(f"Action Rejected: {e.message}", is_error=True)
            messagebox.showwarning("Action Inapplicable", e.message)
        except PrologClientError as e:
            self._log_error(f"Bridge error: {e}")
            self._set_status("Communication error with Prolog", is_error=True)

    def _on_plan_and_execute(self) -> None:
        """Constructs partial goal, queries Prolog planner, and executes plan."""
        # Collect requested goal items (ignoring 'Keep Current')
        goal: List[Dict[str, str]] = []
        for room, var in self.goal_vars.items():
            val = var.get().lower()
            if val in ["on", "off"]:
                goal.append({"room": room, "status": val})

        self._log_header("\n==========================================")
        self._log_header("  AUTOMATIC PLANNING & EXECUTION REQUEST  ")
        self._log_header("==========================================")

        if not goal:
            self._log_info("Goal specification: All rooms set to 'Keep Current'. No plan needed.")
            self._log_success("\n✓ Goal already satisfied (Zero actions required).")
            self._set_status("No changes requested.")
            return

        goal_desc = ", ".join(f"{g['room']}={g['status']}" for g in goal)
        self._log_info(f"Target Goal: [{goal_desc}]")
        self._set_status("Querying Prolog planner...")

        try:
            # Query Prolog backend
            result = self.client.solve_and_execute(self.current_state, goal, max_depth=10)

            plan = result.get("plan", [])
            trace = result.get("trace", [])
            final_state = result.get("final_state", [])

            # Display Planned Actions
            self._log_header("\nGenerated Plan:")
            if not plan:
                self._log_info("  (Empty plan — current state already satisfies the goal)")
            else:
                for idx, step in enumerate(plan, 1):
                    room_lbl = ROOM_METADATA.get(step["room"], {}).get("label", step["room"])
                    action_lbl = "Turn ON" if step["type"] == "turn_on" else "Turn OFF"
                    self._log_step(f"  {idx}. {action_lbl} {room_lbl}", tag="plan_step")

            # Display Sequential Execution Trace
            self._log_header("\nExecution Trace:")
            if not trace:
                self._log_info("  (Zero transitions executed)")
            else:
                for idx, step in enumerate(trace, 1):
                    room_lbl = ROOM_METADATA.get(step["room"], {}).get("label", step["room"])
                    before = step["before"].upper()
                    after = step["after"].upper()
                    self._log_step(
                        f"  ✓ Step {idx}: {room_lbl}: {before} → {after} (Applied)",
                        tag="exec_step",
                    )

            # Update authoritative in-memory state and UI cards
            if final_state:
                self.current_state = final_state
                self._update_ui_state()

            # Final Verification Banner
            self._log_header("\nFinal House State:")
            for item in self.current_state:
                room_lbl = ROOM_METADATA.get(item["room"], {}).get("label", item["room"])
                self._log_info(f"  • {room_lbl}: {item['status'].upper()}")

            self._log_success("\n🎉 Result: Goal Reached Successfully!")
            self._set_status("Goal reached successfully via Prolog planning and execution!")

        except PrologExecutionError as e:
            self._log_error(f"\nProlog Planning/Execution Failed: [{e.error_type}] {e.message}")
            self._set_status(f"Planning failed: {e.message}", is_error=True)
            messagebox.showwarning("Planning Result", e.message)
        except PrologClientError as e:
            self._log_error(f"\nSystem Error: {e}")
            self._set_status("Communication error with Prolog backend", is_error=True)

    def _clear_goal_selectors(self) -> None:
        """Resets all goal selectors to 'Keep Current'."""
        for var in self.goal_vars.values():
            var.set("Keep Current")
        self._set_status("Goal selectors reset to 'Keep Current'.")

    def _reset_to_default_state(self) -> None:
        """Resets current house state back to default domain state."""
        self._clear_goal_selectors()
        self._load_initial_state()
        self._set_status("House state reset to domain default.")

    # Logging and status helpers
    def _log_header(self, text: str) -> None:
        self.log_text.insert(tk.END, text + "\n", "header")
        self.log_text.see(tk.END)

    def _log_info(self, text: str) -> None:
        self.log_text.insert(tk.END, text + "\n", "muted")
        self.log_text.see(tk.END)

    def _log_step(self, text: str, tag: str = "plan_step") -> None:
        self.log_text.insert(tk.END, text + "\n", tag)
        self.log_text.see(tk.END)

    def _log_success(self, text: str) -> None:
        self.log_text.insert(tk.END, text + "\n", "success")
        self.log_text.see(tk.END)

    def _log_error(self, text: str) -> None:
        self.log_text.insert(tk.END, text + "\n", "error")
        self.log_text.see(tk.END)

    def _set_status(self, text: str, is_error: bool = False) -> None:
        color = ERROR_COLOR if is_error else TEXT_SECONDARY
        self.status_bar.configure(text=f" {text}", fg=color)


def main() -> None:
    """Application entry point."""
    root = tk.Tk()
    app = SmartHomeApp(root)
    root.mainloop()


if __name__ == "__main__":
    main()
