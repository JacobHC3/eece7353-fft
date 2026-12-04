# Results Comparison

Genus, Innovus and Calibre runs of the same scripts on three RTL versions. Only the RTL changes between runs. Power uses default activity.

## Synthesis

| Run | Change | Slack | Area (um^2) | Power (mW) |
|---|---|---|---|---|
| Baseline (main) | Baseline design | +32 ps | 100,004 | 23.6 |
| Split multipliers (cats-full-flow) | cmult_w16, cmult_w64 split, symmetric twiddle ROM | +492 ps | 99,058 | 24.0 |
| Clock gating (cats-clock-gating) | Gated clock per reorder buffer row | +446 ps | 85,127 | 17.0 |

## Place and Route

| Run | Setup / hold WNS (ns) | Cell area (um^2) | Density | Wire length (um) | Power (mW) | DRC / LVS |
|---|---|---|---|---|---|---|
| Baseline | +0.027 / +0.010 | 83,287 | 65.5% | 299,329 | 50.3 | 0 / CORRECT |
| Split multipliers | +0.005 / +0.009 | 82,633 | 65.2% | 293,808 | 51.0 | 0 / CORRECT |
| Clock gating | +0.101 / +0.001 | 74,396 | 68.0% | 270,832 | 43.8 | 0 / CORRECT |

## Simulation

| Run | Logs | Result |
|---|---|---|
| Baseline | sim/xcelium_*_final.log | TEST PASSED, 0 timing violations |
| Split multipliers | sim/xcelium_*_cats.log | TEST PASSED, 0 timing violations |
| Clock gating | sim/xcelium_*_cg.log | TEST PASSED, 0 timing violations |
