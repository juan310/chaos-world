# Game animation fundamentals: free, legal books, guides and talks, and their key lessons

*Researched 2026-11-29. Aimed at a small team making a 2D pixel-art creature game in Godot 4. Every resource listed below was checked for legal free access. Commercial books are only used through publisher-approved excerpts. Pirate mirrors that turned up in search results (for example vdoc.pub copies of "Game Anim", and unverified Scribd/SlideShare uploads) are excluded on purpose. GDC talk videos could not be watched (no transcripts were found), so lessons attributed to talks come only from their official descriptions.*

## Q1. Which free, legal books or long guides on game animation exist?

### Takeaway
No complete game-animation textbook is legally free. The best free, legal material is a mix of five things:
- the publisher-approved Chapter 3 excerpt of Jonathan Cooper's *Game Anim*, hosted on Game Developer
- Pedro Medeiros's (saint11) free pixel-art animation tutorial sheets, which are the most directly useful source for a 2D pixel-art game
- long, free Game Developer articles on attack anatomy, cancelling, quadrupeds and 2D pipelines
- two public-domain classics: E. G. Lutz's *Animated Cartoons* (1920) and Muybridge's *Animals in Motion* (1899/1902)
- Godot's official animation docs and a set of free GDC talks (video only)

### Cited Findings

#### A. Free excerpts of commercial books (the full books are paid)
- **Jonathan Cooper, *Game Anim: Video Game Animation Explained*, Chapter 3 "The 12 principles of animation in video games."** Game Developer published this on May 13, 2019 as an excerpt of the third chapter of the CRC Press book. It walks through all 12 Disney principles with game examples such as Cuphead and Shadow of the Colossus. The lessons are summarized under Q2 and Q3. — [Game Developer excerpt](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
  - The full book is commercial; the 2nd edition is from Routledge/CRC. — [Routledge](https://www.routledge.com/Game-Anim-Video-Game-Animation-Explained/Cooper/p/book/9780367707651)
  - The author's site (gameanim.com) promotes the book and hosts a free "AZRI" Maya rig. I found no free sample chapter there, and no blog posts on fundamentals, cycles or frame counts in the recent post list. — [gameanim.com](https://www.gameanim.com/)
  - A secondary student-blog source says the book reframes the 12 principles into five game-specific fundamentals: Feel, Context, Readability, Fluidity and Elegance. I only saw this in a search snippet and did not verify it against the book. — [UAL student blog](https://yufeizheng.myblog.arts.ac.uk/?p=897)
- **Animation Mentor "Animation Tips & Tricks" e-books, Vol. I (Shawn Kelly) and Vol. II.** Animation Mentor historically gave these away free after email sign-up. — [BlenderNation 2008](https://www.blendernation.com/2008/03/12/shawn-kelly-free-e-book/); [AWN news](https://www.awn.com/news/animation-mentor-release-ebook-webinar)
  - I could not confirm that they are still offered, because animationmentor.com blocked automated access with a Cloudflare 403. Scribd and SlideShare copies exist, but I could not confirm they are authorized, so they are excluded.

#### B. Author-released free guides and long articles

**Pedro Medeiros ("saint11"), Pixel Art Tutorials.** These are single-image or GIF tutorial cards by pixel artist Pedro Medeiros. Totten credits him as the source of the instant-lift-off jump technique used in Little Nemo. The page says the tutorials are "free to access", with optional support through Patreon or a paid .zip on itch.io. No reuse license is stated, so link to them rather than redistribute them. — [saint11 tutorials index](https://saint11.art/blog/pixel-art-tutorials/)
- I read nine of the cards in full; the URLs are below. All of them are cited in Q2–Q4.
  - [Attack](https://saint11.art/img/pixel-tutorials/AttackSheet.gif)
  - [Quadruped walk/trot](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)
  - [Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
  - [Character idle](https://saint11.art/img/pixel-tutorials/characterIdle.gif)
  - [Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)
  - [Squash & stretch](https://saint11.art/img/pixel-tutorials/Squash.gif)
  - [Motion blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)
  - [Jump](https://saint11.art/img/pixel-tutorials/Jump.gif)
  - [Simple run](https://saint11.art/img/pixel-tutorials/RunCycleSimple.gif)
- Other cards on the index, based on their file names, include top-down walk, run and attack, death, defend, slide/roll, wall slide, wings, explosion and smoke. — [saint11 tutorials index](https://saint11.art/blog/pixel-art-tutorials/)

**Game Developer (formerly Gamasutra) articles.** All are free to read and were read in full:
- Dave Bleja (creator of *Spryke*), "5 tips to make your game animations better," Oct 18, 2016. Covers smears, "ugly" exaggerated frames, cutting anticipation, and mechanics-first prototyping. — [Game Developer](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)
- Christopher Totten (developer of *Little Nemo and the Nightmare Fiends*), "12 principles for game animation," Dec 2, 2021. Applies the 12 principles to 2D games, including colliders, frame budgets and smears. — [Game Developer](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- Eric Williams, "Combat Canceled: God of War & Action Game Design," Feb 15, 2008. Covers cancel windows and buffered versus instant input. — [Game Developer](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- Jerry Zhang, "Anatomy of an Enemy Attack in Dark Souls 3," May 31, 2022. Covers attack phases, with millisecond minimums for readability. — [Game Developer](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Thomas Vasseur (Motion Twin), "Art Design Deep Dive: Using a 3D pipeline for 2D animation in Dead Cells," Jan 25, 2018. Covers how a pixel-art game's animation pipeline worked: keyframes first, then timing iteration. — [Game Developer](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- Cathy Feraday Miller, "Animating Four-Legged Beasts," May 2, 2012, plus a short companion piece, "A quick guide to animating animals." Covers quadruped gaits, footfall order and cycle construction. — [Game Developer](https://www.gamedeveloper.com/art/animating-four-legged-beasts); [Game Developer quick guide](https://www.gamedeveloper.com/art/a-quick-guide-to-animating-animals)

**Other free articles:**
- AnimSchool blog, Daniel Paul, "Animating a Quadruped" (2025). Covers dog walk mechanics. — [AnimSchool blog](https://blog.animschool.edu/?p=1094)
- VFX Voice, Ian Failes, "Weta Digital Gives Weight to the Giant Monsters of Rampage," May 2, 2018. It is about film, but it is the clearest free source I found on selling the weight of giant creatures. — [VFX Voice](https://www.vfxvoice.com/weta-digital-gives-weight-to-the-giant-monsters-of-rampage/)

#### C. Public-domain books (genuinely free, full text)

**E. G. Lutz, *Animated Cartoons: How They Are Made, Their Origin and Development* (Scribner's, 1920).**
- Available as Project Gutenberg eBook #73455, listed as public domain in the USA. — [Project Gutenberg](https://www.gutenberg.org/ebooks/73455)
- Also on the Internet Archive as a scan of a Cornell library copy. — [Internet Archive](https://archive.org/details/cu31924075701304)
- Walt Disney reportedly found this book in the Kansas City library at age 19 (per search-result summaries of library and history pages; not independently verified).
- Relevant chapters: Ch. V "On movement in the human figure" (drawing a walk), Ch. VI "Notes on animal locomotion," and the chapter on cycles for "inanimate things in movement." — [Internet Archive full text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)

**Eadweard Muybridge, *Animals in Motion* (Chapman & Hall, London, 1902 printing; © 1899).**
- The Internet Archive item lists its status as NOT_IN_COPYRIGHT. It holds the photographic gait studies, with text on the walk, amble, trot, canter and gallop. — [Internet Archive](https://archive.org/details/gri_33125012264293)
- Related Muybridge works on Project Gutenberg, marked public domain in the USA:
  - *The Attitudes of Animals in Motion* — [Gutenberg #37743](https://www.gutenberg.org/ebooks/37743)
  - *The Science of Animal Locomotion (Zoopraxography)* — [Gutenberg #39998](https://www.gutenberg.org/ebooks/39998)
- The 1957 Dover reprint of *Animals in Motion* is copyrighted and should not be used (per the search-result summary of the Scribd listing).

#### D. Official engine documentation (free)
- Godot docs, "2D sprite animation." Covers AnimatedSprite2D with SpriteFrames, versus Sprite2D driven by an AnimationPlayer. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html)
- Godot docs, "Using AnimationTree." Covers state machines, blend spaces, OneShot, TimeScale and root motion. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html)
- Godot docs, "Animation track types." Covers Call Method tracks, Audio tracks and Bezier tracks. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_track_types.html)
- Godot class reference, SpriteFrames. Covers per-frame relative durations. — [Godot class reference](https://docs.godotengine.org/en/stable/classes/class_spriteframes.html)

#### E. Free GDC talks (video; I found no transcripts or slides)
- **David Rosen (Wolfire), "Animation Bootcamp: An Indie Approach to Procedural Animation," GDC 2014.** Tagged "free content" on GDC Vault. It covers "simple procedural techniques" for "interactive, fluid animation with very few keyframes," with examples from Overgrowth, Receiver and Black Shades. — [GDC Vault](https://gdcvault.com/play/1020049/Animation-Bootcamp-An-Indie-Approach)
  - A search-result summary of community forum posts claims the character used only 13 keyframes in total. I did not open the post, and the claim is unverified. The likely thread is linked here. — [Unity discussions](https://discussions.unity.com/t/an-indie-approach-to-procedural-animation-gdc-video-talk/538228)
- **Amy Drobeck, "Animation Bootcamp: It's Alive! Developing Animal/Creature Movement, Personality and Presentation," GDC 2013.** Free on the GDC YouTube channel. It builds a creature "from the skeleton up," uses reference of bears, horses and eagles for fantasy creatures, and covers creatures from *LOTR: War in the North*. — [Game Developer](https://www.gamedeveloper.com/art/video-breathing-life-into-your-game-s-creatures-through-animation); [YouTube](https://www.youtube.com/watch?v=ndOmxVsUvMc)
- **Gwen Frey, "Animating Quadruped Characters in The Flame in the Flood," GDC 2017.** Free on YouTube. A sole indie animator covers fast quadruped locomotion, state blending, foot sliding, and locomotion without transition animations. Examples are a boar with a rigid spine and a "gangling" wolf with a procedural spine. — [Game Developer](https://www.gamedeveloper.com/art/video-animating-pups-boars-other-quadrupeds-in-i-the-flame-in-the-flood-i-); [YouTube](https://www.youtube.com/watch?v=t8UFJ3obm-Q)
- **Joar Jakobsson & James Therrien, "The Rain World Animation Process," GDC 2016 Animation Bootcamp.** Free on YouTube. Covers procedural animation of the game's squishy, stretchy creatures. — [Game Developer](https://www.gamedeveloper.com/art/video-animating-i-rain-world-i-and-its-many-squishy-stretchy-creatures); [YouTube](https://www.youtube.com/watch?v=sVntwsrjNe4)
- **Richard Oud (Guerrilla), "Breathing life into the machines of Horizon Zero Dawn," GDC 2018.** Free on YouTube. Covers creature reference, motion style, workflow, animation tech and AI behavior. — [Game Developer](https://www.gamedeveloper.com/art/video-breathing-life-into-the-machines-of-i-horizon-zero-dawn-i-); [YouTube](https://www.youtube.com/watch?v=50mIKB-NACU)
- **Also found but not verified as free:**
  - GDC Vault "Animation Bootcamp: A Study of Creature Animation in Film and Games" — [GDC Vault](https://www.gdcvault.com/play/1024316/)
  - Tobias Karlsson's GDC 2016 talk on four-legged creatures, reported free on YouTube only in a search-result snippet from Game Developer.

### Inferences
- For a 2D pixel-art creature game, the highest-value free set is: saint11's cards (pixel-specific technique), Cooper's excerpt plus Totten and Bleja (principles adapted to games), Zhang and Williams (attack timing and cancelling), Feraday Miller, Muybridge and Lutz (quadruped gaits), and the Godot docs (implementation).
- The GDC talks are worth watching, but they add only "watch this" value to these notes, because their content could not be read.
- The public-domain Muybridge plates are the only legally free, photographic, frame-by-frame gait reference I found. They are well suited to rotoscoping key poses for low-frame-count sprite cycles. Lutz explicitly recommends Muybridge photographs for this purpose (see Q4).

### Gaps
- I did not find an official free sample of *The Animator's Survival Kit* (Richard Williams) or *The Illusion of Life*. Both are commercial and were not used. Feraday Miller cites *The Illusion of Life* as a reference.
- No transcripts or slide decks were found for the GDC talks, so their specific techniques are not captured. For example, how Frey's procedural spine works, or Rosen's exact interpolation method.
- Current availability of the Animation Mentor e-books could not be verified because the site blocked automated access.
- Preston Blair's 1947 *Animation* booklet is often described online as public domain, but I found no authoritative confirmation, so it is excluded.
- Gutenberg was down for maintenance during this research. The Lutz text was read from the Internet Archive copy instead.

## Q2. What do they teach about the 12 principles of animation applied to games?

### Takeaway
All the sources agree on four points:
- Keep the principles, but bend them around player control.
- Use anticipation sparingly or not at all on player-triggered actions, and generously on enemy telegraphs.
- Keep follow-through short or make it interruptible.
- Keep squash and stretch volume-preserving and brief, so collisions stay stable.

For pixel art, the main tools are timing, held poses, smear and blur frames, and exaggerated single frames, rather than many in-betweens.

### Cited Findings

#### Squash and stretch
- Stretch during the fast parts of a jump and squash at the apex and on landing. "The overall volume of the object should be preserved." Rigs that cannot scale bones can fake the effect with limb extension. — [Cooper / Game Developer](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- On mass: "When changing the width of an object, always change the height too, this way the mass is constant. This is the most important rule of squash and stretch." — [saint11, Squash & stretch](https://saint11.art/img/pixel-tutorials/Squash.gif)
- The same card makes several more points: "The preparation squashes the object in the opposite direction of the action"; stiff materials "do not deform as much"; stretching is "a good and cheap way of smoothing fast animations"; mix it with motion blur for an extreme effect; and "add squash and stretch tweens to your game code for more dynamism." Its example sequence is prepare, jump, brake, prepare, recover. — [saint11, Squash & stretch](https://saint11.art/img/pixel-tutorials/Squash.gif)
- Keep extreme squash or stretch to a few frames, because sprite size changes interact with collision. Keep colliders a consistent size rather than hugging the sprite. Giving only part of the character collision also adds player-friendly forgiveness. Match the amount of squash to the material, and coordinate with programmers early. — [Totten / Game Developer](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)

#### Anticipation (see Q3 for the responsiveness trade-off)
- Too little anticipation leaves attacks weightless; too much feels unresponsive. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- NPC telegraphs should be longer so players can read them and react. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Scale windup to damage, so bigger moves carry a risk/reward trade-off. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- On player inputs, avoid anticipation. Little Nemo's jump starts with a squash frame while the character leaves the ground at once, a technique credited to Pedro Medeiros. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- Use anticipation fully on enemies (examples: Punch-Out!!, Dark Souls, Metroid Dread). — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- "Anticipation makes the motion feel stronger." The card's anatomy of an impact is idle → anticipation → motion → overshoot → rest. — [saint11, Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)

#### Staging and readability
- In gameplay the animator does not control the camera. Staging comes from level layout, corridors and lighting, and the goal is an idea "completely and unmistakably clear." — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Key poses should stay readable when blacked out (silhouette test). Preview animations through a view that matches the game camera. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- Enemy opening poses should be easy-to-read silhouettes that hint at the incoming attack and convey its weight. Audio is a key readability channel, and players learn boss rhythms by sound. — [Zhang / Game Developer](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- On a fast jump, "use hands with high contrast to track the movement." — [saint11, Jump](https://saint11.art/img/pixel-tutorials/Jump.gif)

#### Straight-ahead versus pose-to-pose
- Use pose-to-pose for most game work. Block key poses first, because gameplay animations are often changed or cut, and don't get attached to early work. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Use pose-to-pose for locomotion and most actions, and straight-ahead for effects, loose hair or cloth, and hit reactions. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- Dead Cells' practice: make the animation "convincing and correctly timed with the least amount of frames possible" on keyframes first, and only then add interpolation frames. Those go before or after keyframes ("Never in-between"). Attacks ended up pose-to-pose, with VFX carrying the impact. — [Vasseur / Game Developer](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- Pose the whole character on each key, so retiming stays easy. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)

#### Follow-through and overlapping action
- Offset body parts so they don't start or stop together; in a punch, the torso leads and the arm trails. Hold strong poses in the recovery so the move reads. Hair, cloth and soft parts can be driven by physics or drag and keep moving across animation changes. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Keep follow-through on attacks short, because extra frames delay the player's next input. Use fewer, stronger frames. Nemo's swing starts at the end of the sword arc, and the team cut 3 frames for the demo. A separate swing-trail effect object can outlast the body motion, so the player regains control sooner. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- The saint11 attack card has 3 attack frames and 4 frames to return to idle. "Frame 8 is a bounce, so it goes more to the left than frame 1", which is overshoot on the return to idle. — [saint11, Attack](https://saint11.art/img/pixel-tutorials/AttackSheet.gif)
- For the head, "I like to make the head follow the front biped with a delay." — [saint11, Quadruped walk](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)

#### Slow in / slow out (easing)
- Not everything eases: a falling rock can slow in and stop abruptly. "Objects that burst into full speed immediately can look weightless and unrealistic." Put the weight in the follow-through instead, for example a fast-in, slow-out sword swing. Recoil on secondary objects shows weight while input response stays instant. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- The easing card says: "Easing is all about acceleration"; linear motion "looks dull and uninteresting"; "the distance between drawings gives us the feeling of acceleration"; and "making a trail is good for fast movement." — [saint11, Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)
  - On back in/out: back in/out is "also called anticipation and overshoot," and is "specially useful for attacks and other fast or strong movements." "Sometimes I even skip the middle frame to make the movement stronger." — [saint11, Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)
  - Much easing can also be done in code. — [saint11, Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)
- Bunch frames near the keyframes and skip or rush the middle. In Kudzu (Game Boy), the player attack had only 2 frames, and slow-out made it feel quicker. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- Reducing ease-in/out makes movement feel zippier but lighter and less realistic. The Witcher 3's alternate run is the example. — [Bleja / Game Developer](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)

#### Arcs
- Most motion follows arcs, and broken arcs are noticeable. Over-smoothing makes motion floaty, so let heavy parts lag. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- "Always animate with arcs," including small details. The Man in the Moon boss's craters move in arcs so the face reads as a sphere. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- "Arcs always look more natural than linear paths of action." — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)

#### Secondary action
- Secondary actions must support the primary action without muddying it. Additive and partial layers let secondary motion run longer than the player-controlled animation. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Stagger body parts, for example a tail or arms at a different pace from the legs. Give enemies idle fidgets such as wagging tails. Confirm that secondary motion never delays responsive actions. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- "On a fundamental level, animation is about quantity." Layer many small motions with offset timing; stillness should not be fully still (blinks, swallowing, hip shifts). — [Bleja](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)
- Idles are "great for showing the character's personality." Use them for special animations such as blink, yawn, look around and scratch. — [saint11, Idle](https://saint11.art/img/pixel-tutorials/characterIdle.gif)

#### Timing and spacing
- Timing conveys weight (time = distance / speed): fewer frames read as faster and lighter. Heavy movements need time. Pauses matter, such as a hold after a sword swing. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Engine playback speed can retime animation without redrawing. A 2-frame goat animation was too fast at 1x and acceptable at 0.25x. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- The attack card is headed "It's all about timing." — [saint11, Attack](https://saint11.art/img/pixel-tutorials/AttackSheet.gif)
- Keeping keyframes separate made retiming trivial. The Dead Cells team could "adjust the timing of the animations dozens of times in minutes," and nerfed a weapon simply by slowing its attack keys. — [Vasseur](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- Lutz (1920) on cycles: the components must not "skip, cause a hesitation, or go backward." He advises "an odd number of drawings," with spatial intervals that are "not, above all things, … equidistant." Effects like flags, water and flutter work in cycles of 3 or 5 drawings. — [Lutz, Internet Archive text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)

#### Exaggeration
- Real motion often looks too slow and imperfect, so push poses and holds. Use "plusing" (e.g., an uppercut that launches the opponent), especially when the camera is far away. Keep the level of exaggeration consistent across the project. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Insert one exaggerated "ugly" frame at an impact or a fast movement, held only briefly. It looks wrong as a still but adds punch at speed. — [Bleja](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)
- Push poses, but keep exaggeration within collision and control limits. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- For impacts, exaggerate with motion blur, smoke particles, shrapnel and debris, and "things affected by gravity." — [saint11, Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)

#### Smears and motion blur (a pixel-art stand-in for in-betweens)
- A smear frame should be "a composite of the start and end frames, not an average." It covers the area of both poses, so fast moves can happen in very few frames, which suits responsive controls. Smear small features such as eyes separately. — [Bleja](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)
- One smear frame can stand in for several frames of motion and saves file size. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- Motion blur "smears the image, like it's trying to connect it to the previous frame" and is "a cheap way to convey complicated movement." — [saint11, Motion blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)
  - On colors: lighter colors "bleed" over darker ones, and darker colors are used for fading. — [saint11, Motion blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)
  - For very fast animation, "complementary flashing" of colors gives a dynamic feel. — [saint11, Motion blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)

#### Solid drawing and appeal
- In practice, solid drawing means understanding volume, center of mass and balance, and how forces travel through the limbs and spine. Appeal is "not to be confused with likeability or attractiveness." It starts from proportions, color blocking and clear silhouettes, and it applies to enemies too. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Avoid "twinning" (symmetrical poses). Build characters on dominant shapes and palettes. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)

### Inferences
- In pixel art, frame count is the scarcest resource. The sources consistently say to spend it on key poses and contact or impact frames, not on even in-betweens. Smears, blur, held frames and a single exaggerated frame replace in-betweens (Bleja, Totten, saint11, Vasseur).
- Squash and stretch on a sprite should be both drawn (in the art) and optionally applied as a short code tween on the Sprite2D's scale, preserving area, as saint11 recommends. Collision shapes should stay fixed, not follow the scale (Totten).
- Choose an exaggeration level once, as a style rule for all creatures, and enforce it. Cooper notes that inconsistency stands out over a full playthrough.

### Gaps
- The sources give few hard numbers per principle. Exact counts are mostly tutorial-specific (saint11's 3+4 attack frames, Totten's 2-frame Kudzu attack and 3-frame cut).
- I found no free source with quantitative squash-and-stretch limits for sprites (e.g., maximum % scale).

## Q3. Game-specific constraints: responsiveness vs anticipation, cancelling, loops, blending, root motion, frame counts and fps

### Takeaway
Player actions should start on the first frame and put their "weight" into the follow-through. That follow-through must be cancellable or interruptible once the hit has resolved, and the point where control returns should be marked explicitly.

Enemy attacks are the opposite: they need guaranteed minimum telegraph and recovery durations. Zhang's Dark Souls 3 analysis gives at least 340 ms for signal plus attack, at least 170 ms for the end pose before a punish window, and 2–4 active hitbox frames.

Pixel-art cycles are built from 4 key poses plus optional in-betweens, played at about 10–12.5 fps in saint11's own files. Godot 4 supports per-frame holds, discrete blend spaces, state machines with "At End" transitions, and Call Method tracks for hit frames.

### Cited Findings

#### Responsiveness versus anticipation
- Designers usually ask for as little anticipation as possible, and animators for more frames. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Cooper describes letting the player regain control at a marked frame before the animation ends, so follow-through plays out only when there is no new input. Engines without this force animators to end actions early. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- "It's important that there's no anticipation frame or players will feel input lag." The attack has 3 frames, then 4 frames back to idle. — [saint11, Attack](https://saint11.art/img/pixel-tutorials/AttackSheet.gif)
  - In the tutorial's own GIF, the idle is held for 300 ms and each attack and recovery frame lasts 100 ms. I read these values from the file's frame-timing metadata.
- For jumps, saint11 writes "Anticipation? Avoid on player controlled characters." — [saint11, Jump](https://saint11.art/img/pixel-tutorials/Jump.gif)
- Bleja suggests a hybrid. Spryke's jump starts instantly while the body recoils briefly and appendages fling for a few frames, so some parts lead while others show secondary motion. Rayman's jump drops anticipation entirely. Prince of Persia's jump has nearly a full second of anticipation, which "it's not something many players would put up with today." — [Bleja](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)
- Little Nemo's jump: squash frame and immediate lift-off. Castlevania paces its enemies around Simon's slow whip windup, a design-side compensation. — [Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- On cutting frames: "Remove frames between rest and target position for a faster and stronger movement," and add "lots of motion blur." — [saint11, Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Mechanics-first workflow: Spryke spent 3–4 months as a plain square tuning feel before art existed. Playtesters then called the same mechanics more responsive once animated: "First, mechanics. Second, animation. Third, mechanics." — [Bleja](https://www.gamedeveloper.com/design/5-tips-to-make-your-game-animations-better)

#### Attack anatomy and timing benchmarks (enemy attacks)
- Zhang splits an attack into five phases: Opening Pose (telegraph), Attack Signal, Attack, End Pose, Return. "Attack Signal and Attack together need to have a guaranteed duration of at least 340ms." Going below that is a difficulty lever used on only a few moves. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Further minimums from the same analysis:
  - The End Pose before a Return or punish window should be at least 170 ms, so the player can confirm the attack has ended.
  - Bait poses should be at least 240 ms.
  - The Return phase is usually the longest, and shortening it raises difficulty. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Active frames are short ("the hitbox is only active in 2-4 frames"), and hitboxes are often several times larger than the weapon or limb. This supports the power fantasy at some cost to readability. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Human-response benchmarks Zhang uses:
  - Model Human Processor estimates: perceive about 100 ms, think about 70 ms, act about 70 ms.
  - Citing Mick West, 50–100 ms responses feel tight, and more than about 100 ms of delay is noticeable.
  - Zhang measured Dark Souls 3 input response at roughly 60–100 ms. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Similar opening poses that differ only in duration force players to read subtle cues; this is another difficulty lever. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)

#### Animation cancelling
- There are two cancel types: a "Partial Cancel" (allowed only in specific frame windows) and a "Complete Cancel" (allowed at any time). — [Williams / Game Developer](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- Worked example: a 60-frame attack with hit frames 15–20.
  - The next combo input is buffered during frames 0–21 and instant-cancels from frame 21 to 60.
  - Block can cancel at any frame.
  - (The article's pre-hit wording is internally ambiguous.) — [Williams](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- Buffered input stores a press until the window opens; a good buffer can be overwritten by a later command. Instant input executes on press within the window, which "allows the player to delay the timing, which adds to the overall responsiveness of the game." — [Williams](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- Whether cancels are allowed before the hit or only after it is a design dial:
  - Ninja Gaiden: the hit frame must complete before another animation can start.
  - Devil May Cry: melee attacks cancel only after the hit.
  - God of War: most basic attacks cancel before the hit, while specials wait until after it to prevent lock-down loops.
  - Post-hit-only cancels teach players to "watch before you attack." — [Williams](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- God of War 2 had roughly 4,000 cancel branches. Cancel tuning decides whether a game feels "lagged-out" or "crisp and super-responsive." — [Williams](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- On recovery: End Pose can be shortened or skipped when an attack chains into a combo. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- The landing ("Contact") "can be a long animation that's interrupted if necessary." — [saint11, Jump](https://saint11.art/img/pixel-tutorials/Jump.gif)

#### Hit-stop / impact freeze
- On freezing time: "I like to pause one frame before the impact. Do not pause for too long. Use only for very exaggerated impacts." Make the target bounce and react, and shake the camera and the target. — [saint11, Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- A 2022 research paper found that hit stop, sound coherence and camera control strongly influence how players perceive impact. I saw this only in a search-result summary of the abstract and did not read the full paper. — [arXiv 2208.06155](https://arxiv.org/abs/2208.06155)
- A Godot community checklist recommends scaling `Engine.time_scale` down during hit stop and using an unscaled timer so the freeze itself isn't slowed. This comes from a forum summary (low authority). — [Godot forum](https://forum.godotengine.org/t/game-feel-checklist-for-godot-4-hit-stop-trauma-shake-coyote-time-and-more/145340)

#### Loops: idle, walk, run, jump
- **Idle (saint11).**
  - 2-frame idle: move down 1 px, open the arms and bend the knees; then move up 1 px with the arms down. The character "doesn't change mass."
  - 3 frames: the middle frame makes the fall slower, the knee bend smoother, and the head lag, by delaying the face movement.
  - 6 frames: add secondary motion such as hair lagging, and "lots of <1 pixel movement" (sub-pixel shading shifts).
  - "Move the contents of the face/body after the silhouette has moved."
  - "Vertical movement alone is boring … have the horizontal movement compensate the vertical."
  - The GIF plays at 100 ms per frame. — [saint11, Idle](https://saint11.art/img/pixel-tutorials/characterIdle.gif)
- **Run (saint11).**
  - "A simple cycle can be understood in 4 frames then you repeat everything with the other leg." That gives 8 frames, or 16 with in-betweens.
  - The 4 keys are:
    - Jump: both legs in the air, arms alternated with the legs; the highest and widest pose.
    - Fall down.
    - Contact: the forward leg straight; the lowest and thinnest pose.
    - Recover: limbs get ready to cross.
  - The GIF plays at 80 ms per frame. — [saint11, Run](https://saint11.art/img/pixel-tutorials/RunCycleSimple.gif)
- **Jump (saint11).**
  - Use two jump animations: "UP" when starting with X_SPEED = 0, and "FORWARD" when X_SPEED > 0.
  - The phases are:
    - Going up: simple, doesn't loop.
    - Invert: a bridge pose used when Y speed changes sign.
    - Fall: arms up, head looks down, hair and cloth flap.
    - Contact: "Squash as much as you can on contact."
  - "Don't forget dust and particles!" — [saint11, Jump](https://saint11.art/img/pixel-tutorials/Jump.gif)
- **Cycle symmetry.** Cycles must be symmetrical, or "there will be a visible hitch in the walk." Check curves for hits, holds and flat tangents, so that the loop closes cleanly. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)
- **Cycles in Lutz (1920).** The last drawing of a cycle must lead straight back into the first. Monotony can be broken by occasionally changing the order or adding one extra drawing. — [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)

#### Blending and state machines (Godot 4)
- **AnimationTree node types.** Available nodes include BlendSpace1D/2D, StateMachine, BlendTree, OneShot, Transition and TimeScale ("Setting the scale to 0 will pause the animation"). — [Godot AnimationTree docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html)
- **Transition switch modes.**
  - Immediate switches at once.
  - Sync switches at once but seeks the new state to the old one's position.
  - At End waits for the current animation to finish.
  - Transitions also have Xfade Time and Curve, Priority, and Advance Mode.
  - An Advance Condition only checks for true, so use paired opposite variables. Advance Expressions are case-sensitive.
  - `travel()` uses A* pathfinding through the graph and "teleports" if there is no path. — [Godot AnimationTree docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html)
- **Discrete mode for sprites.** For frame-by-frame 2D animation in a BlendSpace2D, "you may want to switch to Discrete mode." Carry mode keeps the play position when switching between discrete animations, which is useful for switching between 8-directional walk cycles without restarting the cycle. — [Godot AnimationTree docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html)
- **Deterministic blending** needs initial values: put property tracks in the RESET animation. — [Godot AnimationTree docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html)

#### Root motion (Godot)
- Assign the root bone as the root-motion track. Read the deltas with `get_root_motion_position()`, `get_root_motion_rotation()` and `get_root_motion_scale()` (with matching accumulator variants), and feed them into e.g. `move_and_slide`. — [Godot AnimationTree docs](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html)
- In the docs, root motion is skeleton-based. This is my reading of the docs, not something they state.

#### Hit frames, sounds and events (Godot)
- A Call Method track "calls a function at a specific time within an animation" (e.g., `queue_free()` at the end of a death animation). These calls are "not executed when the animation is previewed in the editor." Audio Playback tracks place sounds on the timeline. — [Godot animation track types](https://docs.godotengine.org/en/stable/tutorials/animation/animation_track_types.html)
- AnimationPlayer with Sprite2D lets you animate the `frame` property together with other properties such as position and scale. AnimatedSprite2D with SpriteFrames is simpler. You can combine them, with an AnimationPlayer driving an AnimatedSprite2D. — [Godot 2D sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html)
- `play()` takes effect at the next AnimationPlayer process step. Call `advance(0)` after `play()` to avoid a one-frame glitch when you also flip the sprite in the same frame. — [Godot 2D sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html)

#### Frame counts and frame rates
- SpriteFrames sets a per-animation FPS and a per-frame relative duration. A frame with duration 2.0 shows twice as long, and absolute duration = relative_duration / (animation_fps × |playing_speed|). This is how to author holds (e.g., a held impact frame) without duplicating frames. — [Godot SpriteFrames reference](https://docs.godotengine.org/en/stable/classes/class_spriteframes.html)
- The Godot sprite tutorial raises the default FPS to 10, and its AnimationPlayer example spaces keys 0.1 s apart. — [Godot 2D sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html)
- saint11's tutorial GIFs, from their file metadata:
  - Run, jump, easing, squash, blur and impact play at 80 ms per frame (12.5 fps).
  - Idle, quadruped walk and attack play at 100 ms per frame (10 fps), with 300 ms idle holds in the attack GIF. — [saint11 tutorials](https://saint11.art/blog/pixel-art-tutorials/)
- Dead Cells' 3D-to-pixel prototype reached "30Fps for the animations" for characters about 50 px tall, rendered without anti-aliasing. The article doesn't confirm that the shipped game used the same rate. — [Vasseur](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- Lutz (1920) describes silent film at 16 frames per second. His core skill for animators is planning "so that the lowest possible number of drawings need be made." — [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)
- Rules of thumb from lower-authority blogs (single sources, not industry standards), found in a search-result summary: idle 2–6 frames at 4–8 fps; walk 6–8 frames at 10–12 fps; 12 fps "on twos" is common for pixel art. — [dev.to blog](https://dev.to/nitin_808a59e08de0d0385ab/how-many-frames-does-a-sprite-animation-need-24k9)

### Inferences
These are my own calculations and applications, not claims made by the sources.
- **At 12 fps one sprite frame is about 83 ms; at 10 fps it is 100 ms.** Mick West's "feels tight" budget is 50–100 ms (cited by Zhang). So even one anticipation frame on a player-triggered action uses up the whole latency budget. This is the numeric reason behind saint11's "no anticipation frame" rule. Player attacks should show a strike or smear pose on the first displayed frame.
- **Zhang's minimums translated to sprite frames:**
  - At least 340 ms of telegraph plus attack is about 4–5 sprite frames at 12 fps (4 × 83 ms = 333 ms, just under), about 4 frames at 10 fps, and about 20–21 game frames at 60 Hz.
  - At least 170 ms of end pose is about 2 frames at 12 fps.
  - Use SpriteFrames per-frame durations to hold the telegraph pose rather than drawing extra frames.
- **Hitboxes:** enable them with a Call Method track (or by keying a CollisionShape2D's `disabled` property) on exactly the strike frames. Keep them active for a short window; Zhang's 2–4 frames at 60 Hz is about 33–67 ms, which is less than one 12-fps sprite frame. So in a 12-fps sprite game, the active window is effectively the one strike frame, possibly extended by a hold.
- **Cancel windows:** implement them as named markers or method calls in the AnimationPlayer: for example "can_chain" after the hit frame and "can_move" partway through recovery. Buffer inputs pressed earlier, as in Williams' God of War scheme. This matches Cooper's "regain control before the animation ends."
- **Turn-based or ATB battles** (if the creature game's battles are menu-driven rather than real-time): player-input latency matters much less, so anticipation can be used fully for readability and drama. Total attack length still drives pacing, so the "few strong frames + holds + VFX" approach still applies.
- **Divisibility:** sprite rates of 10 or 12 fps divide evenly into a 60 Hz display (6 or 5 refreshes per drawing). Stick to one base rate per project, and express holds as integer multiples via relative frame durations, so timing stays crisp.
- **Godot 2D root motion:** for 2D sprites, the practical equivalent of root motion is to drive movement in code (velocity curves) and sync sprite frames to it. For a lunge, you can key the CharacterBody2D's position offset in the same AnimationPlayer. This is inferred from the docs describing root motion only for skeletons.

### Gaps
- None of the free sources gives an authoritative table of frame counts for 2D game animations. The numbers above are tutorial-specific or from low-authority blogs.
- I found no free, authoritative source on hit-stop duration in frames. The numbers seen in search results came from low-authority blogs and are excluded.
- No free source compared 12 vs 24 vs 60 fps authoring for games head-on. The evidence is indirect: saint11's 10–12.5 fps files, Dead Cells' 30 fps prototype, and Lutz's 16 fps film-era note.
- Only Chapter 3 of Cooper's book is legally free. Anything the rest of the book says about cancelling, blending or root motion was not available, and I did not check its table of contents.

## Q4. What do they say about animating animals and creatures, especially quadrupeds and large creatures?

### Takeaway
Quadruped locomotion is best built as two offset biped cycles (hind and fore), plus a delayed head. The footfall order is hind foot, then the fore foot on the same side, then the other hind, then the other fore. That order is shared by almost all quadrupeds; Muybridge, Lutz, Feraday Miller and saint11 all agree on it. Spine flexibility and timing distinguish species.

Large creatures read as heavy through slow acceleration and deceleration, slow ripple-through after impacts, longer and clearer telegraphs, and sturdy weight-bearing poses. Very small sprites can use a 3–5-drawing cycle for fast gaits.

### Cited Findings

#### Footfall order and gait structure
- Muybridge: in the walk, "the naturally superior or stronger limb takes precedence of its inferior lateral limb." A standing horse "invariably" starts walking with a hind foot, then "the lateral fore-foot will next follow," and that fore-foot lifts before the hind foot lands. — [Muybridge, *Animals in Motion* (IA)](https://archive.org/details/gri_33125012264293)
  - He divides the normal stride into four steps: "singly, and at approximately regular periods of time, as in the walk; singly, and at irregular periods, as in the amble, the canter, or the gallop; or in pairs, as in the trot." — [Muybridge, *Animals in Motion* (IA)](https://archive.org/details/gri_33125012264293)
  - In a normal walk, support alternates between 2 and 3 feet, giving eight systems of support per stride. In a very slow walk (e.g., grazing), support alternates between 3 and 4 feet. — [Muybridge, *Animals in Motion* (IA)](https://archive.org/details/gri_33125012264293)
  - The ox, goat, hog, elephant, Bactrian camel, lion, dog, raccoon and capybara follow "the same sequence of foot-fallings as that disclosed by the horse." — [Muybridge text](https://archive.org/download/gri_33125012264293/gri_33125012264293_djvu.txt)
- Feraday Miller: most quadrupeds share the same footfall pattern across walk, trot, canter and gallop. The main difference between species is spine flexibility; elephants and kangaroos are exceptions.
  - Walk order: left rear, left fore, right rear, right fore.
  - Rotary gallop order: left rear, right rear, right fore, left fore.
  - The canter is the roughest gait, with pronounced up-and-down motion. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)
- **Sources conflict on elephants.** Feraday Miller lists elephants as an exception, and Lutz says the elephant's pace "seems to be a combination of the amble and the typical four-footed way of walking." Muybridge's photographs show the elephant walk following the horse's sequence. Muybridge's photographic evidence is the primary source here. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts); [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt); [Muybridge text](https://archive.org/download/gri_33125012264293/gri_33125012264293_djvu.txt)
- Lutz (1920) on gait:
  - Quadrupeds move "diagonally opposite limbs" together, like a person crawling, and the hand (fore foot) lands slightly before the knee.
  - The giraffe and camel move both limbs on the same side together (a pace).
  - In a rapid walk, the hind foot nearly falls into the fore foot's print. At faster paces the hind print lands ahead of the fore print, and stride lengthens with speed. — [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)
- Lutz on anatomy: the fore limbs attach to the body by "soft tissues… layers and bands of muscle," not a bony joint. In leaping animals that land on their forefeet, the shoulders absorb the shock. Hind limbs "double up in the preparation for a leap" and then spread; hind limbs propel, and fore limbs land in an advanced position. — [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)
  - He recommends Muybridge photographs and a jointed cardboard model for picking cycle poses. — [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)
- Lutz on foot registration: feet must "register," meaning a planted foot stays on the same footprint across drawings, to avoid sliding. The exception is a fast "panorama" (background-scrolling) gallop, where "three or five consecutive positions of a gallop, or trot" in a cycle give a lively blur of legs. — [Lutz text](https://archive.org/download/cu31924075701304/cu31924075701304_djvu.txt)

#### Construction method
- saint11's model: "A good way to simulate a quadruped walk cycle is to imagine 2 bipeds walking with a small time offset." "I like to make the head follow the front biped with a delay." — [saint11, Quadruped walk](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)
  - In the trot example, "every 2 frames a leg touches the ground (walking has a lower offset)." The card's 2×2 leg-contact diagram numbers the contacts in this order: one hind leg, then the fore leg on the same side, then the other hind, then the other fore (my reading of the diagram). It adds that the order "can be mirrored" and that "run uses a different order." — [saint11, Quadruped walk](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)
  - Each leg follows the pattern contact → drag → rise → forward. — [saint11, Quadruped walk](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)
  - Back leg: the thigh moves regularly, the knee joint raises the foot, and the paw lags behind. Front leg: the shoulder moves regularly, the elbow moves fast on contact and release, and the paw snaps on release. — [saint11, Quadruped walk](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)
  - The example GIF is a 16-frame loop at 100 ms per frame (from file metadata).
- Feraday Miller's method:
  - Treat the walk as "two offset human walk cycles."
  - Animate the hips and chest as two offset "bouncing balls," with the head as a third ball offset for overlap.
  - Build a reusable "vanilla" gait per gait type on a universal rig, then adapt it to each creature.
  - Vary speed through frame count and stride length. Her example is a slow 40-frame walk from 4 keys (two stride, two passing).
  - Animate the tail last, and add overlap only once the timing works. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts); [quick guide](https://www.gamedeveloper.com/art/a-quick-guide-to-animating-animals)
- Feraday Miller on walks and gallops: a walk is "a controlled fall" with no airborne phase, and its speed depends on leg length and stride. For gallops, "The tighter the squash, the more extended the stretch and the faster the beast can travel." On species, "The amount of flexibility and motion in the spine is key to defining the differences" (horse vs. rhino vs. cat). — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)
- Daniel Paul (AnimSchool) on keys and bounce: block with contact, passing, down and up poses. When a front leg is at contact, the same-side back leg is typically passing. The pelvis drops on contact and rises on the up pose. The hind hips bounce more (springy hind legs), and "the front chest—weighted with organs—moves with more restraint." — [AnimSchool](https://blog.animschool.edu/?p=1094)
  - On spine and pace: seen from above, the chest turns toward the lead paw while the hips counter-rotate. In the Balto pencil test, the wolf goes from contact to passing in two frames. — [AnimSchool](https://blog.animschool.edu/?p=1094)
  - On individuality: breed, size and personality change the gait: "crafting that dog's version of it." — [AnimSchool](https://blog.animschool.edu/?p=1094)
- Reference: scrub footage frame by frame and thumbnail it. Pick the real animal closest to your creature. Sources named are Muybridge, BBC Nature, ARKive and *The Illusion of Life*. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)
- Drobeck's GDC talk uses bears, horses and eagles as reference for fantasy creatures. — [Game Developer](https://www.gamedeveloper.com/art/video-breathing-life-into-your-game-s-creatures-through-animation)

#### Large creatures, weight and mass
- David Clayton (Weta animation supervisor) on speed: large creatures "need some time to generate that speed, and they need some time to wash off that speed." After a sudden stop, "the ripple effect… needs to take place slowly," which is "the cue that it's big." — [VFX Voice](https://www.vfxvoice.com/weta-digital-gives-weight-to-the-giant-monsters-of-rampage/)
  - On scale: as a creature grows, its jumps, landings and movement through frame get slower. He checks airborne arcs against a "gravity cube" overlay. — [VFX Voice](https://www.vfxvoice.com/weta-digital-gives-weight-to-the-giant-monsters-of-rampage/)
  - On props: heavy props must build speed visibly before impact, and the impact should read as a momentum transfer, "like a Newton's cradle." — [VFX Voice](https://www.vfxvoice.com/weta-digital-gives-weight-to-the-giant-monsters-of-rampage/)
- Heavier movements need time. Snap-to-full-speed runs look weightless without lean and push-off cues. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Telegraphs should scale with the size of the move. — [Cooper](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- Telegraph poses should convey the attack's weight and inertia. — [Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- Stiff materials don't deform much, so a heavy armored creature should squash and stretch less than a soft one. — [saint11, Squash & stretch](https://saint11.art/img/pixel-tutorials/Squash.gif)
- Make sure the hips and chest have enough weight in their up-and-down movement. — [Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)

#### Procedural and hybrid creature approaches (talk descriptions only)
- Flame in the Flood combined a rigid-spine boar with a procedural-spine wolf, and covered foot sliding and locomotion without transition animations. Traditional fixes for foot sliding produce either poor fidelity or "a bloated animator workload." — [Game Developer on Frey](https://www.gamedeveloper.com/art/video-animating-pups-boars-other-quadrupeds-in-i-the-flame-in-the-flood-i-)
- Rain World's creatures are procedurally animated. The talk is described as an overview of the "strengths and difficulties" of procedural animation. — [Game Developer on Rain World](https://www.gamedeveloper.com/art/video-animating-i-rain-world-i-and-its-many-squishy-stretchy-creatures)
- Dead Cells reused old models and components for new monsters, saving "hundred[s] of hours of work." This is the most useful trick in its pipeline for a small team with many creatures. — [Vasseur](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)

### Inferences

#### Consolidated principles for a small team making a 2D pixel-art creature game in Godot 4
These synthesize the cited findings above. The sources behind each point are named in brackets.

1. **Mechanics first, then animation, then re-tune mechanics.** Prototype battles and movement with placeholder boxes. Expect the animation to change how fast or heavy things feel, then adjust the code [Bleja].
2. **Block key poses with the fewest frames that read, time them, and only then add in-betweens.** Place in-betweens near the keys and leave the middle rushed [Vasseur, Totten, Cooper]. Keep keys separate so retiming takes minutes [Vasseur].
3. **Pick one base sprite rate (10 or 12 fps) and use SpriteFrames' per-frame relative durations for holds.** Don't duplicate frames to hold a pose [Godot SpriteFrames; saint11 file timings].
4. **Player-triggered actions start on frame 1.** Use no anticipation frame, or a "hybrid" in which the body moves instantly while appendages show the windup [saint11 Attack/Jump, Totten, Bleja]. Put the weight into follow-through, overshoot and a bounce back to idle (3 strike frames + 4 recovery frames is a good template) [saint11 Attack, Cooper].
5. **Make recovery interruptible.** Mark "can chain" and "can move" points (Call Method tracks or flags) after the hit frame, and buffer earlier inputs [Williams, Cooper, Godot track types]. Decide per move whether cancels happen only after the hit (teaches reading) or also before it (feels snappier) [Williams].
6. **Enemy and creature attacks telegraph clearly.** Use a readable silhouette pose and hold it for at least about 340 ms of signal plus attack. Hold the end pose about 170 ms before the punish window, and make recovery the longest phase on easy enemies [Zhang]. Bigger and heavier moves get longer windups [Cooper]. Pair each telegraph with a sound cue [Zhang].
7. **Sell impacts with few frames:** cut the in-betweens, add smear or motion blur, add a single exaggerated "ugly" frame, freeze briefly before or at impact (only for big hits), add a target reaction and bounce, a little camera and target shake, and particles [saint11 Impact, Bleja, Totten].
8. **Use smears and blur as pixel-art in-betweens.** Make them a composite of the start and end shapes, not an average. Lighter colors bleed over darker ones [Bleja, saint11 Motion blur].
9. **Squash and stretch preserves area, is brief, and scales with material.** Squash opposite the action on preparation, and as much as possible on landing contact. Keep collision shapes fixed. Optionally add a short scale tween in code [saint11 Squash/Jump, Totten, Cooper].
10. **Idles give personality.** Use 2–6 frames with 1-pixel vertical bob, compensated by some horizontal movement. Move the face and interior details one frame after the silhouette, and use sub-pixel shading shifts. Add occasional special idles: blink, yawn, look around, scratch [saint11 Idle, Bleja, Totten].
11. **Run and walk cycles:** define 4 keys per half-cycle, then mirror for the other leg. The run keys are jump/highest-widest, fall, contact/lowest-thinnest and recover. Use 8 frames for a simple cycle and 16 with in-betweens. Keep cycles symmetrical so they don't hitch [saint11 Run, Feraday Miller].
12. **Jumps are split into states,** not one clip: up (neutral or forward variants), an "invert" bridge at the apex, fall, and an interruptible landing. These map directly to an AnimationTree StateMachine driven by velocity [saint11 Jump, Godot AnimationTree].
13. **Quadrupeds are two offset bipeds plus a delayed head.** Footfall order is hind → same-side fore → other hind → other fore. The hind hips bounce more and the chest less. Front paws snap on release and back paws lag. Spine flexibility sets the species: a rigid boar versus a flexible cat or wolf [saint11 4Legs, Muybridge, Lutz, Feraday Miller, AnimSchool, Frey talk description].
14. **Use the public-domain Muybridge plates as pose reference** for each gait: walk, trot (diagonal pairs), canter and gallop. Decide deliberately when a creature should use a pace (same-side legs together, as in the giraffe or camel) for character [Muybridge, Lutz].
15. **Keep planted feet registered** (no sliding) in walks. For very small or very fast creatures, a 3–5-drawing gallop "blur" cycle is acceptable [Lutz]. For Godot, match movement speed to stride length and frame rate, so feet don't slide against the ground.
16. **Big creatures:** use slow acceleration and deceleration, broad weight-bearing poses, longer telegraphs, slow ripple-through after stops and impacts, less squash for stiff or armored bodies, and gravity-correct (not floaty) arcs [VFX Voice/Weta, Cooper, saint11 Squash, Feraday Miller].
17. **Secondary motion runs separately from gameplay timing.** Tails, ears, hair and effects can lag and continue past the main action, but must never delay control [Cooper, Totten]. In Godot, put these on separate nodes or AnimationPlayers, or on a separate effect object for swing trails [Totten].
18. **Silhouette-test every key pose at in-game scale and camera.** Keep the exaggeration level consistent across all creatures [Totten, Cooper].
19. **Reuse:** build a "vanilla" gait per gait type and adapt it across creatures, and reuse body parts or rigs for new monsters. For a small team this matters more than per-creature polish [Feraday Miller, Vasseur].
20. **Godot implementation notes:**
    - Use BlendSpace2D in Discrete mode, with Carry, for directional sprite cycles.
    - Use StateMachine transitions with "At End" for non-interruptible segments, and Immediate for cancels.
    - Use OneShot for hit reactions.
    - Use TimeScale for slow-motion or freeze effects.
    - Use Call Method and Audio tracks for hitbox, SFX and VFX timing.
    - Call `advance(0)` after `play()` when flipping in the same frame.
    - Remember that Call Method tracks don't fire in editor preview [Godot docs].

### Gaps
- I found no free source specific to animating large creatures in 2D pixel art. Large-creature lessons come from 3D games and film (VFX Voice/Weta) and have to be translated by hand.
- The quadruped trot, canter and gallop footfall details beyond the walk and rotary gallop were not extracted in full from Muybridge. His later chapters on the trot and gallop exist in the same public-domain text but were not read in depth.
- The specific techniques in the free creature talks (Drobeck, Frey, Rain World, Horizon Zero Dawn, Karlsson) could not be read; only their official descriptions were available.
- No free source covered non-quadruped creatures (serpents, flyers, multi-legged) in depth. saint11 has a "Wings" card that I did not read.
