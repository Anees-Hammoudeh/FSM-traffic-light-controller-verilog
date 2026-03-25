# FSM Traffic Light Controller (Verilog)

This project implements and verifies a smart traffic light controller using a Finite State Machine (FSM) in Verilog HDL. The system manages traffic for a main road, side road, and pedestrian crossing while ensuring safety, correct timing, and fair handling of requests.

## Overview

The controller operates based on an FSM design where each state represents a specific traffic condition. Transitions are driven by timing constraints and input requests from:

- Vehicle Sensor (VS)
- Pedestrian Button (PB)

The design ensures:
- Safe transitions using all-red states
- Fair scheduling between side road and pedestrian requests
- Accurate timing using clock-based counters
- Verification against a reference model

## FSM Design

The FSM consists of 7 states:

- MainGreen
- MainYellow
- AllRed1
- SideGreen
- SideYellow
- PedGreen
- AllRed2

The main road remains green by default and transitions based on requests and timing conditions.

## Features

- Verilog RTL FSM implementation
- Traffic control for:
  - Main road
  - Side road
  - Pedestrian crossing
- Timing-based state transitions
- Fairness mechanism using `lastServedPed`
- Request queuing (VS & PB)
- Self-checking testbench
- Behavioral reference model
- Waveform-based verification

## Timing Behavior

- Main Green: ≥ 60 cycles
- Side Green: 40 cycles
- Pedestrian Green: 40 cycles
- Yellow: 4 cycles
- All-Red: 3 cycles

The timer resets on each state transition and ensures precise durations.

## Inputs & Outputs

### Inputs
- `clk` — system clock
- `rst` — reset
- `VS` — vehicle sensor (side road)
- `PB` — pedestrian button

### Outputs
- `light_main [2:0]` — main road lights
- `light_side [2:0]` — side road lights
- `walk` — pedestrian signal
