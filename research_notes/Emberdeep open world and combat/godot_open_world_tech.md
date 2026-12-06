# Godot 4 technical approach for Emberdeep's large 2D top-down open world (PC + Android)

Scope note: Emberdeep already has an in-house chunked world streamer (levels of detail, collision, pathfinding, fog-of-war minimap). These notes focus on what Godot 4.x (4.3+, PC is on 4.7.2, GDScript preferred) still asks of such a game, the engine limits that matter, and pitfalls. "Inference" bullets are engineering judgment built on the cited findings; anything marked "estimate" or "from memory" was not verified in this session.

Up-front sizing check (inference, estimate): the two size targets in the brief disagree. 2,000 x 2,000 tiles of 16 px is 32,000 x 32,000 px and 4 million cells. Walking 2,000 tiles in 40 minutes (2,400 s) means 0.83 tiles/s, about 13 px/s, which is far slower than a usual top-down walk speed (often roughly 4 to 6 tiles/s, estimate). At 5 tiles/s, 2,000 tiles takes about 6.7 minutes. A 40-minute crossing at 5 tiles/s needs about 12,000 tiles per side (144 million cells). Pick which target governs before you fix chunk sizes or the save format. 4M cells at about 4 bytes each is about 16 MB, which fits in memory even on phones. 144M cells is about 576 MB, which does not, so the world would have to be regenerated per chunk from the seed and never held whole.

---

## 1. Chunk streaming in Godot 4 for 2D: section sizes, threaded loading, hitches, freeing, foliage batching, TileMapLayer limits versus custom drawing

### Takeaway
Load and build chunk data off the main thread (ResourceLoader threaded API, or WorkerThreadPool for pure data such as noise and arrays). Assemble scene subtrees off-tree, then attach them to the live tree on the main thread a little at a time over several frames: `add_child`/`instantiate` is where hitches come from, not disk reads. Use TileMapLayer for ground and terrain, but keep layers few, turn off its built-in navigation and collision where the in-house tool already provides them, never Y-sort big ground layers, and draw dense foliage with MultiMeshInstance2D or RenderingServer instead of thousands of Sprite2D nodes.

### Cited Findings
**Threading rules (official docs)**
- "Interacting with the active scene tree is **not** thread-safe." But "creating scene chunks (nodes in tree arrangement) outside the active tree is fine": build or instantiate in a thread, then add on the main thread, e.g. `node.add_child.call_deferred(child_node)`. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)
- Loading scene chunks from several threads at once "may work" but risks the same resource being modified by multiple threads and crashes. The docs recommend a single loading thread. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)
- Instantiating nodes that draw in 2D/3D is not thread-safe by default. The "Separate" rendering thread model has "several known bugs." GPU-related calls off the main thread (creating textures, modifying or reading image data) can cause stalls. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)
- Physics servers are not thread-safe unless "Run on Separate Thread" is enabled. Rendering and physics servers need thread-safe operation enabled in project settings before threads touch them. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)
- GDScript Arrays and Dictionaries: reading and writing elements from several threads is fine, but resizing, adding or removing elements needs a Mutex. Modifying a unique resource from multiple threads is not supported. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)
- AStar2D, AStar3D and AStarGrid2D are not thread-safe: one background thread per object works, but two threads on one object corrupt it. NavigationServer2D/3D are "both thread-safe and thread-friendly", so their queries can run truly in parallel. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)

**Hitches when streaming**
- Godot issue: threaded resource loading can still cause stutters, and calling `ResourceLoader.load_threaded_get()` on the main thread can itself hitch. — [GitHub issue #80770](https://github.com/godotengine/godot/issues/80770)
- Forum reports: threaded loading removes the disk-read hitch but not the cost of instancing and `add_child`. "add_child will cause a stutter if there is going to be a stutter." — [Godot Forum: resource management](https://forum.godotengine.org/t/understanding-and-smoothing-resource-management-of-godot-4/95761); [Godot Forum: TileMap chunking](https://forum.godotengine.org/t/godot-tilemap-chunking-is-this-impossible/66509)
- Guide recommendation (secondary source): load chunks off-thread, then add child subtrees incrementally or with `call_deferred` so heavy `_ready` work and physics body registration don't all land in one frame, and start loading the next ring of chunks before the player reaches it. — [Bugnet: chunk instancing stutter](https://bugnet.io/blog/how-to-fix-godot-scene-chunk-instancing-stutter-on-stream)

**TileMapLayer limits and settings**
- The TileMapLayer node exists in the 4.3 class reference. — [Godot 4.3 docs: TileMapLayer](https://docs.godotengine.org/en/4.3/classes/class_tilemaplayer.html)
- `rendering_quadrant_size` (default 16, so 16x16 = 256 tiles per canvas item): "The quadrant size does not apply on a Y-sorted TileMapLayer, as tiles are grouped by Y position instead." — [Godot docs (latest): TileMapLayer](https://docs.godotengine.org/en/latest/classes/class_tilemaplayer.html)
- `physics_quadrant_size` (default 16) merges the collision shapes of cells with similar physics properties. Setting it to 1 disables physics chunking. `collision_enabled`, `navigation_enabled` and `occlusion_enabled` all default to `true`. `enabled = false` turns off rendering, collision, navigation and scene tiles together. — [Godot docs (latest): TileMapLayer](https://docs.godotengine.org/en/latest/classes/class_tilemaplayer.html)
- "For performance reasons, all TileMap updates are batched at the end of a frame." `update_internals()` and `notify_runtime_tile_data_update()` are "computationally expensive". Runtime tile-data callbacks used without need "will imply a significant performance penalty." `tile_map_data` is a PackedByteArray, and its getter returns a copy. — [Godot docs (latest): TileMapLayer](https://docs.godotengine.org/en/latest/classes/class_tilemaplayer.html)
- **Version change (4.5):** physics chunking (PR #102662, merged 17 March 2025, 4.5 milestone) replaced the old "one collision body per cell" behaviour. In a test with 1,000 RigidBodies on a complex TileMap, FPS went from about 8–11 ("physics spiral of death") to roughly 490–900. Rare seams remain at chunk boundaries. Very large quadrants slow editing. `get_coords_for_body_rid` no longer maps to a single cell. — [GitHub PR #102662](https://github.com/godotengine/godot/pull/102662)
- Off-screen rendering quadrants are culled, but the 2D renderer still checks every canvas item each frame, so that per-frame cost grows with map size (community issue, not an official benchmark). — [Concept issue #613 (fork)](https://github.com/TruelyMostWanted/truelymostwanted-godot-engine/issues/613)
- A forum thread on a 3D-stacked world reports CPU spikes and the editor "basically froze" with thousands of TileMapLayers, so layer count matters. — [Godot Forum: many TileMapLayers](https://forum.godotengine.org/t/performance-issues-with-lots-of-tilemaplayers-for-large-3d-stacked-worlds/116503)
- Blog (lower confidence): raise `rendering_quadrant_size` to 32 or 64 for large outdoor maps to cut draw calls, and chunk big worlds across several TileMapLayer nodes. — [Ziva blog: TileMapLayer](https://ziva.sh/blogs/godot-tilemap)

**Foliage and many props**
- MultiMeshInstance2D "can render faster than many Sprite2D nodes", mainly when sprites have large transparent areas and cover much of the screen. — [Godot 4.7 docs: MultiMeshInstance2D](https://docs.godotengine.org/en/4.7/classes/class_multimeshinstance2d.html)
- Forum test: a grid of sprites drawn with Sprite2D and with RenderingServer performed similarly. The poster then reported MultiMeshInstance2D drawing at least 30,000 meshes per frame at 80 FPS on their machine (older Godot 4 post, figures loosely reported). — [Godot Forum: 2D rendering performance](https://forum.godotengine.org/t/2d-rendering-performance/45719)
- Devlog: switching 350 static star Sprite2Ds to one MultiMeshInstance2D gave large speedups. Limitation: one texture per MultiMesh, so use an atlas or one MultiMesh per texture. — [Satellite Bash devlog](https://wandering-door-games.itch.io/satellite-bash/devlog/982441/star-generation-revisited)
- A node-count thread: over 8,000 nodes caused high process time and draw calls. Nodes become "a potential bottleneck (depending on type and whether they run scripts)" past a threshold. Another user handled 3,000 lean on-screen nodes with Area2Ds at 90 FPS. — [Godot Forum: high node count](https://forum.godotengine.org/t/how-to-properly-organize-a-project-with-a-high-node-count/138140); [Godot Forum: spawning many objects](https://forum.godotengine.org/t/best-practices-for-spawning-large-number-of-objects/102004)

### Inferences
- Chunk size (estimate): 32x32 tiles (512x512 px) per streaming chunk works well with 16 px tiles. It is exactly 2x2 default rendering quadrants and 2x2 default physics quadrants, so nothing splits awkwardly. A 1920x1080 view at 1x zoom shows about 120x68 tiles (about 4x3 chunks). A phone with a 640x360 logical viewport shows about 40x23 tiles. A 5x5 loaded ring (about 160x160 tiles) with one extra ring "prefetched as data only" covers both, with margin for fast travel. Tune by profiling.
- Pipeline per chunk (recommended):
  1. Worker thread (`WorkerThreadPool.add_task`, or one dedicated `Thread`): run the deterministic generator, apply save deltas, and output plain data (PackedInt32Arrays of tile IDs, a prop list, and spawner records). No nodes and no textures.
  2. Main thread, time-sliced (for example a 1–2 ms budget per frame from a queue): write cells into a pooled TileMapLayer chunk (`set_cell` in bulk, or assign `tile_map_data` from a pre-built PackedByteArray if you can produce that format; verify the format first, because it is internal), fill a pooled MultiMesh with foliage transforms, and add a few interactive nodes per frame.
  3. Unload: return nodes to pools instead of `queue_free` and re-instantiate. Freeing is itself a cost, and pooling avoids allocator churn on phones.
- Because writes are batched at end of frame, filling a whole TileMapLayer chunk in one frame pays the full rebuild cost (canvas items, physics quadrants, navigation polygons) in that frame. Spread writes across frames, or build the layer off-tree and attach it when done.
- On a 4.5+ build (4.7.2 qualifies), keep the default physics quadrants. If the in-house tool already provides collision, set `collision_enabled = false` on decorative layers. Set `navigation_enabled = false` on all layers if the in-house pathfinder is authoritative, so Godot doesn't bake navigation polygons per tile.
- Interactive objects (trees you can fell, chests, ore) should be data records with a cheap visual (a MultiMesh instance or a TileMap cell). Promote one to a full node (Area2D, script) only when the player or an NPC is close. This keeps node counts within the few-thousand range the forum reports suggest.
- RenderingServer canvas items avoid node overhead but don't beat Sprite2D at drawing much (forum test). Use them mainly to avoid having nodes, not to save GPU time.

### Gaps
- No official numbers for maximum practical TileMapLayer cell count per layer, or for the per-frame canvas-item culling cost by count. The 4.x figures found are forum anecdotes.
- No authoritative source on whether assigning `tile_map_data` directly is faster than many `set_cell` calls, or on whether its byte format is stable between versions.
- `WorkerThreadPool` usage patterns for scene-side work were not covered by any primary source found. Its role here (pure data generation) is engineering judgment.
- Not verified here whether the old multi-layer `TileMap` node was formally deprecated in 4.3 or only superseded by TileMapLayer (believed deprecated, from memory). Version summary for this project: TileMapLayer (4.3), Vulkan-side 2D batching and Mobile-to-Compatibility fallback (4.4), TileMapLayer physics chunking (4.5). The team's 4.7.2 has all three.

---

## 2. Y-sorting and draw order; 2D lighting cost on mobile (light limits, shadows); cheap darkness and light radius

### Takeaway
Y-sort only a dedicated "objects" container (characters, trees, walls drawn as tiles), never the ground. Y-sorted TileMapLayers lose quadrant batching and have been reported to collapse FPS on large maps. Godot 4 2D lights are capped at 15 lights per canvas item (4-bit counter) and every light re-draws what it touches. On phones, prefer CanvasModulate plus additive light sprites, or a single darkness/light-mask pass, over many PointLight2Ds with shadows.

### Cited Findings
- Y-sorted TileMapLayers ignore `rendering_quadrant_size` and group tiles by Y position instead. — [Godot docs (latest): TileMapLayer](https://docs.godotengine.org/en/latest/classes/class_tilemaplayer.html)
- Forum report: a 500x500 top-down tilemap ran at 144 FPS until Y-sort was enabled, then dropped to single-digit FPS. Changing quadrant size didn't help. — [Godot Forum: tilemap quadrant size vs chunks](https://forum.godotengine.org/t/tilemap-quadrant-zize-vs-chunks-performance/3425)
- `y_sort_origin` adds to each tile's Y-sort origin (useful to fake height in top-down games). `x_draw_order_reversed` reverses X draw order when Y-sort is on. — [Godot docs (latest): TileMapLayer](https://docs.godotengine.org/en/latest/classes/class_tilemaplayer.html)
- **2D light cap:** the canvas renderer has "only 4 bits to use to track the light count per item". The linked bug: at 16 PointLight2Ds, "all 2D lights are not visible" (counter overflowed to 0). Fix merged 21 January 2023 (4.0 milestone), which clamps at the maximum. — [GitHub PR #71776](https://github.com/godotengine/godot/pull/71776). A forum post reports a sprite ignores additional lights beyond the cap. — [Godot Forum: 2D light limitations for a dark game](https://forum.godotengine.org/t/working-around-godots-2d-light-limitations-for-a-dark-game/81311)
- Anecdote: 880 pickup lights cost about 5 ms. Each light adds draw work to every sprite it touches. — [Naio Games: Godot 2D horde performance](https://naiogames.com/guides/godot-2d-horde-performance)
- "Larger lights have a higher performance cost as they affect more pixels on screen." Shadow filter None is cheapest and suits pixel art. "PCF13 should only be used for a few lights at once due to its high rendering cost." Directional-light shadows can be trimmed with Max Distance. — [Godot docs: 2D lights and shadows](https://docs.godotengine.org/en/latest/tutorials/2d/2d_lights_and_shadows.html)
- CanvasModulate "is used to darken the scene by specifying a color that will act as the base" ambient color. Without it, lights only brighten an already lit scene. — [Godot docs: 2D lights and shadows](https://docs.godotengine.org/en/latest/tutorials/2d/2d_lights_and_shadows.html)
- "Additive sprites are much faster to render, since they don't need to go through a separate rendering pipeline." Limits: blending is inaccurate in fully dark areas, no shadows, no normal or specular interaction. Setup: CanvasItemMaterial with Blend Mode = Add. — [Godot docs: 2D lights and shadows](https://docs.godotengine.org/en/latest/tutorials/2d/2d_lights_and_shadows.html)
- Third-party lighting addons ("Lit", ShaderLight2D) target Forward+ and do not support or test Mobile and Compatibility. — [Lit on Godot Asset Store](https://store.godotengine.org/asset/fading-lantern-games/lit-2d-lighting-engine/); [godot4-shader-lights](https://github.com/masonkieth/godot4-shader-lights)
- Godot 3.x batching docs list YSort among the things that limit reordering and batching. The overlap test is "very cheap... but not absolutely free" (3.x, may not reflect 4.x). — [Godot 3.4 docs: batching](https://docs.godotengine.org/en/3.4/tutorials/performance/batching.html)

### Inferences
- Draw-order layout (recommended): `Ground` TileMapLayers (no Y-sort, big quadrants) → `Decals/Shadows` → one Y-sorted `Objects` Node2D holding characters, props, and a thin Y-sorted TileMapLayer for tall tiles (walls, tree trunks) per chunk → `Canopy/Roofs` (no Y-sort, fades when the player is under it) → `Darkness/Lighting` → UI CanvasLayer. Keep the Y-sorted set per loaded chunk small, ideally hundreds of items, not thousands.
- Because the 15-light cap is per canvas item, a large tilemap quadrant (256+ tiles) lit by a village of torches can hit the cap even though each light is small. Smaller quadrants or fewer real lights avoid this.
- Cheap darkness and light radius for caves, night and fog (recommended): draw a full-screen "light mask" into a SubViewport at reduced resolution (for example 1/2 or 1/4). Clear it to the ambient darkness colour, draw soft radial light sprites additively into it (player lantern, torches, spells), then multiply it over the world with one full-screen shader pass. Cost is roughly one extra small render target plus one blend, however many lights there are, and there is no per-item light cap. This is a standard technique, not verified in a Godot source here. Fall back to CanvasModulate plus additive sprites if a SubViewport is too costly on low-end GPUs.
- Use real PointLight2D with shadows only for a few hero lights (player lantern in dungeons) on PC. Give Android a graphics option that switches to the mask approach.

### Gaps
- No primary source confirmed whether the 15-light cap is identical on the Compatibility (GLES3) renderer, or gave measured mobile costs for PointLight2D with or without shadows.
- No Godot 4 benchmark found for Y-sort cost by node count.

---

## 3. Navigation and AI at scale: NavigationServer2D versus AStarGrid2D, flow fields, sleeping AI, off-screen simulation

### Takeaway
Per-agent path queries every frame are the main cost, not the search algorithm. Use shared flow fields (or Dijkstra maps) toward the player or common goals, cap the number of path requests per frame, and run them on worker threads (NavigationServer2D is thread-safe; each AStarGrid2D object may only be used by one thread). Outside the player's area, demote AI to a tiered "simulation LOD": full nodes near the player, cheap ticks in mid range, and pure data or event simulation far away, with catch-up on chunk reload.

### Cited Findings
- Navmesh "scales well with large game worlds as a large area can often be defined with a single polygon when it would require many, many grid cells." — [Godot docs: 2D navigation overview](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_2d.html)
- NavigationServer2D/3D are thread-safe and thread-friendly. The number of threads that can read map data at once is set by Navigation > Pathfinding > Max Threads. AStarGrid2D is not safe for simultaneous use from several threads. — [Godot docs: Thread-safe APIs](https://docs.godotengine.org/en/latest/tutorials/performance/thread_safe_apis.html)
- Benchmark blog (Godot 4.6.2, single source): 500 agents each calling `AStarGrid2D.get_id_path()` every physics frame gave a 670 ms median frame and a 5.7 s worst frame. One scheduled shared field for 500 agents gave about a 2 ms median. — [Vav Labs: 10,000 agents](https://vav-labs.com/blog/moving-10000-agents-in-godot/)
- Same author: hierarchical pathfinding (HPA*-style regions) was about 1.7x–3.3x faster than exact AStarGrid2D on large-map routes tested. "Threading changes throughput, not search size." — [Vav Labs: large map pathfinding](https://vav-labs.com/blog/large-map-pathfinding-in-godot/)
- Grid versus navmesh: grids suit tile-bound, frequently changing worlds (cheap local edits). Navmesh suits continuous, mostly static ones (rebakes are costly). — [Vav Labs: grid or navmesh](https://vav-labs.com/blog/godot-pathfinding-grid-vs-navmesh/)
- TileMapLayer `navigation_enabled` defaults to true, so every tile with navigation polygons registers a navigation region unless it is turned off. — [Godot docs (latest): TileMapLayer](https://docs.godotengine.org/en/latest/classes/class_tilemaplayer.html)
- "Simulation LOD" (AI LOD) lowers the cost of persistently simulating agents away from the player, so a game can run more agents overall. — [TCD dissertation 2016](https://publications.scss.tcd.ie/theses/diss/2016/TCD-SCSS-DISSERTATION-2016-055.pdf)
- Kingdom Come: Deliverance II GDC talk: keeping NPCs active off-screen required new AI-simulation LOD techniques to keep frame time and memory low. Presenters say thousands of complex NPCs can be simulated at 60 FPS. — [GDC Vault: Supporting Thousands of NPCs in KCD](https://gdcvault.com/play/1035718/Supporting-Thousands-of-NPCs-in)
- Bellwright's developer says its world is "real and simulated at all times", unlike games that only create the illusion of a living world near the player. — [80.lv: Bellwright](https://80.lv/articles/how-bellwright-simulates-a-living-medieval-world-with-thousands-of-npcs)
- AIIDE paper: vary simulation detail by how observable an element is to the player. In open-world games such as Skyrim, out-of-range elements are not simulated at all. — [AIIDE paper](https://ojs.aaai.org/index.php/AIIDE/article/download/5219/5075/8317)

### Inferences
- Since the in-house tool already does pathfinding, Godot's role is mainly to stay out of the way: disable TileMapLayer navigation, and use NavigationServer2D only for its avoidance or for building-interior navmeshes if needed.
- Recommended AI tiers (estimate distances):
  - **Active** (within about 1.5 screens): full nodes, AnimationTree, hitboxes, per-agent steering on a shared flow field toward the player. Path requests are queued and capped (for example at most N per frame).
  - **Near** (loaded chunks off-screen): node kept, `process_mode` disabled or ticked at 2–5 Hz by a central manager, no animation, and coarse grid movement.
  - **Abstract** (unloaded chunks): no nodes. Agents are records (position, state, goal, last_update_time) in a region table, simulated by a manager at low frequency or by scheduled events (caravan arrives at town B at time T).
  - **Dormant / catch-up**: when a chunk loads, advance its records by (now − last_update_time) with closed-form rules (monsters wander back to their lair, respawn timers, crops grow) instead of simulating each step.
- Flow fields: compute one Dijkstra field per "attractor" (player, town gate, base) over the loaded chunk window, on a worker thread, refreshed when the player crosses a tile or every few hundred ms. Enemies sample the gradient. This matches the shared-field result above (about 2 ms for 500 agents).
- Monsters that should feel persistent (bosses, roaming elites) get the abstract tier. Ordinary trash mobs can be despawned and respawned from spawner records, which is far cheaper and rarely noticed by players.
- Use one AStarGrid2D per worker thread (or per region) for any grid queries off the main thread, because a single instance may not be shared across threads.

### Gaps
- The Vav Labs numbers come from a single blog. No official Godot benchmark of NavigationServer2D agent counts or avoidance cost on Android was found.
- Dwarf Fortress and Caves of Qud off-screen simulation and worldgen talks were not retrieved in this session (search found nothing primary).

---

## 4. World generation that mixes procedural and hand-made content, deterministic from a seed

### Takeaway
Generate structure first, then detail. A coarse world graph or heightfield (elevation with island/coast shaping, moisture, temperature) decides biomes. Rivers follow flow accumulation downhill. Settlements are scored placements. Roads are A* paths on a cost map arranged in a hierarchy (main roads, secondary roads, trails). Hand-made "stamps" (towns, dungeon entrances, landmarks) are placed at reserved sites. Everything derives from the seed through per-region sub-seeds, so any chunk can be regenerated alone.

### Cited Findings
**Noise-based biomes (Red Blob Games)**
- Elevation from octaves: `e = 1*noise(nx,ny) + 0.5*noise(2nx,2ny) + 0.25*noise(4nx,4ny)`, normalized by the sum of amplitudes. Offset each octave (`noise(2*nx+5.3, 2*ny+9.1)`) to reduce correlation. — [Red Blob Games: terrain from noise](https://www.redblobgames.com/maps/terrain-from-noise/)
- Redistribution: `pow(e, exponent)` flattens valleys and sharpens peaks. The demo uses exponents around 3–5, and a fudge factor like `pow(e*1.2, exponent)` helps. — [Red Blob Games: terrain from noise](https://www.redblobgames.com/maps/terrain-from-noise/)
- Islands and coasts: distance shaping with `nx = 2*x/width - 1`. Square: `d = 1 - (1-nx²)(1-ny²)`. Round: `d = min(1, (nx²+ny²)/sqrt(2))`. Then `e = lerp(e, 1-d, mix)` with water level 0.5 and mix about 0.5 for islands. — [Red Blob Games: terrain from noise](https://www.redblobgames.com/maps/terrain-from-noise/)
- Moisture is a second noise field with a different seed (or sampled from a far offset such as `noise(nx+1000, ny)`). Biomes come from a lookup `biome(e, m)`: elevation sets broad bands, moisture picks within each band, and thresholds need tuning per generator. — [Red Blob Games: terrain from noise](https://www.redblobgames.com/maps/terrain-from-noise/)
- Ridged noise `2*(0.5 - abs(0.5 - noise))` makes ridges. Terraces come from `round(e*n)/n`. Object placement: place where blue noise is the local maximum within radius R, vary R by biome, or prefer Poisson-disc or jittered grids. — [Red Blob Games: terrain from noise](https://www.redblobgames.com/maps/terrain-from-noise/)
- Mapgen4 builds on a Delaunay+Voronoi structure (delaunator, poisson-disk-sampling). It simulates "evaporation, wind, and rainfall to determine biomes and rivers". The author designed elevation "to match the desired look" and needed multithreading to make painting fast. — [Red Blob Games: mapgen4](https://www.redblobgames.com/maps/mapgen4/)

**Settlements, roads, rivers (Azgaar's Fantasy Map Generator)**
- The changelog lists a "New routes generation algorithm" in v1.99 (2024-08-15). — [Azgaar FMG changelog (wiki mirror)](https://github-wiki-see.page/m/Azgaar/Fantasy-Map-Generator/wiki/Changelog)
- Mirror description of the rewrite (unverified against the official repo): primary centres linked by main roads, regional centres by secondary roads, and local settlements connected by trails to the existing network. — [FMG repository mirror](https://git.korz.dev/backups/Fantasy-Map-Generator/src/commit/9c090894f275a3900bdc64e3860558ee49529918)
- Burgs (settlements) are population centres that serve as nodes for trade routes. Placement can use river and water data when scoring candidate cells, and later modules (cultures, states, routes) consume the burg list. — [DeepWiki: FMG settlements](https://deepwiki.com/Azgaar/Fantasy-Map-Generator/3.4-settlements-(burgs))
- Third-party notes: the FMG heightmap comes from templates of composed primitives, and rivers come from flow accumulation (precipitation → flux → rivers). — [Azgaar algorithm snapshot (third-party)](https://glama.ai/mcp/servers/@Mnehmos/rpg-mcp/blob/ea933ed6a4b58565dd0d6f34b777961f0509410e/reference/AZGAAR_SNAPSHOT.md)
- The project and its blog ("Fantasy Maps for fun and glory", azgaar.wordpress.com) are the primary references. — [Azgaar/Fantasy-Map-Generator](https://github.com/Azgaar/Fantasy-Map-Generator)

**Hand-made plus procedural (Dead Cells)**
- Dead Cells: "the overall world layout is fixed and designed by hand". Hand-designed room "tiles" with variations are arranged by a per-biome concept graph (ramparts more linear than sewers). "Only once we've laid down all of these constraints... do we let the procedural generation algorithm loose." — [Game Developer: Dead Cells hybrid approach](https://www.gamedeveloper.com/design/building-the-level-design-of-a-procedurally-generated-metroidvania-a-hybrid-approach-); [Deepnight: level design of Dead Cells](https://deepnight.net/tutorial/the-level-design-of-dead-cells-a-hybrid-approach/)

**Determinism and saves**
- Seed-based worlds can save "only the changes in the world and not everything that has been generated", but this only works if any position can be regenerated from the seed alone. — [Roblox DevForum: saving procedural worlds](https://devforum.roblox.com/t/saving-procedurally-generated-modifiable-worlds/3168968)

### Inferences
- Recommended layered pipeline for Emberdeep (all deterministic):
  1. **Macro pass, offline-style at new-game time** (about 1 sample per 16x16 or 32x32 tiles, so 125x125 for a 2,000-tile world): continent mask (Red Blob island shaping plus hand-painted "intent" mask like mapgen4), elevation, temperature (latitude gradient minus elevation), moisture (noise plus distance-to-water, or a simple wind/rain-shadow pass), and the biome table. Then rivers: pick sources at high, wet cells, follow steepest descent with pit-filling (priority-flood) so rivers always reach the sea or a lake, and widen by accumulated flow. Then settlement scoring (flat, near river or coast, biome bonus, minimum spacing), road A* on a cost grid (slope, water crossing, biome cost, existing-road discount so roads merge) in the Azgaar hierarchy, and dungeon entrances (scored sites: mountainsides, ruins, far from towns, gated by difficulty rings). Store this macro map (a few hundred KB) in the save. It is small and lets the minimap and fast travel work without generating chunks.
  2. **Micro pass, per chunk on demand**: tile-level detail from the macro map plus high-frequency noise (coast wiggle, biome blending, prop scatter by blue-noise/Poisson per biome), using a chunk sub-seed `hash(world_seed, chunk_x, chunk_y, pass_id)`.
  3. **Stamps**: hand-made TileMapPattern or scene "prefabs" (towns, shrines, boss arenas, dungeon gates) placed at macro-pass sites. Reserve a footprint so the micro pass clears or adapts around them (`set_pattern` exists on TileMapLayer).
- Determinism pitfalls (from memory, verify): use your own seeded `RandomNumberGenerator` instances (one per subsystem or chunk) and never global `randi()`/`randomize()`. Set `FastNoiseLite.seed` explicitly. Don't depend on iteration order of anything that can change. Avoid float-accumulation differences across platforms in the macro pass (for example, quantize elevation to ints before thresholds). Version your generator: store `generator_version` in the save and keep old code paths, or saved deltas will land on a different world after an update.
- Pin the engine version per release branch and test generator output hashes in CI. Engine updates (for example noise-implementation changes) can shift the world under existing saves, and the 4.4 batching and 4.5 physics-quadrant changes altered performance characteristics.
- If the 2,000-tile target holds, the whole tile map (4M cells) could be pre-generated once at new-game time on a worker thread (seconds on PC, longer on phones, estimate) and cached compressed. If the 12,000-tile reading holds, per-chunk on-demand generation is mandatory.

### Gaps
- Amit Patel's "Polygonal Map Generation for Games" (Stanford page, the classic source for downhill rivers and moisture from fresh water) returned HTTP 503 in this session, so its specifics are not cited.
- Terraria, Minecraft worldgen talks, Dwarf Fortress and Caves of Qud worldgen details were not retrieved.
- Azgaar algorithm details come from mirrors and third-party summaries, not the author's own posts.

---

## 5. Dungeon generation (BSP, cellular automata, WFC, hand-made templates) and linking interiors to the overworld

### Takeaway
For an action game, the graph-plus-templates approach (Enter the Gungeon "flows", Dead Cells concept graphs) gives the best control over pacing. Use cellular automata for organic caves, with flood-fill connectivity fixes. Keep dungeon interiors as separate generated spaces keyed by an entrance ID and sub-seed rather than carving them into the overworld chunk grid.

### Cited Findings
- Enter the Gungeon: each stage has 4–8 hand-authored "flows" (graphs of room types and connections, no positions). Normal rooms come from hand-made pools (nearly 300 options on the first stage) and are not repeated. Special rooms (shops, secrets at dead ends) are added by "node injection" with spawn chances and preconditions. — [Boris the Brave: Dungeon generation in Enter the Gungeon](https://www.boristhebrave.com/2019/07/28/dungeon-generation-in-enter-the-gungeon/)
- Gungeon layout: the graph is split into "composites" (single loops or trees). Trees are placed depth-first with up to 3 backtracks. Loops are built from both ends and closed by a small room or a corridor 4–30 units long (50 in the Mines). Composites are joined starting from the most-connected room. Lesson: generating an abstract graph first makes pacing easier to control, and the most important parts (tight loops) are built first. — [Boris the Brave: Enter the Gungeon](https://www.boristhebrave.com/2019/07/28/dungeon-generation-in-enter-the-gungeon/)
- Dead Cells: hand-designed room chunks plus a per-biome concept graph, with the algorithm "involved in the most restrained way possible". — [Game Developer: Dead Cells](https://www.gamedeveloper.com/design/building-the-level-design-of-a-procedurally-generated-metroidvania-a-hybrid-approach-)
- An Edgar (Unity) example reconstructs the Dead Cells approach as hand-made room templates plus a level graph, with the generator choosing a template per room (third-party interpretation). — [Edgar-Unity: Dead Cells example](https://ondrejnepozitek.github.io/Edgar-Unity/docs/examples/dead-cells)
- Cellular automata caves (4-5 rule): random fill, then repeatedly make a tile a wall if it is a wall with ≥4 wall neighbours or a floor with ≥5. Disconnected caves are fixed by rule tweaks, flood fill or similar. — [RogueBasin: Cellular automata caves](https://roguebasin.com/index.php/Cellular_Automata_Method_for_Generating_Random_Cave-Like_Levels)
- Tuning pitfall: a 4-5 setup at 45% fill produced an almost solid map when combined with a second-radius check. A few iterations with different cutoffs gave better maps. — [rec.games.roguelike.development thread](https://groups.google.com/g/rec.games.roguelike.development/c/wxBzjqcg3DI/m/my-groups)
- CA is "the classic trope" for organic tilemap areas. — [Excalibur.js: Cellular automata](https://dev.to/excaliburjs/cellular-automata-171f)

### Inferences
- Recommended hybrid for Emberdeep dungeons: (a) the macro pass places dungeon entrances and assigns each a type, tier and sub-seed. (b) On entry, build a flow graph for that type (start → combat rooms → key → locked loop → boss, plus optional injected shrine or treasure nodes). (c) Fill nodes with hand-made room scenes (TileMapPattern plus spawn markers) that have doors on a grid. (d) For cave-type dungeons, use CA for organic rooms, then flood-fill to keep the largest region and punch tunnels to connect the rest. (e) Use WFC only for decoration inside rooms or for overworld ruins, where a contradiction can safely fall back to a default.
- Linking to the overworld: dungeons live in their own scene, or a separate world-space "pocket" far from the continent coordinates, loaded when the player uses an entrance. The entrance record holds `{dungeon_id, sub_seed, generator_version, cleared_state}`. Interior deltas are saved under the dungeon ID like overworld chunk deltas. Keep entrance-to-interior orientation consistent (exit door faces the entrance direction) and, if desired, cap the interior size to the visible footprint of the mountain or ruin so the world feels coherent.
- Spelunky's 4x4 room-grid with a guaranteed solution path is the other classic template-stitching reference (from memory; not retrieved in this session).

### Gaps
- No primary sources retrieved for Spelunky's generator, BSP room generation, or WFC tilemap use (Boris the Brave's WFC write-ups would be the next source).

---

## 6. Save data for big worlds: storing only changes, formats, autosave

### Takeaway
Save the seed, generator version, macro map (optional cache) and a sparse per-chunk delta table (felled trees, mined ore, opened chests, killed uniques, placed base pieces), plus entity records for anything mobile or player-built. Use `FileAccess.store_var()`/`var_to_bytes()` or a custom binary format without objects, never `.tres`/`.res` resources, for anything a player might share. Write autosaves to a temp file and rename it into place.

### Cited Findings
- Vanilla Minecraft stores full chunk data in region files of 32x32 chunks, each with a header of chunk offsets and timestamps (Anvil `.mca`). — [Minecraft Wiki: Region file format](https://minecraft.fandom.com/wiki/Region_file_format)
- A Minecraft mod (Chunkis) claims about 90% smaller saves by "only persisting player-made changes" in a sparse binary format (mod's own claim, unverified). — [Chunkis on Modrinth](https://modrinth.com/mod/chunkis)
- Pumpkin (Rust Minecraft server) autosaves "modified chunks" periodically, a dirty-chunk strategy. — [Pumpkin world management](https://www.mintlify.com/Pumpkin-MC/Pumpkin/features/world-management)
- Seed-plus-delta only works if the generator can compute any position from the seed alone. — [Roblox DevForum](https://devforum.roblox.com/t/saving-procedurally-generated-modifiable-worlds/3168968)
- Godot resources "can contain embedded scripts, which means loading untrusted resource files can execute arbitrary code". `FileAccess.store_var()` is secure by default because it prevents saving and loading objects. Object serialization is opt-in and carries the same risk. — [GDQuest: Save game in Godot 4](https://gdquest.com/library/save_game_godot4); [GDQuest save cheat sheet](https://www.gdquest.com/library/cheatsheet_save_systems/)
- A plugin exists to scan resource files for embedded GDScript before loading, because the text resource format makes it "easy to embed malicious scripts". — [godot-safe-resource-loader](https://github.com/derkork/godot-safe-resource-loader)
- Forum advice: `get_var` with objects is unsafe; use manual serialization, JSON or ConfigFile. JSON is awkward for nested and typed data. — [Godot Forum: ResourceSaver saves risky?](https://forum.godotengine.org/t/save-games-using-resourcesaver-are-risky/102825)
- A separate arbitrary-code-execution issue in Godot 4.x translation (`.po`) loading was disclosed in October 2026, a reminder that community-supplied data files can run code. — [oss-security, 26 Oct 2026](https://openwall.com/lists/oss-security/2026/10/26/19)

### Inferences
- Suggested layout (one folder per save slot):
  - `meta.bin`: `{format_version, generator_version, world_seed, playtime, player summary, screenshot}` for the load menu.
  - `world_macro.bin`: optional cached macro map (regenerable from the seed, but saves startup time on phones).
  - `regions/r_<rx>_<ry>.bin`: one file per region of, say, 16x16 chunks (Minecraft-style grouping, so a file holds about 512x512 tiles). Inside, a Dictionary `chunk_key -> delta`, where a delta is compact arrays: `removed_props: PackedInt32Array` (local index of felled tree or mined rock), `tile_overrides: PackedInt32Array` of (local_cell, tile_id) pairs, `containers: {id: contents}`, `last_visit_time`. Only write regions marked dirty.
  - `entities.bin`: player, companions, persistent NPCs and monsters, caravans (abstract-tier AI records), timers.
  - `bases/<base_id>.bin`: player-built structures as a list of `{piece_type, cell, rotation, hp, inventory}`. Bases are dense, unlike the sparse world, so store them separately.
- Use stable IDs for procedural objects: `prop_id = hash(chunk_x, chunk_y, local_index, generator_version)`, where `local_index` comes from deterministic scatter order. Then "tree #37 in chunk (12,40) is felled" survives reloads. Changing scatter rules breaks IDs, which is another reason to version the generator.
- Autosave: on chunk unload write the chunk delta to an in-memory dirty table, and flush dirty regions every N minutes, on scene transitions (entering a dungeon or town), and on Android `NOTIFICATION_APPLICATION_PAUSED`/focus-out, since Android may kill a backgrounded app without warning (from memory, verify notification names in 4.7). Write `file.tmp`, then rename over the old file to avoid corruption, and keep 1–2 rotating backups.
- Do serialization on a worker thread from a snapshot (plain Dictionaries and Packed arrays copied on the main thread), so autosaves don't hitch.
- Use `FileAccess.open_compressed` (zstd or deflate) for region files. Sparse deltas compress very well (estimate).

### Gaps
- No Godot-specific benchmark of `store_var` versus JSON versus custom binary save sizes or speeds was found.
- Exact Android lifecycle notification behaviour in Godot 4.7 was not verified in this session.

---

## 7. Android performance: devices, draw calls, textures, Compatibility versus Mobile renderer, battery and thermal, export, touch, APK size, pitfalls

### Takeaway
For a 2D pixel-art game, use the Compatibility renderer (OpenGL ES 3): Godot's own docs say it is "usually good enough for 2D" with the lowest base cost and the widest device coverage, and 2D batching has existed there since 4.0. Mobile/Forward+ only got 2D batching in 4.4. Ship an AAB (arm64 plus armv7), cap the frame rate (or offer a 30 FPS battery mode), keep lights and overdraw low, and profile on a real low-end phone early, because editor FPS says little about devices.

### Cited Findings
- Compatibility is "suited for low-end desktop and mobile platforms", recommended for "older mobile devices" and when you "want the best performance possible on all devices", and is "usually good enough for 2D". Cost profile: Compatibility "Low base cost, but high scaling cost"; Mobile "Medium base cost, and medium scaling cost". On old or low-end hardware, Mobile is "Yes, but slower than Compatibility." — [Godot docs: Overview of renderers](https://docs.godotengine.org/en/latest/tutorials/rendering/renderers.html)
- Mobile requires Vulkan, Direct3D 12 or Metal and is "used by default on mobile platforms". **Since 4.4**, Mobile falls back to Compatibility when RenderingDevice isn't supported (can be disabled). 2D HDR viewports are not supported in Compatibility. — [Godot docs: Overview of renderers](https://docs.godotengine.org/en/latest/tutorials/rendering/renderers.html)
- **Version change (4.4):** 2D batching existed in Compatibility since 4.0. 4.4 dev 3 added batching to the Forward+ and Mobile canvas renderer (GH-92797) so 2D performance is comparable across backends. — [Godot 4.4 dev 3 summary (Hackernoon mirror)](https://hackernoon.com/godot-44-dev-3-vertex-shading-2d-batching-and-more). A later report of a 2D Forward+ slowdown in 4.4 dev 4 was linked to the batching uniform-set cache (`rendering/2d/batching/uniform_set_cache_size`, suggested about 2048). — [GitHub issue #99420](https://github.com/godotengine/godot/issues/99420)
- The 4.3 GPU optimization docs said Vulkan-based renderers did not use 2D batching yet. Mobile GPUs are limited "to a tiny battery", which is why reducing overdraw matters. — [Godot 4.3 docs: GPU optimization (source)](https://docs.godotengine.org/de/4.3/_sources/tutorials/performance/gpu_optimization.rst.txt); [Godot docs (latest): GPU optimization](https://docs.godotengine.org/en/latest/tutorials/performance/gpu_optimization.html)
- Android developer docs (written for Godot 3's GLES2 and GLES3, now dated): the GLES3 path covers "approximately 90% of active Android devices". Some older devices have OpenGL ES 3 driver bugs. GLES3 supports ETC2 (with alpha). — [Android Developers: Godot renderer options](https://developer.android.com/games/engines/godot/godot-renderers)
- Export: by default the APK includes ARMv7 and ARMv8 libraries. "All new apps uploaded to Google Play after August 2021 must be an AAB", and Google splits AABs per device, so don't strip architectures for AABs. A custom export template with only needed features shrinks size further. Setup list for 4.6: OpenJDK 17, Build-Tools 35.0.1, Platform 35, NDK r28b. — [Godot 4.6 docs: Exporting for Android](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_android.html)
- Forum: a stock Godot 4 Android template is about 19 MB and a stripped build about 13 MB. A custom build can come out larger if misconfigured (77 MB versus 36 MB in one report). — [Godot Forum: reduce APK size](https://forum.godotengine.org/t/how-to-reduce-android-apk-size-reduce-startup-time-too/25779); [Godot Forum: file size increase](https://forum.godotengine.org/t/absurd-file-size-increase-when-my-project-is-exported-to-apk/130000)
- Forum: a Fire tablet showed gradually falling framerate even on an empty scene with Compatibility. Reply: "60 FPS on low end Android devices will be hard and also kill battery life"; measure with Godot's profiler and vendor profilers rather than guessing. — [Godot Forum: poor performance on Android](https://forum.godotengine.org/t/poor-performance-on-android/130697); [Godot Forum: improve 2D performance on Android](https://forum.godotengine.org/t/trying-to-improve-performance-of-2d-game-on-android/108481)
- Third-party guide (anecdotal): a scene at 120 FPS in the editor dropped to 25 FPS on a mid-range Android device on Compatibility. Recommends real-device profiling and frame-rate caps for battery. — [gtstu: Godot 4 mobile optimization](https://gtstu.com/godot-4-optimize-android-ios/)

### Inferences
- Renderer: Compatibility for both PC and Android keeps visuals identical and the code path single. Forward+/Mobile only make sense if you need 2D HDR glow or compute-heavy effects, and 4.4+ batching narrowed the 2D gap on those.
- Budgets for a mid/low Android phone (estimate, to validate on hardware): about 100–300 draw calls per frame, a few hundred visible canvas items, at most 1–2 full-screen shader passes, at most about 2,000 active scripted nodes, and texture memory under about 256–512 MB. Atlas pages of 2048x2048 are the safe maximum on older GLES3 devices (4096 is widely supported now; from memory). Pack tilesets and character sheets into a few atlases per biome so batches don't break on texture switches.
- Pixel art: import with Lossless or Lossy compression rather than VRAM compression to avoid ETC2/ASTC block artifacts. Pixel-art atlases are small, so the memory saved by VRAM compression is minor. Use VRAM compression only for large painted backgrounds or lightmaps (from memory, verify current import options).
- Viewport: render at a fixed low base resolution (for example 640x360) with integer scaling (stretch mode "viewport" or canvas_items with integer scale). This cuts fill rate on high-DPI phones a lot and keeps pixels crisp.
- Battery and thermal: default to 30 or 60 FPS cap (`Engine.max_fps` / Application > Run > Max FPS) with a user toggle. Pause simulation tiers and lower streaming radius when the app is backgrounded. Avoid full-screen post-processing on mobile. Phones throttle after several minutes of sustained load, so test 20–30 minute sessions, not 1-minute benchmarks.
- Touch input: virtual joystick plus context buttons (attack, dodge, interact). Map touch to the same InputMap actions as keyboard and gamepad, so combat buffering code is shared. Make sure "emulate mouse from touch" doesn't double-fire UI actions (from memory, verify).
- APK/AAB size: ship AAB, strip unused engine modules (3D, unneeded servers) in a custom template once the feature set is stable, and keep audio as Ogg Vorbis.
- Known pitfalls collected: editor FPS is not device FPS; Y-sorted large tilemaps; many PointLight2Ds and shadows; per-agent pathfinding every frame; huge numbers of Area2D overlap checks (enemy-enemy collisions were called "a huge performance bottleneck" in one Godot devlog: [Destroy The Monoliths devlog](https://radiantslothgames.itch.io/destroy-the-monoliths/devlog/499567/devlog-9-how-to-optimize-your-game-made-with-godot-22)); GPU work on worker threads; and add_child bursts while streaming.

### Gaps
- No measured battery or thermal comparison between Compatibility and Mobile renderers was found.
- Current Google Play size limits, Play Asset Delivery support in Godot 4.7, and Godot's support status for Android 16 KB memory pages were not verified in this session.
- No primary source on texture-size limits by Android GPU generation.
- Halls of Torment's GodotFest 2025 talk covers profiling and performance work, but its content was not retrievable. — [media.ccc.de: Technical learnings from Halls of Torment](https://media.ccc.de/v/godotfest2025-a-peek-under-the-hood-technical-learnings-from-halls-of-torment). Brotato, Cassette Beasts, Dome Keeper and Cruelty Squad postmortems were not found in this session.
- 4.6 and 4.7 release-note items specific to 2D streaming, TileMapLayer or Android were not reviewed in this session.

---

## 8. Godot 4 combat tech: hitboxes and hurtboxes, AnimationPlayer/AnimationTree state machines, hitstop, input buffering, camera shake

### Takeaway
Use Area2D hitboxes (enabled only during an attack's active frames, keyed from the AnimationPlayer track) and Area2D hurtboxes on separate collision layers per team. Drive attacks with a state machine (windup → active → recovery) whose transitions read a time-stamped input buffer. Do hitstop with a short `Engine.time_scale` dip and real-time timers for simple games, or a per-entity freeze for more control. Do camera shake on the Camera2D offset with decaying noise.

### Cited Findings
- Hitbox/hurtbox component kit for Godot 4 (requires 4.7+): a passive hitbox deals damage and an active hurtbox receives it. The sword state machine is idle → windup → active → recovery with the hitbox enabled only during active, plus an invulnerability flag for dashes. — [CodingQuests hitbox-hurtbox (Godot Asset Store)](https://store.godotengine.org/asset/codingquests/hitbox-hurtbox/)
- GDQuest maintains a hitbox/hurtbox guide rewritten for Godot 4. — [GDQuest: Hitbox and hurtbox in Godot 4](https://gdquest.com/library/hitbox_hurtbox_godot4)
- Practical issues: separate collision layers and masks per team, stop attackers hurting themselves, and don't apply damage every physics frame of overlap (use one hit per target per swing plus i-frames). — [DEV: Godot 4 hitbox and hurtbox](https://dev.to/saltmire/godot-4-hitbox-and-hurtbox-the-easy-way-damage-teams-i-frames-knockback-1ccj)
- Forum pitfall (Godot 4.5): if an attacker is hit mid-swing, the attack state is interrupted but the hitbox may stay open unless it is closed on state exit. — [Godot Forum: attack box not destroyed when interrupted](https://forum.godotengine.org/t/how-to-solve-the-problem-that-the-attack-box-is-not-destroyed-when-the-characters-attack-animation-is-interrupted-by-being-hit/128490)
- Input buffering: store a timestamp for the last relevant press and consume it when the state allows. Presses during late recovery are remembered but not executed early (promotional guide, treat as general advice). — [GamineAI: action combat with AnimationTree](https://gamineai.com/blog/godot-4-action-combat-vertical-slice-animationtree-input-discipline-small-teams-2026). Forum advice: buffer actions instead of acting on input directly. — [Godot Forum: input buffer system](https://forum.godotengine.org/t/where-to-start-when-making-an-input-buffer-system/141330)
- Fray: a Godot 4 addon for combatant state management, complex input detection, input buffering and hitbox organization. — [Fray on GitHub](https://github.com/Pyxus/fray)
- Hitstop with `Engine.time_scale`: it slows everything (physics, process delta, animations, timers). The common pattern dips to a small scale (one example 5% for 0.07 s), waits on a real-time timer, then restores. If the scale is set to 0, the restore timer must ignore time scale: `get_tree().create_timer(duration, true, false, true)`. Guard against overlapping freezes so a short one doesn't cut off a longer one. — [Hitfeel Kit devlog](https://inkharbor.itch.io/hitfeel-kit/devlog/1701369/hit-stop-and-screen-shake-in-godot-4); [DEV: screen shake and hit-stop in one script](https://dev.to/saltmire/godot-4-screen-shake-and-hit-stop-in-one-script-11eh); [DEV: make every hit feel heavy](https://dev.to/darrellbest/make-every-hit-in-godot-4-feel-heavy-hitstop-screen-shake-flash-and-layered-sounds-7l7)
- `get_tree().paused` stops everything with Process Mode Inherit or Pausable, including the camera. Nodes set to Always keep running. — [Godot Forum: how to pause the action](https://forum.godotengine.org/t/how-to-pause-the-action/74819)
- AnimationPlayer at time scale 0 is a known question. It stops unless handled separately. — [Godot Forum: AnimationPlayer at time scale 0](https://forum.godotengine.org/t/how-can-you-to-play-animation-player-on-time-scale-0/56163)

### Inferences
- Hitstop choice for Emberdeep: global `Engine.time_scale` hitstop is simple but also freezes far-away AI, streaming timers and UI tweens unless they use real-time timers. It is fine for 40–100 ms freezes. For multi-enemy fights or co-op, prefer per-entity hitstop: on hit, set the attacker's and victim's `AnimationPlayer.speed_scale` (or AnimationTree advance) to 0 and skip their movement for N physics frames via a `hitstop_frames` counter in their state machine. The world keeps running, and the effect can scale by damage. Count hitstop in physics frames (for example 3–6 frames at 60 Hz) to stay deterministic.
- Hitbox timing: put `hitbox.monitoring`/`CollisionShape2D.disabled` keyframes on the AnimationPlayer attack track (set with `set_deferred` if toggled from signal callbacks), and also force-close all hitboxes in the state machine's `exit()` to cover interrupts. Keep a per-swing `already_hit: Dictionary` so each target is hit once.
- Collision layers (suggested): 1 world, 2 player body, 3 enemy body, 4 player hitbox (mask 6), 5 enemy hitbox (mask 7), 6 enemy hurtbox, 7 player hurtbox, 8 interactables. Enemy bodies should not collide with each other if crowds are large (soft separation via flow-field steering instead), following the Area2D/collision cost warnings above.
- Input buffer: a small ring of `{action, time_msec}`. When an attack's state reaches its cancel window, consume the newest buffered action within about 100–200 ms (estimate, tune). Use `Time.get_ticks_msec()` rather than scaled time so hitstop doesn't expire the buffer early, or freeze the buffer clock during hitstop. Same buffer for touch buttons and keyboard/gamepad.
- AnimationTree: an AnimationNodeStateMachine for locomotion (BlendSpace2D for 8-direction idle/walk/run) plus one-shot attack states. Many indie action games keep attack logic in a code state machine and use AnimationPlayer directly for attacks, because AnimationTree transitions make frame-exact cancel windows harder to reason about (engineering judgment).
- Camera shake (from memory, not retrieved): the widely used "trauma" model from Squirrel Eiserloh's GDC 2016 talk "Math for Game Programmers: Juicing Your Cameras With Math". Trauma (0–1) decays over time, shake = trauma² × max offset/rotation, sampled from smooth noise (FastNoiseLite) rather than random jitter, applied to `Camera2D.offset` so it doesn't affect streaming position. Offer a "reduce screen shake" accessibility toggle.

### Gaps
- No official Godot doc retrieved on hitstop or input buffering. The cited sources are community guides, some promotional.
- Exact behaviour of AnimationTree under `Engine.time_scale = 0` in 4.7 was not verified.

