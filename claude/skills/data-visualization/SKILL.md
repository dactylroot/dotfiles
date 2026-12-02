
---
  description: Use this when building custom meters/gauges for comparable same-scale metrics (e.g. CPU/GPU utilization, tank/queue fill levels) - covers the "thermometer gauge" pattern and its accessibility/layout gotchas.
---

# SKILL: Data visualization - custom meters and gauges

## Purpose
Reusable patterns for hand-rolled dashboard meters/gauges, distinct from standard
chart forms (bar/line/area). Load the bundled `dataviz` skill first for the
general method (form choice, color-formula, palette validator, mark specs); this
skill layers on a specific validated pattern plus lessons learned building it.

## Pattern: thermometer gauge design

A vertical meter built from many (e.g. 100) thin stacked layers, with **fixed
color zones** rather than a single-hue severity ramp - used when a metric has
meaningful low/normal/critical bands (not just "more is worse"), and when
several same-scale metrics (CPU vs GPU utilization, tank levels, queue depths)
need to sit side by side and be visually comparable at a glance.

Reference implementation: `orchestrator/ui/src/components/overview/ThermometerMeter.tsx`
in the Redshift-Orchestrator repo (built 2026-09).

### Spec
- **Layers**: 100 stacked horizontal divs, each `flex: 1` inside a fixed-height
  flex container - this sizes them automatically without hand-computed pixel
  heights.
- **Zones**: fixed bands by layer index, not by hue choice - e.g. bottom 5%
  "low", middle 90% "normal", top 5% "critical". Zone boundaries are placed by
  *position*, always the same regardless of the current value - this matters
  for accessibility (see below).
- **Active vs inactive fill**: layers at or below the current value render at
  full zone color + full opacity ("active"); layers above it render the same
  zone color blended toward a neutral gray (~50%) AND at reduced opacity
  (~0.35) - both desaturation and fade, not just one - so the unfilled track
  reads as "the same ramp, receded" rather than a flat gray track.
- **Boundary emphasis**: a slightly larger gap (2px vs a hairline ~0.5px)
  between zones, so the zone transition is visible independent of color.
- **Multiple same-kind units (e.g. multiple GPU cards)**: render one meter per
  unit. Do not average them into one meter - averaging hides which specific
  unit is hot/idle, which is usually the point of looking.
- **Value label**: a direct numeric label (e.g. "62%") immediately beside the
  meter, horizontal, vertically centered against the meter's height. Two things
  that look appealing but tested worse in practice:
  - **Don't rotate the label 90°.** It reads as more "designed" but is harder
    to scan at a glance (requires a head-tilt), and a rotated inline element
    keeps its *pre-rotation* layout box for flow purposes - a fixed narrow
    wrapper sized for the rotated (visual) width can clip or misjudge the
    box's actual footprint. Horizontal, plain-flow text avoided the whole
    problem.
  - **Skip a separate shared tick-mark axis column.** The instinct is "shared
    Y-axis" for comparability, but meters that all use the same fixed height
    are *already* aligned to the same scale by construction - an extra tick
    column just adds a fiddly absolute-positioning problem (see the gotcha
    below) for very little payoff. If ticks are truly needed, gridlines drawn
    across the meters themselves read better than a separate label column.
- **No legend needed for the zone colors** if position already encodes zone
  (position is redundant with color) - but do keep *some* non-color cue (a
  direct value label, a title-attribute/tooltip with the zone name) since a
  fixed color scheme this size will usually fail the palette validator's CVD
  check (see below) - "never color alone" still applies even when position is
  a secondary cue.

### Accessibility - validate, don't eyeball
Run the bundled `dataviz` skill's `scripts/validate_palette.js` on the zone
colors before shipping. A green/red pair (the most intuitive "safe/danger"
choice) reliably fails CVD separation hard (deuteranopia ΔE around 2, far under
the 6-8 floor) - because they sit adjacent in one stacked meter, this can't be
waved off with "different chart, different context" the way two unrelated
series might. Mitigate with: fixed zone position (never reorder zones based on
value), a direct value label, and a tooltip/caption naming the zone - not by
picking "safer" colors alone, since the validator will usually still flag a
green/red pair regardless of exact hex values.

### CSS gotcha: `flex-direction: column-reverse` and margins
When building the layer stack bottom-up with `column-reverse` (so array index 0
renders at the bottom), remember: **`margin-bottom` is always a physical
(screen-bottom) margin**, regardless of flex-direction. In `column-reverse`,
the layer with the *later* DOM/array index is the one rendered *physically
higher*. So to put an emphasized gap at a zone boundary (say between index 5
and index 6), the extra margin belongs on **index 6's `margin-bottom`** (the
higher layer), not index 5's - putting it on index 5 shifts the visible seam
one layer into the zone below where it belongs. This is an easy off-by-one to
ship without noticing, since it still "looks like a gap," just in the wrong
place by one layer's width.

### Workflow that worked well
For a highly visual custom widget like this, prototype it as a **standalone
HTML file with the exact same layout/color logic**, published as an Artifact
preview, before wiring it into the real app/component. It's much faster to
iterate on layout/color/spacing questions this way (no need to run the real
app or have live backend data), and gives the user something concrete to react
to ("looks great" / "axis alignment is off" / "remove the rotation") rather
than reviewing a text description of a visual design.
