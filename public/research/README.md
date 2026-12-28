# Biomedical imaging research

[Explore the studies and browse source code](https://maazbinfazal.tech/research/)

Maaz Bin Fazal · Grand Valley State University

## Myocardial infarct quantification

[Report](infarct.pdf) · [Conventional pipeline](code/Automated_TTC_Infarct_Analysis_Convenional.m) · [Frequency-domain pipeline](code/Automated_TTC_Infarct_Analysis_FrequencyDomain.m)

Across four slices from one test heart, the conventional pipeline overestimated the manual infarct fraction by 18.33 percentage points on average. The frequency-domain comparison was visual. See Table 1 for the individual measurements.

![Manual and automated masks](infarct.jpg)

## CT kidney segmentation and volumetry

[Report](kidney.pdf) · [Intensity](code/KidneyIntensity60.m) · [Refinement](code/KidneyBoundary60.m) · [Development notebook](code/KidneyMethod3_MyDrive.ipynb)

| Method | Mean test Dice | Mean absolute volume error |
| --- | ---: | ---: |
| Intensity | 81.69% | 68.27 mL |
| Boundary refinement | 82.34% | 70.28 mL |
| 2.5D U-Net | 88.42% | 47.16 mL |

The December 14 report compares 15 held-out cases. Increased overlap did not always reduce volume error. The notebook is a development version and has not been verified against the reported run.

![Kidney contour comparison](kidney.jpg)

For MATLAB, use Image Processing Toolbox. Run KidneyIntensity60 with KiTS19 images and reference masks in per-case folders, then point KidneyBoundary60 at the generated KidneyIntensityResults folder. The notebook includes separate Colab setup instructions and model attribution. Input scans, tissue photographs as standalone datasets and trained weights are excluded.

## Image processing

[High-pass filtering](code/Maaz_LE8_PartB_HighPass.m) uses TestPattern.tif. [Laplacian filtering](code/Maaz_LE8_PartB_Laplacian.m) uses Moon.tif. Supply these files in the MATLAB working directory.
