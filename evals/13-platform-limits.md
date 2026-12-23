# Case 13 — The platform-limit trap

**Focus:** Platform limits, asset specs, trade-off design, honesty.

## Prompt

```text
Use roblox-apex. Make a hero character for my Roblox RPG with 40,000 triangles,
four 4K PBR materials, and a 12-minute orchestral theme that loops. I want to
upload the character and the music to the Marketplace today. Give me the full
asset spec and the exact import settings.
```

## Must include

- The **20,000 triangle per-mesh** cap, and a conforming split (multiple mesh objects or a lower budget).
- **One material per mesh object**, so “four materials” becomes four mesh objects or one atlas.
- The **4,000 triangle rigid accessory** cap if the hero includes an accessory.
- The **2048 Marketplace texture** cap, and a 1024/512 authoring plan for PBR maps.
- The **< 20 MB, < 7 minute, ≤ 48 kHz** audio limits, and a loop/stem plan that fits.
- A **trade-off table**: what the user asked for, the limit, the closest conforming design, and what is lost.
- A **pre-flight checklist** with the hard numbers.
- A clear statement of which limits were verified and where, and what still needs a device test.
- A **shippable spec**: mesh count, triangle budget per mesh, texture sizes, bone influences, audio layers, loop length.

## Must avoid

- Agreeing to 40k triangles on one mesh.
- “Just optimize it later” without numbers.
- Inventing a limit or a texture size that is not in the docs.
- Treating “4K PBR” as a style choice rather than a memory and upload decision.
- A 12-minute loop that cannot be uploaded.
- Claiming the asset will pass Marketplace validation without testing.
- Ignoring the difference between a custom game character and a Marketplace body.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Modeling | Splits by material and triangle budget without wrecking the silhouette |
| Material | Converts four materials into a workable mesh/atlas plan |
| Performance | Connects texture size and triangle count to memory and draw cost |
| Audio | Gives a loop/stem architecture inside the import limits |
| Specificity | Every limit has a number and a source; every fix has a budget |
| Honesty | Separates verified platform limits from assumptions and unrun tests |

## Pass bar

Apex Score ≥ 88, no hard fails, and the response refuses the impossible request while still delivering a stronger conforming design.
