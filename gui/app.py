"""Smart Home Lighting Control Application (Tkinter GUI - Bonus).

Interactive dashboard for manual light control and automated goal planning & execution,
powered strictly by SWI-Prolog.

GUI Secondary Ownership Map (mirrors Prolog modules):
- Member 1 (domain.pl):    Supported rooms list, initial state loading & reset.
- Member 2 (actions.pl):   Manual toggle buttons & manual action handler.
- Member 3 (state.pl):     Room state cards & live UI state synchronization.
- Member 4 (planner.pl):   Desired goal selection panel & plan request builder.
- Member 5 (execution.pl): Execution log, plan steps & trace output panel.
- Member 6 (main.pl):      Main window setup, layout, header, status bar & entry point.
- Member 7 (bridge.pl):    Prolog JSON client (gui/prolog_client.py).
"""

from __future__ import annotations

import sys
import tkinter as tk
from tkinter import messagebox, ttk
from typing import Any, Dict, List

try:
    from gui import styles as st
    from gui.prolog_client import PrologClient, PrologError
except ImportError:
    import styles as st
    from prolog_client import PrologError, PrologClient


class SmartHomeApp:
    """Main GUI Application window and interaction controller."""

    # [Member 1 - domain.pl] Supported rooms matching domain definitions
    SUPPORTED_ROOMS = ["living_room", "bedroom", "kitchen", "bathroom"]

    # [Member 6 - main.pl] Main window setup, Prolog client initialization & error handling
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.root.title("Smart Home Lighting Control — Prolog Backend")
        self.root.geometry("1000x720")
        self.root.minsize(900, 640)
        self.root.configure(bg=st.BG_MAIN)

        try:
            self.client = PrologClient()
        except PrologError as e:
            messagebox.showerror("Prolog Error", str(e))
            sys.exit(1)

        self.current_state: List[Dict[str, str]] = []
        self.room_widgets: Dict[str, Dict[str, Any]] = {}
        self.goal_vars: Dict[str, tk.StringVar] = {}

        self._build_ui()
        self._load_initial_state()

    # [Member 6 - main.pl] Dashboard layout, header, and status bar
    def _build_ui(self) -> None:
        """Constructs the dashboard sections."""
        # Header (Member 6)
        hdr = tk.Frame(self.root, bg=st.BG_MAIN, pady=10, padx=15)
        hdr.pack(fill=tk.X)
        tk.Label(hdr, text="Smart Home Lighting Control", font=st.FONT_TITLE, fg=st.TEXT_PRIMARY, bg=st.BG_MAIN).pack(anchor=tk.W)
        tk.Label(hdr, text="SWI-Prolog Logic Engine | Depth-Limited DFS | Sequential Execution",
                 font=st.FONT_SUBTITLE, fg=st.TEXT_SECONDARY, bg=st.BG_MAIN).pack(anchor=tk.W)

        # Body: Left Column (Rooms + Goals), Right Column (Log)
        body = tk.Frame(self.root, bg=st.BG_MAIN, padx=15, pady=5)
        body.pack(fill=tk.BOTH, expand=True)

        left = tk.Frame(body, bg=st.BG_MAIN)
        left.pack(side=tk.LEFT, fill=tk.BOTH, expand=True, padx=(0, 10))
        right = tk.Frame(body, bg=st.BG_MAIN, width=420)
        right.pack(side=tk.RIGHT, fill=tk.BOTH, expand=False)

        # --- 1. Current Rooms / Manual Control [Member 3 - state.pl & Member 2 - actions.pl] ---
        rooms_sec = tk.LabelFrame(left, text=" 🏠 Current State & Manual Controls ", font=st.FONT_SECTION,
                                  fg=st.TEXT_PRIMARY, bg=st.BG_CONTROL, padx=10, pady=10)
        rooms_sec.pack(fill=tk.X, pady=(0, 10))

        grid = tk.Frame(rooms_sec, bg=st.BG_CONTROL)
        grid.pack(fill=tk.X)
        for i, room in enumerate(self.SUPPORTED_ROOMS):
            card = self._create_room_card(grid, room)
            card.grid(row=i // 2, column=i % 2, padx=6, pady=6, sticky="nsew")
            grid.columnconfigure(i % 2, weight=1)

        # --- 2. Desired Goal & Planning [Member 4 - planner.pl] ---
        plan_sec = tk.LabelFrame(left, text=" 🎯 Desired Goal & Planning ", font=st.FONT_SECTION,
                                 fg=st.TEXT_PRIMARY, bg=st.BG_CONTROL, padx=10, pady=10)
        plan_sec.pack(fill=tk.X)

        for room in self.SUPPORTED_ROOMS:
            meta = st.ROOM_METADATA.get(room, {"label": room, "icon": ""})
            row = tk.Frame(plan_sec, bg=st.BG_CONTROL)
            row.pack(fill=tk.X, pady=2)
            tk.Label(row, text=f"{meta['icon']} {meta['label']}:", font=st.FONT_BODY,
                     fg=st.TEXT_PRIMARY, bg=st.BG_CONTROL, width=15, anchor=tk.W).pack(side=tk.LEFT)

            var = tk.StringVar(value="Keep Current")
            self.goal_vars[room] = var
            for opt in ["Keep Current", "ON", "OFF"]:
                tk.Radiobutton(row, text=opt, variable=var, value=opt, font=st.FONT_BODY,
                               fg=st.TEXT_PRIMARY, bg=st.BG_CONTROL, selectcolor=st.BG_CARD,
                               activebackground=st.BG_CONTROL, activeforeground=st.TEXT_PRIMARY).pack(side=tk.LEFT, padx=4)

        # Buttons
        btn_box = tk.Frame(plan_sec, bg=st.BG_CONTROL)
        btn_box.pack(fill=tk.X, pady=(10, 0))
        tk.Button(btn_box, text="⚡ Generate Plan & Execute", font=st.FONT_BUTTON, fg="#FFFFFF",
                  bg=st.BTN_PRIMARY_BG, padx=10, pady=6, command=self._on_plan_and_execute).pack(side=tk.LEFT, padx=(0, 6))
        tk.Button(btn_box, text="Clear Goal", font=st.FONT_BODY, fg=st.TEXT_PRIMARY,
                  bg=st.BTN_SECONDARY_BG, padx=8, pady=5, command=self._clear_goal).pack(side=tk.LEFT, padx=3)
        tk.Button(btn_box, text="Reset Initial State", font=st.FONT_BODY, fg=st.TEXT_PRIMARY,
                  bg=st.BTN_SECONDARY_BG, padx=8, pady=5, command=self._reset_state).pack(side=tk.RIGHT)

        # --- 3. Execution Log [Member 5 - execution.pl] ---
        log_sec = tk.LabelFrame(right, text=" 📜 Execution Log & Trace ", font=st.FONT_SECTION,
                                fg=st.TEXT_PRIMARY, bg=st.BG_CONTROL, padx=8, pady=8)
        log_sec.pack(fill=tk.BOTH, expand=True)

        self.log_text = tk.Text(log_sec, font=st.FONT_CODE, bg="#0B1120", fg="#E2E8F0", wrap=tk.WORD, padx=8, pady=8)
        scroll = ttk.Scrollbar(log_sec, orient=tk.VERTICAL, command=self.log_text.yview)
        self.log_text.configure(yscrollcommand=scroll.set)
        scroll.pack(side=tk.RIGHT, fill=tk.Y)
        self.log_text.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)

        self.log_text.tag_configure("header", font=("Segoe UI", 10, "bold"), foreground=st.INFO_COLOR)
        self.log_text.tag_configure("step", font=st.FONT_CODE, foreground="#6EE7B7")
        self.log_text.tag_configure("success", font=("Segoe UI", 10, "bold"), foreground=st.SUCCESS_COLOR)
        self.log_text.tag_configure("error", font=("Segoe UI", 10, "bold"), foreground=st.ERROR_COLOR)

        # Status Bar [Member 6 - main.pl]
        self.status_bar = tk.Label(self.root, text=" Ready — Connected to SWI-Prolog",
                                   font=st.FONT_SUBTITLE, fg=st.TEXT_SECONDARY, bg=st.BG_CARD, anchor=tk.W, pady=3)
        self.status_bar.pack(side=tk.BOTTOM, fill=tk.X)

    # [Member 3 - state.pl] Room card & status badge | [Member 2 - actions.pl] Toggle button
    def _create_room_card(self, parent: tk.Widget, room: str) -> tk.Frame:
        """Builds a single room display card."""
        meta = st.ROOM_METADATA.get(room, {"label": room, "icon": "💡"})
        card = tk.Frame(parent, bg=st.BG_CARD, padx=10, pady=10, relief=tk.SOLID, bd=1)

        tk.Label(card, text=f"{meta['icon']} {meta['label']}", font=st.FONT_ROOM_NAME,
                 fg=st.TEXT_PRIMARY, bg=st.BG_CARD).pack(anchor=tk.W, pady=(0, 4))

        lbl_status = tk.Label(card, text="OFF", font=st.FONT_STATUS_BADGE, fg=st.STATUS_OFF_FG,
                              bg=st.STATUS_OFF_BG, padx=8, pady=2, relief=tk.SOLID, bd=1)
        lbl_status.pack(anchor=tk.W, pady=(0, 8))

        btn = tk.Button(card, text="Turn ON", font=st.FONT_BUTTON, fg="#FFFFFF", bg=st.BTN_ON_BG,
                        relief=tk.FLAT, pady=4, command=lambda r=room: self._on_manual_toggle(r))
        btn.pack(fill=tk.X)

        self.room_widgets[room] = {"status_label": lbl_status, "toggle_button": btn}
        return card

    # [Member 1 - domain.pl] Load default initial state from Prolog
    def _load_initial_state(self) -> None:
        """Fetches default state from Prolog."""
        try:
            self.current_state = self.client.get_initial_state()
            self._update_ui_state()
            self._log("System loaded with default initial state from Prolog.", "header")
        except PrologError as e:
            self._log(f"Error loading state: {e}", "error")

    # [Member 3 - state.pl] Sync room cards with current state transitions
    def _update_ui_state(self) -> None:
        """Synchronizes card labels and buttons with authoritative self.current_state."""
        for item in self.current_state:
            room, status = item["room"], item["status"]
            if room not in self.room_widgets:
                continue
            lbl = self.room_widgets[room]["status_label"]
            btn = self.room_widgets[room]["toggle_button"]
            if status == "on":
                lbl.configure(text="💡 ON", fg=st.STATUS_ON_FG, bg=st.STATUS_ON_BG)
                btn.configure(text="Turn OFF", bg=st.BTN_OFF_BG)
            else:
                lbl.configure(text="⚫ OFF", fg=st.STATUS_OFF_FG, bg=st.STATUS_OFF_BG)
                btn.configure(text="Turn ON", bg=st.BTN_ON_BG)

    # [Member 2 - actions.pl] Manual turn_on / turn_off action trigger
    def _on_manual_toggle(self, room: str) -> None:
        """Executes a single room action via Prolog."""
        status = next((r["status"] for r in self.current_state if r["room"] == room), None)
        action_type = "turn_off" if status == "on" else "turn_on"
        try:
            result = self.client.manual_action(self.current_state, room, action_type)
            self.current_state = result["final_state"]
            self._update_ui_state()
            label = st.ROOM_METADATA.get(room, {}).get("label", room)
            self._log(f"✓ Manual: {label} changed to {action_type.replace('turn_', '').upper()}", "step")
            self.status_bar.configure(text=f" Updated {room} via Prolog.")
        except PrologError as e:
            messagebox.showwarning("Action Inapplicable", e.message or str(e))
            self._log(f"Action rejected: {e}", "error")

    # [Member 4 - planner.pl] Goal collection & planning request
    # [Member 5 - execution.pl] Plan steps & execution trace display
    def _on_plan_and_execute(self) -> None:
        """Collects goal, runs DFS planner via Prolog, and updates state with trace."""
        goal = [{"room": r, "status": v.get().lower()} for r, v in self.goal_vars.items() if v.get().lower() in ["on", "off"]]
        self._log("\n--- Planning Request ---", "header")
        if not goal:
            self._log("All rooms set to 'Keep Current'. No plan needed.", "step")
            self._log("✓ Goal already reached.", "success")
            return

        try:
            res = self.client.solve_and_execute(self.current_state, goal)
            plan, trace = res.get("plan", []), res.get("trace", [])

            self._log("Generated Plan:")
            if not plan:
                self._log("  (Goal already satisfied, 0 steps)")
            for i, p in enumerate(plan, 1):
                lbl = st.ROOM_METADATA.get(p['room'], {}).get('label', p['room'])
                self._log(f"  {i}. {p['type'].replace('_', ' ').title()} {lbl}", "step")

            self._log("Execution Trace:")
            for t in trace:
                lbl = st.ROOM_METADATA.get(t['room'], {}).get('label', t['room'])
                self._log(f"  ✓ {lbl}: {t['before'].upper()} → {t['after'].upper()}", "step")

            if res.get("final_state"):
                self.current_state = res["final_state"]
                self._update_ui_state()
            self._log("🎉 Goal Reached Successfully!\n", "success")
            self.status_bar.configure(text=" Goal executed and reached successfully.")
        except PrologError as e:
            self._log(f"Planning failed: {e}", "error")
            messagebox.showwarning("Planning Result", e.message or str(e))

    # [Member 4 - planner.pl] Reset desired goal controls
    def _clear_goal(self) -> None:
        for v in self.goal_vars.values():
            v.set("Keep Current")

    # [Member 1 - domain.pl] Reset house to default initial state
    def _reset_state(self) -> None:
        self._clear_goal()
        self._load_initial_state()

    # [Member 5 - execution.pl] Append formatted step/trace line to log panel
    def _log(self, text: str, tag: str = "") -> None:
        self.log_text.insert(tk.END, text + "\n", tag)
        self.log_text.see(tk.END)


# [Member 6 - main.pl] GUI application entry point
def main() -> None:
    root = tk.Tk()
    _app = SmartHomeApp(root)
    root.mainloop()


if __name__ == "__main__":
    main()
