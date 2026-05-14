
"""
╔═══════════════════════════════════════════════════════╗
║  LFSR Output Display — Beautiful Terminal Visualizer  ║
╚═══════════════════════════════════════════════════════╝

Reads lfsr_output.hex produced by the Verilog testbench
and renders a rich, colorful analysis page.

Usage:  python display_lfsr.py [lfsr_output.hex]
Needs:  pip install rich
"""

import sys
from pathlib import Path

import os, io

# Force UTF-8 output on Windows
if sys.platform == 'win32':
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
    sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8', errors='replace')
    os.environ['PYTHONIOENCODING'] = 'utf-8'

try:
    from rich.console import Console
    from rich.table import Table
    from rich.panel import Panel
    from rich.text import Text
    from rich import box
    HAS_RICH = True
except ImportError:
    HAS_RICH = False


# ══════════════════════════════════════════════════════
#  Parsing
# ══════════════════════════════════════════════════════
def parse_hex_file(filepath):
    seed, taps = None, None
    values = []
    with open(filepath) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            if line.startswith("# SEED="):
                seed = int(line.split("=")[1], 16)
            elif line.startswith("# TAPS="):
                taps = int(line.split("=")[1], 16)
            elif line.startswith("#"):
                continue
            else:
                values.append(int(line, 16))
    return seed, taps, values


# ══════════════════════════════════════════════════════
#  Polynomial helper
# ══════════════════════════════════════════════════════
def taps_to_poly(taps):
    terms = []
    for i in range(7, -1, -1):
        if taps & (1 << i):
            e = i + 1
            terms.append(f"x^{e}" if e > 1 else "x")
    terms.append("1")
    return " + ".join(terms)


def tap_positions(taps):
    return [i for i in range(8) if taps & (1 << i)]


def detect_period(values):
    """Find period: first index where values repeat from start."""
    if len(values) < 2:
        return None
    first = values[0]
    for i in range(1, len(values)):
        if values[i] == first:
            # verify the cycle repeats
            period = i
            ok = True
            for j in range(min(period, len(values) - i)):
                if values[j] != values[i + j]:
                    ok = False
                    break
            if ok:
                return period
    return None


# ══════════════════════════════════════════════════════
#  Rich display
# ══════════════════════════════════════════════════════
def display_rich(seed, taps, values):
    c = Console(force_terminal=True)
    c.print()

    # ── Header ──
    header = Text()
    header.append("  8-bit LFSR  ", style="bold white on blue")
    header.append("  with  ", style="bold bright_cyan")
    header.append("  AXI-Lite Interface  ", style="bold white on dark_green")
    c.print(Panel(header, subtitle="[dim]Simulation Results[/]",
                  border_style="bright_blue", padding=(1, 2)))

    # ── Configuration ──
    cfg = Table(title="[*] Configuration", box=box.HEAVY_EDGE,
                border_style="bright_blue", title_style="bold bright_cyan",
                show_lines=True, padding=(0, 1))
    cfg.add_column("Parameter", style="bold cyan", min_width=16)
    cfg.add_column("Value", style="bright_white", min_width=40)

    cfg.add_row("LFSR Width", "8 bits")
    cfg.add_row("Seed", f"0x{seed:02X}  ->  {seed:08b}  ({seed})")
    cfg.add_row("Taps", f"0x{taps:02X}  ->  {taps:08b}  ({taps})")
    cfg.add_row("Polynomial", f"[bright_yellow]{taps_to_poly(taps)}[/]")
    cfg.add_row("Tap Positions", f"bits {tap_positions(taps)}")
    cfg.add_row("Feedback", "new_bit = XOR( lfsr & taps )")
    cfg.add_row("Shift", "lfsr <- {{ lfsr[6:0], new_bit }}")
    c.print(cfg)
    c.print()

    # ── Sequence Table (first 50 values) ──
    show_n = min(50, len(values))
    seq = Table(title=f"Output Sequence (first {show_n} of {len(values)})",
                box=box.SIMPLE_HEAVY, border_style="green",
                title_style="bold bright_green",
                row_styles=["", "dim"])
    seq.add_column("#", style="dim white", justify="right", width=5)
    seq.add_column("Hex", style="bright_green", justify="center", width=6)
    seq.add_column("Binary", style="bright_yellow", justify="center", width=10)
    seq.add_column("Dec", style="bright_white", justify="right", width=5)
    seq.add_column("Visual", min_width=20)

    for i in range(show_n):
        v = values[i]
        if v is None:
            continue
        # Visual bar: brighter blocks for higher values
        bar_len = (v * 20) // 255
        bar = "#" * bar_len + "." * (20 - bar_len)
        seq.add_row(str(i + 1), f"0x{v:02X}", f"{v:08b}", str(v),
                     f"[bright_green]{bar}[/]")

    if len(values) > show_n:
        seq.add_row("...", "...", "...", "...", "...")
    c.print(seq)
    c.print()

    # ── Statistics ──
    unique = len(set(values))
    coverage = unique / 255 * 100
    period = detect_period(values)
    v_min, v_max = min(values), max(values)
    v_avg = sum(values) / len(values)

    stats = Table(title="Statistics", box=box.HEAVY_EDGE,
                  border_style="magenta", title_style="bold bright_magenta",
                  show_lines=True)
    stats.add_column("Metric", style="bold cyan", min_width=22)
    stats.add_column("Value", style="bright_white", min_width=30)

    stats.add_row("Total Samples", str(len(values)))
    stats.add_row("Unique Values", f"{unique} / 255  ({coverage:.1f}% coverage)")
    if period:
        stats.add_row("Period (LFSR cycle)", f"[bright_green]{period}[/] clocks")
        if period >= 255:
            stats.add_row("Maximal Length?", "[bold bright_green]YES -- 2^8 - 1 = 255[/]")
        else:
            stats.add_row("Maximal Length?", f"[bright_red]NO (expected 255, got {period})[/]")
    else:
        stats.add_row("Period", "[dim]Not detected in sample window[/]")
    stats.add_row("Min / Max", f"{v_min} / {v_max}")
    stats.add_row("Average", f"{v_avg:.1f}")
    c.print(stats)
    c.print()

    # ── Distribution histogram (8 bins) ──
    bins = [0] * 8
    for v in values:
        bins[min(v // 32, 7)] += 1
    mx = max(bins) if max(bins) > 0 else 1

    dist = Table(title="Value Distribution (8 bins)",
                 box=box.HEAVY_EDGE, border_style="yellow",
                 title_style="bold bright_yellow", show_lines=True)
    dist.add_column("Bin", style="bold cyan", width=5, justify="center")
    dist.add_column("Range", style="dim", width=9, justify="center")
    dist.add_column("Count", style="bright_white", width=6, justify="right")
    dist.add_column("Histogram", min_width=35)

    colors = ["red", "bright_red", "yellow", "bright_yellow",
              "green", "bright_green", "cyan", "bright_cyan"]

    for i, count in enumerate(bins):
        lo = i * 32
        hi = min((i + 1) * 32 - 1, 255)
        bar_w = int(count / mx * 30) if count > 0 else 0
        bar = "#" * bar_w
        pct = count / len(values) * 100
        dist.add_row(str(i), f"{lo}-{hi}", str(count),
                     f"[{colors[i]}]{bar}[/] {pct:.1f}%")
    c.print(dist)
    c.print()

    # ── Footer ──
    c.print(Panel(
        "[dim]Generated by lfsr_tb.v -> lfsr_output.hex -> display_lfsr.py[/]",
        border_style="dim blue"))


# ══════════════════════════════════════════════════════
#  Plain fallback (no rich)
# ══════════════════════════════════════════════════════
def display_plain(seed, taps, values):
    W = 56
    print("=" * W)
    print("  8-bit LFSR with AXI-Lite — Simulation Results")
    print("=" * W)
    print(f"  Seed       : 0x{seed:02X}  ({seed:08b})")
    print(f"  Taps       : 0x{taps:02X}  ({taps:08b})")
    print(f"  Polynomial : {taps_to_poly(taps)}")
    print(f"  Tap bits   : {tap_positions(taps)}")
    print(f"  Samples    : {len(values)}")
    print("-" * W)
    print(f" {'#':>4s}  {'Hex':>5s}  {'Binary':>10s}  {'Dec':>4s}")
    print("-" * W)
    for i, v in enumerate(values[:50]):
        print(f" {i+1:4d}  0x{v:02X}   {v:08b}   {v:4d}")
    if len(values) > 50:
        print(f"  ... ({len(values) - 50} more values)")
    print("-" * W)
    unique = len(set(values))
    print(f"  Unique values: {unique}/255  ({unique/255*100:.1f}% coverage)")
    period = detect_period(values)
    if period:
        print(f"  Period       : {period}")
        print(f"  Maximal?     : {'YES' if period == 255 else 'NO'}")
    print("=" * W)


# ══════════════════════════════════════════════════════
#  Main
# ══════════════════════════════════════════════════════
if __name__ == "__main__":
    hexfile = sys.argv[1] if len(sys.argv) > 1 else "lfsr_output.hex"

    if not Path(hexfile).exists():
        print(f"Error: '{hexfile}' not found. Run the Verilog simulation first.")
        sys.exit(1)

    seed, taps, values = parse_hex_file(hexfile)

    if seed is None or taps is None or not values:
        print(f"Error: could not parse '{hexfile}'. Check the file format.")
        sys.exit(1)

    if HAS_RICH:
        display_rich(seed, taps, values)
    else:
        display_plain(seed, taps, values)
