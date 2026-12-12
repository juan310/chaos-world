# Emberdeep · The Seven Seals

Outdoors and out of combat, use Travel (T or D-pad down) → Demon Gates. Select a realm and walk through the rift that opens nearby. Each separate outdoor map has a purple return rift, a blue witness stone, five gold treasure markers and a red castle. Speak to the witness to unlock the castle. Ask a second question to learn the lord's weakness. Walking back out of the castle returns you to its front steps. Use the lantern after victory to go home.

## The memories

| Outer map | Tale | Witness |
|---|---|---|
| Ashen Strand | The Last Shift | Talla grew up working the bellows after the river cooled. |
| Pearlwater | A Song in a Shell | Nim threw his son a pearl when the tide stole his voice. |
| The Hungry Wood | An Orchard of Names | Sen can hear her dead sister in the fruit. |
| Rimeglass Vale | The Thaw | Eris has waited forty years for a single sip of tea. |
| Gilded Meridian | The Borrowed Sun | Tev's younger brother has aged beyond him. |
| Redwake | The Empty Bell | Ro finds the living on a list of the dead. |
| Starfall | The Hour Between | A previous incarnation of Aurel remembers the bargain. |

Arrival, testimony, the confrontation and the aftermath are saved separately via Fireside. The rifts do not replace the campaign. The first six lords stole one hour of daylight apiece. Returning all six hours brings the gates of the eclipse into alignment. The hunt is optional and leaves the main ending intact.

| Level | Court and route | Ruler and ordeal | Legendary armor |
|---|---|---|---|
| 40 | Furnace March · Slag Docks, Chain Foundry, Citadel of Coals · 29 rooms | Varruk the Crucible. Lure the hammer to the cooling vent and get clear. | Crucible Gauntlets |
| 43 | Cathedral of Tides · Flooded Quay, Sunken Cloister, Choir of Salt · 31 rooms | Neris of the Undertow. Keep inside the moving pearl as the water pulls you away. | Undertow Greaves |
| 46 | Thorn Maw · Orchid Road, Ossuary Garden, Vault of Teeth · 29 rooms | Ossik the Hollow. Run down the root tips before they burrow. | Thornheart Coil |
| 49 | Palace of Still Glass · Mirror Steps, Aurora Prison, Crystal Spire · 32 rooms | Ilyra of Still Glass. Remember the first flash to find the true mirror. | Stillglass Mantle, cloak |
| 52 | Sun Engine · Cloud Arcade, Pendulum Cells, Solar Orrery · 34 rooms | Orasan the False Sun. Stand still on the scales to win the verdict. | Sunwheel Gorget, charm |
| 56 | Belfry of Blood · Red Aqueduct, Hanging Gaol, Carillon Keep · 33 rooms | Vael the Last Toll. Echo the order of the ringing bells. | Bloodbell Cuirass |
| 60 and six victories | Hollow Eclipse · Fallen Sky, Graves of Stars, Throne of Night · 43 rooms | Azrath the Unlit. Destroy the seals and strike the eye. | Crown of the Unlit |

The white dot is you. Gold marks vaults and the Keybearer. Red marks the throne. Lit rooms track the current visit. Fight through a sealed ambush, claim the key, then look for the sanctuary before the final guard post. Exit via the stairs or use the lantern after collecting the hoard. The doors remember victories even when you sell or stash armor. Rematches can replace lost pieces without farming first-clear stat points.

Every lord awards their piece with two sockets. Full packs send it to Bag → Cache. Mix the seven freely. Three grant 25% extra Ember on hit. Five add 20% damage. Seven add 12 percentage points of critical chance and 55% critical damage. The bonuses stack. The weapon slot remains free.

## Hunting outside the gates

Each day about one in 200 eligible outdoor spawns becomes a named hunt. The hero must be at least level 12, outside the first region, at an ordinary spawn of local level eight or higher. Revisiting a spot the same day keeps the same roll. These enemies are at least three levels above the hero with six times the health and 1.85 times the damage of their equivalent host at that level.

- Swift Ironsnout charges for the Ravager Whip.
- Lume the Drowned calls reinforcements and guards Drowned Plate.
- Ravel of the Rift drains life and drops Ravel's Eye.

The Dawn Chain Whip is available for 55 gold plus five per level. Light strikes reach 126 pixels in a 42-degree arc. Heavier snaps reach 146 in a 60-degree arc. The trade is narrower coverage, less forward movement and 92% of the standard blow multiplier. Calling skills remain available.

## Production and validation

The seven face reliefs and five-key ritual poses live in lord_art.gd, on shared jointed lord rigs and existing ordeal rules. The lesser demons use animated masks and the charger, caller and shade bodies. Their named counterparts have gold crests. The armor fittings use knight_art.gd and the existing outfit layers. The vistas are painted backdrops with drifting lights. The floor plan, playable paths, gates and collision are built separately in abyss.gd and dungeon.gd. The two WebP atlases are embedded in abyss_vistas.gd for the script-only updater.

The abyss film stages boss approaches, checks connected floors and equipment, and shortens the last phase to exercise kill and reward code. It does not measure the duration of a campaign clear or prove endgame tuning.
