# ConcertLighter Visual Fidelity & Realism Architecture

This document preserves the architectural alternatives for achieving maximum visual realism for the lighter bodies and their interaction with the dynamic flame in ConcertLighter.

---

## The Core Challenge

In a physical lighter:
1. The flame is not an isolated sprite floating above the body—it is an intense, flickering, high-temperature light source.
2. The flame's combustion emits radiant light that casts real-time specular highlights and diffuse reflections onto the metallic hood, spark wheel, flint mechanism, and the upper casing.
3. The materials of the lighter react differently to this light:
   - **Chrome / Polished Steel**: High specularity, sharp anisotropic reflections, mirror-like highlights.
   - **Brushed Stainless Steel**: Distinct horizontal micro-grain scattering, blurred specular band.
   - **Molded Plastic (Classic)**: Subsurface scattering, glossy Fresnel rim, soft diffuse falloff.
4. When the flame changes color (e.g. Electric Blue, Emerald Green, Synthwave Magenta), the lighter's reflections must dynamically shift to match the flame's active emission spectrum.

---

## Explored Approaches

### Approach A: 2.5D Dynamic Flame Light Interaction & Surface Shader (Selected)
- **Concept**:
  - The lighter body (whether high-res raster or vector) receives real-time dynamic illumination from the flame.
  - The flame's root acts as a dynamic point light source located at the wick coordinates `(lightX, lightY)`.
  - **Light Attributes**:
    - **Position**: Follows the wick anchor and leans slightly with the flame's tilt vector.
    - **Color**: Matches `FlameProfile.mainBodyColor` and `FlameProfile.innerCoreColor`.
    - **Intensity**: Modulated by `FlameProfile.defaultIntensity` and the real-time procedural flicker value `(0.9 + 0.2 * sin(time * 15.0) * cos(time * 23.0))`.
    - **Ignition State**: Fades smoothly to zero when the lighter is extinguished.
  - **Surface Response**:
    - A fragment shader or custom blend pass computes radial distance falloff from the wick.
    - Normal vector approximation (from normal maps or luminance gradients) produces realistic specular glints on the metallic hood and top rim of the casing.
    - An ambient occlusion and shadow mask prevents light from leaking onto non-reflective areas.
- **Trade-offs**:
  - Extremely performant (60+ FPS on GPU with negligible CPU overhead).
  - Works seamlessly with both HD photoreal images and vector skins.
  - Dramatically increases the visual immersion of holding a live, burning lighter.

---

### Approach B: Real-Time 3D Mesh with PBR Materials (`.glb` / Flutter 3D / Filament)
- **Concept**:
  - Low-poly 3D models for Classic and Flip-Top lighter bodies with PBR textures (Albedo, Normal, Metallic, Roughness, Ambient Occlusion).
  - True 3D perspective parallax when tilting the phone.
  - Interactive mechanics: physical hinge rotation to open and close the Flip-Top lid with realistic spring damping and metallic click audio.
  - Real-time environment reflections and dynamic point light shadowing.
- **Trade-offs**:
  - Highest possible mechanical realism and perspective depth.
  - Adds 3D engine dependency (e.g. `flutter_scene` or Filament) and heavier asset payloads.

---

### Approach C: Procedural Shader-Driven Materials (Pure GLSL / Skia Runtime Effects)
- **Concept**:
  - Generate the brushed metal anisotropic streaks, chrome bevels, and plastic specular highlights procedurally inside a GLSL shader.
  - Zero megabytes of raster assets.
  - Full vector resolution at any zoom level or screen density.
- **Trade-offs**:
  - Infinite resolution and zero asset storage.
  - Higher mathematical complexity in GLSL code to model complex lighter silhouettes.

---

### Approach D: Multi-Layer Composited Interactive Assembly
- **Concept**:
  - Decompose the lighter graphic into 4 separate transparent layers:
    1. **Rear Body & Internal Chimney Wall** (behind flame).
    2. **Wick & Procedural Flame** (middle layer).
    3. **Front Perforated Shield / Chimney Face** (in front of flame, so the flame is partially occluded behind draft holes).
    4. **Spark Wheel & Thumb Lever** (with touch gesture rotation and spark particle bursts).
- **Trade-offs**:
  - Provides physical depth and occlusion (the flame actually sits inside the chimney).
  - Easy to implement with 2D layered widgets.

---

## Implementation Roadmap for Approach A

1. **Light Emitter State**:
   - Expose the flame's dynamic light emitter state: position, color, flicker amplitude, and ignition alpha from the flame engine to the lighter body.
2. **Surface Illumination Shader / Painter**:
   - Create a runtime surface effect (`assets/shaders/lighter_surface.frag` or a multi-pass blend in `LighterBodyWidget`) that applies:
     - Diffuse point light illumination with quadratic distance falloff $I \propto \frac{1}{1 + d^2}$.
     - Specular highlight glint on metallic elements near the wick.
     - Color modulation tinted by the active flame palette.
3. **Occlusion & Normal Masking**:
   - Metallic parts (hood, wheel, chimney) have high specular reflectivity ($s \approx 0.8$).
   - Plastic parts have soft diffuse falloff.
   - Flame ignition/extinguish smoothly fades the dynamic lighting in and out.
