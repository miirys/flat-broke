<p align="center"><img src="docs/logo.png" alt="Flat Broke" width="560"></p>

<p align="center"><i>life as an helmet really isnt all that bad huh?</i></p>

<p align="center"><img src="docs/tower.gif" alt="bouncing up the tower" width="480"></p>

- Built for Harvest Jam 2026!!
- play it in the browser on itch: [itch link]

## the story

The story is a rather simple yet fun one to play (or so i would hope that it is!)

It takes place in a dungeon, that was once famous between adventurers. After a certain period of time, the dungeon becomes less and less known
till one day the dungeon's become completely broke, especially in mana and now has to cut back on anything it can't pay for, and this applies to everything
even 3D graphics to 2D graphics, or 'writing off' whole directions.

One day, an elf named hanne and the auditor, the one responsible for managing the dungeon had a heated argument about a lift that didn't exist, refused to sign anything
and ended up losing. right before she lost, she threw down her helmet down the lost property chute as a last ditch effort, and this helmet is what you play as, who has suddenly
become sentient. A curious slime approaches you and set out on a journey together to save hanne.

<p align="center">
<img src="docs/tower.png" alt="the tower" width="32%">
<img src="docs/auditor.png" alt="the auditor" width="32%">
<img src="docs/outside.png" alt="outside" width="32%">
</p>

## controls

- wasd / arrows: basic movement
- space: jump OR bounce, which can be triggered by holding space while falling back down and letting go right before you hit the ground, allowing you to jump much higher.
- f or click: hit/smash down
- k / shift / right click: spin/dash/dodge
- esc: pause

## running it

open the folder in godot 4.7 and hit play. the web export is already set up under project > export > web

`tests/` has a bot that plays through the whole game headless, if you wanna poke at it:
`godot --headless --path . res://tests/run.tscn -- probe title`

## credits

- miirys: Lead Developer, art, map design, game concept, sounds
- @mystikdraws: character sketches and designs (only contribution)
- @gapk._: huge help with the original soundtracks for the game (taught me to make my own music)
- music from opengameart.org: brandon75689, memoraphile, otto halmen, aureolus_omicron, wolfgang_, juhani junkala, joth (full list with licences in [credits.txt](credits.txt))
- fonts: pixelify sans, press start 2p, m plus rounded 1c (all sil ofl)
- made in godot 4.7

original soundtracks:
- a dawn of life: hanne's theme - miirys
- the morning we stayed out - miirys
- under my sleeve - miirys

Unfortunately I wasn't able to keep all assets original for the game and had to use a few third party licensed soundtracks and effects here and there.
It's all good though! this was a good chance for me to learn many new things and I overall enjoyed building this over the period of about 2 weeks or so, due to exams >:(

## license

code is MIT, see [LICENSE](LICENSE). the opengameart music and the fonts keep their own licences, listed in [credits.txt](credits.txt)
