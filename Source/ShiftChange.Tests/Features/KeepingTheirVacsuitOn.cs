using System.Collections;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using DevTools.Testing;
using RimWorld;
using Verse;
using Verse.AI;
using static ShiftChange.Tests.GameDefs;
using static ShiftChange.Tests.SceneKit;

namespace ShiftChange.Tests
{
    /// <summary>
    /// On a ship in space, a stand never takes a vacsuit off a colonist bound through vacuum.
    ///
    /// <para>The ship stands on a second map (<see cref="SceneKit.SecondMap"/>), Odyssey's
    /// <c>SpacePocket</c>, whose biome is <c>Orbit</c>, so the game treats it as space: a room on
    /// it holds a vacuum value, and open floor reads 1. Its builders
    /// (<see cref="VacuumKit.StageShip(Map, CellRect)"/>,
    /// <see cref="VacuumKit.StageConnectedShip"/>) set every room the tests read, the open
    /// ones too, since a doorway averages its neighbours' stored values
    /// (<c>Room.UnsanitizedVacuum</c>). The one test that steps the clock relies on the ship
    /// holding those values against Odyssey's air exchange between rooms
    /// (<see cref="VacuumKit.HoldVacuum"/>).</para>
    /// </summary>
    [TestFixture(TestType.Playing), ExecutionPriority(RunOrder.First - (int)CaseGroup.KeepingTheirVacsuitOn)]
    internal class KeepingTheirVacsuitOn : FeatureFixture
    {
        /// <summary>What <see cref="VacuumKit.StageShip(Map, CellRect)"/> sets up.</summary>
        internal const string OpenShip =
            "a ship in space: a crafter in a vacsuit and its helmet over a shirt and trousers, beside a "
            + "stand that holds a duster and serves crafting, in a room with a crafting spot and a bill; "
            + "past the room's door, three cells of floor open to vacuum, then a second room with air";

        /// <summary>What <see cref="VacuumKit.StageConnectedShip"/> sets up.</summary>
        internal const string ConnectedShip =
            "a ship in space: a crafter in a vacsuit and its helmet over a shirt and trousers, beside a "
            + "stand that holds a duster and serves crafting, in a room with a crafting spot and a bill; "
            + "past the room's door, a walled, roofed corridor with air, then a second room with air";

        /// <summary>
        /// The ground every test here stands on, checked before any of them relies on it: the
        /// second map is in space; a walled, roofed room on it is a room of its own and holds air;
        /// the open floor past its door and the doorway read at or over the line where vacuum
        /// harms; and a region walk that may only step into air stays in the room, where a walk
        /// from the same start that may step anywhere reaches the floor, so the negative means
        /// something.
        /// </summary>
        [Test]
        [TestDescription("in space, a walled, roofed room holds air, while the floor past its door "
                         + "is open to vacuum")]
        internal IEnumerator ARoomInSpaceHoldsAir()
        {
            return OnThePad(Body);

            void Body(Scenario scenario)
            {
                Map away = SecondMap(Map);
                if (away == null)
                {
                    scenario.Check(false, "a second map, out in space, could be made");
                    return;
                }
                try
                {
                    VacuumKit.VacuumScene vacuumScene = VacuumKit.StageVacuumScene(away);
                    scenario.Note("on it, a walled, roofed room with a door onto three cells of open floor");
                    float harm = VacuumUtility.MinVacuumForDamage;
                    scenario.Check(away.Biome.inVacuum,
                                "the second map is out in space (its biome: " + away.Biome.label + ")");
                    scenario.Check(vacuumScene.Inside != null && !vacuumScene.Inside.TouchesMapEdge
                                && !vacuumScene.Inside.ExposedToSpace,
                                "the walled, roofed room is a room of its own, sealed from space");
                    scenario.Check(vacuumScene.Outside != null && vacuumScene.Outside.ExposedToSpace,
                                "the floor past its door is open to space");
                    scenario.Check(vacuumScene.InsideCell.GetVacuum(away) < harm, "the room holds air");
                    scenario.Check(vacuumScene.OutsideCell.GetVacuum(away) >= harm, "the open floor is vacuum");
                    scenario.Check(vacuumScene.DoorCell.GetRoom(away)?.Vacuum >= harm,
                                "and the doorway between them is vacuum enough to harm");

                    Region start = vacuumScene.InsideCell.GetRegion(away);
                    Region strip = vacuumScene.OutsideCell.GetRegion(away);
                    HashSet<Region> anywhere = VacuumKit.Walk(start, to => true);
                    HashSet<Region> airOnly = VacuumKit.Walk(start,
                        to => to.Room != null && to.Room.Vacuum < harm);
                    scenario.Check(strip != null && anywhere.Contains(strip),
                                "a walk from the room that may go anywhere reaches the open floor");
                    scenario.Check(start != null && airOnly.Contains(start) && !airOnly.Contains(strip),
                                "while one that may only step into air stays in the room");
                }
                finally
                {
                    RemoveSecondMap(away);
                }
            }
        }

        /// <summary>
        /// A crafter in a vacsuit, at a stand whose duster would take it off, is not dressed for a
        /// bill fetching from open floor outside: the fetch goes through vacuum, so they keep
        /// their own gear. The same bill fetching from the room dresses them (the control).
        /// </summary>
        [Test]
        [TestDescription("a crafter keeps their vacsuit on for a bill whose steel lies out in vacuum, "
                         + "and changes for one whose steel is in the room")]
        internal IEnumerator SteelOutInVacuumKeepsTheVacsuitOn()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                VacuumKit.Ship ship = VacuumKit.ShipOn(scene.Map);
                Job outside = VacuumKit.BillFetching(scene, ship.OnFloor);
                Job inside = VacuumKit.BillFetching(scene, ship.InRoom);
                if (outside == null || inside == null)
                {
                    scenario.Check(false, "a bill fetching steel from the open floor, and one fetching it "
                                       + "from the room, could be set up");
                    return;
                }
                scenario.Note("ten steel lie on the open floor, and ten more in the room");
                scenario.Check(!SendsToChange(scene, outside),
                            name + " is not sent to change into the duster for a bill fetching steel "
                            + "from the open floor");
                scenario.Check(SendsToChange(scene, inside), "but is for the same bill fetching steel from the room");
            }
        }

        /// <summary>
        /// A bill keeps them in their own gear just the same when its ingredient lies safe in air
        /// but only vacuum leads to it: a second room past the open floor. The control is
        /// <see cref="ACorridorWithAirChangesNothing"/>.
        /// </summary>
        [Test]
        [TestDescription("steel in a room with air still keeps a crafter's vacsuit on, "
                         + "when only open floor in vacuum leads there")]
        internal IEnumerator ARoomOnlyVacuumLeadsToKeepsItOnToo()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                Job across = VacuumKit.BillFetching(scene, VacuumKit.ShipOn(scene.Map).InFarRoom);
                if (across == null)
                {
                    scenario.Check(false, "a bill fetching steel from the second room could be set up");
                    return;
                }
                scenario.Check(!SendsToChange(scene, across),
                            name + " is not sent to change into the duster for a bill fetching steel "
                            + "from the second room, which only the open floor leads to");
            }
        }

        /// <summary>
        /// The control for <see cref="ARoomOnlyVacuumLeadsToKeepsItOnToo"/>, on the connected
        /// ship: its floor is a roofed corridor holding air, so the same bill dresses them. Where
        /// everything connects through air nothing changes, as the README promises. Should the
        /// way read as anything but air, the scenario notes what each cell along it reads
        /// (<see cref="NoteRow"/>).
        /// </summary>
        [Test]
        [TestDescription("where a corridor with air joins the rooms, a crafter changes as usual "
                         + "for a bill fetching from the far room")]
        internal IEnumerator ACorridorWithAirChangesNothing()
        {
            return Staged(VacuumKit.StageConnectedShip, ConnectedShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                VacuumKit.Ship ship = VacuumKit.ShipOn(scene.Map);
                Job across = VacuumKit.BillFetching(scene, ship.InFarRoom);
                if (across == null)
                {
                    scenario.Check(false, "a bill fetching steel from the second room could be set up");
                    return;
                }
                bool through = Patch_JobInterception.AirRouteFor(across, scene.Colonist, scene.Map,
                    Patch_JobInterception.StandCell(scene.Comp)) != Patch_JobInterception.AirRoute.Air;
                scenario.Check(!through, "the way from the stand to the second room is air all along");
                scenario.Check(SendsToChange(scene, across),
                            "so " + name + " is sent to change into the duster for a bill fetching "
                            + "steel from there, as anywhere else");
                if (through)
                {
                    NoteRow(scenario, scene.Map, ship.Room.maxX - 1, ship.FarRoom.minX + 1, ship.OnFloor.z);
                }
            }
        }

        /// <summary>
        /// A crafter with no vacuum protection to lose is dressed as before, even for a bill whose
        /// fetch goes through vacuum: the change takes nothing away, so the vacuum rule does not
        /// apply.
        /// </summary>
        [Test]
        [TestDescription("a crafter with no vacsuit to lose changes for a bill through vacuum as usual")]
        internal IEnumerator WithoutAVacsuitTheyChangeAsUsual()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                VacuumKit.StripVacsuit(scene.Colonist);
                scenario.Note(name + "'s vacsuit and helmet are taken away");
                Job outside = VacuumKit.BillFetching(scene, VacuumKit.ShipOn(scene.Map).OnFloor);
                if (outside == null)
                {
                    scenario.Check(false, "a bill fetching steel from the open floor could be set up");
                    return;
                }
                scenario.Check(SwapPlan.UnclampedVacuumResistance(scene.Colonist) < 0.01f,
                            name + " has no protection from vacuum left");
                scenario.Check(SendsToChange(scene, outside),
                            "and is sent to change into the duster for a bill fetching steel from the "
                            + "open floor all the same");
            }
        }

        /// <summary>
        /// Off a vacuum map nothing changes, since the README limits the vacuum rule to a ship in
        /// space: on the colony's own map, the crafter in the same vacsuit is dressed for a bill
        /// whose ingredient lies outside the room.
        /// </summary>
        [Test]
        [TestDescription("on a planet, a crafter in a vacsuit still changes for a bill "
                         + "whose steel lies outside the room")]
        internal IEnumerator OnAPlanetNothingChanges()
        {
            return Staged(VacuumKit.StageEnclosedCrafter,
                          "a stand holding a duster in a walled, roofed room on the colony's map, and beside "
                          + "it a crafter in a shirt and trousers", Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                WorkTypeDef crafting = WorkType("Crafting");
                ThingDef spotDef = DefDatabase<ThingDef>.GetNamedSilentFail("CraftingSpot");
                WorkGiverDef giver = Giver("DoBillsUseCraftingSpot");
                RecipeDef recipe = spotDef?.AllRecipes?.FirstOrDefault();
                if (crafting == null || spotDef == null || giver == null || recipe == null)
                {
                    scenario.Check(false, "the game has crafting, the crafting spot, its bills and a recipe for it");
                    return;
                }
                if (!scenario.Check(!scene.Map.Biome.inVacuum, "the colony's own map is not in space")
                    || !scenario.Check(WearOne(scene.Colonist, "Apparel_Vacsuit")
                                    && WearOne(scene.Colonist, "Apparel_VacsuitHelmet"),
                                    name + " puts on a vacsuit and its helmet"))
                {
                    return;
                }
                scene.Comp.ToggleWork(crafting);
                scenario.Note("the stand serves crafting");
                // Where the ship puts its bench: the stand stands one cell in from the room's
                // south-west corner.
                IntVec3 benchAt = scene.OutfitStand.Position + new IntVec3(3, 0, 2);
                Building_WorkTable spot = DebugTools_Fixtures.Spawn(scene.Map, spotDef, null, benchAt, Rot4.South)
                    as Building_WorkTable;
                if (spot == null)
                {
                    scenario.Check(false, "a crafting spot could be put in the room");
                    return;
                }
                spot.BillStack.AddBill(new Bill_Production(recipe));
                IntVec3 outsideAt =
                    OpenGround(scene, new IntVec3(scene.OutfitStand.Position.x - 3, 0, scene.OutfitStand.Position.z));
                Thing steel = ThingMaker.MakeThing(ThingDefOf.Steel);
                steel.stackCount = 10;
                GenSpawn.Spawn(steel, outsideAt, scene.Map);
                Job job = JobMaker.MakeJob(JobDefOf.DoBill, spot);
                job.bill = spot.BillStack[0];
                job.workGiverDef = giver;
                job.targetQueueB = new List<LocalTargetInfo> { steel };
                job.countQueue = new List<int> { 10 };
                scenario.Note("a crafting spot in the room has a bill, and ten steel lie on the ground outside");
                scenario.Check(steel.GetRoom() != spot.GetRoom(), "the steel lies outside the crafting spot's room");
                scenario.Check(SendsToChange(scene, job),
                            "and " + name + " is sent to change into the duster for the bill, as always");
            }
        }

        /// <summary>
        /// The stand search passes over a stand whose outfit would take the suit off and goes on
        /// to the next: for a bill fetching through vacuum, the nearer duster stand loses to a
        /// vacsuit stand across the room. Without the job, the nearer one wins (the control).
        /// </summary>
        [Test]
        [TestDescription("for a bill through vacuum, a crafter passes a nearer duster stand by "
                         + "for a vacsuit stand across the room")]
        internal IEnumerator TheVacsuitStandWinsOverANearerOne()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                WorkTypeDef crafting = WorkType("Crafting");
                ThingDef standDef = DefDatabase<ThingDef>.GetNamedSilentFail("Building_OutfitStand");
                if (crafting == null || standDef == null)
                {
                    scenario.Check(false, "the game has crafting and the outfit stand");
                    return;
                }
                Map map = scene.Map;
                VacuumKit.Ship ship = VacuumKit.ShipOn(map);
                Building_OutfitStand suits = DebugTools_Fixtures.Spawn(map, standDef, ThingDefOf.WoodLog,
                    new IntVec3(ship.Room.maxX - 2, 0, ship.Room.minZ + 1), Rot4.North) as Building_OutfitStand;
                CompShiftStand suitsComp = suits?.TryGetComp<CompShiftStand>();
                if (suitsComp == null || !StockOne(suits, "Apparel_Vacsuit") || !StockOne(suits, "Apparel_VacsuitHelmet"))
                {
                    scenario.Check(false, "a second stand, holding a vacsuit and its helmet, could be set up "
                                       + "across the room");
                    return;
                }
                suitsComp.ToggleWork(crafting);
                scenario.Note("a second stand across the room holds a vacsuit and its helmet, and serves crafting too");
                Job outside = VacuumKit.BillFetching(scene, ship.OnFloor);
                if (outside == null)
                {
                    scenario.Check(false, "a bill fetching steel from the open floor could be set up");
                    return;
                }
                JobPlace target = Patch_JobInterception.TargetPlace(outside, map);
                scenario.Check(SwapPlan.WouldDress(scene.Colonist, suits),
                            name + " could wear what the vacsuit stand holds");
                scenario.Check(Patch_JobInterception.FindAvailableStand(target, map, scene.Colonist, crafting)
                            == scene.Comp,
                            "for crafting there in general, the nearer duster stand is the one " + name + " would use");
                scenario.Check(Patch_JobInterception.FindAvailableStand(target, map, scene.Colonist, crafting,
                                Patch_JobInterception.StandTrigger.Work, outside) == suitsComp,
                            "for a bill fetching steel from the open floor, the vacsuit stand is, "
                            + "since the duster would take the suit off");
                bool inserted = Patch_JobInterception.TryInsertSwap(outside, null, scene.Colonist, scene.Colonist.jobs);
                Thing sentTo = scene.Colonist.CurJobDef == ShiftChangeDefOf.ShiftChange_SwapAtStand
                    ? scene.Colonist.CurJob.targetA.Thing
                    : null;
                ClearSwapDecision(scene.Colonist);
                scenario.Check(inserted && sentTo == suits,
                            "and " + name + " is sent to the vacsuit stand to change");
            }
        }

        /// <summary>
        /// Deliveries ask too: a stand serving an area painted across the open floor does not
        /// dress a builder in a vacsuit for a delivery whose steel lies out there, where steel
        /// inside the room dresses them (the control).
        /// </summary>
        [Test]
        [TestDescription("a stand serving an area painted over open floor leaves a colonist in their vacsuit "
                         + "to bring steel in from out there")]
        internal IEnumerator AnAreaOverOpenFloorLeavesTheVacsuitOn()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                WorkTypeDef construction = WorkType("Construction");
                WorkGiverDef deliver = Giver("ConstructDeliverResourcesToBlueprints");
                if (construction == null || deliver == null)
                {
                    scenario.Check(false, "the game has construction and its deliveries to blueprints");
                    return;
                }
                Map map = scene.Map;
                VacuumKit.Ship ship = VacuumKit.ShipOn(map);
                scene.Comp.ToggleWork(construction);
                scenario.Note("the stand serves construction too");
                MakeCalm(map);
                Thing steelOut = CatchmentKit.Steel(map, ship.OnFloor);
                Thing steelIn = CatchmentKit.Steel(map, ship.InRoom);
                Thing site = CatchmentKit.WallBlueprint(map, new IntVec3(ship.Room.minX + 2, 0, ship.Room.maxZ - 1));
                if (site == null)
                {
                    scenario.Check(false, "a wall could be planned in the room");
                    return;
                }
                scenario.Note("a wall is planned in the room, with steel for it in the room and on the open floor");
                Area_Allowed area = CatchmentKit.NewArea(scene, "Shift test deck",
                    ship.Room.Cells.Concat(new[] { ship.OnFloor }).ToArray());
                if (area == null)
                {
                    scenario.Check(false, "the map has room for another allowed area");
                    return;
                }
                scene.Comp.SetServeArea(area);
                scenario.Check(scene.Comp.serves == CatchmentKind.Area && scene.Comp.Covers(ship.OnFloor, map),
                            "the stand serves an allowed area painted over the room and the open floor");
                scenario.Check(SendsToChange(scene, CatchmentKit.Delivery(deliver, steelIn, site)),
                            name + " is sent to change into the duster to bring the wall steel from the room");
                scenario.Check(!SendsToChange(scene, CatchmentKit.Delivery(deliver, steelOut, site)),
                            "but not to bring it from the open floor, and keeps the vacsuit on");
            }
        }

        /// <summary>
        /// The catch-up while a job is under way asks too: a stand freed while a crafter in a
        /// vacsuit is already on a bill fetching through vacuum does not pull them in to change,
        /// where the same job fetching from the room does (the control). The stand serves nothing
        /// while the job starts, so the job's own start does not dress them first.
        /// </summary>
        [Test]
        [TestDescription("a stand that comes free does not call over a crafter already on a bill "
                         + "fetching through vacuum")]
        internal IEnumerator AStandComingFreeLeavesThemBe()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                WorkTypeDef crafting = WorkType("Crafting");
                WorkGiverDef giver = Giver("DoBillsUseCraftingSpot");
                if (crafting == null || giver == null)
                {
                    scenario.Check(false, "the game has crafting and its bills at a crafting spot");
                    return;
                }
                Map map = scene.Map;
                VacuumKit.Ship ship = VacuumKit.ShipOn(map);
                MakeCalm(map);
                Thing steelOut = CatchmentKit.Steel(map, ship.OnFloor);
                Thing steelIn = CatchmentKit.Steel(map, ship.InRoom);

                scene.Comp.ToggleWork(crafting);
                scenario.Note("the stand stops serving crafting while " + name + " starts on a bill "
                           + "fetching steel from the open floor");
                // A Goto, because the catch-up may interrupt it (Core's Wait is not suspendable),
                // aimed at another cell so it stays open (a Goto to the cell the pawn stands on
                // completes inside StartJob), and carrying the bill's ingredient queue.
                Job working = JobMaker.MakeJob(JobDefOf.Goto, ship.InRoom);
                working.workGiverDef = giver;
                working.targetQueueB = new List<LocalTargetInfo> { steelOut };
                scene.Colonist.jobs.StartJob(working, JobCondition.InterruptForced, null,
                    resumeCurJobAfterwards: false, cancelBusyStances: true, null, null);
                scene.Comp.ToggleWork(crafting);
                if (!scenario.Check(scene.Colonist.CurJobDef == JobDefOf.Goto && scene.Comp.HandlesWork(crafting),
                                 name + " is on the bill in the vacsuit, and the stand serves crafting again"))
                {
                    return;
                }
                Patch_JobInterception.TryDressMidJob(scene.Comp, null);
                scenario.Check(scene.Colonist.CurJobDef == JobDefOf.Goto,
                            "the stand, come free, does not call " + name + " over to change");
                if (scene.Colonist.CurJobDef == JobDefOf.Goto)
                {
                    scene.Colonist.CurJob.targetQueueB = new List<LocalTargetInfo> { steelIn };
                    scenario.Note("the bill now fetches its steel from the room instead");
                    Patch_JobInterception.TryDressMidJob(scene.Comp, null);
                    scenario.Check(scene.Colonist.CurJobDef == ShiftChangeDefOf.ShiftChange_SwapAtStand,
                                "and with the steel in the room, it does");
                }
                ClearSwapDecision(scene.Colonist);
            }
        }

        /// <summary>
        /// A change set out on for a vacsuit does not end in a duster. The stand search lets a
        /// plan that lowers protection through only after walking the job's way for air, and a
        /// plan that swaps one vacsuit for another never had that walk. So when a duster takes
        /// the stand's vacsuit's place on the way, the crafter keeps their own on, and the job
        /// behind the trip asks afresh: not for steel out in vacuum, but yes for steel in the
        /// room. A change set out on for the duster itself, whose walk the search did make, goes
        /// through (the control).
        /// </summary>
        [Test]
        [TestDescription("a duster hung in place of the stand's vacsuit while a crafter walks over "
                         + "does not take their own vacsuit off")]
        internal IEnumerator ADusterHungOnTheWayLeavesTheVacsuitOn()
        {
            return Staged(VacuumKit.StageShip, OpenShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                VacuumKit.Ship ship = VacuumKit.ShipOn(scene.Map);
                Building_OutfitStand stand = scene.OutfitStand;
                ClearStand(stand);
                if (!scenario.Check(StockOne(stand, "Apparel_Vacsuit") && StockOne(stand, "Apparel_VacsuitHelmet"),
                                 "the stand holds a vacsuit and its helmet in place of the duster"))
                {
                    return;
                }
                Apparel own = Worn(scene.Colonist, "Apparel_Vacsuit");
                MoveTo(scene.Colonist, ship.InRoom);
                scenario.Check(SwapNow(scenario, scene, onTheWay: () =>
                            {
                                ClearStand(stand);
                                StockOne(stand, "Apparel_Duster");
                            }),
                            name + " walks over to change, and on the way the stand's vacsuit and helmet are "
                            + "taken and a duster hung there");
                scenario.Check(own != null && Worn(scene.Colonist, "Apparel_Vacsuit") == own,
                            name + " keeps their own vacsuit on");
                scenario.Check(!scene.Comp.OnShift && stand.HeldItems.Count == 1,
                            "and the duster stays on the stand, which is free");
                ClearSwapDecision(scene.Colonist);

                Job outside = VacuumKit.BillFetching(scene, ship.OnFloor);
                Job inside = VacuumKit.BillFetching(scene, ship.InRoom);
                if (outside == null || inside == null)
                {
                    scenario.Check(false, "a bill fetching steel from the open floor, and one fetching it "
                                       + "from the room, could be set up");
                    return;
                }
                scenario.Check(!SendsToChange(scene, outside),
                            name + " is not sent to change into it for a bill fetching steel from the open floor");
                scenario.Check(SendsToChange(scene, inside), "but is for the same bill fetching steel from the room");
                scenario.Check(SwapNow(scenario, scene) && scene.Comp.OnShift
                            && Worn(scene.Colonist, "Apparel_Duster") != null && own.ParentHolder == stand,
                            "and setting out for the duster, changes into it and leaves the vacsuit on the stand");
            }
        }

        /// <summary>
        /// The walk through air goes only where the colonist may pass. On the connected ship a
        /// bill fetching from the far room dresses them (the control); with the far room's door
        /// forbidden the walk finds no way there through air and the bill keeps them in their
        /// vacsuit. That door is the only way in, so vanilla would hand out no such bill; the test
        /// checks that the walk obeys the door, which matters where another way in crosses vacuum.
        /// </summary>
        [Test]
        [TestDescription("a forbidden door is no way through air, so a bill beyond it "
                         + "keeps a crafter's vacsuit on")]
        internal IEnumerator AForbiddenDoorIsNoWayThrough()
        {
            return Staged(VacuumKit.StageConnectedShip, ConnectedShip, Body);

            void Body(Scene scene, Scenario scenario)
            {
                string name = scene.Colonist.LabelShort;
                Map map = scene.Map;
                VacuumKit.Ship ship = VacuumKit.ShipOn(map);
                Job across = VacuumKit.BillFetching(scene, ship.InFarRoom);
                Building_Door door = new IntVec3(ship.FarRoom.minX, 0, ship.OnFloor.z).GetDoor(map);
                if (across == null || door == null)
                {
                    scenario.Check(false, "a bill fetching steel from the second room, and that room's door, "
                                       + "could be set up");
                    return;
                }
                scenario.Check(SendsToChange(scene, across),
                            name + " is sent to change into the duster for a bill fetching steel from "
                            + "the second room, down the corridor");
                door.SetForbidden(true, warnOnFail: false);
                scenario.Note("the second room's door is forbidden");
                Job again = VacuumKit.BillFetching(scene, ship.InFarRoom + IntVec3.North);
                scenario.Check(Patch_JobInterception.AirRouteFor(again, scene.Colonist, map,
                                Patch_JobInterception.StandCell(scene.Comp))
                            == Patch_JobInterception.AirRoute.Vacuum,
                            "now there is no way there through air");
                scenario.Check(!SendsToChange(scene, again), "so " + name + " keeps the vacsuit on for the same bill");
            }
        }

        /// <summary>
        /// What each cell of a row reads, as notes, for a test that failed on it. For a cell in a
        /// room open to space, its district is also told the roof changed, and the note says
        /// whether the room still reads open after that.
        /// </summary>
        internal static void NoteRow(Scenario scenario, Map map, int fromX, int toX, int z)
        {
            for (int x = fromX; x <= toX; x++)
            {
                IntVec3 cell = new IntVec3(x, 0, z);
                Region region = cell.GetRegion(map);
                Room room = region?.Room;
                StringBuilder line = new StringBuilder();
                line.Append(cell).Append(": ")
                    .Append(region == null ? "no region" : "region " + region.id)
                    .Append(room == null ? "" : ", room " + room.ID + " vacuum " + room.Vacuum.ToString("F2")
                                                + (room.ExposedToSpace ? " open" : " closed")
                                                + (room.TouchesMapEdge ? " edge" : "")
                                                + (room.IsDoorway ? " doorway" : "")
                                                + ", " + room.CellCount + " cells")
                    .Append(map.roofGrid.Roofed(cell) ? ", roofed" : "")
                    .Append(", ").Append(cell.GetTerrain(map)?.defName ?? "no terrain");
                if (room != null && room.ExposedToSpace)
                {
                    cell.GetDistrict(map)?.Notify_RoofChanged();
                    line.Append(room.ExposedToSpace ? ", still open after a reset" : ", closed after a reset");
                }
                scenario.Note(line.ToString());
            }
        }
    }
}
