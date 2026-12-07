# Building interiors for Emberdeep: how acclaimed top-down / 3/4 pixel RPGs and open-world games do them, and how to make an interior match its outside

*Researched 2026-12-06.*

Emberdeep numbers used throughout these notes:
- Tile T = 32 px.
- Hero H = 58 px tall, about 28–32 px wide, so the hero is 1.8 T tall.
- The camera view is about 800×450 world px (25×14 T). This comes from `Emberdeep world asset scale/asset_scale.md`.
- Target exterior heights:
  - Cottage ≈ 224 px (7 T), about 192 px (6 T) wide.
  - Tavern ≈ 300–340 px.
  - Keep ≈ 380–440 px.
  - Tower ≈ 290–350 px tall but only 96–128 px (3–4 T) wide.
- Doors are 32–40 × 64 px, with double doors 64 px wide.

**Useful real-world anchor.**
- 58 px ≈ 1.75 m, so 1 px ≈ 3 cm and **1 T ≈ 0.97 m, roughly 1 metre**.
- So real furniture sizes in metres map almost 1:1 to tiles: a bed is 1×2 T, a door 1 T wide and 2 T tall, a table 2×1 T.

**Method notes**
- **Measured by me (most reliable).**
  - Unpacked Stardew Valley map files (`.tmx`) from a public GitHub mirror: Town, Beach, Forest, Mountain and 20 interiors. I parsed the `Back`, `Buildings` and `Front` layers and the door `Action` properties with a script.
  - Pokémon FireRed/LeafGreen Pallet Town and the player's house from VGMaps 1:1 rips.
- **Fetched sources.**
  - Practitioner sources: a Pokémon and Stardew measurement blog, the LimeZu tileset author, Slynyrd, a gamedev.net thread, and the Godot docs.
  - Wikis: Stardew, RimWorld, Wikibooks, Kenshi and OSRS.
  - Articles: Kotaku, Game Developer and 80.lv.
- **Search-summary only, so treat as weaker.** The Project Zomboid blog (403 on fetch), the Elder Scrolls Online and Nexus forum threads, the GamePro and Steam Stardew remarks, and the TheGamer tavern piece.
- **Blocked or unavailable.**
  - TV Tropes returned 403.
  - Wikipedia was rate-limited mid-session.
  - Reddit was not fetched directly.
  - I could not verify by source how Graveyard Keeper, Sea of Stars, Chained Echoes, Eastward, Fallout 1/2, Divinity: Original Sin and Kenshi handle the moment of entry. Statements about them are marked "(play knowledge, unverified)".

---

## 0. Summary

### Takeaways
1. **Two families, plus a hybrid that fits Emberdeep.**
   - **In place:** the roof or walls vanish and the interior is under the same outline. Ultima VII, Ultima Online, RimWorld, Project Zomboid, Diablo IV and Kenshi work this way.
   - **Separate scene:** a door, a fade, then a separate map. Pokémon, Zelda, Stardew and most JRPG-likes work this way.
   - **In place is the only approach where "inside = outside" is automatic.** It costs bigger buildings, so the town scales up. It also makes multi-storey buildings and cellars harder.
   - **Separate scenes are easier and allow anything.** That is exactly why nearly every such game is "bigger on the inside".
2. **Measured: "bigger on the inside" is the norm, by 1.1× to 5.5× in width and 1.5× to 16× in floor area.**
   - Stardew's farmhouse is nearly honest: 9×5 outside, 10×7 inside.
   - Its Saloon is not: an 8-tile-wide exterior footprint holds a ground-floor hall about 44 tiles wide.
   - In Pokémon, a 5-wide house holds a 12-wide room.
3. **The geometry of an honest 3/4 interior.**
   - In 3/4 view a building's screen height = wall height + footprint depth (+ roof pitch).
   - A cut-away interior = back-wall band + floor depth.
   - So **an honest interior occupies the same screen rectangle as the building body.** That is the test the owner can apply by eye: lay the interior over the exterior sprite, and the outline and door must coincide.
4. **Interior conventions are stable across games.**
   - The back-wall band is about 1.5 H: 2 rows in Pokémon, 3 rows (48 px) in Stardew.
   - The door or exit is in the bottom wall.
   - Windows on the back wall are 1×2 tiles, with a 1×2 light patch on the floor below that is swapped off at night.
   - Furniture blocks about 20–33% of the floor; 46% reads as cramped (measured, Stardew).
5. **Players forgive "bigger inside" more than "different inside".**
   - The complaints that stick are a fireplace on the wrong wall and windows outside with no window inside (ESO forum).
   - Cheap consistency wins are: same door position, chimney → hearth, front windows → light patches, the same wall material, and window glow at night.
6. **Purpose beats quantity.**
   - Zelda ALttP's Kakariko has about 10 enterable buildings, and each one has an NPC hint, an item, a shop, a game or a bombable secret.
   - Bethesda found players notice **repeated clutter before repeated architecture**. Oblivion's copy-pasted cells were called "cookie-cutter".
   - Starfield drew heavy criticism for loading screens on doors.
7. **For AI-drawn single-image buildings, the best fit is the in-place "dollhouse reveal".**
   - The whole exterior sprite fades out and a tile-built interior, sized from the building's annotated footprint, fades in at the same spot, while the outside world darkens.
   - No sprite slicing is needed and there is no load. Honesty is guaranteed by construction, and enemies can follow you in.
   - Use separate scenes only for multi-floor or underground spaces (tower floors, cellars, keep dungeons), with the same footprint rule.

---

## 1. Exterior/interior consistency: cutaway in place vs separate scene

### 1.1 In-place games (roof, walls or upper floors hidden; the interior sits under the exterior outline)

| Game | What happens | Notes / numbers | Source |
|---|---|---|---|
| **Ultima VII** (1992) | "Walk into a building and the roofs vanish, letting you see everything inside." | Nearly every object inside is usable: bake bread, read books, light candles, move chairs, sit at tables. Roofs and second-storey walls live in separate data files (IFIX). The roof logic was buggy even in the original. Exult players wanted only the roof over the player removed, not every nearby roof, because multi-height roofs make it hard. Origin enlarged the cities' ground area for this. | [LP Archive U7](https://lparchive.org/Ultima-VII-The-Black-Gate/Update%202/), [CRPG Addict](https://crpgaddict.blogspot.com/2020/04/the-black-gate-making-britannia-great.html), [Ultima Codex: U7 structure](https://wiki.ultimacodex.com/wiki/Ultima_VII_game_structure), [Exult forum](https://exult.sourceforge.io/forum/viewtopic.php?p=20123) |
| **Ultima Online** | Roofs and upper floors are hidden when your character is under a roof (play knowledge). | ClassicUO adds "Hide Roof Tiles … allowing you to see what (or who) is inside". The original client had a "circle of transparency" for tall occluders. | [ClassicUO wiki](https://github.com/ClassicUO/ClassicUO/wiki/Toggle-Static-Objects) |
| **Shroud of the Avatar** (Garriott) | Housing "must be seamless … will not 'teleport' to an indoor instance." | Lot size limits house size, so interiors are honest by design. | [Ultima Codex](https://ultimacodex.com/2013/03/shroud-of-the-avatar-seamless-building-interior/) |
| **RimWorld** | Roofs are never drawn. The whole map is a permanent cutaway, and the roof exists only as data plus an overlay (play knowledge). | Rooms get **roles** from their furniture (see §4.3). | [RimWorld wiki: Room roles](https://www.rimworldwiki.com/wiki/Room_roles) |
| **Project Zomboid** (isometric) | The "cutaway" hides only the levels of the building you are inside or directly outside. Walls stencil to transparent only when they block your view. | Hidden walls still block the character's line of sight. Bugs where roofs fail to hide after building or demolishing walls are a known issue. | [PZ blog](https://projectzomboid.com/blog/?p=6220) (search summary), [Steam thread](https://steamcommunity.com/app/108600/discussions/0/596287304339830089/) |
| **Kenshi** | A collision "mask" defines when a character counts as inside. It "covers the entire house, from 1st floor to roof". | Roof and visibility logic depends on that mask. | [Kenshi wiki](https://kenshi.wiki/w/Building_making_tutorial) |
| **Diablo IV** (isometric ARPG) | Town buildings' roofs "cut away" when you enter. | One bug report says "the roof doesn't cut away, so you can't see anything inside". This shows the reveal is a trigger volume, and when it fails the interior is useless. | [Blizzard forum](https://us.forums.blizzard.com/en/d4/t/cerrigar-inn-roof-bugged/46177) |
| **Old School RuneScape** | A "Hide roofs" option, either selectively or always hidden. | Players get the choice. | [OSRS wiki](https://oldschool.runescape.wiki/w/Hide_roofs) |
| **Fallout 1/2, Divinity: Original Sin 1/2, Baldur's Gate 3, Tibia** | Roofs and upper floors are removed when the party enters (play knowledge, unverified). | | |
| **Graveyard Keeper** | Not verified this session. No source found on whether its buildings use roof removal or separate scenes. | | |

### 1.2 Separate-scene games (door, transition, separate map)

| Game | Transition | Notes / numbers | Source |
|---|---|---|---|
| **Pokémon (Gen 1–3)** | The door animates in 3 frames of 16×32 px, each held about 84 ms. Then: "open, the player steps in, the door closes, then the screen fades." | Emerald has **195 animated exterior doors** and **512 exit mats**. The exit mat is **2 cells wide on the bottom wall**. Floors are separate maps joined by stair warps. | [blakecrosley.com analysis](https://blakecrosley.com/blog/pixel-art-structures-on-iphone) |
| **Stardew Valley** | A fade. Each door is a tile action, `LockedDoorWarp x y Map open close [npc hearts]`. | **Doors have opening hours** (measured from the Town, Beach, Forest and Mountain maps): Saloon 12:00–24:00, Blacksmith 9:00–16:00, Pierre's 9:00–21:00, Clinic 9:00–15:00, Wizard 6:00–23:00. Leah's and Elliott's houses also need **2 hearts** (500 friendship points). You arrive one tile below the door outside, for example the Saloon door at (45,70) puts you at (45,71). | Measured TMX (mirror: [github.com/malouro/gunther-bot](https://github.com/malouro/gunther-bot)), [Stardew forums](https://forums.stardewvalley.net/threads/not-able-to-enter-sebastians-room.8472/latest) |
| **Zelda: A Link to the Past / Minish Cap** | Door, then a separate room. | Kakariko has about **10–11 enterable buildings**, each with a purpose (see §3.3). | [Wikibooks: ALttP Kakariko](https://en.wikibooks.org/wiki/The_Legend_of_Zelda:_A_Link_to_the_Past/Kakariko_Village) |
| **Eastward, Chained Echoes, Sea of Stars, Octopath, CrossCode** | Door, then a short fade to a separate interior (play knowledge, unverified). | Eastward splits "building rooftop and the wall into two layers" for occlusion outdoors, and wants the world to feel "lived in and with a history". | [Game Developer: Eastward](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures) |
| **Moonlighter** | Shop interior. | The shop's outside "remains the same at all expansions" while the inside grows. | blakecrosley (citing the Moonlighter wiki) |
| **Novantica** (3D indie) | Interior camera rendered to a RenderTexture and **cross-faded over 0.5 s** (easeInCubic in, easeOutCubic out) over a solid-colour background. | A blurred outside background was "disorienting when the camera moved". | [jxnblk.com](https://www.jxnblk.com/blog/interior-scene-transitions) |
| **Fallen Worlds** (isometric indie) | A separate scene per room. | The isometric angle prevented seamless rooms. The developer "couldn't place a wall behind the player or add ceilings". | [itch devlog](https://precipice-games.itch.io/fallen-worlds/devlog/144628/interior-inception) |
| **Skyrim / Oblivion / Fallout 4** | A load into an interior cell. | Fallout 4's Diamond City interiors are part of the exterior worldspace, which forces them to match the outside. | [Nexus forum](https://forums.nexusmods.com/topic/10382643-diamond-city-the-biggest-immersion-breaking-thing-ever-in-my-opinion) (search summary) |
| **Witcher 3** | Seamless. | "Only accessible houses have interiors." Doors were placed by hand, and locking every door for one quest then unlocking them "would result in all the doors in the game being unlocked". | [Kotaku](https://kotaku.com/how-a-designer-accidentally-opened-every-door-in-the-wi-1796675605) |

### 1.3 Measured: how much bigger on the inside?
"Exterior footprint" here means the tiles you cannot walk on outside. In Stardew that is the `Buildings` collision layer; the roof rows on the `Front` layer are drawn over the player and not counted. Interior floor means walkable floor rows, excluding the wall band.

| Building | Exterior footprint (tiles) | Interior (tiles) | Width × | Floor area × | Source |
|---|---|---|---|---|---|
| Stardew Farmhouse (start) | 9×5 | 10×7 inner | 1.1 | 1.6 | [wiki](https://stardewvalleywiki.com/Farmhouse) |
| Stardew Fish Shop | ≈10 × 3 | 9×5 floor (12×10 map) | ≈1 | 1.5 | measured |
| Stardew Elliott's cabin | ≈9–10 × 3 | 14×5 floor (16×10 map) | 1.5 | ≈2.5 | measured |
| Stardew Trailer | 8×4 | 16×5 floor (20×12 map) | 2 | 2.5 | measured |
| Stardew Shed | 7×3 | 11×9 | 1.6 | 4.7 | [wiki](https://stardewvalleywiki.com/Shed) |
| Stardew Big Shed | 7×3 (same outside) | 17×12 | 2.4 | 9.7 | wiki |
| Stardew Haley's house | ≈8×6 | ground floor ≈23×8 floor, plus an upstairs (25×30 map) | ≈3 | ≈3.8 per floor | measured |
| Stardew Saloon | 8×4 (+5 roof rows) | ground-floor hall ≈44×6 floor, plus upstairs (46×25 map) | **5.5** | ≈8 | measured |
| Pokémon FRLG player's house | ≈5 wide, 2 wall + 2 roof rows | 1F 12×9 including a 2-row wall band; 2F 11×9 | 2.4 | ≈8 | measured (VGMaps) |
| Pokémon Emerald family house | 5×5 | 11×9 (1F), 9×8 (2F) | 2.2 | ≈4 | blakecrosley |
| Pokémon Emerald Center | 4×4 | 14×9 | 3.5 | ≈8 | blakecrosley |
| Pokémon Sprout Tower | 4×5 | 3 floors of 20×16 | 5 | 16 per floor | blakecrosley |

**Pattern.**
- Small single-purpose buildings (cabin, fish shop, farmhouse) are almost honest: 1–1.6× wide.
- Multi-room homes and social hubs (Saloon, Haley's, Pokémon Center) are 3–5.5× wide.
- Stardew grows the farmhouse and sheds inside without changing the outside. The German site GamePro calls this a "physics" question, and a Steam player jokes their friend's cabin is a TARDIS. ([GamePro](https://www.gamepro.de/artikel/stardew-valley-haus-ausbauen-theorie,3425665.html), [Steam](https://steamcommunity.com/app/413150/discussions/0/2561864094351291543), search summaries)
- **The fade is what makes this tolerable: "The fade breaks the spatial comparison."** (blakecrosley)

### 1.4 Pros and cons

| | In place (roof or wall cutaway) | Separate scene (door + fade) |
|---|---|---|
| Inside = outside | Automatic: the interior *is* the footprint | Only if you enforce it |
| Loading / break in flow | None. The avatar stays at the same screen position. | A fade every entry. "Players repeatedly sit through them". Screen cuts can make players lose track of their avatar; fix by keeping the avatar's screen offset (gamedev.net). |
| Building size | **"Interiors are limited to the building's exterior footprint, so houses must be much larger, which forces the whole town to scale up."** "You can't make a 3x3 tile house work if you go the transparent roof option"; buildings should be ≥5 tiles wide. | Exteriors can stay small and compressed; interiors can be anything. |
| Multi-storey, cellars | Hard: needs level hiding (Project Zomboid, U7's multi-height roofs). | Easy: each floor is a map joined by stair warps. |
| Iteration | Coupled: changing the exterior breaks the interior. | Decoupled: "easier to iterate on"; "much easier and faster to work with during development" (Unity thread). |
| Gameplay | Enemies, projectiles and the day/night cycle continue. You can see out, and fights can spill through doors. | Interiors are safe pockets. The outside is paused or unloaded, and the outside must reload when you exit (Unity thread). |
| Art | Needs a roof/front layer split, or a whole-sprite fade plus an interior drawn to match. | The interior can be drawn freely. |
| Typical use | Seamless sims (U7, PZ, RimWorld, Kenshi), isometric ARPG towns (Diablo IV) | JRPGs, Zelda-likes, farming sims |

Sources: [gamedev.net "How to do RPG interiors"](https://gamedev.net/forums/topic/668452-how-to-do-rpg-interiors/), [Unity discussion](https://discussions.unity.com/t/going-from-world-to-interiors-of-buildings-in-simple-3d-rpg-game-teleport-or-new-scene/243432), [Unreal forum: roof fade assets](https://forums.unrealengine.com/t/what-kind-of-house-assets-do-i-need-for-a-top-down-view-fade-out-feature/922880).
- In the gamedev.net thread, the original poster ended up with **transparent roofs for most buildings and separate zones for large, important places** (castles, hotels, labyrinths). The thread also says buildings with no meaningful content shouldn't be enterable, and vendors can use a booth, stall or wagon instead.
- A third option from the same thread is a **"blended view"**: a new interior view fills the screen from the door, with no load, while the exterior stays faintly visible at the edges. It needs an offscreen texture or a second camera.

### 1.5 What players say
- **Mismatch annoys a vocal minority, and specific details annoy more than size.**
  - An ESO thread complains about a fireplace in the wrong place, and windows on the outside wall with no matching window inside. The poster notices "every time they go inside".
  - Others accept small differences, such as window size, but not major ones. ([ESO forum](https://forums.elderscrollsonline.com/en/discussion/comment/4456041/), search summary)
- **Fallout 4's Diamond City** is "far larger than the exterior"; a commenter jokes the mayor "is a time lord". Others call the mismatch "annoying and immersion breaking from time to time". ([Nexus](https://forums.nexusmods.com/topic/10382643-diamond-city-the-biggest-immersion-breaking-thing-ever-in-my-opinion), search summary)
- **Elder Scrolls:** in Morrowind's cities buildings are "usually bigger on the inside", and "almost every castle in Oblivion's cities is bigger on the inside". (TV Tropes via search summaries; the page itself returned 403)
- **Huge empty interiors are also criticised.** Guild Wars 2 players say the few interiors are "huge, open spaces that don't feel like interiors", and guess that gameplay interiors get oversized for combat and camera. ([GW2 forum](https://en-forum.guildwars2.com/topic/86462-why-do-we-have-so-few-actual-interiors))
- **Loading screens are hated when frequent.** Starfield players were "shocked by how many there are" (ship, most buildings, elevators). A modder released "Seamless City Interiors". Ex-Bethesda developer Nate Purkeypile said it "could have existed without those". ([GamesRadar](https://www.gamesradar.com/starfield-players-are-already-tired-of-all-the-loading-screens-im-shocked-by-how-many-there-are), [PCGamesN](https://www.pcgamesn.com/starfield/loading-screens))
- **Seamless entry is praised.** On Shroud of the Avatar, a commenter called separate interior maps immersion-breaking. ([Ultima Codex](https://ultimacodex.com/2013/03/shroud-of-the-avatar-seamless-building-interior/))
- **Inference:** players compare **landmarks** (door, chimney, windows, number of storeys, material) much more than exact areas. That is the cheap path to "it matches".

### 1.6 The geometry of an honest 3/4 interior

**Projection.** In Zelda/Stardew-style 3/4 view, ground depth and vertical height both move a point up the screen at about 1 px per px.
- A building with footprint depth D, wall height h and roof pitch p therefore occupies **h + D + p** of screen height. The front wall face covers the floor area behind it.
- Cut away the roof and front wall, and you see the **back wall's inner face (h_in) above the floor (D)**. That takes **h_in + D** of screen height, the same rectangle as the building body minus the roof pitch.
- **So an honest interior drawn in place exactly fills the building's outline.** This also gives the owner a simple acceptance test: overlay the interior on the exterior sprite, and the left and right edges, the bottom edge and the door gap must coincide.

**Formula, for "outline-match" mode.**
- Let the exterior body be W × H_body px. Exclude the chimney, flags, steeples and eaves that overhang past the walls.
- Wall-top strip thickness t: 0.5 T for timber, wattle or plank; 1 T for stone or castle.
- Back-wall face f = 3 T (96 px = 1.65 H). This matches the exterior wall face of 104–112 px once the 16-px wall-top strip is added. f = 2.5 T (80 px) is acceptable for small huts.
- Inner floor width **W_in = W/T − 2t**.
- Inner floor depth **D_in = H_body/T − f − 2t** (back wall top + front wall top).
- **"Strict" mode, for multi-storey buildings and towers:** D_in = real footprint depth − 2t. In 3/4 view every storey you draw is screen height that cannot become floor depth. A 2-storey tavern drawn at 320 px has only about 3 T of real depth.

**Worked examples for Emberdeep** (outline-match unless noted):

| Building (enterable variant) | Exterior body | In tiles | t | Inner floor W×D | Floor tiles | Comment |
|---|---|---|---|---|---|---|
| Cottage (current size) | 192×224 | 6×7 | 0.5 | **5×3** | 15 | Cosy and realistic for a one-room croft (about 5×3 m), but tight |
| Cottage (recommended if enterable) | 224×256 | 7×8 | 0.5 | **6×4** | 24 | Still inside the 208–256 px target |
| Stone house | 256×288 | 8×9 | 1 | **6×4** | 24 | Stone walls eat 2 T of width |
| Tavern / inn | 320×336 | 10×10.5 | 0.5 | **9×6.5** | ≈58 | Ground-floor common room. Rooms upstairs go on a second layer with the same rect. |
| Smithy | 256×256 | 8×8 | 0.5 | **7×4** | 28 | Can be open-fronted (lean-to) |
| Chapel / shrine (body, steeple excluded) | 256×320 | 8×10 | 1 | **6×5** | 30 | Altar plus 2 rows of pews each side of a 2-T aisle |
| Keep hall | 416×416 | 13×13 | 1 | **11×8** | 88 | The only interior big enough for a real fight |
| Watchtower (strict) | 128 wide, footprint 4×4 | | 0.5 | **3×3** | 9 | Ladder in a corner; the top platform is the reward |
| Lighthouse (strict) | 160 wide, footprint 5×5 | | 0.5–1 | **3–4 × 3–4** | 9–16 | Stacked floors; lamp room on top |
| Windmill (strict) | body 192 wide, footprint 6×6 | | 0.5 | **5×5** | 25 | Millstone floor upstairs |
| Stilt hut (strict; stilts are not floor) | 160×192 body | 5×6 | 0.5 | **4×3** | 12 | Floor trapdoor to the water |
| Market stall | none | | | none | | Counter and awning only, no interior (gamedev.net: use a booth) |

Takeaways:
- At the current cottage size an honest interior is 5×3 tiles. Make the few enterable cottages about 1 T wider and taller than the decorative ones.
- Towers 96 px wide cannot hold an honest room. Make enterable towers 128–160 px wide.

### 1.7 Which approach suits AI-drawn single-image 3/4 building sprites?

**Constraints of the art pipeline (inference).**
- An AI-drawn exterior is one picture. Its perspective, door and window positions and roof depth are not guaranteed to be geometrically consistent.
- Slicing it into roof and wall layers for a classic roof-fade is manual work per building, and the cut edges rarely line up.
- An AI-drawn *interior* image cannot be made to match a given exterior reliably.

**Recommended: the "dollhouse reveal" (in place, whole-sprite swap).**
1. **Annotate each enterable building once** with a small profile:
   - footprint rect in tiles (x, y, W, D, plus the body height used for outline-match);
   - door x and width;
   - chimney x, or "none";
   - front-window x positions;
   - number of storeys;
   - wall material (timber or stone);
   - roof style;
   - region theme;
   - purpose template (cottage, smithy, tavern…);
   - a seed.
2. **Build the interior from tiles and props, not from one image.** Floor tileset by material, back-wall band, side and front wall-top strips with the door gap, and furniture sprites. Each prop is a small AI-drawn sprite at the same 32-px scale. The generator canvas is 128 px, so each prop fits in one generation.
3. **On entry** (hero crosses the door trigger):
   - Tween the exterior Sprite2D alpha 1 → 0 over about 0.25 s, and fade foreground occluders near the door (trees, fences) to about 30%.
   - Tween the interior node alpha 0 → 1.
   - Darken the outside: lower the ambient and add a dark overlay with a rectangular cut-out for the room, at about 60–80% black.
   - The hero never moves on screen.
   - Reverse all of this on exit.
4. **Consistency by construction:**
   - Same width and position.
   - Door gap at the annotated door x.
   - Hearth on the back wall directly under the chimney. If the chimney is on a gable end, put the hearth on that side wall.
   - Floor light patches at the x of each front window, because front windows themselves are cut away in 3/4 view.
   - Number of storeys = number of floor layers.
   - Stone outside → stone inside.
5. **Use separate scenes only where in-place is hard:**
   - tower and lighthouse upper floors, windmill upper floor, cellars, keep dungeons;
   - interiors that hold real combat encounters, if they need more room than the footprint gives.

   Keep the same footprint rule there, and put the hero at the same door x so the transition reads as continuous. Fades should last 0.2–0.35 s; Pokémon's door is about 250 ms and Novantica's crossfade 0.5 s.

**Why not plain separate scenes everywhere?**
- They work and are simpler for stairs. But the owner's honesty rule is then invisible: the fade "breaks the spatial comparison".
- They also block action-RPG play: enemies cannot follow you in, and you cannot see danger outside.
- The dollhouse reveal costs about the same to build, since the interior is a tile scene either way, and makes the honesty visible.

---

## 2. Interior scale and layout

### 2.1 Wall band, side walls, front wall and door (3/4 conventions)
- **Back-wall band.**
  - Pokémon interiors: **"the top two cell rows are a wall band"**. That is 32 px for a hero of about 20 px, ≈1.6 H. (blakecrosley; my FRLG measurement agrees: 2 rows)
  - Stardew wallpaper "is always 3 tiles high", i.e. 16×48 px, with a ceiling/trim row above. That is 48 px for a 32-px farmer, **1.5 H**. ([Custom Wallpaper Framework](https://www.curseforge.com/stardewvalley/mods/custom-wallpaper-framework); measured: Stardew interiors have 3–4 collision rows at the top)
  - LimeZu, author of the widely used *Modern Interiors* tileset: walls of 2–3 tiles in the examples. He uses **"3-4 tiles walls"** to fit large objects, and notes that taller walls make a room "feel less like a home". ([LimeZu devlog](https://limezu.itch.io/moderninteriors/devlog/209960/tutorial-how-to-walls))
  - A web game's art rules: interior walls 75–80 px for 37–40 px NPCs (≈2 H). See `asset_scale.md`.
  - **Emberdeep:** use a 3 T face (96 px, 1.65 H) plus a 0.5 T (16 px) wall-top strip, so 112 px total. This equals the exterior wall face (104–112 px), so the cutaway reads as the same wall.
- **Side walls** are drawn as wall-top strips (0.5 T timber, 1 T stone) running the full floor depth. You see their tops, not their faces.
- **Front wall** is a wall-top strip along the bottom edge with the door gap. Nothing on it is visible. In Pokémon the bottom edge is solid black with a **2-cell exit mat**.
- **Door gap.**
  - Draw it at 1 T (32 px) for cottages and 2 T (64 px) for taverns, keeps and chapels, matching the exterior door widths in `asset_scale.md`.
  - The hero's feet collider (about 20 px wide) needs ≥8–12 px of slack, so give corner nudging (§2.5).
  - Spawn the hero 1 tile inside, facing up. On exit, spawn 1 tile below the outside door, facing down (Stardew does exactly this).
- **Stairs.** Slynyrd draws stairs "in proportion to the character sprites and wall height" and puts railings on a layer above. ([Slynyrd Pixelblog 35](https://www.slynyrd.com/blog/2021/11/30/pixelblog-35-top-down-interiors)) Pokémon places stairs "in a corner or as an opening in the back wall". For Emberdeep, a staircase is 1 T wide × 2–3 T deep along a side wall, a ladder is 1×1 plus a hatch, and a cellar trapdoor is 1×1.

### 2.2 Room sizes relative to the character (measured)
- **Stardew single rooms**: floor 9–14 wide × 5–8 deep (16-px tiles, 2-tile farmer):
  - Elliott's cabin 14×5
  - Fish Shop 9×5
  - Leah's cottage 14×6
  - Blacksmith shop room 12×8
  - Farmhouse 10×7
  - Wizard ground floor 12×11
- **Pokémon:** rooms of 8×6 to 11×9, with a 13×13 lab and an 11×8 Mart (blakecrosley). The FRLG hero's home 1F is 12×7 floor plus 2 wall rows.
- **Converted to Emberdeep tiles, hero-relative:**
  - 1 Stardew tile ≈ 0.9 Emberdeep tiles, so a Stardew 14×5 cabin ≈ 13×4.5 T here.
  - 1 Pokémon tile ≈ 1.45 Emberdeep tiles, because the Pokémon hero is tiny.
  - So comfortable game rooms are about 8–13 T wide × 4–7 T deep in Emberdeep terms.
- **Inference:** honest Emberdeep cottages (5×3 to 6×4) are deliberately smaller than genre-comfortable rooms. That is fine for a cottage (realistic, cosy, nothing to fight in). Give the generous rooms to the tavern (9×6.5) and the keep hall (11×8).
- **Real-world sanity check** at 1 T ≈ 1 m:
  - Medieval peasant houses centred on the hearth, often an open hall with no chimney or upper floor. Midland houses were typically 3 cruck bays. ([Wikipedia: Peasant homes in medieval England](https://en.wikipedia.org/wiki/Peasant_homes_in_medieval_England), via search and API)
  - Great halls are **1.5–3× as long as wide**. ([Wikipedia: Great hall](https://en.wikipedia.org/wiki/Great_hall))

### 2.3 Furniture density and walkable paths (measured, Stardew)
Share of floor tiles (wall band excluded) blocked by furniture or props on the `Buildings` layer:

| Room | Floor area | Blocked |
|---|---|---|
| Elliott's cabin | 14×5 | 20% |
| Wizard ground floor | 12×11 | 25% |
| Fish Shop | 9×5 | 31% |
| Blacksmith | 12×8 | 31% |
| Saloon hall | 44×6 | 31% |
| Haley's ground floor | 23×8 | 32% |
| Leah's cottage | 14×6 | 33% |
| **Pam's trailer** | 16×5 | **46%**, intentionally cramped |

- **Rule of thumb:** homes 25–35% blocked; shops and taverns about 30%; rooms where combat can happen ≤20%; above 40% reads as cramped or poor.
- **Paths (inference, from the corner-sticking threads in §2.5):**
  - Keep one ≥1.5 T (48 px) path from the door to every interactable.
  - No gap narrower than 1 T.
  - No dead-end pockets the hero can wedge into.
  - Flood-fill check: every interactable must have a free tile in front of it.

### 2.4 Furniture sizes for Emberdeep (1 T ≈ 1 m)

| Item | Footprint (T) | Sprite (px, approx.) | Placement rule |
|---|---|---|---|
| Single / double bed | 1×2 / 2×2 | 36×72 / 68×72 | Head against the back or side wall, in a corner |
| Table (4 seats) / round table | 2×1 / 2×2 | 64×44 / 64×56 | Centre of the room, with ≥1 T clear around |
| Stool / chair | 1×1 | 20–24 × 28–40 | Beside tables |
| Chest | 1×1 | 30×26 | Foot of bed or a corner |
| Barrel / keg rack | 1×1 / 2×1 | 26×34 / 64×48 | Corners and walls |
| Shelf / bookcase / wardrobe (tall) | 1–2 × 1 | height 80–96 (1.4–1.65 H) | **Back wall only.** The top overlaps the wall band. |
| Wall hearth / fireplace | 2–3 wide, 1 deep | 64–96 × 96–112 | Back wall, **at the chimney's x** |
| Open central hearth (medieval) | 2×2 | 64×48 + smoke | Room centre (smoke-hole roof) |
| Bar counter + back shelf | 4–6 × 1 (+ wall shelf) | front ≈36 px tall | Parallel to the back wall, 2 T in front of it |
| Forge + bellows | 2×2 + 1×1 | 64×96 | Back wall under the chimney |
| Anvil / grindstone / quench trough | 1×1 / 1×1 / 2×1 | 32×24 / 32×32 / 64×32 | Triangle around the forge (forge → anvil → trough) |
| Weapon / tool rack | 2×1 | 64×72 | Side or back wall |
| Altar on dais | 2×1 on a 3–4 × 1–2 dais | 64×48 | Back wall centre, axis on the door |
| Pew / bench | 3×1 | 96×40 (seen from behind) | Two columns facing the altar, 2 T aisle on the door axis |
| Map table / long hall table | 2×2–3×2 / 6×1–8×2 | 64–96 × 56 | Centre / hall axis |
| Telescope (tripod) | 1×1 | 32×72 | Window or top platform |
| Millstones + hopper | 2×2 | 64 dia | Centre of the mill floor |
| Sacks, crates | 1×1 | 24×28 / 32×32 | Stacks of 2–4 along walls |
| Rugs, nets, herbs, banners | decal | n/a | Floor or wall decoration, no collision |

**Occlusion rules (inference).**
- Tall items go against the back wall.
- Side-wall items stay ≤1 H tall.
- Front-wall items must be ≤0.5 H, or fade them to about 40% when the hero is behind them, because they cover the hero.
- Sort by foot y.

### 2.5 Collision and "stuck on furniture"
- **Feet-only collider.** Use a small box or capsule at the feet for world collision, separate from hurtboxes, so the hero can stand "in front of" furniture. ([itch.io post](https://itch.io/post/785430), [Godot forum](https://forum.godotengine.org/t/multiple-collision-boxes-for-a-2-5d-shooter/10703))
- **Rounded corners** let the character "naturally slide through doorways and over small obstacles". ([html5gamedevs](https://html5gamedevs.com/topic/27667-stuck-in-the-corners-top-down-game))
- **Corner nudge.** When a move is blocked by ≤6–8 px of a corner, nudge the hero sideways, only in the direction of movement (the Celeste-style correction). ([Godot forum](https://forum.godotengine.org/t/corner-correction-like-in-celeste/15784))
- **Furniture colliders** should be the base footprint only, about 70–90% of the drawn base, not the sprite rectangle.

### 2.6 Windows, light shafts and the hearth (how games show them)
- **Stardew's window recipe (measured from the map properties):**
  - A window is **1 tile wide × 2 tiles tall in the upper wall band** (rows 1–2).
  - It has a **1×2 tile light patch on the floor directly below the band** (rows 4–5).
  - Both are listed in `DayTiles`, and `NightTiles` swaps them for night versions at dusk (dark glass, no patch). Examples: Blacksmith `Front 7 1 / Front 7 2` window plus `Back 7 4 / Back 7 5` floor patch; Leah's cottage the same.
  - Dark interiors also set an `AmbientLight` value (Blacksmith "120 140 30", Elliott's cabin "110 110 110") and a `Light` list of `x y type` light sources. Elliott's cabin has 6 lamps and the Wizard tower 11.
- **Emberdeep version (inference):**
  - **Back-wall windows:** 1 T wide × 1.5–2 T tall in the band. The patch is a pale parallelogram 1–1.5 × 2 T on the floor below, at 25–40% alpha.
  - **Front windows:** these exist on the exterior sprite but are cut away inside. Draw only their patch: a short shape at the front edge leaning *into* the room, at the same x as outside.
  - **Side windows:** a gap in the side strip with a sideways patch.
- **Hearth:** a warm PointLight2D (see §5), an additive glow sprite on the fire, a 1–2 px orange rim on nearby wall-face pixels, and embers. Chimney smoke appears on the exterior whenever the hearth is lit.

---

## 3. What to put in each building type, and what it is for

### 3.1 Purposes players love (evidence)
- **Every door has a reason.** ALttP Kakariko (about 10 buildings) has:
  - **NPC hints** (Sahasrahla's cottage, the inn regulars);
  - **items** (Bug-Catching Net, Bottle in the inn's back pantry, Book of Mudora on a high shelf you need dash for);
  - **a shop** (hearts, bombs, red potion);
  - **a chance game** (pay 20 rupees, open 1 of 3 chests);
  - **secrets**: bombable walls in the Thieves' Hideout (two heart pieces, 20-rupee chests), the Cucco house shed (arrows), a doorless hut you bomb open (rupees, bombs, rats), and the brothers' shared wall.

  ([Wikibooks](https://en.wikibooks.org/wiki/The_Legend_of_Zelda:_A_Link_to_the_Past/Kakariko_Village))
- **Rest and save at a bed.** Stardew saves only when you sleep (play knowledge). This genre convention also covers Dragon Quest inns and churches that save.
- **Taverns as cosy hubs.** Skyrim's taverns are called "the cosiest places in gaming": a place "to rest, sell loot, and stock up on supplies". Tavern writing elsewhere stresses rumours that point **outward** into the world, recurring regulars, and music and time-of-day mood. ([TheGamer](https://www.thegamer.com/skyrims-taverns-are-the-cosiest-places-in-gaming/), search summary; [Ashes of Creation: The Mighty Beard](https://ashesofcreation.com/news/the-mighty-beard))
- **Touchable worlds.** In U7 you can bake bread, light candles, read books and sit on chairs, and a key from one house opens a locked room in the owner's shop. (LP Archive, CRPG Addict)
- **Living schedules.** Stardew shops keep opening hours, and friends' homes open at 2 hearts. Access becomes part of the relationship.

### 3.2 What players hate (evidence)
- **Copy-paste interiors.** Oblivion's pre-lit, cluttered "warehouse" cells were copied and pasted and drew "cookie-cutter" criticism. **Players notice repeated clutter before repeated architecture.** Kit-based levels can look bland and "show the grid". ([Game Developer: Skyrim's modular approach](https://gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design), [80.lv: Burgess on kits](https://80.lv/articles/building-huge-open-worlds-modularity-kits-art-fatigue))
- **Loading screens on every door** (Starfield, §1.5).
- **Mismatched windows and fireplaces** (ESO, §1.5).
- **Doors that look usable but aren't.** Witcher 3 players report locked doors, and only accessible houses have interiors (Kotaku, Steam). Inference: make non-enterable doors read as closed (boards, bars, no handle, dark windows), and say "Barred." once rather than playing a lock sound every time.
- **Huge, empty interiors** (Guild Wars 2) and **cramped rooms you snag in** (the corner-sticking threads above).

### 3.3 Building-by-building contents (Emberdeep, dark fantasy)

Template for each row: **purpose** (why the player enters) / **core furniture** (always) / **decoration pool** (pick 4–8) / **secret** (about 1 in 3 interiors) / **light**.

| Building | Purpose (player-facing) | Core furniture | Decoration pool | Secret / small reward | Light |
|---|---|---|---|---|---|
| **Cottage / hut** (6×4 floor) | Rest and save at the bed. A villager with a rumour or small quest. Lore note. | Bed, hearth (under the chimney), table + 2 stools, chest | Herb bundles, pot on hook, loom or spinning wheel, broom, cradle, sacks, candle shelf, dried fish | Loose floorboard stash, or a note under the bed | Hearth + 1 candle; 1–2 window patches |
| **Stone house** (6×4) | A better-off villager: buy or sell, a quest-giver, a locked chest needing a key from elsewhere | Bed (curtained), hearth, table, wardrobe, chest | Rug, tapestry, bookshelf, writing desk with letter, armour stand, family portrait | Cellar trapdoor (separate scene) with a stash or a monster | Hearth + wall sconce |
| **Tavern / inn** (9×6.5 + upstairs) | **Hub:** rumours that mark map locations, rent a room (rest, save, buff), hire or meet companions, food buffs, notice board quests | Bar counter + back shelf, kegs, 3–4 tables with benches, hearth, stairs up, notice board by the door | Hanging lanterns, antlers or trophy over the hearth, bard corner, dice game table, mugs, drunk patron, cat by the fire | Back pantry (ALttP's inn bottle), a locked room upstairs, the innkeeper's ledger | Big hearth + 2–4 lanterns; warm |
| **Smithy** (7×4, may be open-fronted) | Upgrade and repair, buy weapons, salvage materials | Forge + bellows under the chimney, anvil, quench trough, grindstone, weapon rack | Tongs and hammers on wall, ore pile, coal bin, half-finished blade, horseshoes, workbench | Masterwork blueprint, or ore from a named mine (map pointer) | Forge glow (orange, strong); sparks |
| **Chapel / shrine** (6×5) | Heal or cleanse, a blessing (timed buff), respawn or save point, lore of the gods | Altar on dais, 2 columns of pews, font by the door, candle stands | Icons, reliquary, prayer stools, offering bowl, crypt slab, stained-glass window (coloured patch) | Crypt below (dungeon entrance), a relic behind the altar | Candles (many small lights), a coloured window shaft |
| **Keep / castle hall** (11×8) | Lord or quest hub, war-map table (opens regions), trophy room for boss kills, armoury, possible boss fight | High table on dais at the far end, long tables, wall fireplace or central hearth, banners, throne or high seat | Weapon racks, tapestries, hanging antler chandelier, hounds, guards, map table | Hidden passage behind a tapestry, treasury, dungeon stairs | Fireplace + chandelier + braziers |
| **Watchtower** (3×3 per floor) | Climb to **reveal the map** around it, with a fast-travel beacon or brazier to light | Ladder or stairs, brazier, weapon rack, bedroll | Signal horn, spyglass, arrow barrels, crude map pinned to wall, rations | Guard's journal (enemy patrols), arrow cache | Brazier; slit windows (thin shafts) |
| **Lighthouse** (3–4 × 3–4 per floor) | Light the lamp: a coastal fast-travel point or ship route, reveals the coast and stops wrecks | Spiral stair, lamp at top, oil barrels, keeper's bed and table | Logbook, nets, storm lantern, telescope, shipwreck salvage, gull nest | Smuggler cave below, or the keeper's last log entry (lore) | Lamp beam; cold blue windows |
| **Windmill** (5×5 per floor) | Mill grain into flour (cooking), a miller's quest, height view | Millstones + hopper (upper floor), sacks, sack hoist rope, ladder | Grain bins, flour dust, cat, broken cog, scales | Rat cellar, or a hidden room in the cap | Window shafts with flour dust motes |
| **Stilt hut (swamp)** (4×3) | Witch or herbalist (potions, curses lifted), or a fisher (bait, fishing spot through the floor) | Hammock or bed, firepit on clay pad, cauldron, drying rack | Nets, eel traps, hanging herbs and skulls, jars, reed mats, bones, candle in a skull | Floor trapdoor to the water (secret swim route), witch's grimoire | Green-tinted firepit, candles |
| **Market stall / shop** | Buy and sell, no interior (counter + awning). A real shop interior only for unique merchants. | Counter, goods display, awning | Crates, hanging wares, scale | none | Lantern at night |

**Why each purpose matters (inference, from §3.1 and §3.2).**
- Rest, heal, upgrade and shop are repeat visits, so the hub buildings (tavern, smithy, chapel) should be near each other and enterable in every settlement.
- Rumours, lore notes and secrets are one-time payoffs, so spread them across the remaining enterable houses.
- Each interior should leave the player with **one** thing: a rumour that marks the map, an item, a service, or a story beat.

---

## 4. How many interiors to make enterable, and how to vary them cheaply

### 4.1 Numbers from other games
- **Stardew Valley:** 19 building interiors in the whole valley.
  - Town: 12, including the Community Center, which is essentially every building in town.
  - Mountain 2, Forest 3, Beach 2.
  - All have opening hours, and 2 need friendship (measured from door actions).
- **Zelda ALttP:** Kakariko has about 10–11 enterable buildings, every one with something in it.
- **Pokémon Emerald:** 195 animated exterior doors over the whole game (blakecrosley).
- **Skyrim:** "well over 400 cells" of dungeon interiors from **7 kits**, built in about 2.5 years by **10 of 90 staff** (8 level designers, 2 kit artists). The Cave kit was used 200+ times and the Ratway kit twice. ([Game Developer](https://gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design))
- **Witcher 3:** a curated set. Many houses are scenery with no interior "for optimization". (Kotaku)
- **gamedev.net consensus:** buildings with no meaningful content shouldn't be enterable; use separate zones only for big or unique places.

### 4.2 Recommendation logic (inference)
- **Small hamlets (≤5 buildings):** make all or nearly all enterable, like Stardew and Kakariko.
- **Villages (6–12 buildings):** make 3–5 enterable: the tavern or inn, smithy, chapel or shrine, plus 1–2 houses with a quest or secret.
- **Every landmark you can see from afar should be enterable or climbable:** tower, lighthouse, windmill, keep. Landmarks promise a payoff.
- **Non-enterable buildings must look closed:** boarded door, no step, dark windows at night.
- **Target for a first open-world pass:** about 25–40 interiors. That is roughly 8 purpose templates × 4–5 regional theme sets, each with one hand-placed unique story prop or beat.

### 4.3 Procedural furniture placement by room purpose
- **Evidence that purpose-from-furniture works.**
  - RimWorld assigns a room the role whose furniture score is highest: "Dining room: 12 points per table", "Workshop: 27 points per item", "Kitchen: 28 points per stove", "Temple: 75 points per altar".
  - Production benches outside their matching room take an **80% work-speed penalty**.
  - Use the same table in reverse: *given* a purpose, require those anchors. ([RimWorld wiki](https://www.rimworldwiki.com/wiki/Room_roles))
- **Loot by room name.** Project Zomboid keys loot to room names. A community wiki counts about 320 room or container categories and 1,328 loot lists. A misspelled room ("sttorage") simply got no loot until a modder aliased it. Emberdeep can use one loot table per purpose and region. ([pzfans loot wiki](https://pzfans.com/en/wiki/loot/))
- **Placement algorithms.**
  - Cell states such as `Occupied / NonOccupied / AgainstTheWall` as the core constraint. ([RoomInteriorGenerator](https://github.com/PolinaSavelyeva/RoomInteriorGenerator))
  - Parent-child orientation, e.g. chairs face their table. ([Lampert thesis, HSLU](https://blog.hslu.ch/games/files/2021/11/Manuel_Lampert_Procedural_generation_of_interior_settings.pdf))
  - Rule-based layout solving: Tutenel et al. 2009, "Rule-based layout solving and its application to procedural interior generation".
- **Suggested deterministic pass for Emberdeep (inference), seeded by building id:**
  1. Fixed anchors from the profile: the door gap; the hearth or forge at the chimney x; stairs or ladder along the side wall away from the door.
  2. Reserve the **path**: a 1.5-T-wide corridor from the door to the room centre, plus a free tile in front of each anchor.
  3. **Back-wall items:** the tallest first (shelves, wardrobe, bar back-shelf, altar).
  4. **Corner items:** bed, chest, barrels.
  5. **Centre group:** table with chairs facing it, or pews in rows.
  6. **Low side and front items, then decals** (rugs, herbs, nets) until the blocked share reaches the target (25–35%).
  7. **Validate:** flood-fill from the door so every interactable is reachable; check no gap is under 1 T; re-roll if either fails.
  8. Add 1 **story prop** from a hand-written list for that building (letter, ledger, shrine), and 1 optional secret.

### 4.4 Themed decoration sets by region (cheap variation)
Kits: "don't tie kits to specific enemies or lighting"; use a standard doorway system so kits combine; "floating" sub-kits hide the grid (80.lv). **Vary clutter first**, because players notice repeated clutter first (Game Developer).

| Region | Material / palette swap | Swap-in props (replace 3–6 of the base pool) | Light |
|---|---|---|---|
| **Frost / highland** | Grey stone, dark timber, snow on sills | Furs on beds and floors, antlers, ice-rimmed windows, sled, mead horns, whale-oil lamp, wolf pelt | Cold blue windows, very warm hearth (strong contrast) |
| **Swamp** | Stilts, reed walls, mossy planks | Hanging herbs and skulls, eel traps, jars, mushrooms, nets, hammock, rotting boards | Sickly green candles, fog at the floor edge |
| **Coast** | Whitewashed stone, tarred wood | Nets, rope coils, buoys, ship's wheel, salted-fish barrels, oars, shell strings | Grey-blue daylight, lantern amber |
| **Desert** | Mud brick, cloth awnings | Rugs and cushions instead of chairs, clay water urns, lattice windows (patterned light patches), brass lamps | Hot white shafts, patterned shadows |
| **Ember / volcanic** (assumed core theme) | Basalt, soot-black timber | Obsidian shards, ash buckets, braziers, cracked kiln, charred beams | Red-orange floor glow, ember particles |

- **Recolouring:** if props are drawn on a shared palette, one palette-swap shader per region recolours the whole base pool for free.
- **Room variants:** purpose (8) × region (5) × seed gives many visibly different rooms from about 60–80 props.

---

## 5. Light and mood inside a dark game

**Godot 4 facts** ([2D lights and shadows docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)):
- **CanvasModulate** "act[s] as the base ambient color". Without it, lights only brighten an already lit scene.
- **PointLight2D:**
  - The texture sets size and falloff; a radial GradientTexture2D gives custom falloff.
  - Blend modes are Add, Subtract and Mix.
  - Bigger Texture Scale costs more.
- **LightOccluder2D** casts shadows. Filter "None" gives hard, blocky edges suited to pixel art. "PCF13 should only be used for a few lights at once."
- **Light is computed at viewport resolution.** To get blocky pixel light, snap `LIGHT_VERTEX` and `SHADOW_VERTEX` in a canvas_item shader.
- **Short-lived glows:** additive Sprite2Ds are much cheaper than lights.
- See also `Pixel art for better game graphics/environments_lighting.md` §3–4 (flicker, posterised gradients, dust motes).

**Recipe for Emberdeep interiors (inference; numbers are starting values).**
- **Ambient:**
  - Inside the interior rect the ambient (CanvasModulate or the interior's own modulate) is darker than outside: about 25–35% brightness by night and 40–55% by day.
  - So the hearth and windows do the work.
  - While inside, the outside beyond the dark overlay sits at about 20–40%.
- **Hearth:**
  - PointLight2D radius about 4–6 T (128–192 px), warm amber, energy about 1.0–1.3.
  - Flicker ±5–10% at 8–12 Hz, stepped to 3–4 posterised rings.
  - Plus an additive glow sprite on the flames and occasional embers drifting up 1–2 T.
- **Candles and sconces:** radius 1.5–2.5 T, low energy, 1–6 per room (Elliott's cabin uses 6). Cluster them where the story prop is: lighting is wayfinding.
- **Forge:** strong orange, radius about 5 T, pulse on hammer hits, sparks.
- **Window light by time of day:**
  - Swap window sprites and floor patches like Stardew's `DayTiles` / `NightTiles`.
  - Dawn: amber, low and long patch. Noon: pale yellow-white, short patch. Dusk: orange, long patch. Night: moonlight blue at 10–15% alpha, or none when shuttered.
  - Optional: lengthen and shift the patch with the sun angle.
- **Two-way consistency cues:**
  - When an interior light is on at night, the exterior shows **window glow sprites** at the same windows and **chimney smoke**.
  - When you leave, the room you saw lit from inside is the window you see lit from outside.
- **Dust motes:**
  - 1-px pale particles **only inside window patches and light radii**, multiplied by the light value.
  - 6–15 per shaft, drifting 2–6 px/s, each with its own phase.
  - A painting tutorial notes motes "tend to show up near rays of sunlight" and read better at the beam edges. ([Clip Studio tips](https://tips.clip-studio.com/es-es/articles/1918))
  - Flour motes in the windmill and ash motes in the smithy.
- **Mood by purpose:**
  - Chapel: many small cool-gold candles plus one coloured window shaft.
  - Tavern: the warmest and brightest interior (the safe hub).
  - Abandoned house: no hearth, one moon patch, dust everywhere.
  - Lit or unlit is itself a story cue.
- **Performance:** about 3–8 lights per interior is plenty. Use hard shadows (filter None) only for the hearth if any. Fake the rest with additive sprites.

---

## 6. Gaps and uncertainties
- I verified no source for the exact entry presentation of Graveyard Keeper, Sea of Stars, Chained Echoes, Eastward, Fallout 1/2, Divinity: OS or Kenshi's roof fade. Those rows are play knowledge.
- Skyrim and Witcher 3 totals for *enterable town houses* were not found. Only Skyrim's 400+ dungeon cells and Witcher's "only accessible houses have interiors" are sourced.
- Stardew exterior footprints are collision-layer measurements, so they are approximate. Adjacent buildings (Pierre's and the clinic) share one collision blob, so no exterior ratio is given for them.
- The geometry formula (§1.6) and all Emberdeep sizes, densities and light values are my inferences from the measured games, not numbers from a single published source.
- TV Tropes (403), Reddit (not fetched) and parts of Wikipedia (rate-limited) were unavailable. Player-opinion items rely partly on search summaries.

---

## 7. Recommendations for Emberdeep

1. **Use the in-place "dollhouse reveal" for every ground-floor interior.**
   - On entering the door trigger, fade the whole exterior sprite out (about 0.25 s) and fade in a tile-built interior at the same world position.
   - Darken the outside to 20–40% behind a room-shaped cut-out. No load, and the hero never moves on screen.
   - Use separate scenes (0.2–0.35 s fade) only for upper floors, cellars, lighthouse and tower levels, and dungeon stairs.
2. **Outline-match rule (acceptance test):**
   - The interior rectangle equals the building body: same left and right edges, same bottom edge, door gap at the same x and width.
   - Inner floor = (W/T − 2t) × (H_body/T − 3 − 2t), where t = 0.5 T for timber and 1 T for stone.
   - For towers and multi-storey buildings, use the real footprint depth (strict mode).
3. **Annotate each enterable AI-drawn building once** with footprint (W, D, body height), door x and width, chimney x, front-window xs, storeys, material, region and purpose. Generate the interior from that, never draw it as one AI image.
4. **Resize the buildings that can be entered:**
   - Cottage 224×256 (7×8 T) → 6×4 floor.
   - Stone house 256×288 → 6×4.
   - Tavern 320×336 → 9×6.5 plus an upstairs.
   - Smithy 256×256 → 7×4.
   - Chapel body 256×320 → 6×5.
   - Keep 416×416 → 11×8.
   - Towers ≥128–160 px wide → 3×3 per floor.

   Decorative buildings can stay at the current sizes.
5. **Wall band:** back wall 3 T (96 px, 1.65 H) plus a 0.5 T top strip, 112 px total, equal to the exterior wall face. Side walls are drawn as 0.5–1 T top strips. The front wall is a top strip with the door gap.
6. **Doors:** a 1 T gap for houses, 2 T for taverns, chapels and keeps. Spawn 1 T inside facing up, and 1 T below the outside door on exit. Use a feet collider about 20 px wide with rounded corners and a 6–8 px corner nudge.
7. **Density:**
   - 25–35% of floor tiles blocked in homes, about 30% in shops and taverns, ≤20% where fights can happen.
   - One ≥1.5 T path from the door to every interactable.
   - Tall furniture (80–96 px) only on the back wall. Items on the front wall ≤0.5 H, or faded when they cover the hero.
8. **Match landmarks:**
   - Hearth or forge under the chimney x.
   - Floor light patches at the exterior front-window xs.
   - One floor layer per storey.
   - Stone outside → stone inside.
   - Lit windows and chimney smoke outside whenever the interior hearth or lamps are on.
9. **Every enterable building gives one thing:** a service (rest and save, heal or bless, upgrade or repair, shop, rumours that mark the map), an item, or a story beat. About 1 in 3 also hides a small secret (loose board, cellar, back pantry, tapestry passage).
10. **Curate:**
    - Hamlets of ≤5 buildings: all enterable.
    - Villages: 3–5 enterable (tavern, smithy, shrine plus 1–2 houses).
    - Every visible landmark (tower, lighthouse, windmill, keep) enterable or climbable.
    - Non-enterable doors visibly barred.
    - About 25–40 interiors for the first world pass.
11. **Procedural furnishing by purpose:** seeded by building id; anchors → reserved path → back-wall → corners → centre group → decals up to the density target; flood-fill validation; plus 1 hand-written story prop. Loot tables keyed by purpose × region.
12. **Regional theme sets:** frost, swamp, coast, desert and ember. Each is a palette and material swap plus 3–6 swap-in props. Vary clutter before architecture, since players notice repeated clutter first.
13. **Interior lighting:**
    - Ambient 25–35% at night and 40–55% by day.
    - Hearth light radius 4–6 T with ±5–10% flicker at 8–12 Hz; candles 1.5–2.5 T; 3–8 lights per room.
    - Window patches 1–1.5 × 2 T at 25–40% alpha, coloured by time of day and swapped off at night (Stardew's `DayTiles` / `NightTiles` pattern).
    - Dust motes only inside light.
14. **Opening hours and access as life:** shops and the smithy close at night, the tavern opens late, and private homes need a quest or friendship, like Stardew's door hours and 2-heart rooms. Locked doors say why ("Closed until dawn").

---

## Sources (consolidated)
- Measured: Stardew Valley unpacked `.tmx` maps (public mirror [github.com/malouro/gunther-bot](https://github.com/malouro/gunther-bot)); [VGMaps GBA atlas](https://www.vgmaps.com/Atlas/GBA/index.htm) (Pokémon FRLG Pallet Town, player's house).
- [Stardew wiki: Farmhouse](https://stardewvalleywiki.com/Farmhouse) · [Shed](https://stardewvalleywiki.com/Shed) · [Custom Wallpaper Framework](https://www.curseforge.com/stardewvalley/mods/custom-wallpaper-framework) · [Stardew forums (2-heart rooms)](https://forums.stardewvalley.net/threads/not-able-to-enter-sebastians-room.8472/latest)
- [blakecrosley.com: Pixel-art structures (Pokémon/Stardew measurements)](https://blakecrosley.com/blog/pixel-art-structures-on-iphone)
- [Slynyrd Pixelblog 35: Top Down Interiors](https://www.slynyrd.com/blog/2021/11/30/pixelblog-35-top-down-interiors) · [LimeZu: How to walls](https://limezu.itch.io/moderninteriors/devlog/209960/tutorial-how-to-walls)
- [gamedev.net: How to do RPG interiors](https://gamedev.net/forums/topic/668452-how-to-do-rpg-interiors/) · [Unity discussion](https://discussions.unity.com/t/going-from-world-to-interiors-of-buildings-in-simple-3d-rpg-game-teleport-or-new-scene/243432) · [Unreal forum](https://forums.unrealengine.com/t/what-kind-of-house-assets-do-i-need-for-a-top-down-view-fade-out-feature/922880) · [Novantica interior transitions](https://www.jxnblk.com/blog/interior-scene-transitions) · [Fallen Worlds devlog](https://precipice-games.itch.io/fallen-worlds/devlog/144628/interior-inception)
- [LP Archive: Ultima VII](https://lparchive.org/Ultima-VII-The-Black-Gate/Update%202/) · [CRPG Addict: Black Gate](https://crpgaddict.blogspot.com/2020/04/the-black-gate-making-britannia-great.html) · [Ultima Codex: U7 game structure](https://wiki.ultimacodex.com/wiki/Ultima_VII_game_structure) · [Exult forum](https://exult.sourceforge.io/forum/viewtopic.php?p=20123) · [Ultima Codex: Shroud of the Avatar seamless interiors](https://ultimacodex.com/2013/03/shroud-of-the-avatar-seamless-building-interior/) · [ClassicUO wiki](https://github.com/ClassicUO/ClassicUO/wiki/Toggle-Static-Objects)
- [Project Zomboid blog](https://projectzomboid.com/blog/?p=6220) (search summary) · [Kenshi wiki](https://kenshi.wiki/w/Building_making_tutorial) · [Diablo IV forum](https://us.forums.blizzard.com/en/d4/t/cerrigar-inn-roof-bugged/46177) · [OSRS wiki: Hide roofs](https://oldschool.runescape.wiki/w/Hide_roofs) · [RimWorld wiki: Room roles](https://www.rimworldwiki.com/wiki/Room_roles)
- [Kotaku: Witcher 3 doors](https://kotaku.com/how-a-designer-accidentally-opened-every-door-in-the-wi-1796675605) · [Game Developer: Skyrim's modular approach](https://gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design) · [80.lv: modularity, kits, art fatigue](https://80.lv/articles/building-huge-open-worlds-modularity-kits-art-fatigue)
- [Wikibooks: ALttP Kakariko Village](https://en.wikibooks.org/wiki/The_Legend_of_Zelda:_A_Link_to_the_Past/Kakariko_Village) · [TheGamer: Skyrim's taverns](https://www.thegamer.com/skyrims-taverns-are-the-cosiest-places-in-gaming/) · [Ashes of Creation: The Mighty Beard](https://ashesofcreation.com/news/the-mighty-beard)
- Player opinion: [ESO forum](https://forums.elderscrollsonline.com/en/discussion/comment/4456041/) · [Nexus: Diamond City](https://forums.nexusmods.com/topic/10382643-diamond-city-the-biggest-immersion-breaking-thing-ever-in-my-opinion) · [GW2 forum](https://en-forum.guildwars2.com/topic/86462-why-do-we-have-so-few-actual-interiors) · [GamesRadar: Starfield loading](https://www.gamesradar.com/starfield-players-are-already-tired-of-all-the-loading-screens-im-shocked-by-how-many-there-are) · [PCGamesN: Starfield loading](https://www.pcgamesn.com/starfield/loading-screens) · [GamePro: Stardew house](https://www.gamepro.de/artikel/stardew-valley-haus-ausbauen-theorie,3425665.html) · [Steam: Stardew cabin](https://steamcommunity.com/app/413150/discussions/0/2561864094351291543)
- Collision: [itch.io feet hitbox](https://itch.io/post/785430) · [html5gamedevs corners](https://html5gamedevs.com/topic/27667-stuck-in-the-corners-top-down-game) · [Godot forum corner correction](https://forum.godotengine.org/t/corner-correction-like-in-celeste/15784) · [Godot forum multiple collision boxes](https://forum.godotengine.org/t/multiple-collision-boxes-for-a-2-5d-shooter/10703)
- Procedural: [RoomInteriorGenerator](https://github.com/PolinaSavelyeva/RoomInteriorGenerator) · [Lampert thesis (HSLU)](https://blog.hslu.ch/games/files/2021/11/Manuel_Lampert_Procedural_generation_of_interior_settings.pdf) · [pzfans loot wiki](https://pzfans.com/en/wiki/loot/) · Tutenel et al. 2009 (rule-based layout solving)
- Light: [Godot docs: 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) · [Game Developer: Eastward](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures) · [Clip Studio: light rays and dust](https://tips.clip-studio.com/es-es/articles/1918) · [Godot Shaders: pixelated god rays](https://godotshaders.com/shader/pixelated-god-rays/)
- History: [Wikipedia: Great hall](https://en.wikipedia.org/wiki/Great_hall) · [Wikipedia: Forge](https://en.wikipedia.org/wiki/Forge) · [Wikipedia: Peasant homes in medieval England](https://en.wikipedia.org/wiki/Peasant_homes_in_medieval_England)
- Project cross-references: `research_notes/Emberdeep world asset scale/asset_scale.md` (sizes, doors) and `research_notes/Pixel art for better game graphics/environments_lighting.md` (wall conventions, Godot lighting, dust motes).
