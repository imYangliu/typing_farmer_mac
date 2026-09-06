# Pixel assets: generation record

Created with the built-in `image_gen.imagegen` tool on 2026-09-06. Original PNG files were copied unchanged, including transparency, into the project. Sprite regions and nearest sampling are defined in Godot; the generated sheets were not externally edited.

Assets:

- `game/assets/pixel/flora.png`
- `game/assets/pixel/characters.png`
- `game/assets/pixel/materials.png`

The requested 1024 × 1024 grids were returned as 1254 × 1254 images with uneven sprite rows. The game uses explicitly inspected regions, rather than assuming the requested grid was followed.

Full prompts (verbatim):

## flora.png — plants and crops

```text
Use case: stylized-concept. Production asset for an original cozy HD-2D farming game, NOT a screenshot or mockup. Create one square 1024x1024 RGBA TRANSPARENT sprite atlas, exactly 4 columns by 4 rows of equal 256x256 cells. All unused pixels fully alpha transparent; no background, floor, ground tile, checkerboard, text, grid lines or borders. Every sprite is completely contained in its cell with generous transparent gutters. Each sprite's bottommost visible pixel sits at local y=220 and horizontal center x=128. Crisp hand placed 16-bit RPG PIXEL ART, clearly visible square pixel clusters equivalent to a 64x64 base per cell enlarged 4x nearest neighbor. NO antialiasing, NO smooth vector gradients, NO 3D render or low poly facets. Rich detailed warm pastoral pixel art with dark olive outlines and golden highlights, consistent three-quarter overhead RPG view looking slightly down onto the subject; trees have visible top canopy and short visible trunk. Natural muted olive, moss and emerald greens, straw gold, warm burnt orange. No existing game characters or logos.
EXACT cell contents, left to right:
Row 1: full leafy round oak tree with detailed layered leaves; slightly taller deep green oak tree; full triangular evergreen pine tree; small golden-leaf birch tree. Large trees nearly fill their cells but never cross edges.
Row 2: tiny wheat green sprout; adolescent clump of green wheat; ripe golden wheat sheaf with multiple full grain heads; small cluster of white and yellow wildflowers.
Row 3: tiny carrot sprout; bushy green carrot foliage; ripe orange carrots partly showing below lush leaves (no soil); round lush berry bush with small red berries.
Row 4: tiny pumpkin sprout; medium pumpkin vine with broad lobed leaves; ripe orange pumpkins nestled in a leafy vine (no soil); small waterside reed clump.
Assets must share a coherent pixel-art palette, useful as camera-facing sprites placed into a lit 3D world. Make the plant silhouettes recognizable at tiny sizes. Exact evenly spaced 4x4 grid alignment is essential.
```

## characters.png — dog, Nora and farm props

```text
Use case: stylized-concept. Create a production-ready transparent RGBA 1024x1024 PIXEL ART character sprite atlas for an original cozy farming RPG. EXACTLY 4 columns and 4 rows, 256x256 pixels per cell. Every sprite centered x=128 inside its cell, feet at local y=220, generous transparent gutters. Background fully transparent, no shadows, ground, text, grid, labels, borders, checkerboard. Crisp 16-bit RPG pixel art at roughly 48x48 logical resolution enlarged as hard square pixel clusters, not smooth illustrations or 3D render. Warm olive outlines, honey-gold fur, cream chest, muted red neckerchief. Consistent high three-quarter overhead RPG camera and proportions. No copied franchise characters.
Rows 1 and 2 feature the SAME adorable small honey-colored floppy-eared farm DOG named Amay, compact head/body, dark eyes, cream muzzle, red bandana, expressive tail. All dog frames exactly same scale and alignment.
Row 1 left-to-right: dog walking toward camera pose A; same front view walking pose B (opposite legs); dog walking away from camera pose A; same back view walking pose B.
Row 2 left-to-right: dog walking left profile pose A; same left profile pose B; dog walking right profile pose A; same right profile pose B. Make walking poses genuinely different with alternating feet.
Row 3 left-to-right: friendly woman farmer, straw hat, copper hair, forest-green dress and cream apron, standing facing down/right; SAME woman almost identical idle pose with subtle shifted hands; SAME woman holding a blue watering can tilted forward; SAME woman tipping watering can slightly farther. Full body, compact RPG proportions, consistent face and costume.
Row 4 left-to-right: white farm hen facing left standing; same hen stepping forward; small rustic scarecrow with straw hat and patched blue shirt on a wooden cross; wicker basket filled with golden wheat and orange carrots.
Clean separated game sprites, rich but disciplined pixel clusters. Keep all assets entirely inside their corresponding cells.
```

## materials.png — tiling surfaces

```text
Use case: stylized-concept. Production material atlas for an original cozy HD-2D farming RPG, not an illustration or concept scene. Make a square 1024x1024 opaque texture image divided into EXACTLY 4 columns x 4 rows of equal 256x256 full-bleed tiles. NO gutters, text, borders or spacing. Each tile has flat overhead surface texture with no perspective, object silhouettes or cast lighting. Pixel art with hand-placed large hard square pixels equivalent to 64x64 per tile scaled 4x, restrained 16-bit rural RPG palette, intricate organic detail, no antialiasing or smooth gradients. Each individual cell should seamlessly tile its own opposite edges.
Exact contents by row left to right:
Row 1: muted moss/olive meadow grass with tiny varied blades; rich dark brown tilled soil with subtle earth clods; warm pale ochre dirt footpath scattered pebbles; grey-brown irregular cobblestone paving.
Row 2: aged terracotta roof shingles in horizontal staggered rows; warm cream rough plaster wall; dark weathered horizontal timber planks; mossy stacked river stone masonry.
Row 3: darker leafy grass with white wildflower pixels; dry golden straw; deep blue-green rippling water with sparse light horizontal glints; worn honey-colored wooden floorboards.
Row 4: muted green slate roof shingles; reddish brickwork; dark forest floor with fallen leaves; dusty pale limestone blocks.
These are albedo textures that will receive game lighting: balanced midtones, no pure white highlights, no pure black. Farmhouse walls, roofs, ground and paths must look handmade and aged. Keep the grid precise; no render, no perspective, no labels.
```
