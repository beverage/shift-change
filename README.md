# Shift Change

> **Requires RimWorld 1.6 or 1.7, the Odyssey expansion, and Harmony.** The outfit
> stand this mod builds on is Odyssey content, so without it the mod does
> nothing at all.

A RimWorld mod.

In a game with so many choices of arms, armor, and apparel, why limit yourself
to just one set for all jobs? There is different gear best for work, play,
combat - use all of them!

With Shift Change, colonists can change into the right clothes for the room
they are going to, whether they are there to work, to enjoy themselves, or to
sleep, and back out again afterwards, using the vanilla outfit stand.

Put an outfit stand in a room and put an outfit on it. Each stand dresses for
one of three things:

Your doctor operates in combat armor. It's always been on, and never taken
off.

**Work.** A colonist taking on **automatic** work of that room's kind
(doctoring in the hospital, researching or synthesizing drugs in the lab,
cooking in the kitchen) changes into the stand's outfit before starting, and
changes back when their work takes them elsewhere.

Somewhere in your stockpile is probably not a set of formal wear that nobody
has ever put on. So go make some, and put them in the rec room.

**Recreation.** A stand set to recreation dresses anyone who arrives in that
room to enjoy themselves, and changes them back when they leave.

Your space marine has been sleeping in their cataphract armor since the day
you got it.

**Rest.** A stand in the bedroom hands out whatever is on it at bedtime and
holds their day clothes until morning. Set it to **Deposit only** and it
issues nothing at all: the armor goes onto the rack on the way to bed and
comes back in the morning.

Their own clothes wait in the stand every time, and come back exactly as they
were, force-worn markers included.

![A doctor, researcher and cook changing into work clothes and back again](media/demo.gif)

*Three colonists arrive for work in their own clothes, change into what their
room's stand holds, and change back on the way to dinner. Each stand keeps its
borrower's civvies while they are on shift. Sped up 3–6×.*

## How to use it

1. **Build a vanilla outfit stand** (Odyssey) in a hospital, laboratory,
   kitchen, workshop, barn or rec room, and put an outfit on it.
2. That's it, for the common case. The stand reads its room and dresses
   whoever comes to work or to relax there.
3. Optional, per stand:
   - **Shared (set owners)** restricts the stand to the colonists you list.
     Name one and it is their personal kit, off-limits to everyone else; name
     several and it serves that group and nobody outside it. Left unassigned,
     the stand is **shared**: any capable colonist may use whichever stand is
     free, like beds. A kitchen needs one stand per cook working at the
     same time, not one stand per cook. A stand set to "Not used for shift
     changes" belongs to one colonist instead: assigning someone there
     replaces the list. A group stand switched into that mode keeps its group
     until you assign someone, so switching it back finds the group as you
     left it.
   - **The stand's switch**, labeled with what it currently dresses for
     ("Shift stand: doctoring", "Shift stand: recreation", "Not used for
     shift changes"), opens the checklist when the room's reading isn't what
     you want: a multi-purpose room, a room the game scores oddly, a place
     the game doesn't score as recreation at all, or a stand you don't want
     used. The dialog names what the game currently reads the room as, which
     explains the surprises: a crib in a hospital, for instance, makes the
     room a barracks as far as the game is concerned, and the stand goes idle
     until the checklist says otherwise.

**"Change the whole outfit" is off by default, and belongs to the rack rather
than the room.** Normally the kit goes on over whatever it doesn't conflict
with, so a lab coat sits over ordinary clothes. Tick this and the colonist
undresses completely and wears only what the stand holds. That is right for a
sauna robe, wrong for a lab coat. It costs the equip time of every
garment in both directions, and everything their own clothes were providing
comes off with them: warmth, armor, any bonuses those garments carried. They
have exactly what the stand holds and nothing more, which is worth a thought
before putting a robe rack in a cold biome.

A stand holding nothing they can wear still won't undress them.

**Keep colonists decent**, in the mod settings, is off by default and changes
that. Enable it and a stand will not leave a colonist without basic clothing:
if what it hands out does not cover them, their innermost garments stay on and
the rest of the swap happens as normal. RimWorld asks for trousers on everyone
and a covered torso as well on women, so the same stand can hold a shirt back
for one colonist and not for another.

It ships off so that updating the mod does not change how a colony you are
already playing behaves. This arrives in mod packs, where nobody reads a
change note. Turn it on if you would rather a stand never left anyone indecent.

**Nudists and nudist ideoligions are exempt either way.** For them being dressed
is the penalty, so nothing is ever held back and the stand does what it was set
to do.

**"Keep contents out of trade" is on by default.** Traders will otherwise buy
anything sitting on an outfit stand: the uniform, and the owner's own clothes
parked there while they're on shift. That's vanilla behavior, it reaches both
caravans at the gate and ships in orbit, and nothing else about the stand
prevents it, not even an assigned owner. With this on, the stand's contents
never reach a trade window, and nothing else changes: colonists still stock it,
shift changes still work, and you can still load the kit into a caravan
yourself. Turn it off for a stand you keep as a shop shelf; a stand set to "Not
used for shift changes" is tradeable either way.

A stand that is dressing anyone says so in its inspect pane: what it dresses
for, who owns or is currently wearing it, who has its weapon, and whether it's
empty. A stand in a
room with no role says nothing at all, and behaves like ordinary furniture.

## Dressing for recreation

Tick **Recreation: any joy activity in this room** on a stand and it dresses
whoever comes to that room to enjoy themselves. Everything downstream is the
same: change on the way in, change back on the way out, own clothes waiting in
the stand.

![Eight guests arrive in work clothes, change at the stands, and settle in to play in evening dress](media/demo-recroom.gif)

One switch covers all of it, because the room is the selector. A robe stand
dresses for the sauna by standing in the sauna. RimWorld's joy kinds are no
help (a single kind spans prayer, stargazing, building snowmen and visiting a
grave), so a list of activities would only offer you categories your rooms do
not have.

Recreation and work types are mutually exclusive on a stand, because a stand
holds one outfit. Tick recreation and the work
checklist goes away; tick any work type and recreation drops. A room that does
both wants two stands.

**Gendered clothing wants an owner list.** A stand serves anyone who can wear
*something* on it. Fine for a lab coat, a trap for a gown: put a prestige robe,
a ladies hat and a formal shirt on a shared stand, and a man will take the robe
and leave the hat. Of Royalty's formal wear the vest and top hat are male, the
ladies hat is female, and the robe and formal shirt are neither.

Owner lists exist for this. **All / Men / Women** filter tabs, an **Assign all**
button, and a stand becomes the women's stand in two clicks, with four
colonists or forty. Whoever is on the list is who it serves.

A stand configures itself from the room here exactly as it does for work: a
hospital gives it doctoring, a kitchen gives it cooking. Only a room scoring as
a rec room turns recreation on by itself, though, and plenty of places people
obviously go to enjoy themselves do not. A throne room scores as a throne room.
A dining room with a chess table in the corner is still a dining room. A room
doing two jobs resolves to whichever one wins, and a pool usually scores as
nothing at all, since swimming happens on terrain rather than furniture. Set
those by hand, once, and they behave like any other recreation stand.

This is also where **Change the whole outfit** earns its keep. A lab coat goes
over ordinary clothes; a sauna robe does not.

### What it deliberately will not do

- **Drinking and drug-taking are invisible to it.** Fetching a beer runs the
  same job whether it ends at a bar or in a corridor, and nothing in that job
  says recreation, so nothing dresses anyone for it. Sitting down to socialize
  at a table or a counter *is* caught, and the drink comes along.
- **Reading is left alone.** A colonist picks their reading spot after setting
  off. The only room known at the start is wherever the book sits on a shelf,
  and dressing them for the library because that is where the novel lives would
  be the wrong room.
- **Outdoors needs a radius or an allowed area.** Every outdoor cell on the map
  belongs to the same map-spanning room, so a recreation stand in open ground
  serving its room would dress colonists for every walk and every bit of
  stargazing anywhere on the map. Out there it serves nothing until you give it
  a radius or an area (see
  [Serving a radius or an allowed area](#serving-a-radius-or-an-allowed-area-instead-of-a-room)).
  A walled but roofless yard is its own room and still counts.
- **Nobody is pulled out of bed.** Vanilla hands patients recreation they can
  take lying down precisely so they stay put.
- **A drink from the rec room's own stock does not end the visit.** The
  meal-break rule below is a work-room rule, and a rec room stocks its own bar.

## Dressing for sleep

Tick **Sleeping: going to bed in this room** and the stand dresses whoever
turns in there. A stand in a bedroom does it by itself, because the room's own
role is enough: pyjamas on a rack beside the bed is the whole setup.

![Two soldiers in prestige cataphract turn in; one parks her armor on a deposit-only rack, the other swaps his for a duster and helmet](media/demo-sleep.gif)

*Two bedrooms off one corridor. On the left the stand holds nothing and is set
to Deposit only, so it takes the armor in and issues nothing; on the right it holds a light kit and does a swap. Both
collect their gear again in the morning. Sped up 8× through the walk and the
changes.*

A stand with an outfit on it swaps, exactly as it does for work. **Deposit
only, issue no outfit** does the other half: the stand hands out nothing and
takes in whatever its storage filter accepts, so a marine parks their power
armor by the bed and sleeps in what was underneath.

**The storage filter is the control on a deposit-only stand**, and it wants
narrowing. A newly built stand already accepts nearly all clothing, so set it
to the pieces you actually want parked (armor and helmet, say) and leave the
rest out.

It will not send anyone to bed naked. If what the filter would take leaves a
colonist without basic clothing, the stand is skipped for that colonist
entirely. A soldier who wears nothing under their armor therefore needs
something underneath before a deposit-only stand will do anything for them.

**"Resting in bed" in the work list is not this.** That is vanilla's own work
type, for a colonist recovering from injury or illness, and it behaves like any
other work type. Ordinary sleep is the **Sleeping** row. Tick the work type for
a hospital gown; tick Sleeping for pyjamas.

**A patient who still needs a doctor goes straight to bed.** The gown is for
recuperating, so a colonist who is bleeding, waiting on surgery or in labour is
never sent to a wardrobe first. That is the trip they make while untended, so
someone wounded in a raid reaches the bed before the gown: they change on their
next trip to bed, once a doctor has seen them. Nobody is pulled out of a sickbed
to change, in either direction.

Bedrooms turn this on by themselves. Barracks deliberately do not: a stand
serves one colonist at a time, so in a ten-bunk barracks the first sleeper to
reach it would hold it all night and the other nine would go to bed in what
they were already wearing. A shared sleeping room takes the switch by hand.

## Serving a radius or an allowed area instead of a room

A stand serves its own room unless you tell it otherwise. The **Serves** row at
the bottom of its settings switches it to **Within a radius**: every cell within
that many cells of the stand, walls or no walls. That suits a shed in the middle
of the fields, a changing hut by the pool, a fishing hut on the shore, or a
stand halfway down a corridor of workshops. The ring is drawn while the settings
are open and whenever the stand is selected, and the slider runs from 3 cells to
79, or further with a mod that enlarges the game's radial pattern, as VE Framework
does. Fishing works now too: ticking it did nothing before v1.5.0, because the
game hands out fishing differently from other work.

The same menu lists your **allowed areas** in a section of their own, each with
its colour beside it: the ones you restrict colonists to in the Schedule tab.
Hovering one draws it on the map. Pick one and the stand serves the cells
painted in it, as long as the stand itself stands on one of them, so an area
that leaves the stand's own cell out is faded in the menu and marked "(stand is
outside it)" in red. **New allowed area...** makes one for the stand and picks it,
starting as a copy of the stand's room, or just its own cell out in the open,
and named for what the stand serves: "Doctoring area". **Paint**, at the end of
the row, closes the settings and starts vanilla's Expand allowed area tool on
it, and **Manage areas...** opens vanilla's own list for renaming and deleting.
An area painted for a stand is still an ordinary allowed area, so painting it
also changes it for any colonist restricted to it. The Home area is not offered.

![Two farmers change into cowboy hats, a duster and overalls at the stands in their farmhouse, then go out and harvest the corn](media/demo-farm.gif)

*The farmhouse stands serve an allowed area painted over the house, every
field, the horse pen and the storehouse, so the farmers stay dressed from one
crop to the next.*

Tick what the stand is for first. The row stays greyed until something is
ticked, and Automatic only reads a room, so choosing a radius or an area for an
automatic stand turns whatever the room gave it into ticks.

**A stand in the open needs a radius or an area.** All the open ground on a map
is one room, so a stand standing out there and serving its room serves nothing,
work included. Until you give it one, its button reads *Shift stand (serves
nothing)* and the alert *Shift stand serves nothing* lists it. A walled but
roofless yard is its own room and works like any other.

**A deleted area is not replaced.** When a stand's area is deleted, or the stand
ends up outside it, the stand serves nothing rather than going back to its room,
and the same button label and alert say so until you choose again. A gravship
is the exception: an area painted on its deck flies with it, and a stand on the
deck is bound to it again on landing.

A room limits what happens inside it; a radius or an area does not. Inside
either, a colonist keeps the outfit on only for:

- whatever the stand serves;
- idling and wandering, and walking back into their allowed area or out of the
  heat or cold;
- at a work stand, hauling, cleaning and building, provided every place the job
  names is inside the ring or the area. A haul out to a freezer past its edge
  changes them back before they leave, while the stand is still close;
- at a work stand, carrying a finished bill's product to its stockpile, provided
  the stand serves that bill's work and the stockpile is inside the ring or the
  area. Hauling does not have to be ticked. A stockpile past the edge changes
  them back first, and they leave the stack at the bench to do it.

Most other jobs send them back to change first: a sit-down meal, bed,
recreation at a work stand, work the stand does not serve. A sleep stand keeps pyjamas on only
in bed and on the way to a bed inside its ring or area, so a marine who parked
power armor overnight does not spend the next day working without it.

![A warden walks into a cell block in their own clothes, changes into a black duster, cap and sunglasses at a stand in the corridor, and goes into a cell to talk to a prisoner](media/demo-prison.gif)

*The three stands in the corridor serve an allowed area painted over the
corridor and all four cells.*

**Construction deliveries dress nobody, unless an allowed area holds the whole
trip.** A builder fetching steel goes in whatever they have on, and the hardhat
goes on for the frame. One already wearing it keeps it on for the next fetch,
wherever the steel lies, as long as every site the load goes to is inside their
stand's room, ring or area; for a site outside, they change back before setting
off, while the stand is near. In pyjamas or another stand's outfit, the outfit
stays on only if the whole trip, stockpile included, is inside that stand's
room, ring or area, so pyjamas come off before a fetch from a stockpile outside
the bedroom. The exception is a stand serving an allowed area painted over both
the stockpile and the site, a materials yard beside a build, say: there a
builder changes before fetching, since the stand is on the way. One who ranks
hauling above construction does not: the game files their fetch as hauling, so
they fetch in their own clothes and change at the frame.
Replanting a tree and planting seeds follow the same rule, with a stand that
serves growing, since both start wherever the tree or the seed is lying.
Clearing a site, by cutting a tree, hauling something aside or removing an old
floor, is work at the site like any other.

![Twelve colonists walk into a changing area, put on hardhats and builder's jackets, and carry granite blocks from the crates to a monument's blueprints](media/demo-construction.gif)

*One allowed area covers the changing area, the eight crates and the whole
build site, so each builder changes before fetching their first load. The
stands are the mechanized ones from
[Outfit Stands Plus](#mod-compatibility).*

## Handing out tools and weapons

A stand can hold one weapon as well as an outfit, and it hands that out too.
Tool mods usually make their tools weapons, so this is how a smith picks up the
hammer at the forge.

To stock one, open Weapons in the stand's storage tab and tick the weapon. A
hauler brings one, the same as a garment.

A stand built before 1.6.0 keeps the settings it was built with, and it refuses
the weapon you ticked until the six rows at the top of that list are on. Each
shows with an asterisk: allow smeltable, allow non-smeltable, allow burnable,
allow non-burnable, allow biocoded weapons and allow non-biocoded weapons. Tick
those first, or build a new stand. Ticking Weapons itself turns them on too, but
the stand will then take any weapon.

The stand's weapon goes in the colonist's hand, and whatever they were holding
goes in their pack. Changing back reverses it. Anything the game calls a weapon
is treated the same way, tool or rifle, so there is no list of tools and nothing
to set up. Only the weapon in hand moves, and sidearms stay where they are. A
stand holding nothing but a weapon works as well.

**Drafting draws their own weapon.** A drafted colonist puts the stand's weapon
in their pack and takes up their own, and undrafting swaps them back. The
uniform stays on either way. A colonist with a weapon of their own always fights
with it, even if the stand's is better. One who came to the stand empty-handed
fights with the stand's.

**Some colonists get the outfit and not the weapon:**

- Anyone who can't use it: incapable of violence, which covers a hammer as it
  does everywhere else in the game, incapable of shooting for a ranged weapon,
  or with no working hands.
- Anyone holding a weapon that is destroyed when it is put down, a weapon that
  stacks, or the same kind of weapon the stand holds.

**A shared stand holds its weapon back from three kinds of colonist.** It arms
no slave, because a slave holding a weapon rebels four times as soon, tools
included. It gives a Brawler no ranged weapon, which would cost them mood. And
it lends no weapon to a colonist bonded to a jealous persona weapon, which costs
them mood whenever they take up another weapon, wherever the persona weapon is.
The one exception is the persona weapon itself, lent to a colonist with empty
hands. Assign the stand to that colonist and it lends to them anyway.

A persona weapon on the stand goes only to the colonist bonded to it. Equipping
one bonds it for good, and a stand has nobody to ask first. A persona weapon of
a colonist's own goes in their pack like any other weapon, and comes out when
they are drafted. In the pack, its traits that work only while it is held, such
as painless, fast mover or psychic hypersensitizer, stop until the colonist
changes back, and a kill made with the stand's weapon does nothing for its kill
thirst. A weapon that stacks stays on the stand, and a stand set to
**Deposit only** hands out no weapon.

A colonist holding a hammer gets no hunting jobs until they change back, because
hunting looks only at the weapon in hand.

**If the loan is cut short, the weapons stay in the colony.** When a stand is
destroyed, the colonist keeps its weapon in their pack as an ordinary item and
takes up their own. A downed colonist drops both beside them, as they would
anything else they carry. If they get up where they fell, they pick up the
weapon that was in their hand. When that was the stand's, it goes back when they
change back, and they then go and get their own. One drafted when they fell had
their own in hand, so the stand's weapon stays on the ground for you to deal
with. It stays there too when they were carried to bed, or changed back before
picking it up, and they then go back for their own. A hauler can fill the stand's empty slot
while its weapon is out, and that weapon is then set down beside the stand when
it comes back.

**A stand already holding a weapon starts handing it out.** That is only a stand
where you turned weapons on in the storage tab, or one a colonist left a weapon on
while using it. To keep a weapon on display, set the stand to "Not used for
shift changes".

## The rules it follows

- **Automatic only**, for work, recreation and sleeping alike. Right-click orders
  execute immediately, in both directions: a doctor ordered to tend *right
  now* goes straight there, and a pawn in uniform given a direct order keeps
  it on and returns it later.
- **Emergencies are never delayed.** A colonist bleeding out is not kept
  waiting for a wardrobe trip. **Medical emergencies change first** in mod
  options turns that off for doctors and patients only, if you would rather
  have scrubs and gowns than the seconds. Fires are never covered either way.
- **Nobody changes into a uniform while the map is under threat.** A colonist
  already wearing one still changes back out of it, on their own next job.
  Getting dressed is a trip nobody should make in a firefight; getting changed
  back is a colonist heading toward their own gear, which on a stand set to
  change the whole outfit is where their armor is.
- **Personal kit stays personal.** A stand with owners serves only them,
  nobody takes clothes out of a stand someone else is using, and whoever
  checked a uniform out is whom it goes back to.
- Passing through a room changes nothing; only doing the room's work does.
- **A meal break gets them out of uniform first**, wherever the food is
  stored. The exception is food already in their hands or their pack: that
  they just eat. Otherwise a cook would carry a meal across the base in
  whites to reach a chair, which is the walk this mod exists to prevent.
  A sleeping stand does not take that exception, because a colonist wakes up
  standing beside it, so changing first costs them no walking at all.
- **Fetching a meal for a patient or a prisoner dresses nobody.** The job
  starts wherever the meal is stored, so it used to read as leaving the
  hospital or the cell. A doctor in scrubs, or a handler or a warden in uniform,
  now keeps it on for the trip, as long as the patient or prisoner is inside their stand's
  room, ring or area. Someone in pyjamas changes back before carrying a meal
  out of the bedroom.
- **A quick errand before the stand's own work keeps the uniform on.** When
  the job queued next is work this stand serves, in its room, radius or area, a
  haul or similar slotted in ahead of it is done in uniform instead of changing out
  and back in. Vanilla's "haul something on the way" does this to bills, and
  so does Common Sense.
- **Nobody is walked out of their allowed area to change.** A stand outside a
  colonist's allowed area is passed over, and a colonist whose stand ends up
  outside it keeps the outfit on until it is back inside. The stand's inspect
  pane says so. Change back is an order, so it still works.
- **Nobody goes into vacuum in clothes that protect them less than their own.**
  On a ship in space, a colonist whose job crosses vacuum (fetching a bill's
  ingredients from outside, for one) does it in their own gear instead of the
  stand's outfit, and one already in uniform changes back first. A stand whose
  outfit protects as well, like a vacsuit stand by the airlock, still dresses
  them. Nobody is sent back across vacuum to change, and an order runs as given,
  with a message when it sends someone into vacuum in work clothes. Where every
  room connects through air, nothing changes.
- If a stand serving its room frees up while someone is already working there
  out of uniform, they'll step over and change, unless they're mid-treatment on
  a patient. A stand serving a radius or an area waits for their next job
  instead, since either can reach a long way.
- **Change back** appears on any colonist currently in a uniform or holding a
  stand's weapon, for when you want them out of it now rather than at their next
  job. They will get there on
  their own, raid or no raid, but "on their own next job" can be a long time if
  the job they just started was sleep.

Four mod settings, under Options → Mod settings:

- **New stands are used for shift changes**, on by default. Turn it off and
  every stand built from then on starts as "Not used for shift changes", so
  stands kept for storage or display need nothing done to them, and you switch
  on only the ones you want. Stands already built keep their own setting.
- **Unassigned stands are shared**, on by default. Turn it off and only stands
  with an explicit owner list ever dress anyone. An unassigned stand is still a
  shift stand, though: "Allow removing items" stays off and its contents stay
  out of trade. "Not used for shift changes" is what makes a stand ordinary
  furniture.
- **Keep colonists decent**, off by default, described further up.
- **Medical emergencies change first**, off by default. On, a doctor answering
  an emergency tend puts scrubs on first and a colonist in critical condition
  stops for a gown on the way to bed. Fires are never covered by it. It works
  in both directions, so a doctor already in another stand's uniform may change
  out of it before answering the call as well.

## Requirements

- RimWorld 1.6 or 1.7
- **Odyssey** (the outfit stand is Odyssey content)
- Harmony

The kid outfit stand (Biotech) is not used, by design.

## Mod compatibility

**[Outfit Stands Plus](https://steamcommunity.com/workshop/filedetails/?id=3545172389)**
works alongside this mod, in either load order (tested with both). Its
mechanized and mending stands are full shift stands here: shift changes run at
their boosted swap speeds, and the mending stand repairs a borrower's parked
clothes while they work. Every stand has one owner list, set with this mod's
Set owner whether or not the stand is used for shift changes, and Outfit Stands
Plus follows it. A stand with exactly one owner gives that colonist the Outfit
Stands Plus button for it (equip outfit, or return to stand); a stand with
several owners, or none, gives that button to nobody. Its wardrobe features,
its "allow adding items" toggle and its research are all untouched.

Two of its behaviors are worth knowing about, because they can look like
faults here: it switches off its own "allow adding items" after a manual
swap, which quietly stops haulers restocking that stand until it is switched
back on; and its right-click "Return to stand", used on a colonist who is
mid-shift, moves clothes the shift system was tracking. Nothing is lost,
and the next change-back sorts it out, but the walk is wasted.

**[Gerrymon's Hotspring Expanded](https://steamcommunity.com/sharedfiles/filedetails/?id=3717051546)**
needs no setup. Its private and public pool rooms are named in the room table,
so a stand in one turns itself on for recreation the same way a hospital turns
one on for doctoring.

**[Standalone Hot Spring](https://steamcommunity.com/sharedfiles/filedetails/?id=2205980094)**
works too, and for the general reason rather than a special case: its bathing
job carries a joy kind, which is the whole of what the trigger looks for. Any
modded recreation that does the same is caught. Its room does not score as a
pool, though, so that stand takes the switch by hand.

**[Complex Jobs](https://steamcommunity.com/sharedfiles/filedetails/?id=2069684319)**
works from v1.3.3. It splits vanilla's work types into finer ones and moves
the tasks across, so surgery stops being Doctor work, butchering stops being
Cooking work, and taming and training stop being Handling. A stand that matched
only the vanilla names served part of its room's work and passed over the rest,
which read as the stand working intermittently. The room table now names its
work types as well: hospital picks up Nurse and Surgeon, laboratory Drugs,
kitchen Butcher, workshop Stone Cut, Smelt, Machining, Fabricate, Refine and
Production, barn Train, slaughter, Nurse and Surgeon (Complex Jobs moves part
of the barn's Doctor work there, such as feeding and operating on sick animals,
so a barn stand covers the same jobs as without it). Slaughter exists only if
you switch it on in Complex Jobs' own settings, which needs XML Extensions;
anything absent is passed over, so nothing changes for a game without it.

Taming is the one piece deliberately left out. A stand is chosen by where the
job happens, and taming happens wherever the wild animal is standing, which is
not the barn. Vanilla's own Handling row never fired for it either, so no barn
stand has ever dressed anyone for taming.

A prison stand needs one tick more. Complex Jobs moves feeding prisoners from
Warden to Nurse, or to its own Prison Care if you switch that on. A stand in a
cell never arms itself, so it serves only what you tick: tick Nurse (or Prison
Care) beside Warden, or a warden in uniform changes out of it before carrying a
meal to a prisoner.

**[Dubs Rimatomics](https://steamcommunity.com/sharedfiles/filedetails/?id=1127530465)**
needs no setup. A stand arms itself in any room holding a reactor core, the
plutonium processor or the spent fuel pool, so stocking it with rad suits is the
whole job. Put one where the fuel rods are kept as well as one in the reactor
hall: a colonist changes where the job begins, and fetching fuel begins at the
fuel rather than at the core. The row to tick by hand, if you ever want to, is
Nuclear loading: Rimatomics calls that work type Nuclear in the work tab and
Loading in the field a list like this one reads, so the grid shows both halves
of the name.

Rimatomics sets no room role on any of its buildings, which is why this needed
anything at all. Its machining table and research bench now count as a workshop
and a laboratory, the way the same benches from any other mod already did. A
reactor hall has no bench to key on, so a stand there reads the room's contents
instead and recognises the reactor cores, the plutonium processor and the spent
fuel pool. The benches are read that way too, which is what lets one room hold
both of them and still arm for both.

One layout will not arm, and it is worth knowing about. A plutonium processor
built into a wall so that it faces two enclosed rooms equally belongs to
neither, and a stand in either one stays quiet. Setting it against a wall rather
than through one avoids that, and so does a stand on both sides.

Fetching the chemfuel that goes into the plutonium processor never suits anyone
up, on purpose. Chemfuel is inert, and it lives wherever your colony keeps
chemfuel rather than beside the reactor, so suiting up for that haul costs a
walk to the wardrobe and buys nothing. A colonist already suited at a stand that
serves that work keeps the suit on for it. Carrying the spent rods themselves
still changes them, at the rods.

Research counts too, in the rooms where it can hurt you. The steps run at a
research reactor or a plutonium processor are the ones that can spring a
radiation leak, with your researcher standing at the machine when it does, so
those rooms turn a stand on for research as well as for fuel work. A spent fuel
pool arms for fuel work alone, and a weapons bench for research alone, because
that is what happens in each.

Construction is left off on purpose, and the reason is worth knowing. A reactor
leaks nothing at full health. The leak scales with damage, so an intact core is
safe to build beside no matter how much fuel is in it, and the two Rimatomics
research steps that count as construction work fail with fire and glare rather
than radiation. What exposes a builder is repairing a damaged core, which is a
job you only send someone on after a raid or a fire. Arming construction would
put a colonist through a change of clothes for every wall they lay in the hall
to cover that one case. Tick Constructing by hand on the reactor stand when you
have damage to repair, and untick it afterwards.

Working the reactor console is the exception, and it is not a gap we can close:
no work type sits behind it, it arrives as a right-click order, and a shift
change never interrupts an order you gave. In practice the colonist who loaded
the fuel is already wearing the suit when you send them to the console.

**[Common Sense](https://steamcommunity.com/sharedfiles/filedetails/?id=1561769193)**
works alongside this mod, in either load order (tested with both). With its
"haul ingredients over doing bills" setting on, which is how it ships, it has a
cook fetch an ingredient lying outside the kitchen before starting the bill. A
cook already in uniform now does that fetch in uniform and goes straight back
to the bill, instead of changing out for the haul and back in for the bill.

**[Pick Up And Haul - Continued](https://steamcommunity.com/sharedfiles/filedetails/?id=3526273433)**
works alongside this mod as well. A colonist who hauls out of their work room in
uniform unloads in it too, and changes back on their next ordinary job, rather
than walking back to the stand with full pockets to change before unloading.

**[Simple Sidearms](https://steamcommunity.com/sharedfiles/filedetails/?id=927155256)**
and **[Compositable Loadouts](https://steamcommunity.com/sharedfiles/filedetails/?id=2679126859)**
both count a weapon in the pack as carried, so neither sends a colonist for a
spare while their own weapon rides there. Simple Sidearms also moves weapons
between hand and pack by itself: an idle colonist on shift may draw their own
weapon, and it brings the stand's tool out again at the work. The stand still
gets its tool back at the end of the shift, from whichever place it ended up.

**An apparel mod is worth having.** Not required and not a dependency, but
vanilla has no scrubs and no chef's whites, and the one lab coat it does have
is Anomaly's, so in a pure vanilla game there is very little to actually dress
anyone *in*. Any apparel mod fixes that;
[Vanilla Apparel Expanded](https://steamcommunity.com/sharedfiles/filedetails/?id=1814987817)
adds all three and is what all the footage here uses.

**[Apparel Painter](https://steamcommunity.com/sharedfiles/filedetails/?id=3792795811)
is the companion piece**, from the same author, and was built for exactly the
wardrobe walls this mod creates: fine-grained painting of the apparel already
on the stands, one garment or a whole stand at once, with live preview on the
map and a per-item reset back to the natural material color. It earns its
keep on the recreation side, where the outfit is the point: black tie in one
matched palette, sauna robes in the house color. Bulk repainting tools
cannot see inside a stand at all.

## Save safety

Add it to an existing save freely: your existing outfit stands gain the new
controls on load, nothing needs rebuilding. Removing it is also safe: stands
revert to ordinary vanilla furniture, and a colonist who was mid-shift
keeps the uniform (**Clear forced apparel** on the Assign tab un-forces it)
with their own clothes waiting in the stand. A stand's weapon stays in their
hand and their own stays in their pack, where you can drop it from the gear tab
and equip it again.

## Status

Live on the [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3783456242).
Played daily in a live colony, and the lifecycle paths that are impractical
to arrange by hand (gravship flights, death, banishment, repeated faults)
are covered by an automated harness (`devtools/run-harness.sh`) that runs
before every release.

## How this is built

This mod is built with AI assistance and it is worth being precise about where.

**The code, the defs and these documents** are written with
[Claude Code](https://claude.com/claude-code). The repository is MIT-licensed
and contains all of it, so none of this has to be taken on trust.

**All the art here is captured in game.** The mod itself ships no textures and
no apparel of any kind. It adds behavior to a building the base game already
draws, its icons come from vanilla's own UI atlas, and the only image inside the
mod folder is the Workshop preview, which is a screenshot.

Everything else is a screenshot or a screen recording of RimWorld running this
mod, cropped and composited with ImageMagick and ffmpeg. The sets were built by
the debug fixtures in `Source/`, so they rebuild on demand, and
[media/README.md](media/README.md) records the crops, ramps and timings that
produced each one. No diffusion model and no image pipeline are involved
anywhere.

**The engine claims are checkable.** Every assertion in
[docs/DESIGN.md](docs/DESIGN.md) about how RimWorld behaves cites the decompiled
assembly by file and line, at a stated game version.

**Some of it was found in play, and some of it was not.** The reservation carry,
the forced-flag capture, the optimizer pause and the recolor guard are all fixes
for things that went wrong in a live colony. Others never surfaced that way and
were caught by reading the decompiled engine instead, including one that had
been running unnoticed on the demo film set for days. Both kinds are real, and
neither method finds the other's.

**The behavior is tested, and you can run the tests.**
`devtools/run-harness.sh` runs a suite inside RimWorld itself, against the real
engine rather than mocks, in about thirty-five seconds (game launch, mod
load and quit included). Cases arrive from four
places: a bug that happened, a claim this page makes, an engine behavior worth
pinning down before an update moves it, and a feature that shipped with its own.
The standing rule is that anything which goes wrong leaves a case behind that
fails without its fix. It does not cover everything:
[docs/TESTING.md](docs/TESTING.md) says plainly what it does not, and play
observation is still required.

## For modders

| Doc | Contents |
|---|---|
| [docs/DESIGN.md](docs/DESIGN.md) | What the mod interfaces with inside the game and why each piece took its shape: the job-interception point and its traps, what the vanilla stand does and does not provide, the ownership and forced-apparel lifecycles, room-role scoring, the state model. Assumes programming, not RimWorld modding. |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | Build, engine navigation, the hot-reload rig and the rules it imposes, CI, file map. |
| [docs/TESTING.md](docs/TESTING.md) | What the test suite covers, what it deliberately does not, the rules it follows, and the engine traps it had to pay for. |
| [AGENTS.md](AGENTS.md) | Short form of the invariants, for coding agents. |

## Building from source

```
dotnet build Source/ShiftChange/ShiftChange.csproj -c Release
```

Output goes to `Assemblies/`, which must contain only `ShiftChange.dll`; the
game loads every DLL it finds there, and all package references are
compile-time only. A `-c Debug` build additionally wires in a hot-reload rig
for UI iteration (dev use only; see [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)).
Always build Release before shipping or committing, which also sweeps the dev
artifacts.

## Credit

[Automatic Swap Outfit](https://github.com/aedbia/AutomaticSwapForStand) by
aedbia (MIT) covers adjacent ground: automatic swapping at an outfit stand,
triggered by allowed-area boundaries. Shift Change is an independent
implementation with a different trigger (the job, and whether it falls in the
stand's room, radius or allowed area) and per-stand ownership, but that mod is
why several dead ends were cheap to avoid.

[Reel's Expanded Storage](https://steamcommunity.com/sharedfiles/filedetails/?id=3237638097)
by Reel, for letting me use it for the shots above.

## License

MIT. See [LICENSE](LICENSE).

Portions of the materials used to create this content/mod are trademarks and/or
copyrighted works of Ludeon Studios Inc. All rights reserved by Ludeon. This
content/mod is not official and is not endorsed by Ludeon.
