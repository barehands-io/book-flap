# Painted master provenance

These approved text-free PNG masters and their JPEG runtime files were moved into the shared book library. The following generation notes preserve the prompts as used; historical paths inside prompts refer to their original locations.

# Painted book artwork

Created with the built-in image generation tool from the approved studies in `output/design/`. The `*-source.png` files are the text-free masters; `.jpg` files are format-converted runtime assets. Originals are preserved. The Igbo coop variant retains the existing rooster story.

The web adapter in `apps/web/src/paintedScenes.ts` selects the closed and open panels without modifying the source pictures. `BookPage.tsx` places HTML questions, answers and accessible button targets over SVG viewports. The opening animation uses a clipped copy of the closed panel over the transitioning painted states.

## Final prompts

### Bush

Edit the supplied approved two-panel children's book proof for use as an HTML artwork asset. Remove ALL typography and letterforms from the image: both repeated question blocks in the sky, all response words on the pale folded flap, and the CLOSED and OPEN panel labels. Reconstruct the original sky and pale paper texture exactly behind the removed letters, and blank ivory margin behind the labels. Keep EVERYTHING ELSE unchanged: the pig, ears, leafy bush, puddle, two coral flowers, three butterflies, all foliage, scene composition, shadows, panel positions, margins, color and painting style. No new text, no new symbols. Preserve the exact source canvas dimensions and aspect ratio, 1200 by 1312 pixels, and the exact panel boundaries. This is careful text removal only, not a redesign.

### Tree

Carefully edit this approved two-panel children's book proof into a text-free artwork asset for an HTML page. Remove ALL printed words and letterforms: both repeated questions in the sky, every response word on the pale lowered flap, and the CLOSED/OPEN labels in the ivory margins. Reconstruct the existing sky, paper and margin textures behind the removed lettering. Preserve the goat, horn and ear, fixed mango tree, exactly four mangoes, six birds, roots, flowers, every leaf, all colors and the pale lowered flap. Keep the scene composition, character design, panel boundaries, original canvas aspect ratio and painting style unchanged. Do not crop, move elements, add animals, change poses, add symbols, add words or redesign anything. Only erase the typography cleanly.

### Grass

Carefully edit this approved two-panel children's book proof into a text-free artwork asset for an HTML page. Remove ALL printed words and letterforms: both repeated questions in the sky, every response word on the pale lowered flap, and the CLOSED/OPEN labels in the ivory margins. Reconstruct the existing sky, paper and margin textures behind the removed lettering. Preserve the duck, orange foot clue, meadow, path, all ten ants, flowers, fixed framing plants, every grass blade, all colors and the pale lowered flap. Keep the scene composition, character design, panel boundaries, original canvas aspect ratio and painting style unchanged. Do not crop, move elements, add animals, change poses, add symbols, add words or redesign anything. Only erase the typography cleanly.

### Basket

Carefully edit this approved two-panel children's book proof into a text-free artwork asset for an HTML page. Remove ALL printed words and letterforms: both repeated question blocks in the sky, every response word on the flap or open door, any ending and chicks dialogue at the lower left, and the CLOSED/OPEN labels in the ivory margins. Reconstruct the existing sky, grass, paper, wood and margin textures behind the removed lettering. Preserve the kitten, ear and tail clues, woven basket and striped cloth, sunset, exactly three clouds, seven fireflies, flowers, all foliage and the pale lowered flap. Keep the scene composition, character design, panel boundaries, original canvas aspect ratio and painting style unchanged. Do not crop, move elements, add animals, change poses, add symbols, add words or redesign anything. Only erase the typography cleanly.

### Coop

Carefully edit this approved two-panel children's book proof into a text-free artwork asset for an HTML page. Remove ALL printed words and letterforms: both repeated question blocks in the sky, every response word on the flap or open door, any ending and chicks dialogue at the lower left, and the CLOSED/OPEN labels in the ivory margins. Reconstruct the existing sky, grass, paper, wood and margin textures behind the removed lettering. Preserve the mother hen, exactly three chicks, fixed chicken coop, side-hinged open and closed door, straw, feather, acacia trees, crescent moon, exactly eight stars, all foliage and all warm lighting. Keep the scene composition, character design, panel boundaries, original canvas aspect ratio and painting style unchanged. Do not crop, move elements, add animals, change poses, add symbols, add words or redesign anything. Only erase the typography cleanly.

### Igbo rooster variant

Edit this text-free two-panel children's book artwork. Preserve the entire upper closed panel exactly. In the lower open panel, change ONLY the adult bird: replace the cream mother hen with an adorable friendly golden-brown ROOSTER, with a red comb, a short curved dark teal tail, and the same warm expressive face and painted style. Keep the adult bird in exactly the same doorway position and size, with all three existing yellow chicks clearly visible around it in the existing positions. Do not change the coop, open door, blank wood door face, straw, moon, eight stars, sky, trees, plants, frame, panel positions, overall aspect ratio, canvas bounds, or any other pixel outside the adult bird. No text. This is the rooster variant for the existing Igbo edition of the same story.


## Basket page fireflies

`scene-basket-sunset-panels-fireflies-master.png` is the basket master with its seven golden dots replaced by seven painted fireflies, in the same spots in both panels. One generated firefly cut-out was placed seven times. The earlier dot version, `scene-basket-sunset-panels-master.png`, is kept but no longer used.

## Reader meadow extension

`environment-reader-meadow-extension.png` is the shared painted ground behind
the immersive reader's floating controls. Created with the built-in image
generation tool, using the bush panel sheet as a style/palette reference.
The PNG is bundled directly; it contains no animals or counting objects.
Readers may tint this decorative texture for sunset/night scenes. It does
not replace the planned production meadow vectors.

Final prompt:

> Use case: illustration-story. Asset: a reusable, text-free painted meadow ground texture for the narrow bottom control area of a toddler picture-book reader. Reference image: style and palette only. Match its soft painterly children's book finish and fresh tender green foliage. Generate ONE wide panoramic image, 3:1 landscape composition, without margins or border. This is a CLOSE VIEW LOOKING DOWN at a quiet patch of grassy meadow, not a whole scene. The ENTIRE image is ground, with a soft moss-green base, subtle painted texture, scattered short curved blades of grass, a few very small rounded simple leaves at the far edges. All objects must be small compared with the image. Keep the central 70% calm and uncluttered for floating app controls. The color and detail should stay gentle and consistent across the whole width. Soft diffuse daylight, no hard shadows, no horizon or sky. Suitable for adapting darker in a nighttime theme. No flowers, buds, butterflies, insects, animals, people, characters, animal parts, feet, snouts, feathers, eggs, paths, puddles, baskets, trees, coop, flap, story text, letters, symbols, icons, buttons, watermarks, UI, or device frames. Only clean painted green meadow ground. Make it beautifully cohesive with the reference, not a photographic turf texture.
