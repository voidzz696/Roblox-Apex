# Lighting spec

Fill this in before touching `Lighting`. A scene with no focal line is lit by accident.

## Contract

```text
Mood:
Time / clock:
Key direction:
Key color:
Fill source:
Rim:
Practicals:
Contrast ratio:      3:1 / 5:1 / 8:1
Path light:
Focal surface:
Banned color:
```

## Technology

```text
Technology:          Future / Unified / ShadowMap
LightingStyle:       Realistic / Soft
GlobalShadows:
EnvironmentDiffuseScale:
EnvironmentSpecularScale:
ExposureCompensation:
```

`Technology` is deprecated and `RobloxScriptSecurity`: set it once in Studio's Properties panel, not from code or a plugin. `LightingStyle` is scriptable.

## Key / fill / rim

| Light | Class | Color | Brightness | Range | Shadows | Parent |
|---|---|---|---|---|---|---|
| Key | | | | | | |
| Fill | | | | | | |
| Rim | | | | | | |
| Practical 1 | | | | | | |
| Practical 2 | | | | | | |

## Atmosphere and post

| Effect | Property | Value |
|---|---|---|
| Atmosphere | Density | |
| Atmosphere | Haze | |
| Atmosphere | Color | |
| BloomEffect | Intensity / Size / Threshold | |
| ColorCorrectionEffect | Brightness / Contrast / Saturation | |
| ColorCorrectionEffect | TintColor | |
| SunRaysEffect | Intensity / Spread | |
| DepthOfFieldEffect | FocusDistance / InFocusRadius / FarIntensity | |

Order: Atmosphere → Sky → Bloom → ColorCorrection → SunRays → DOF.

## Budget

```text
Dynamic lights in view:
Shadow-casting lights:
Emissive surfaces:
Post effects:
Mobile removals:
```

## Verification

- [ ] Path is visible without UI.
- [ ] Focal point is the brightest gameplay surface.
- [ ] Threat is readable in shadow.
- [ ] Scene survives grayscale.
- [ ] Scene reads on a phone at low brightness.
- [ ] Interiors have source, bounce, and threshold.
- [ ] No large pure black or pure white surface.
- [ ] Lighting does not hide a gameplay bug.

## Notes

```text
Assumptions:
Untested:
Next tuning pass:
```
