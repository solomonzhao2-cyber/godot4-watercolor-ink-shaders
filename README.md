# Godot 4 Nordic Watercolor & Depth-Ink Shader Pack

**Six self-contained, zero-photo-texture spatial shaders + procedural 3D showcase for Godot 4.3+ (`Forward+` / `Mobile`).**

Built to give solo developers and indie teams a cohesive, low-saturation **Nordic watercolor + fine ink outline** visual identity — without buying heavy 4K PBR packs or relying on third-party models. Clone this repository, open `project.godot` in Godot 4.3+, and press **F5** to explore all 6 shaders live.

> **Compatibility Requirement**: Requires **Godot 4.3+ with `Forward+` or `Mobile` renderer** (Reverse-Z depth buffer). `depth_ink_outline.gdshader` uses Reverse-Z NDC depth reconstruction (`POSITION = vec4(VERTEX.xy, 1.0, 1.0)`) and is not intended for the OpenGL `Compatibility` renderer or Godot 4.0–4.2.

---

## Live Showcase Captures (100% Procedural Geometry, Zero External Textures)

### 1. Full Nordic Watercolor Pipeline Panorama
All 6 shaders running together: depth-only ink outlines, world-space watercolor keep, wind-animated heraldic banners, ORM-aware faction statues, painted terrain blocks, and procedural foliage.

![Nordic Watercolor Panorama](docs/screenshots/01_nordic_panorama.png)

### 2. Seamless Blend: Standard PBR (`fusion_strength = 0`, Ink OFF) vs. Watercolor + Depth Ink (`fusion_strength = 1`, Ink ON)
Notice how `faction_pbr_tint.gdshader` dyes the cloth tunics/shields into 6 Nordic faction palettes while automatically preserving bare metallic steel on helmets and pauldrons.

![PBR vs Watercolor Split Comparison](docs/screenshots/02_pbr_vs_watercolor_split.png)

### 3. Third-Person Camera-Avoiding Foliage (`clear_len = 0` Blocked vs. `clear_len = 5.8` Clear Sightline)
`camera_avoid_foliage.gdshader` collapses only foliage clusters between the camera and focus point toward their local cluster centers (`CUSTOM0`), leaving the solid tree trunk intact.

![Camera-Avoiding Foliage Split Comparison](docs/screenshots/03_camera_avoid_foliage_split.png)

---

## Included Shaders & Helpers

| Shader / Script | Key Technique | External Textures Needed |
|---|---|---|
| `shaders/depth_ink_outline.gdshader` + `scripts/DepthInkOutline.gd` | Screen-space Reverse-Z diagonal depth edge detection with distance fade & world-Y floor gate; `QuadMesh` + `extra_cull_margin = 16384.0` prevents frustum culling pops. | **None** |
| `shaders/watercolor_surface.gdshader` | Dual-frequency world-space paper wash noise + 3-band cool-slate/warm-sun `light()` shading + upward-biased Fresnel rim. | **None** |
| `shaders/cloth_banner_wind.gdshader` + `scripts/BannerMeshBuilder.gd` | Top-pinned (`UV.y = 0`) outward-biased multi-wave vertex flutter with procedural wind-wave normal perturbation, woven twill grain, hem dust, and 6 procedural heraldic emblems. | **None** |
| `shaders/faction_pbr_tint.gdshader` | Metallic/roughness/luma/saturation mask dyes cloth while protecting raw steel & warm brown leather; supports `instance uniform shade_bias` and live `fusion_strength` (`0..1`). | **Optional** (works out-of-the-box with `has_albedo_tex = 0.0`) |
| `shaders/camera_avoid_foliage.gdshader` + `scripts/ProceduralFoliageBuilder.gd` | Collapses obstructing canopy clusters toward `CUSTOM0.xyz` using `-INV_VIEW_MATRIX[2].xyz` (bypassing Godot 4's backward-pointing `CAMERA_DIRECTION_WORLD`). | **None** |
| `shaders/painted_terrain_blocks.gdshader` | 3-tone grass wash, soft dirt roads, slope-computed rock bands, and optional sand transition driven by an `Image.FORMAT_RF` float heightmap. | **Procedural `ImageTexture`** (generated in 25 lines in `ShowcaseBuilder.gd`) |
| `scripts/NordicWatercolorPalette.gd` & `scripts/WatercolorEnvPreset.gd` | 6 curated Nordic Morandi palettes + ACES Tonemap / `ProceduralSkyMaterial` golden-hour lighting tuned for the `0.56–0.60` watercolor diffuse curve. | **None** |

---

## Important Godot 4 Engineering Notes (Lessons Learned)

1. **`CAMERA_DIRECTION_WORLD` points backward (`+Z`) in Godot 4 spatial shaders**: For camera-avoiding foliage ray checks, always compute forward via `vec3 ahead = -INV_VIEW_MATRIX[2].xyz;`.
2. **Vertex contract for `camera_avoid_foliage.gdshader`**:
   - Call `st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)` **before** adding vertices (the default `CUSTOM_RGBA8_UNORM` clamps cluster coordinates into `[0, 1]`).
   - Convert vertex colors with `.srgb_to_linear()` so `Forward+` foliage does not wash out.
   - Store `CUSTOM0 = Color(0, 0, 0, 0)` and `UV = Vector2.ZERO` on trunks so bark stays rigid.
3. **Terrain heightmaps must use `Image.FORMAT_RF`**: Standard `FORMAT_RGBA8` clips elevation into `[0, 1]` and breaks finite-difference terrain normals.
4. **`instance uniform shade_bias`**: Assign via `mesh_instance.set_instance_shader_parameter("shade_bias", val)`, not `ShaderMaterial.set_shader_parameter()`.
5. **No plugin toggle required**: `addons/watercolor_ink/` exports global `class_name` helper scripts and standalone `.gdshader` files — copy the folder into your project and use them directly without enabling an EditorPlugin under Project Settings → Plugins.

---

## Quick Verification & Screenshot Regeneration

```bash
# Headless shader & script compile smoke test
godot --headless --path . --import
godot --headless --path . res://demo/WatercolorShowcase.tscn -- --headless-smoke

# Re-capture the 3 README screenshots (requires desktop display)
godot --path . res://demo/WatercolorShowcase.tscn -- --capture-shots
```

## License

100% original shaders, GDScript helpers, and procedural demo geometry — **MIT License** (see [LICENSE](LICENSE)). Zero third-party models, animations, or photo textures included.
