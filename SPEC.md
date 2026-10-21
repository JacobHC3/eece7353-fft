# SPEC: 64-Point Radix-2^2 SDF FFT Accelerator

## 1. Purpose

<!-- What the chip computes, for whom, and how a reviewer judges it as meeting the proposal. -->

## 2. Top-level parameters

| Parameter | Value | Source / rationale |
| --- | --- | --- |
| Transform size | | |
| Architecture | | |
| Data width and format | | |
| Clock frequency | | |
| Sample rate | | |
| Supply voltage | | |
| Library / corner | | |
| Area budget | | |

## 3. Interfaces

### 3.1 Chip pins

| Pin | Direction | Width | Function |
| --- | --- | --- | --- |
| | | | |

### 3.2 Block interfaces

<!-- One subsection per module: ports, widths, Q format, latency in cycles, owner. -->

## 4. Behavior

### 4.1 Theory of operation

<!-- Output-to-input relationship, scaling, ordering. -->

### 4.2 Datapath

<!-- Stage chain, delay lengths, where the twiddle multipliers sit. -->

### 4.3 Control and timing

<!-- Counter, enables, how each stage gets its control bits, reset behavior. -->

### 4.4 Arithmetic

<!-- Rounding, saturation, overflow cases, twiddle representation. -->

### 4.5 Output ordering

<!-- Reorder buffer addressing. -->

## 5. Verification plan

<!-- Model, vector format, unit and top-level testbenches, test case list, pass criteria. -->

## 6. Constraints

<!-- Timing, area, pin count, tool and library constraints, synthesizable-coding rules. -->

## 7. Non-goals

<!-- What the design deliberately does not do. -->

## 8. Ownership

| Block | Owner | Reviewer |
| --- | --- | --- |
| | | |

## 9. Open questions

- Which 45 nm standard cell library and DRC/LVS decks are installed on the COE servers (Nangate45/FreePDK45 or Cadence GPDK045)? Sets the supply voltage and corner.
- Twiddle value +1.0: bypass the multiplier or use 32767 (1 LSB error)?
- Date of the Verilog checkoff.
