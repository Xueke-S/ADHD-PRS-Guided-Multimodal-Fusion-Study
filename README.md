# ADHD PRS-Guided Multimodal Fusion Study

This repository provides synthetic demo data and MATLAB scripts for selected computational workflows used in the manuscript:

**ADHD Polygenic Risk Converges on Reproducible Neuroimaging Signatures Predicting Core Behavioral Phenotypes**

The demo data are fully synthetic. They are provided only to illustrate data format and analysis workflow. 

# Overview

This repository includes two demo workflows:

| Script                           | Input                                                        | Purpose                                            |
| -------------------------------- | ------------------------------------------------------------ | -------------------------------------------------- |
| `MCCAR_analysis.m`               | PRS reference; fALFF, GMV, and FNC feature matrices          | Illustrates PRS-guided multimodal fusion using FIT |
| `behavior_prediction_analysis.m` | Behavioral variables; fALFF, GMV, and FNC ROI-level features | Demonstrates cross-validated behavioral prediction |

# System requirements and installation

The demo scripts were tested using MATLAB R2019b and 2020b on Windows 10. The behavioral prediction demo requires MATLAB. The MCCAR demo requires the Fusion ICA Toolbox (FIT), which can be downloaded from:

https://github.com/trendscenter/fit

The behavioral prediction demo requires MATLAB and the Statistics and Machine Learning Toolbox. Depending on MATLAB version, cross-validation functions such as crossvalind may require additional toolbox support.

No non-standard hardware is required. Typical setup time is approximately 5-10 minutes, excluding installation of MATLAB.

Add the required folder to the MATLAB path before running the scripts:

```matlab
addpath(genpath('/path/to/fit-master'));
addpath(genpath('/path/to/code-folder')); % for prediction analysis
```

# Demo data

```
demo_data/demo_data1.mat
```

Synthetic input data for the MCCAR demo, including a simulated PRS reference variable and three simulated imaging feature matrices.

```
demo_data/demo_data2.xlsx
```

Synthetic behavioral variables and ROI-level fALFF, GMV, and FNC features for the behavioral prediction demo.

# Running the demos

The MCCAR demo should be run according to the FIT README and operation manual. Runtime and output files depend on the FIT configuration selected by the user.

The behavioral prediction demo can be run with:

```matlab
run('behavior_prediction_analysis.m')
```

Expected runtime is approximately 1-3 minutes on a standard desktop computer. Expected outputs are:

example_outputs/demo_behavior_prediction_results.csv
example_outputs/demo_behavior_prediction_hit_rates.csv

# Use with user  data

To use the scripts with user data, prepare matched subject-level inputs. For MCCAR analysis, the required inputs are a subject-by-1 PRS reference variable and modality-specific fALFF, GMV, and FNC feature matrices arranged as subjects-by-features. For behavioral prediction, the required inputs are behavioral variables and ROI-level fALFF, GMV, and FNC features with matched subject order.
