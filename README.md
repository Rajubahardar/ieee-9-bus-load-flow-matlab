# IEEE 9-Bus Load Flow & N-1 Contingency Analysis (MATLAB & Simulink)

A reproducible MATLAB and Simulink implementation of the **WSCC 3-Machine, 9-Bus benchmark system** comparing **Newton-Raphson** and **Gauss-Seidel** load flow solvers, coupled with an automated **N-1 transmission line outage contingency sweep**.

[![View IEEE 9-Bus Load Flow & N-1 Contingency Analysis on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://www.mathworks.com/matlabcentral/fileexchange/185394-ieee-9-bus-load-flow-n-1-contingency-analysis)
![MATLAB](https://img.shields.io/badge/MATLAB-R2024b-0076A8?logo=mathworks&logoColor=white)
![Simulink](https://img.shields.io/badge/Simulink-Simscape%20Electrical-orange)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

---

[![View IEEE 9-Bus Load Flow & N-1 Contingency Analysis on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://www.mathworks.com/matlabcentral/fileexchange/185394-ieee-9-bus-load-flow-n-1-contingency-analysis) [![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=Rajubahardar/ieee-9-bus-load-flow-matlab)

## Key Features

- **Clean Simulink Model (`models/IEEE9_Bus_Simulink_Clean.slx`):** 3-phase phasor model (100 MVA, 60 Hz, 16.5 / 18.0 / 13.8 kV generators stepped up to a 230 kV transmission ring) initialized via `power_loadflow`.
- **Solver Benchmark:** Compares Newton-Raphson against standard Gauss-Seidel (`alpha = 1.0`) and accelerated Gauss-Seidel (`alpha = 1.4`).
- **N-1 Contingency Sweep:** Evaluates all six 230 kV line outages for voltage violations (`< 0.95 pu`), critical drops (`< 0.90 pu`), angle spread, and active power loss increases.
- **Automated Exports:** Generates structured `.csv` / `.mat` result tables and four 300-DPI figures.

---

## Benchmark Results

### Base Case Summary
| Metric | Value |
| :--- | :--- |
| System Base | 100 MVA, 60 Hz |
| Total Generation | 319.57 MW \| 22.15 Mvar |
| Total Load | 315.00 MW \| 115.00 Mvar |
| Active Power Loss | 4.57 MW (1.43% of generation) |
| Convergence (`tol = 1e-3`) | NR: **3 iters** \| GS (`alpha = 1.4`): **34 iters** \| GS (`alpha = 1.0`): **49 iters** |

### N-1 Line Outage Contingency Sweep
| Outaged Line | Min Voltage (pu) | Worst Bus | Angle Spread (deg) | Active Loss (MW) | Loss Increase (MW) | Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Line 4-5** | 0.8388 | Bus 5 | 20.39 | 9.57 | +5.00 | **CRITICAL (< 0.90)** |
| **Line 5-7** | 0.9380 | Bus 5 | 39.06 | 13.21 | +8.64 | **VIOLATION (< 0.95)** |
| **Line 4-6** | 0.9418 | Bus 6 | 19.34 | 6.14 | +1.57 | **VIOLATION (< 0.95)** |
| **Line 6-9** | 0.9639 | Bus 6 | 26.14 | 9.49 | +4.92 | SECURE |
| **Line 7-8** | 0.9690 | Bus 8 | 35.52 | 12.09 | +7.52 | SECURE |
| **Line 8-9** | 0.9783 | Bus 8 | 13.29 | 5.35 | +0.78 | SECURE |

---

## Exported Figures

### 01 IEEE9 BaseCase Dashboard
![01 IEEE9 BaseCase Dashboard](figures/01_IEEE9_BaseCase_Dashboard.png)

### 02 IEEE9 NR vs GS Convergence
![02 IEEE9 NR vs GS Convergence](figures/02_IEEE9_NR_vs_GS_Convergence.png)

### 03 IEEE9 N1 Contingency Analysis
![03 IEEE9 N1 Contingency Analysis](figures/03_IEEE9_N1_Contingency_Analysis.png)

### 04 IEEE9 Executive Table
![04 IEEE9 Executive Table](figures/04_IEEE9_Executive_Table.png)

## Repository Structure

```text
├── models/
│   └── IEEE9_Bus_Simulink_Clean.slx   # Initialized 3-phase Simulink model
├── scripts/                           # Master runner & solver scripts
├── results/                           # Exported CSV tables and MAT workspace
└── figures/                           # High-resolution (300-DPI) PNG plots
```

## Requirements

- **MATLAB R2024b** (or compatible release with Specialized Power Systems)
- **Simulink**
- **Simscape Electrical**

## Quick Start

```bash
git clone [https://github.com/Rajubahardar/ieee-9-bus-load-flow-matlab.git](https://github.com/Rajubahardar/ieee-9-bus-load-flow-matlab.git)
```

Open the folder in MATLAB and run:

```matlab
run_all
```

## License

Released under the [MIT License](LICENSE).
