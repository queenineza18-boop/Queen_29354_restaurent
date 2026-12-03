#!/usr/bin/env python3
"""Draw the ROSTS physical ERD (crow's foot) as docs/design/erd.png.

Phase IV, INSY 8311. This is the Phase II diagram brought up to date: the
fifteen tables as 01_create_tables.sql builds them, every column with its Oracle
data type, the PK/FK/UQ columns marked, the check-constrained columns tagged CK,
and the delete rule printed on every relationship.

Run from the repository root:

    python tools/make_physical_erd.py

Requires matplotlib (pip install matplotlib). The Phase II logical diagram is
kept as docs/design/erd_logical.png.
"""

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Rectangle

# --------------------------------------------------------------------------
# Canvas and palette
# --------------------------------------------------------------------------
W, H = 196.0, 116.0
ROW_H = 1.55
TITLE_H = 2.6
BOX_W = 34.0

INK = "#1b2431"
MUTED = "#5c6b7f"
RULE = "#b8c2cf"
HEAD = "#1f3a5f"
FILL = "#ffffff"
KEY = "#0f766e"
FKCOL = "#a16207"
BG = "#f7f9fb"

# --------------------------------------------------------------------------
# Entities: id -> (column-x, top-y, [(kind, column, type)])
# kind: pk, fk, pkfk, u, ck, "" (plain)
# --------------------------------------------------------------------------
ENTITIES = {
    "OUTLET": (2, 100, [
        ("pk", "outlet_code", "VARCHAR2(10)"),
        ("u", "outlet_name", "VARCHAR2(80)"),
        ("", "city", "VARCHAR2(60) NOT"),
        ("", "opening_date", "DATE"),
        ("ck", "is_active", "CHAR(1)"),
    ]),
    "STAFF": (40, 100, [
        ("pk", "staff_id", "NUMBER(10)"),
        ("fk", "outlet_code", "VARCHAR2(10)"),
        ("", "full_name", "VARCHAR2(80)"),
        ("ck", "role", "VARCHAR2(10)"),
        ("ck", "hire_date", "DATE"),
        ("ck", "is_active", "CHAR(1)"),
    ]),
    "ORDERS": (78, 100, [
        ("pk", "order_id", "NUMBER(12)"),
        ("u", "order_no", "VARCHAR2(30)"),
        ("fk", "outlet_code", "VARCHAR2(10)"),
        ("fk", "staff_id", "NUMBER(10)"),
        ("", "ordered_at", "TIMESTAMP"),
        ("ck", "status", "VARCHAR2(10)"),
        ("ck", "net_amount", "NUMBER(12,3)"),
        ("ck", "tax_amount", "NUMBER(12,3)"),
        ("ck", "total_amount", "NUMBER(12,2)"),
        ("ck", "amount_paid", "NUMBER(12,2)"),
        ("ck", "loyalty_used", "CHAR(1)"),
    ]),
    "PAYMENT": (118, 100, [
        ("pk", "payment_id", "NUMBER(12)"),
        ("fk", "order_id", "NUMBER(12)"),
        ("fk", "method_code", "VARCHAR2(10)"),
        ("", "paid_at", "TIMESTAMP"),
        ("ck", "amount", "NUMBER(12,2)"),
        ("ck", "status", "VARCHAR2(10)"),
    ]),
    "PAYMENT_METHOD": (156, 100, [
        ("pk", "method_code", "VARCHAR2(10)"),
        ("u", "method_name", "VARCHAR2(40)"),
        ("ck", "is_cash", "CHAR(1)"),
    ]),
    "MENU_CATEGORY": (2, 66, [
        ("pk", "category_id", "NUMBER(10)"),
        ("u", "category_name", "VARCHAR2(60)"),
    ]),
    "MENU_ITEM": (40, 66, [
        ("pk", "menu_item_id", "NUMBER(10)"),
        ("fk", "category_id", "NUMBER(10)"),
        ("", "item_name", "VARCHAR2(100)"),
        ("", "variant", "VARCHAR2(60)"),
        ("ck", "unit_price", "NUMBER(12,2)"),
        ("", "description", "VARCHAR2(400)"),
        ("ck", "is_active", "CHAR(1)"),
    ]),
    "ORDER_LINE": (78, 66, [
        ("pk", "order_line_id", "NUMBER(12)"),
        ("fk", "order_id", "NUMBER(12)"),
        ("fk", "menu_item_id", "NUMBER(10)"),
        ("u", "line_no", "NUMBER(3)"),
        ("ck", "quantity", "NUMBER(6,3)"),
        ("ck", "unit_price", "NUMBER(12,2)"),
        ("ck", "line_total", "NUMBER(12,2)"),
    ]),
    "ORDER_PROMOTION": (118, 66, [
        ("pk", "order_promotion_id", "NUMBER(12)"),
        ("fk", "order_id", "NUMBER(12)"),
        ("fk", "promotion_id", "NUMBER(10)"),
        ("ck", "discount_pct", "NUMBER(5,2)"),
        ("ck", "discount_amount", "NUMBER(12,2)"),
    ]),
    "PROMOTION": (156, 66, [
        ("pk", "promotion_id", "NUMBER(10)"),
        ("u", "promo_name", "VARCHAR2(60)"),
        ("ck", "discount_pct", "NUMBER(5,2)"),
        ("", "valid_from", "DATE"),
        ("ck", "valid_to", "DATE"),
    ]),
    "INGREDIENT": (2, 32, [
        ("pk", "ingredient_id", "NUMBER(10)"),
        ("u", "ingredient_name", "VARCHAR2(60)"),
        ("ck", "unit", "VARCHAR2(5)"),
        ("ck", "qty_on_hand", "NUMBER(12,3)"),
        ("ck", "reorder_level", "NUMBER(12,3)"),
    ]),
    "MENU_ITEM_INGREDIENT": (40, 32, [
        ("pkfk", "menu_item_id", "NUMBER(10)"),
        ("pkfk", "ingredient_id", "NUMBER(10)"),
        ("ck", "qty_per_unit", "NUMBER(12,3)"),
    ]),
    "STOCK_MOVEMENT": (78, 32, [
        ("pk", "movement_id", "NUMBER(12)"),
        ("fk", "ingredient_id", "NUMBER(10)"),
        ("fk", "order_id", "NUMBER(12)"),
        ("ck", "movement_type", "VARCHAR2(12)"),
        ("ck", "qty", "NUMBER(12,3)"),
        ("", "moved_at", "TIMESTAMP"),
    ]),
    "PRICE_HISTORY": (118, 32, [
        ("pk", "price_history_id", "NUMBER(10)"),
        ("fk", "menu_item_id", "NUMBER(10)"),
        ("", "old_price", "NUMBER(12,2)"),
        ("ck", "new_price", "NUMBER(12,2)"),
        ("", "changed_by", "VARCHAR2(60)"),
        ("", "changed_at", "TIMESTAMP"),
    ]),
    "AUDIT_LOG": (156, 32, [
        ("pk", "audit_id", "NUMBER(12)"),
        ("", "table_name", "VARCHAR2(30)"),
        ("", "record_key", "VARCHAR2(60)"),
        ("ck", "action", "VARCHAR2(10)"),
        ("", "old_value", "VARCHAR2(400)"),
        ("", "new_value", "VARCHAR2(400)"),
        ("", "db_user", "VARCHAR2(60)"),
        ("", "logged_at", "TIMESTAMP"),
    ]),
}


def box_height(rows):
    return TITLE_H + ROW_H * len(rows) + 0.9


def rect_of(name):
    x, top, rows = ENTITIES[name]
    return (x, top - box_height(rows), x + BOX_W, top)


def draw_entity(ax, name):
    x, top, rows = ENTITIES[name]
    h = box_height(rows)
    y0 = top - h

    ax.add_patch(FancyBboxPatch(
        (x, y0), BOX_W, h,
        boxstyle="round,pad=0.0,rounding_size=0.8",
        linewidth=1.0, edgecolor=RULE, facecolor=FILL, zorder=3,
    ))
    ax.add_patch(FancyBboxPatch(
        (x, top - TITLE_H), BOX_W, TITLE_H,
        boxstyle="round,pad=0.0,rounding_size=0.8",
        linewidth=0, facecolor=HEAD, zorder=4,
    ))
    ax.add_patch(Rectangle((x, top - TITLE_H), BOX_W, 0.7,
                           linewidth=0, facecolor=HEAD, zorder=4))
    ax.text(x + BOX_W / 2, top - TITLE_H / 2 - 0.15, name,
            ha="center", va="center", fontsize=8.2, fontweight="bold",
            color="#ffffff", zorder=5)

    for i, (kind, col, typ) in enumerate(rows):
        y = top - TITLE_H - ROW_H * (i + 0.5) - 0.35
        if i % 2:
            ax.add_patch(Rectangle((x + 0.35, y - ROW_H / 2), BOX_W - 0.7,
                                   ROW_H, linewidth=0, facecolor="#f3f6f9",
                                   zorder=3))
        tags = {
            "pk": ("PK", KEY, 5.4),
            "fk": ("FK", FKCOL, 5.4),
            "pkfk": ("PKFK", KEY, 5.0),
            "u": ("UQ", MUTED, 5.4),
            "ck": ("CK", "#7c3aed", 5.4),
        }
        if kind in tags:
            tag, colour, size = tags[kind]
            ax.text(x + 1.3, y, tag, fontsize=size, va="center", ha="left",
                    color=colour, fontweight="bold", zorder=5)
            name_x = x + (6.4 if kind == "pkfk" else 5.6)
            bold = kind in ("pk", "pkfk")
        else:
            name_x = x + 2.4
            bold = False
        ax.text(name_x, y, col, fontsize=6.2, va="center", ha="left",
                color=INK, zorder=5, fontweight="bold" if bold else "normal")
        ax.text(x + BOX_W - 0.9, y, typ, fontsize=4.7, va="center",
                ha="right", color=MUTED, zorder=5)


# --------------------------------------------------------------------------
# Relationship drawing
# --------------------------------------------------------------------------
def _norm(dx, dy):
    m = (dx * dx + dy * dy) ** 0.5 or 1.0
    return dx / m, dy / m


def draw_one(ax, point, outward):
    px, py = point
    ox, oy = _norm(*outward)
    nx, ny = -oy, ox
    ax.plot([px + nx * 1.6, px - nx * 1.6], [py + ny * 1.6, py - ny * 1.6],
            color=INK, linewidth=1.1, zorder=6, solid_capstyle="round")


def draw_many(ax, point, outward):
    px, py = point
    dx, dy = _norm(*outward)
    nx, ny = -dy, dx
    for spread in (-2.0, 0.0, 2.0):
        ax.plot([px, px + dx * 4.4 + nx * spread],
                [py, py + dy * 4.4 + ny * spread],
                color=INK, linewidth=0.95, zorder=6, solid_capstyle="round")


def draw_link(ax, points):
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    ax.plot(xs, ys, color=INK, linewidth=1.0, zorder=6,
            solid_capstyle="butt", solid_joinstyle="miter")
    start_out = (points[1][0] - points[0][0], points[1][1] - points[0][1])
    end_out = (points[-2][0] - points[-1][0], points[-2][1] - points[-1][1])
    draw_one(ax, points[0], start_out)
    draw_many(ax, points[-1], end_out)


# name, waypoints, label, label position, rotate
LINKS = [
    ("outlet_staff", [(36, 97), (40, 97)], "NO ACTION", (38, 101), 90),
    ("staff_orders", [(74, 97), (78, 97)], "SET NULL", (76, 101), 90),
    ("outlet_orders",
     [(18, 100), (18, 107), (95, 107), (95, 100)], "NO ACTION", (56, 107.9), 0),
    ("category_item", [(36, 62), (40, 62)], "NO ACTION", (38, 67), 90),
    ("item_line", [(74, 62), (78, 62)], "NO ACTION", (76, 67), 90),
    ("orders_line", [(95, 79.45), (95, 66)], "CASCADE", (96.6, 72), 90),
    ("orders_payment", [(112, 97), (118, 97)], "NO ACTION", (115, 101), 90),
    ("payment_method", [(152, 97), (156, 97)], "NO ACTION", (154, 101), 90),
    ("orders_ordpromo",
     [(112, 91), (114.5, 91), (114.5, 62), (118, 62)], "CASCADE",
     (116.1, 78), 90),
    ("promo_ordpromo", [(156, 62), (152, 62)], "NO ACTION", (154, 67), 90),
    ("item_recipe", [(57, 51.65), (57, 32)], "CASCADE", (58.6, 42), 90),
    ("ingredient_recipe", [(36, 29), (40, 29)], "NO ACTION", (38, 33), 90),
    ("ingredient_stock",
     [(18, 20.75), (18, 13.5), (95, 13.5), (95, 19.2)], "NO ACTION",
     (56, 14.4), 0),
    ("orders_stock",
     [(112, 84.5), (114.5, 84.5), (114.5, 26), (112, 26)], "SET NULL",
     (116.1, 55), 90),
    ("item_price",
     [(60, 51.65), (60, 48), (114.5, 48), (114.5, 26), (118, 26)], "CASCADE",
     (88, 49.2), 0),
]


def build():
    fig, ax = plt.subplots(figsize=(19.6, 11.6), dpi=100)
    fig.patch.set_facecolor(BG)
    ax.set_facecolor(BG)
    ax.set_xlim(0, W)
    ax.set_ylim(9, H)
    ax.axis("off")

    ax.text(2, 113.4, "ROSTS · Physical ERD, 15 tables as built in Oracle",
            fontsize=13.5, fontweight="bold", color=INK, ha="left", va="center")
    ax.text(2, 111.0,
            "Restaurant Order and Sales Tracking System · Queen Ineza · 29354 · "
            "INSY 8311 Phase IV · crow's foot, delete rule on every relationship",
            fontsize=7.6, color=MUTED, ha="left", va="center")
    ax.plot([2, W - 6], [109.2, 109.2], color=RULE, linewidth=0.9)

    for name in ENTITIES:
        draw_entity(ax, name)
    for _name, pts, label, pos, rot in LINKS:
        draw_link(ax, pts)
        ax.text(pos[0], pos[1], label, fontsize=5.0, color=INK,
                ha="center", va="center", rotation=rot, zorder=7,
                bbox=(dict(boxstyle="round,pad=0.16", facecolor=BG,
                           edgecolor="none")))

    ax.text(156 + BOX_W / 2, 14.2,
            "AUDIT_LOG has no foreign key: it points at any table\n"
            "by name and record key, so it outlives the rows it describes",
            fontsize=6.0, color=MUTED, ha="center", va="top", style="italic")

    # Legend, in the space under MENU_CATEGORY and STAFF
    lx, ly, lw, lh = 2, 37.0, 36, 22.0
    ax.add_patch(FancyBboxPatch((lx, ly), lw, lh,
                                boxstyle="round,pad=0.0,rounding_size=0.6",
                                linewidth=0.9, edgecolor=RULE, facecolor=FILL,
                                zorder=3))
    ax.text(lx + 1.8, ly + lh - 1.6, "Legend", fontsize=7.0,
            fontweight="bold", color=INK, va="center", zorder=5)

    rows = [
        ("PK", KEY, "primary key"),
        ("FK", FKCOL, "foreign key"),
        ("UQ", MUTED, "unique constraint"),
        ("CK", "#7c3aed", "check rule on the column"),
        ("PKFK", KEY, "part of a composite key"),
    ]
    for i, (tag, colour, meaning) in enumerate(rows):
        py = ly + lh - 3.4 - i * 1.9
        ax.text(lx + 1.8, py, tag, fontsize=5.6, color=colour,
                fontweight="bold", va="center", zorder=5)
        ax.text(lx + 8.6, py, meaning, fontsize=6.0, color=INK,
                va="center", zorder=5)

    py = ly + 8.2
    ax.plot([lx + 1.8, lx + 9.5], [py, py], color=INK, linewidth=1.0, zorder=5)
    draw_one(ax, (lx + 9.5, py), (1, 0))
    ax.text(lx + 17.0, py, "exactly one", fontsize=6.0, color=MUTED,
            va="center", zorder=5)
    py = ly + 6.0
    ax.plot([lx + 1.8, lx + 9.5], [py, py], color=INK, linewidth=1.0, zorder=5)
    draw_many(ax, (lx + 9.5, py), (1, 0))
    ax.text(lx + 17.0, py, "one or many", fontsize=6.0, color=MUTED,
            va="center", zorder=5)
    ax.text(lx + 1.8, ly + 1.2,
            "Tables hold 1 outlet, 5 staff, 96 items, 550 receipts,\n"
            "638 lines, 550 payments, 16 loyalty redemptions.",
            fontsize=5.4, color=MUTED, va="bottom", zorder=5)

    out = "docs/design/erd.png"
    fig.savefig(out, dpi=100, bbox_inches="tight", facecolor=BG,
                pad_inches=0.25)
    plt.close(fig)
    print(f"wrote {out}")

    try:
        from PIL import Image

        im = Image.open(out).convert("RGB")
        hexes = ["#f7f9fb", "#ffffff", "#f3f6f9", "#dfe6ee", "#b8c2cf",
                 "#a8b3bf", "#8d99a8", "#5c6b7f", "#3d4d5f", "#1b2431",
                 "#1f3a5f", "#0f766e", "#a16207", "#6f8f8a", "#7c3aed"]
        flat = []
        for h in hexes:
            flat += [int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)]
        palette = Image.new("P", (1, 1))
        palette.putpalette(flat + [0] * (768 - len(flat)))
        im.quantize(palette=palette, dither=Image.NONE).save(out, optimize=True)
    except ImportError:
        pass


if __name__ == "__main__":
    build()
