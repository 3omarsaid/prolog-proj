"""Visual design tokens, color palette, and styling configuration for the Smart Home GUI.

Secondary GUI Ownership:
- [Member 3 - state.pl]:  Card layout, ON/OFF status badge colors & general theme palette.
- [Member 1 - domain.pl]: ROOM_METADATA matching supported domain rooms.
"""

# Color Palette (Modern Slate & Radiant Accents)
BG_MAIN = "#0F172A"          # Dark slate navy
BG_CARD = "#1E293B"          # Card background
BG_CARD_HOVER = "#273549"    # Hovered card
BG_CONTROL = "#182234"       # Section background
BORDER_COLOR = "#334155"     # Subtle border

TEXT_PRIMARY = "#F8FAFC"     # Bright white
TEXT_SECONDARY = "#94A3B8"   # Slate gray
TEXT_MUTED = "#64748B"       # Subtle gray

# Status Colors
STATUS_ON_BG = "#422006"     # Dark amber background
STATUS_ON_FG = "#F59E0B"     # Amber gold
STATUS_ON_BORDER = "#B45309" # Amber border

STATUS_OFF_BG = "#1E293B"    # Dark muted background
STATUS_OFF_FG = "#94A3B8"    # Cool slate
STATUS_OFF_BORDER = "#475569"# Muted border

# Action Buttons
BTN_ON_BG = "#059669"        # Emerald 600
BTN_ON_HOVER = "#10B981"     # Emerald 500
BTN_OFF_BG = "#DC2626"       # Red 600
BTN_OFF_HOVER = "#EF4444"    # Red 500

BTN_PRIMARY_BG = "#2563EB"   # Blue 600
BTN_PRIMARY_HOVER = "#3B82F6"# Blue 500
BTN_SECONDARY_BG = "#334155" # Slate 700
BTN_SECONDARY_HOVER = "#475569"

SUCCESS_COLOR = "#10B981"
ERROR_COLOR = "#EF4444"
INFO_COLOR = "#38BDF8"

# Fonts
FONT_TITLE = ("Segoe UI", 16, "bold")
FONT_SUBTITLE = ("Segoe UI", 10, "normal")
FONT_SECTION = ("Segoe UI", 12, "bold")
FONT_ROOM_NAME = ("Segoe UI", 13, "bold")
FONT_STATUS_BADGE = ("Segoe UI", 11, "bold")
FONT_BODY = ("Segoe UI", 10, "normal")
FONT_BUTTON = ("Segoe UI", 10, "bold")
FONT_CODE = ("Consolas", 10, "normal")

# [Member 1 - domain.pl] Room Display Metadata
ROOM_METADATA = {
    "living_room": {"label": "Living Room", "icon": "🛋️"},
    "bedroom": {"label": "Bedroom", "icon": "🛏️"},
    "kitchen": {"label": "Kitchen", "icon": "🍳"},
    "bathroom": {"label": "Bathroom", "icon": "🚿"},
}
